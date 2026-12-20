#!/usr/bin/env bash
# Runs the built deadPc hyprland.lua in a separate headless Hyprland and checks
# resize mode, the workspace overview and the reload behaviour of the browser and Element autostart.
# Usage: check.sh [flake-dir]   (default: the current directory)
set -euo pipefail

flake=$(realpath "${1:-.}")
hm='nixosConfigurations.deadPc.config.home-manager.users.deadmade'

build() { nix build --no-link --print-out-paths "$@" | tail -1; }
files=$(build "$flake#$hm.home-files")
hypr=$(build "$flake#$hm.wayland.windowManager.hyprland.package^out")
wtype=$(build "nixpkgs#wtype^out")/bin/wtype
jq=$(build "nixpkgs#jq^bin")/bin/jq
labwc=$(build "nixpkgs#labwc^out")/bin/labwc

work=$(mktemp -d)
cfg=$work/hyprland.lua
hypr_pid= labwc_pid=
cleanup() {
  [[ -n $hypr_pid ]] && kill "$hypr_pid" 2>/dev/null || true
  [[ -n $labwc_pid ]] && kill "$labwc_pid" 2>/dev/null && wait "$labwc_pid" 2>/dev/null || true
  # A fork of the test Hyprland can hang before exec; $cfg is unique to this run.
  sleep 1
  pkill -9 -f -- "--config $cfg" || true
  rm -rf "$work"
}
trap cleanup EXIT

cp -rL "$files/.config/hypr/." "$work/"
chmod -R u+w "$work"

# The HM startup/shutdown blocks restart hyprland-session.target: never let the test instance run them.
awk '/^-- startup$/{skip=1} /^-- extraConfig$/{skip=0} !skip' "$cfg" >"$cfg.tmp" && mv "$cfg.tmp" "$cfg"
if grep -q 'systemctl\|dbus-update-activation-environment' "$cfg"; then
  echo "abort: session-target commands still in the test config" >&2
  exit 2
fi
[[ $(grep -c '^local browser = ' "$cfg") == 1 ]] || {
  echo "abort: browser variable not found" >&2
  exit 2
}
sed -i "s|^local browser = .*|local browser = \"echo launch >> $work/browser.log\"|" "$cfg"
touch "$work/browser.log"
sed -n '/^local autostart = {$/,/^}$/p' "$cfg" | grep -q 'element-desktop --hidden"' || {
  echo "abort: element-desktop --hidden not in the autostart list" >&2
  exit 2
}
sed -n '/^local autostart = {$/,/^}$/p' "$cfg" | grep -q 'protonvpn-app --start-minimized"' || {
  echo "abort: protonvpn-app --start-minimized not in the autostart list" >&2
  exit 2
}
sed -i "/^local autostart = {\$/,/^}\$/c\\local autostart = { \"echo launch >> $work/element.log\" }" "$cfg"
touch "$work/element.log"

hctl() { "$hypr/bin/hyprctl" "$@"; }

instances_before=$(hctl instances -j | "$jq" -r '.[].instance')
# Hyprland cannot take the DRM seat the live session holds, and its headless backend needs a parent's
# allocator, so it runs nested in a headless labwc (xdg_wm_base v6; sway and weston offer 5) that draws nowhere.
# HYPRLAND_NO_SD_VARS keeps it from starting/stopping the user's session targets should libseat ever grant a session.
# Both compositors still push their DISPLAY, WAYLAND_DISPLAY, HYPRLAND_INSTANCE_SIGNATURE and PATH into the
# user's systemd and D-Bus activation environment (Hyprland 0.57 despite HYPRLAND_NO_SD_VARS), which strands
# services restarted later on the test sockets. Stubs first on PATH swallow those calls.
mkdir "$work/labwc" "$work/stubs" && : >"$work/labwc/rc.xml"
for stub in systemctl dbus-update-activation-environment; do
  printf '#!/bin/sh\necho "%s $*" >>%s\n' "$stub" "$work/stubs.log" >"$work/stubs/$stub"
  chmod +x "$work/stubs/$stub"
done
sd_env_before=$(systemctl --user show-environment)
env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 \
  PATH="$work/stubs:$PATH" "$labwc" -C "$work/labwc" -s "env -u HYPRLAND_INSTANCE_SIGNATURE HYPRLAND_NO_SD_VARS=1 $hypr/bin/Hyprland --config $cfg" >"$work/parent.out" 2>&1 &
labwc_pid=$!

sig=
for _ in $(seq 50); do
  while read -r s p w; do
    if [[ $(tr '\0' ' ' <"/proc/$p/cmdline" 2>/dev/null) == *"--config $cfg"* ]]; then
      sig=$s hypr_pid=$p WAYLAND_DISPLAY=$w
      break 2
    fi
  done < <(hctl instances -j | "$jq" -r --arg b "$instances_before" \
    '.[] | select(.instance as $i | ($b | split("\n") | index($i)) | not) | "\(.instance) \(.pid) \(.wl_socket)"')
  sleep 0.2
done
[[ -n $sig ]] || {
  echo "abort: test instance did not come up" >&2
  cat "$work/parent.out" >&2
  exit 2
}
export HYPRLAND_INSTANCE_SIGNATURE=$sig WAYLAND_DISPLAY
hctl output create headless >/dev/null
sleep 1

fail=0
check() { # name expected actual
  if [[ $2 == "$3" ]]; then echo "PASS $1: $3"; else
    echo "FAIL $1: expected $2, got $3"
    fail=1
  fi
}
submap() { hctl submap | head -1; }
config_errors() { hctl configerrors | tr -d '[:space:]'; }
launches() { wc -l <"$work/browser.log"; }
element_launches() { wc -l <"$work/element.log"; }

check "config loads without errors" "" "$(config_errors)"
swallow=$(hctl getoption misc:enable_swallow | head -1)
regex=$(hctl getoption misc:swallow_regex | head -1)
# findCandidate() ignores enable_swallow while swallow_regex is empty.
[[ $swallow == "bool: false" || $regex != "str: [[EMPTY]]" ]] && dead=no || dead=yes
check "enable_swallow is not dead config ($swallow, $regex)" no "$dead"

# wtype's private keymap only translates right when binds resolve by keysym; reload drops this again.
hctl eval 'hl.config({ input = { resolve_binds_by_sym = true } })' >/dev/null
"$wtype" -M logo -s 100 r -s 100 -m logo
sleep 0.3
check "SUPER+R enters resize mode" resize "$(submap)"
"$wtype" -s 100 h
sleep 0.3
check "resize mode survives one resize key" resize "$(submap)"
"$wtype" -s 100 -k Escape
sleep 0.3
check "Escape leaves resize mode" default "$(submap)"

focused_ws() { hctl monitors -j | "$jq" -r '.[] | select(.focused).activeWorkspace.id'; }
overview_key() { "$wtype" -M logo -s 100 g -s 100 -m logo && sleep 1; }
check "hyprexpo is loaded" 1 "$(hctl plugin list | grep -c '^Plugin hyprexpo ')"
hctl eval 'hl.dispatch(hl.dsp.focus({ monitor = "HEADLESS-1" }))' >/dev/null
overview_key
check "SUPER+G opens the overview" hyprexpo "$(submap)"
"$wtype" -s 100 3 -s 100
check "3 in the overview opens the second monitor's third workspace" 13 "$(focused_ws)"
"$wtype" -M logo -s 100 5 -s 100 -m logo
check "SUPER+5 works while the overview is still closing" 15 "$(focused_ws)"
# The plugin ignores a toggle until its close animation has settled (about 1 s).
sleep 2.5
overview_key
"$wtype" -s 100 -k Left -s 100 -k Return -s 100
sleep 2.5
check "Left and Return open the previous workspace" 14 "$(focused_ws)"
overview_key
"$wtype" -s 100 -k Escape -s 100
check "Escape closes the overview" default "$(submap)"
sleep 2.5
overview_key
overview_key
check "SUPER+G closes the overview" default "$(submap)"
check "closing without a pick keeps the workspace" 14 "$(focused_ws)"
fs_opacity() { hctl getoption decoration:fullscreen_opacity -j | "$jq" -r '.float < 1'; }
sleep 2.5
overview_key
check "fullscreen windows are not opaque while the overview is open" true "$(fs_opacity)"
"$wtype" -s 100 -k Escape -s 100
check "fullscreen windows are opaque again afterwards" false "$(fs_opacity)"

for _ in $(seq 60); do
  (($(launches) > 0)) && break
  sleep 0.5
done
check "browser launches once at startup (no bar)" 1 "$(launches)"
check "element launches once at startup (no bar)" 1 "$(element_launches)"
hctl reload >/dev/null
sleep 18
check "reload loads without errors" "" "$(config_errors)"
check "reload does not launch the browser again" 1 "$(launches)"
check "reload does not launch element again" 1 "$(element_launches)"
[[ $(systemctl --user show-environment) == "$sd_env_before" ]] && sd_env=unchanged || sd_env=changed
check "session systemd environment left alone" unchanged "$sd_env"

exit $fail
