#!/usr/bin/env bash
# Step 3 of docs/install-from-iso.md, run inside this clone on the installer stick (by install-host) or a stock ISO: wipes and installs <host>, sets its users' passwords and copies the clone to programs.nh.flake.
set -euo pipefail

host=${1:?usage: hosts/install.sh <host>}
cd "$(dirname "$0")/.."
nixf() { nix --extra-experimental-features 'nix-command flakes' "$@"; }
cfg=".#nixosConfigurations.$host.config"

ssh-add -l >/dev/null 2>&1 || {
  echo 'no key in the ssh-agent: eval "$(ssh-agent)" && ssh-add <GitHub key>' >&2
  exit 1
}

if ! bootctl status 2>/dev/null | grep -q 'Secure Boot: disabled (setup)'; then
  echo "bootctl status does not show 'Secure Boot: disabled (setup)', so lanzaboote would enroll no keys: put the firmware in Setup Mode with Secure Boot off (step 1)" >&2
  exit 1
fi

{ read -r users; read -r flake; read -r owner; read -r home; } < <(nixf eval --raw "$cfg" --apply '
  c: let
    us = c.users.users;
    normal = builtins.filter (n: us.${n}.isNormalUser) (builtins.attrNames us);
    flake = c.programs.nh.flake or null;
    under = n: flake != null && builtins.substring 0 (builtins.stringLength us.${n}.home + 1) flake == us.${n}.home + "/";
    owners = builtins.filter under normal;
    owner = builtins.head owners;
  in
    builtins.concatStringsSep "\n" ([(builtins.concatStringsSep " " normal)]
      ++ (if owners == [] then ["" "" ""] else [flake owner us.${owner}.home])) + "\n"')

lsblk -o NAME,SIZE,TYPE,MODEL
disko=$(nixf build --no-link --print-out-paths "$cfg.system.build.destroyFormatMount")
sudo "$disko/bin/disko-destroy-format-mount"

sudo --preserve-env=SSH_AUTH_SOCK nixos-install --flake ".#$host"

for user in $users; do
  echo "password for $user:"
  until sudo nixos-enter --root /mnt -c "passwd $user"; do :; done
done

if [ -n "$flake" ]; then
  sudo mkdir -p "/mnt$(dirname "$flake")"
  sudo cp -a . "/mnt$flake"
  sudo nixos-enter --root /mnt -c "chown -R $owner: $home"
fi

echo "installed $host; reboot, and remove the USB stick when the laptop powers off"
