#!/usr/bin/env bash
# Prints one PASS/FAIL line per checked property of the desktop redesign on deadPc and deadConvertible; exits 1 on any FAIL.
cd "${1:-.}" || exit 1

expr=$(
  cat <<'EOF'
c: let
  inherit (builtins) all any elem match concatStringsSep replaceStrings;
  ok = label: cond: (if cond then "PASS " else "FAIL ") + label;
  hm = c.home-manager.users.deadmade;
  s = hm.programs.noctalia.settings;
  b = s.bar.default;
  w = s.widget;
  t = s.theme;
  act = hm.home.activation.noctaliaThemeOverride or null;
  h = hm.wayland.windowManager.hyprland.settings;
  flat = x: replaceStrings ["\n"] [" "] x;
in
  concatStringsSep "\n" [
    (ok "R1 no pills: capsule off and every group at opacity 0"
      ((b.capsule or true) == false && all (g: (g.opacity or 1.0) == 0.0) (b.capsule_group or [])))
    (ok "R1 square top corners, screen corners off, no outline"
      ((b.radius_top_left or null) == 0 && (b.radius_top_right or null) == 0
        && (s.shell.screen_corners.enabled or true) == false && !(b ? border)))
    (ok "R2 lanes unchanged"
      ((b.start or null) == ["workspaces" "scratchpads" "group:sys"]
        && (b.center or null) == ["active_window"]
        && (b.end or null) == ["group:media" "tray" "group:status" "group:time" "session" "control-center"]))
    (ok "R2 group members unchanged"
      (map (g: g.members or null) (b.capsule_group or []) == [
        ["cpu" "temp" "ram" "gpu" "gpu_temp" "network_rx" "network_tx"]
        ["audio_vis" "media"]
        ["privacy" "caffeine" "nightlight" "network" "volume"]
        ["clock" "notifications" "rss" "ai_usage"]
      ]))
    (ok "R2 stats without gauges, compact network"
      (all (id: (w.${id}.visualization or null) == "none") ["cpu" "temp" "ram" "gpu" "gpu_temp" "network_rx" "network_tx"]
        && (w.network_rx.network_speed_compact or false) && (w.network_tx.network_speed_compact or false)))
    (ok "R2 minimal workspaces, only the focused one in an accent"
      ((w.workspaces.style or "") == "minimal" && (w.workspaces.focused_color or "") == "primary"
        && elem (w.workspaces.occupied_color or "secondary") ["on_surface" "on_surface_variant"]))
    (ok "R2 glyphs and tray untinted" (!(b ? icon_color) && (w.tray.colorize_icons or false) == false))
    (ok "keep: template ids unchanged"
      ((s.theme.templates.builtin_ids or null) == ["hyprland" "gtk3" "gtk4" "qt" "ghostty" "btop" "luciole"]
        && (s.theme.templates.community_ids or null) == ["zed" "tmux" "fzf" "discord"]))
    (ok "R3 built-in Catppuccin, no wallpaper palette"
      ((t.source or "") == "builtin" && (t.builtin or "") == "Catppuccin" && !(t ? wallpaper_scheme)))
    (ok "R4 theme-override cleanup runs after writeBoundary and before reloadSystemd"
      (act != null && elem "writeBoundary" (act.after or []) && elem "reloadSystemd" (act.before or [])))
    (ok "R5 border loop off"
      (any (a: (a.leaf or "") == "borderangle") (h.animation or [])
        && all (a: (a.leaf or "") != "borderangle" || (a.enabled or true) == false) (h.animation or [])))
    (ok "R6 Papirus Dark with Catppuccin folders"
      ((hm.gtk.iconTheme.name or "") == "Papirus-Dark"
        && match "catppuccin-papirus-folders.*" (hm.gtk.iconTheme.package.name or "") != null))
    (ok "keep: require(\"noctalia\") literal and the static gradient hook"
      (match ".*require\\(\"noctalia\"\\).*active_border = [{] colors = [{] c.primary, c.secondary [}], angle = 45 [}].*"
        (flat (hm.wayland.windowManager.hyprland.extraConfig or "")) != null))
  ]
EOF
)

out=""
for host in deadPc deadConvertible; do
  lines=$(nix eval --raw ".#nixosConfigurations.$host.config" --apply "$expr") || exit 1
  out+=$(sed -E "s/^(PASS|FAIL) /\1 $host /" <<<"$lines")$'\n'

  hmAttr=".#nixosConfigurations.$host.config.home-manager.users.deadmade"
  cfg=$(nix build --no-link --print-out-paths "$hmAttr.xdg.configFile.\"noctalia/config.toml\".source") || exit 1
  noct=$(nix build --no-link --print-out-paths "$hmAttr.programs.noctalia.package") || exit 1
  validate=PASS
  [[ $("$noct/bin/noctalia" config validate "$cfg" 2>&1) == *"unknown setting"* ]] && validate=FAIL
  out+="$validate $host R1 Noctalia config has no unknown settings"$'\n'
done

# name, settings.toml before ("ABSENT" = no file), expected after; printf %b expands the escapes.
fixtures=(
  "middle"
  'config_version = 20\n[lockscreen]\nenabled = false\n[theme]\nsource = "wallpaper"\n[wallpaper.last]\npath = "/x.jpg"\n'
  'config_version = 20\n[lockscreen]\nenabled = false\n[wallpaper.last]\npath = "/x.jpg"\n'
  "last+subtable"
  '[lockscreen]\nenabled = false\n[theme]\nmode = "dark"\n[theme.templates]\nbuiltin_ids = []\n'
  '[lockscreen]\nenabled = false\n'
  "array table"
  '[lockscreen]\nenabled = false\n[[theme.templates.user]]\nid = "x"\n'
  '[lockscreen]\nenabled = false\n'
  "real shape"
  '[lockscreen]\nenabled = false\n\n[theme]\nbuiltin = "Catppuccin"\ncustom_palette = "X"\nsource = "custom"\n\n[wallpaper.last]\npath = "/x.jpg"'
  '[lockscreen]\nenabled = false\n\n[wallpaper.last]\npath = "/x.jpg"\n'
  "toml++ shape"
  '[lockscreen]\nenabled = false\n\n[theme]\nsource = "custom"\n\n    [theme.templates]\n    builtin_ids = [ "a" ]\n\n        [theme.templates.user.starship]\n        input_path = "/x"\n\n[wallpaper.last]\npath = "/x.jpg"'
  '[lockscreen]\nenabled = false\n\n[wallpaper.last]\npath = "/x.jpg"\n'
  "favorites stars"
  '[lockscreen]\nenabled = false\n\n[wallpaper.last]\npath = "/x.jpg"\n\n[[wallpaper.favorite]]\npath = "/a.jpg"\n\n[[wallpaper.favorite]]\npath = "/b.jpg"\npalette_source = "custom"\ncustom_palette = "X"\n'
  '[lockscreen]\nenabled = false\n\n[wallpaper.last]\npath = "/x.jpg"\n\n'
  "favorites unstarred all"
  '[wallpaper]\nfavorite = []\n\n    [wallpaper.last]\n    path = "/x.jpg"\n'
  '[wallpaper]\n\n    [wallpaper.last]\n    path = "/x.jpg"\n'
  "favorites indented"
  '[lockscreen]\nenabled = false\n\n[wallpaper]\nenabled = true\n\n    [wallpaper.last]\n    path = "/x.jpg"\n\n    [[wallpaper.favorite]]\n    path = "/a.jpg"\n'
  '[lockscreen]\nenabled = false\n\n[wallpaper]\nenabled = true\n\n    [wallpaper.last]\n    path = "/x.jpg"\n\n'
  "favorites and theme"
  '[theme]\nsource = "custom"\n\n[wallpaper.monitors.DP-3]\npath = "/m.jpg"\n\n[[wallpaper.favorite]]\npath = "/a.jpg"\n'
  '[wallpaper.monitors.DP-3]\npath = "/m.jpg"\n\n'
  "no theme"
  '[lockscreen]\nenabled = false'
  '[lockscreen]\nenabled = false'
  "absent"
  'ABSENT'
  'ABSENT'
)

data=""
if nix build --no-link .#nixosConfigurations.deadPc.pkgs.gawk .#nixosConfigurations.deadPc.pkgs.gnugrep; then
  data=$(nix eval --raw .#nixosConfigurations.deadPc.config.home-manager.users.deadmade.home.activation.noctaliaThemeOverride.data) || data=""
fi
for ((i = 0; i < ${#fixtures[@]}; i += 3)); do
  name=${fixtures[i]}
  result=FAIL
  if [[ -n $data ]]; then
    home=$(mktemp -d)
    state=$home/.local/state/noctalia/settings.toml
    [[ ${fixtures[i + 1]} != ABSENT ]] && mkdir -p "${state%/*}" && printf '%b' "${fixtures[i + 1]}" >"$state"
    if HOME=$home NOCTALIA_STATE_HOME=$home/.local/state XDG_STATE_HOME=$home/.local/state \
      bash -c 'set -eu -o pipefail; run() { "$@"; }; warnEcho() { echo "$@" >&2; }; '"$data"; then
      if [[ ${fixtures[i + 2]} == ABSENT ]]; then
        [[ ! -e $state ]] && result=PASS
      else
        cmp -s "$state" <(printf '%b' "${fixtures[i + 2]}") && result=PASS
      fi
    fi
    rm -rf "$home"
  fi
  out+="$result deadPc R4 fixture $name"$'\n'
done

printf '%s' "$out"
[[ $'\n'$out != *$'\n'FAIL* ]]
