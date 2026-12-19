#!/usr/bin/env bash
# Prints one PASS/FAIL line per checked property of the wallpaper palette switcher on deadPc and deadConvertible; exits 1 on any FAIL.
cd "${1:-.}" || exit 1

expr=$(
  cat <<'EOF'
c: let
  inherit (builtins) all any attrNames concatStringsSep filter length lessThan match replaceStrings sort;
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
    (ok "R4 Noctalia resolves the palette per wallpaper (themeForWallpaper)"
      (match ".*themeForWallpaper.*" (builtins.readFile "${hm.programs.noctalia.package.src}/src/config/config_service.cpp") != null))
    (ok "R1 nine images under their family folders"
      (filter (n: match "\\.config/wallpapers/(red|green|dusk)/.*" n != null) (attrNames hm.home.file) == [
        ".config/wallpapers/dusk/diner-dusk.webp" ".config/wallpapers/dusk/late-night.jpg" ".config/wallpapers/dusk/rocket-dusk.jpg"
        ".config/wallpapers/green/colour-flow.jpg" ".config/wallpapers/green/decay-green.png" ".config/wallpapers/green/garden.png"
        ".config/wallpapers/red/darkest-knight.jpg" ".config/wallpapers/red/mardu.png" ".config/wallpapers/red/the-ghost.png"]))
    (ok "R2 every image has a favorite with a custom palette"
      (let fav = s.wallpaper.favorite or [];
       in length (filter (f: match ".*/\\.config/wallpapers/(red|green|dusk)/.*" f.path != null) fav) == 9
          && all (f: (f.palette_source or "") == "custom") fav))
    (ok "R2 every favorite names a registered palette"
      (all (f: hm.programs.noctalia.customPalettes ? ${f.custom_palette or ""}) (s.wallpaper.favorite or [])))
    (ok "R2 each palette is used by exactly one favorite"
      (sort lessThan (map (f: f.custom_palette or "") (s.wallpaper.favorite or [])) == attrNames (hm.programs.noctalia.customPalettes or {})))
    (ok "R2 each image favorite carries its own palette"
      (let fav = s.wallpaper.favorite or [];
       in all (i: any (f: f.path == "/home/deadmade/.config/wallpapers/${i.path}" && f.custom_palette == i.palette) fav) [
         {path = "red/darkest-knight.jpg"; palette = "RiceDarkestKnight";} {path = "red/the-ghost.png"; palette = "RiceGhost";}
         {path = "red/mardu.png"; palette = "RiceMardu";} {path = "green/garden.png"; palette = "RiceGarden";}
         {path = "green/colour-flow.jpg"; palette = "RiceColourFlow";} {path = "green/decay-green.png"; palette = "RiceDecayGreen";}
         {path = "dusk/late-night.jpg"; palette = "RiceLateNight";} {path = "dusk/rocket-dusk.jpg"; palette = "RiceRocketDusk";}
         {path = "dusk/diner-dusk.webp"; palette = "RiceDinerDusk";}]))
    (ok "R1 Garden's fetch sends the pixiv Referer"
      ((hm.home.file.".config/wallpapers/green/garden.png".source.curlOptsList or []) == ["-H" "Referer: https://www.pixiv.net/"]))
    (ok "R3 each video has a favorite on its plugin thumbnail path"
      (let fav = s.wallpaper.favorite or [];
           thumbPath = file: "/home/deadmade/.cache/noctalia/mpvpaper/"
             + replaceStrings ["/" "." "-"] ["_" "_" "_"] "/home/deadmade/.config/wallpapers/video/${file}" + ".jpg";
       in all (v: any (f: f.path == thumbPath v.file && f.custom_palette == v.palette) fav)
            [{file = "anime-girl-near-car.mp4"; palette = "RiceCarAtDusk";} {file = "kaneki-abyss.mp4"; palette = "RiceKanekiAbyss";}]))
    (ok "R6 bat theme from a pinned user template that rebuilds bat's cache"
      (let t = s.theme.templates; b = t.user.bat or {};
       in !(builtins.elem "bat" (t.community_ids or []))
          && match ".*-source/bat/bat\\.tmTheme" (b.input_path or "") != null
          && match ".*/bat/themes/noctalia\\.tmTheme" (b.output_path or "") != null
          && match "cd /nix/store/[^ ]*-empty-directory && .*/bin/bat cache --build" (b.post_hook or "") != null
          && (hm.programs.bat.config.theme or "") == "noctalia"))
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

prompt=FAIL
t=modules/home-manager/terminal/starship/noctalia-palette.tmpl
grep -Eq '^peach +=.*colors\.primary\.' $t && grep -Eq '^mauve +=.*colors\.tertiary\.' $t && grep -Eq '^green +=.*terminal_normal_green' $t && grep -Eq '^blue +=.*colors\.secondary\.' $t && grep -Eq '^teal +=.*colors\.tertiary\.' $t && prompt=PASS
out+="$prompt R6 prompt segments use the accent roles"$'\n'

arrow=FAIL
s=modules/home-manager/terminal/starship/starship.toml
grep -Eq "^success_symbol = .*fg:green" $s && ! grep -Eq "(fg|bg):green" <(grep -v "^success_symbol\|^vimcmd_symbol" $s) && arrow=PASS
out+="$arrow R6 the success arrow is the only green in the prompt"$'\n'

tracked=FAIL
[[ $(git ls-files wallpapers | wc -l) == 29 ]] && tracked=PASS
out+="$tracked G4 no paired image is tracked"$'\n'

printf '%s' "$out"
[[ $'\n'$out != *$'\n'FAIL* ]]
