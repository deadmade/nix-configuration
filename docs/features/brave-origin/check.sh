#!/usr/bin/env bash
# Prints one PASS/FAIL line per checked property of the Brave Origin setup on deadPc and deadConvertible; exits 1 on any FAIL.
cd "${1:-.}" || exit 1

expr=$(
  cat <<'EOF'
host: c: let
  inherit (builtins) all any concatStringsSep match sort substring lessThan;
  ok = name: cond: (if cond then "PASS " else "FAIL ") + "${host} ${name}";
  etc = c.environment.etc;
  pol = f: builtins.fromJSON (etc."brave/policies/managed/${f}".text or "{}");
  x = pol "extra.json";
  d = pol "default.json";
  hm = c.home-manager.users.deadmade;
  hasPkg = name: pkgs: any (p: (p.pname or "") == name) pkgs;
  sites = x.SiteSearchSettings or [];
in
  concatStringsSep "\n" ([
      (ok "policy files present" (etc ? "brave/policies/managed/extra.json" && etc ? "brave/policies/managed/default.json"))
      (ok "brave-origin installed" (hasPkg "brave-origin" c.environment.systemPackages))
      (ok "extensions forced" (sort lessThan (d.ExtensionInstallForcelist or [])
        == sort lessThan ["eimadpbcbfnmbkopoojfekhnkhdbieeh" "ghmbeldphafepmbegfdlkpapadhbakde" "jplgfhpmjnbigmhklmmbgecoobifkmpa" "mnjggcdmjocbbbhaepdhchncahnbgone"]))
      (ok "Stylix colour kept" (x ? BrowserThemeColor))
      (ok "DuckDuckGo group in extra.json" ((x.DefaultSearchProviderEnabled or false)
        && (x.DefaultSearchProviderName or "") == "DuckDuckGo"
        && (x.DefaultSearchProviderSearchURL or "") == "https://duckduckgo.com/?q={searchTerms}"))
      (ok "site search entries valid" (map (e: e.shortcut) sites == ["np" "hm" "sx" "amz" "yt"]
        && all (e: match ".*[{]searchTerms[}].*" e.url != null && substring 0 1 e.shortcut != "@") sites))
      (ok "LibreWolf not enabled" (!hm.programs.librewolf.enable))
      (ok "Hyprland browser variable is brave-origin"
        (match ".*local browser = \"brave-origin\".*" (hm.xdg.configFile."hypr/hyprland.lua".text or "") != null))
    ]
    ++ (
      if host == "deadPc"
      then [
        (ok "Helium not installed" (!hasPkg "helium" (hm.home.packages ++ c.environment.systemPackages)))
        (ok "remote debugging not restricted" (!(x ? RemoteDebuggingAllowed)))
      ]
      else []
    ))
EOF
)

out=""
for host in deadPc deadConvertible; do
  lines=$(nix eval --raw ".#nixosConfigurations.$host.config" --apply "($expr) \"$host\"") || exit 1
  keys=$(nix eval --raw ".#nixosConfigurations.$host.config.environment.etc" --apply \
    'e: let pol = f: builtins.fromJSON (e."brave/policies/managed/${f}".text or "{}"); in builtins.concatStringsSep "\n" (builtins.attrNames (pol "extra.json" // pol "default.json"))') || exit 1
  pkg=$(nix build --no-link --print-out-paths ".#nixosConfigurations.$host.pkgs.brave-origin") || exit 1
  missing=$(comm -23 <(sort -u <<<"$keys") \
    <(tr -c '[:print:]' '\n' <"$pkg/opt/brave.com/brave-origin/brave" | grep -xF -f <(printf '%s\n' "$keys") | sort -u))
  known=PASS
  [[ -z $keys || -n $missing ]] && known=FAIL
  out+="$lines"$'\n'"$known $host policy names known to brave-origin"$'\n'
done

printf '%s' "$out"
[[ $'\n'$out != *$'\n'FAIL* ]]
