#!/usr/bin/env bash
# Prints one PASS/FAIL line per checked property of deadConvertible's evaluated NixOS and Home Manager config, prefixed with its goal (G1-G9); exits 1 on any FAIL.
cd "${1:-.}" || exit 1

nixos=$(
  cat <<'EOF'
c: let
  inherit (builtins) concatStringsSep;
  ok = name: cond: (if cond then "PASS " else "FAIL ") + name;
in
  concatStringsSep "\n" [
    (ok "G1 sshd off" (!c.services.openssh.enable))
    (ok "G4 Bluetooth off" (!c.hardware.bluetooth.enable && !c.services.blueman.enable))
    (ok "G5 Podman off" (!c.virtualisation.podman.enable))
    (ok "G5 no 32-bit graphics" (!c.hardware.graphics.enable32Bit))
  ]
EOF
)

home=$(
  cat <<'EOF'
h: let
  inherit (builtins) concatStringsSep;
  ok = name: cond: (if cond then "PASS " else "FAIL ") + name;
in
  concatStringsSep "\n" [
  ]
EOF
)

out=$(nix eval --raw .#nixosConfigurations.deadConvertible.config --apply "$nixos") || exit 1
hout=$(nix eval --raw '.#homeConfigurations."deadmade@deadConvertible".config' --apply "$home") || exit 1
out=$(printf '%s\n%s' "$out" "$hout")
printf '%s\n' "$out" | grep -v '^$'
[[ $'\n'$out != *$'\n'FAIL* ]]
