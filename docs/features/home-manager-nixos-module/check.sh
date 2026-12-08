#!/usr/bin/env bash
# One PASS/FAIL line per property of Home Manager built inside nixosConfigurations, compared with the standalone
# baseline (Task 1 of this run); exits 1 on any FAIL. Eval and build only.
# Usage: check.sh [flake-dir]. Needs the base home files rooted by Task 1 under ~/.cache/home-manager-nixos-module.
dir=$(cd "$(dirname "$0")" && pwd)
cd "${1:-.}" || exit 1
fail=0
report() { if [ "$1" = 0 ]; then echo "PASS $2"; else echo "FAIL $2"; fail=1; fi; }
ev() { nix eval "$@" 2>/dev/null </dev/null; }
base_root=${XDG_CACHE_HOME:-$HOME/.cache}/home-manager-nixos-module
norm() { sed -E 's|/nix/store/[a-z0-9]{32}-|/nix/store/HASH-|g; s|/home/deadmade/\.nix-profile|/etc/profiles/per-user/deadmade|g; /LOCALE_ARCHIVE/d' "$1"; }
session_vars_file() { echo "$(grep -oE '/nix/store/[a-z0-9]{32}-hm-session-vars.sh' "$1/.zshenv" | head -1)/etc/profile.d/hm-session-vars.sh"; }

[ "$(ev --impure --expr '(builtins.getFlake (toString ./.)).outputs ? homeConfigurations')" = false ]
report $? "homeConfigurations is gone"

while read -r h drv; do
  [ "$(ev --raw ".#nixosConfigurations.$h.config.system.build.toplevel.drvPath")" = "$drv" ]
  report $? "$h toplevel unchanged"
done <"$dir/baseline.txt"

for h in deadPc deadConvertible; do
  hm=".#nixosConfigurations.$h.config.home-manager.users.deadmade"
  base=$base_root/base-home-files-$h
  new=$(nix build --no-link --print-out-paths "$hm.home-files" 2>/dev/null </dev/null | tail -1)

  status=1
  if [ -n "$new" ] && [ -d "$base" ]; then
    status=0
    while IFS= read -r line; do
      case $line in
        "Only in $new/.config: fontconfig") ;;
        "Files $base/"*" and $new/"*" differ")
          rel=${line#"Files $base/"}
          rel=${rel%% and *}
          case $rel in
            .zshenv | .zprofile | .config/environment.d/10-home-manager.conf)
              cmp -s <(norm "$base/$rel") <(norm "$new/$rel") || { echo "  $h: $rel differs beyond the accepted normalisation"; status=1; }
              ;;
            .zshrc)
              cmp -s <(grep -vE "^alias -- nhsf?='nh home switch" "$base/$rel") "$new/$rel" || { echo "  $h: .zshrc differs beyond the removed nhs/nhsf aliases"; status=1; }
              ;;
            *) echo "  $h: $line"; status=1 ;;
          esac
          ;;
        *) echo "  $h: $line"; status=1 ;;
      esac
    done < <(diff -rq "$base" "$new")
  fi
  report $status "$h home files differ only as accepted"

  status=1
  if [ -n "$new" ] && [ -d "$base" ]; then
    cmp -s <(norm "$(session_vars_file "$base")") <(norm "$(session_vars_file "$new")") && status=0
  fi
  report $status "$h session variables unchanged"

  [ -n "$(ev --json "$hm.dconf.settings")" ] && [ "$(ev --json "$hm.dconf.settings")" = "$(cat "$dir/baseline-dconf-$h.json")" ]
  report $? "$h dconf unchanged"

  status=1
  fonts=$(ev --raw ".#nixosConfigurations.$h.config.stylix.fonts" --apply 'f: builtins.concatStringsSep "\n" (map (k: f.${k}.name) ["monospace" "sansSerif" "serif" "emoji"])')
  if [ -n "$new" ] && [ -n "$fonts" ]; then
    status=0
    while IFS= read -r font; do
      cat "$new"/.config/fontconfig/conf.d/*default-fonts* 2>/dev/null | grep -qF "$font" || { echo "  $h: fontconfig lacks $font"; status=1; }
    done <<<"$fonts"
  fi
  report $status "$h fontconfig names the theme fonts"
done

exit $fail
