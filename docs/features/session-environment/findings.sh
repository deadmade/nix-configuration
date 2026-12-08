#!/usr/bin/env bash
# One PASS/FAIL line per finding of the session-environment run; exits 1 on any FAIL. Eval and build only.
cd "${1:-.}" || exit 1
fail=0
report() { if [ "$1" = 0 ]; then echo "PASS $2"; else echo "FAIL $2"; fail=1; fi; }
pam_environment() { nix eval --raw ".#nixosConfigurations.$1.config.environment.etc.\"pam/environment\".text"; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

home_files=$(nix build --no-link --print-out-paths '.#nixosConfigurations.deadPc.config.home-manager.users.deadmade.home-files')
claude_resolution=$(env -i HOME="$HOME" TERM=dumb PATH="$HOME/.local/bin:/run/current-system/sw/bin" ZDOTDIR="$home_files" zsh -ic 'whence -v claude' 2>/dev/null)
echo "  F1 zsh: $claude_resolution"
status=1
[[ $claude_resolution == "claude is /run/current-system/sw/bin/claude" ]] && status=0
report $status "F1 interactive zsh resolves claude to the node wrapper"

status=0
for h in deadPc deadConvertible deadT3; do
  pam_text=$(pam_environment "$h")
  [ -n "$pam_text" ] || { echo "  F2 $h: pam/environment did not evaluate"; status=1; }
  grep -q 'XDG_RUNTIME_DIR' <<<"$pam_text" && { echo "  F2 $h: pam/environment still names XDG_RUNTIME_DIR"; status=1; }
  [ "$h" = deadConvertible ] || [ "$(nix eval --raw ".#nixosConfigurations.$h.config.environment.variables.DOCKER_HOST" 2>/dev/null)" = "unix://\$XDG_RUNTIME_DIR/podman/podman.sock" ] || { echo "  F2 $h: shells lose DOCKER_HOST"; status=1; }
done
mkdir -p "$tmp/environment.d"
nix eval --raw '.#nixosConfigurations.deadPc.config.environment.etc."environment.d/50-podman.conf".text' >"$tmp/environment.d/50-podman.conf" 2>/dev/null
generator=$(dirname "$(readlink -f "$(command -v systemctl)")")/../lib/systemd/user-environment-generators/30-systemd-environment-d-generator
got=$(env -i XDG_RUNTIME_DIR="/run/user/$(id -u)" XDG_CONFIG_HOME="$tmp" "$generator" | grep '^DOCKER_HOST=')
echo "  F2 user manager: ${got:-<unset>}"
[ "$got" = "DOCKER_HOST=unix:///run/user/$(id -u)/podman/podman.sock" ] || status=1
report $status "F2 DOCKER_HOST out of pam_env, expanded for the user manager"

status=0
for h in deadPc deadConvertible; do
  pam_text=$(pam_environment "$h")
  grep -q '^NIXOS_OZONE_WL *DEFAULT="1"$' <<<"$pam_text" || { echo "  F3 $h: no NIXOS_OZONE_WL in pam/environment"; status=1; }
  grep -q '^GTK_THEME *DEFAULT="adw-gtk3-dark"$' <<<"$pam_text" || { echo "  F3 $h: no GTK_THEME in pam/environment"; status=1; }
done
report $status "F3 NIXOS_OZONE_WL and GTK_THEME reach the greetd session and user manager via pam_env"

exit $fail
