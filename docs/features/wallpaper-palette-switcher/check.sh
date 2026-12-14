#!/usr/bin/env bash
# Prints one PASS/FAIL line per checked property of the wallpaper palette switcher on deadPc and deadConvertible; exits 1 on any FAIL.
cd "${1:-.}" || exit 1

expr=$(
  cat <<'EOF'
c: let
  inherit (builtins) attrNames concatStringsSep;
  ok = label: cond: (if cond then "PASS " else "FAIL ") + label;
  hm = c.home-manager.users.deadmade;
  s = hm.programs.noctalia.settings;
in
  concatStringsSep "\n" [
    (ok "R10 eleven palettes registered"
      (attrNames (hm.programs.noctalia.customPalettes or {}) == [
        "RiceCarAtDusk" "RiceColourFlow" "RiceDarkestKnight" "RiceDecayGreen" "RiceDinerDusk" "RiceGarden"
        "RiceGhost" "RiceKanekiAbyss" "RiceLateNight" "RiceMardu" "RiceRocketDusk"]))
    (ok "keep: global palette built-in Catppuccin, dark"
      ((s.theme.source or "") == "builtin" && (s.theme.builtin or "") == "Catppuccin" && (s.theme.mode or "") == "dark"))
    (ok "keep: transitions fade only" ((s.wallpaper.transition or null) == ["fade"]))
  ]
EOF
)

out=""
for host in deadPc deadConvertible; do
  lines=$(nix eval --raw ".#nixosConfigurations.$host.config" --apply "$expr") || exit 1
  out+=$(sed -E "s/^(PASS|FAIL) /\1 $host /" <<<"$lines")$'\n'
done

result=FAIL
node docs/features/wallpaper-palette-switcher/palette-check.mjs modules/home-manager/windowManager/hyprland/palettes/*.json >/dev/null && result=PASS
out+="$result R5 R7 R10 palettes readable, ANSI hues kept, family base set"$'\n'

printf '%s' "$out"
[[ $'\n'$out != *$'\n'FAIL* ]]
