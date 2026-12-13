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
        && (s.theme.templates.community_ids or null) == ["zed" "tmux" "fzf" "bat" "discord"]))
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

printf '%s' "$out"
[[ $'\n'$out != *$'\n'FAIL* ]]
