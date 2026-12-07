#!/usr/bin/env bash
# Prints one PASS/FAIL line per low-severity-cleanup finding, from the effective config.
cd "${1:-.}" || exit 1
err=$(mktemp)
trap 'rm -f "$err"' EXIT

expr='let
  f = builtins.getFlake (toString ./.);
  sys = map (h: f.nixosConfigurations.${h}.config) ["deadPc" "deadConvertible"];
  homes = map (h: f.homeConfigurations."deadmade@${h}".config) ["deadPc" "deadConvertible"];
  all = builtins.all;
  pc = builtins.head sys;
  logiops = pc.systemd.services.logiops;
in {
  F2-logiops = logiops.restartTriggers == [pc.environment.etc."logid.cfg".source] && (logiops.serviceConfig.Restart or null) == "on-failure" && (logiops.serviceConfig.RestartSec or null) == 1;
  F3-overlay-packages = f.homeConfigurations."deadmade@deadPc".pkgs.inputs.home-manager ? home-manager;
  F4a-grub-fontSize = all (c: c.boot.loader.grub.fontSize == null) sys;
  F4b-bat-hook = all (c: !(builtins.elem "bat cache --build" c.programs.noctalia.settings.hooks.colors_changed)) homes;
  F4c-librewolf = all (c: !(c.programs.librewolf.policies ? Bookmarks || c.programs.librewolf.policies ? InstallAddonsPermission)) homes;
  F4d-superfile = all (c: (c.programs.superfile.settings.zoxide_support or false) && !(c.programs.superfile.settings ? zoxide)) homes;
  F4e-bluetooth = all (c: !((c.hardware.bluetooth.settings.General or {}) ? Enable)) sys;
}'

if json=$(nix eval --impure --json --expr "$expr" 2>"$err"); then
  jq -r 'to_entries[] | "\(if .value then "PASS" else "FAIL" end) \(.key)"' <<<"$json"
else
  echo "FAIL eval: $(tail -1 "$err")"
fi

if nix eval --impure --json --expr 'let f = builtins.getFlake (toString ./.); in builtins.mapAttrs (_: v: builtins.length (builtins.attrNames v)) f.homeConfigurations."deadmade@deadPc".pkgs.inputs' >/dev/null 2>"$err"; then
  if grep -q "'system' has been renamed" "$err"; then echo "FAIL F3-overlay-no-system-warning"; else echo "PASS F3-overlay-no-system-warning"; fi
else
  echo "FAIL F3-overlay-no-system-warning: $(tail -1 "$err")"
fi

absent() {
  grep -qis -- "$2" "$3"
  case $? in
    1) echo "PASS $1" ;;
    0) echo "FAIL $1" ;;
    *) echo "FAIL $1: cannot read $3" ;;
  esac
}
absent F5-private-prose '--target-host' docs/features/ssh-keys-secrets/flow.md
absent F6-ebook2audiobook 'ebook2audiobook' docs/decisions.md
