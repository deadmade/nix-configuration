#!/usr/bin/env bash
# Prints one PASS/FAIL line per checked goal (G4, G5) of deadConvertible's evaluated config; exits 1 on any FAIL.
cd "${1:-.}" || exit 1

expr=$(
  cat <<'EOF'
let
  f = builtins.getFlake (toString ./.);
  inherit (builtins) elem concatStringsSep;
  ok = name: cond: (if cond then "PASS " else "FAIL ") + name;
  c = f.nixosConfigurations.deadConvertible.config;
  s = c.specialisation.safe-display.configuration or {};
in
  concatStringsSep "\n" [
    (ok "G4 deadConvertible initrd has no amdgpu" (!elem "amdgpu" c.boot.initrd.kernelModules))
    (ok "G5 safe-display adds nomodeset" (elem "nomodeset" (s.boot.kernelParams or [])))
    (ok "G5 safe-display has no greetd" ((s.services.greetd.enable or true) == false))
  ]
EOF
)

out=$(nix eval --impure --raw --expr "$expr") || exit 1
printf '%s\n' "$out"
[[ $'\n'$out != *$'\n'FAIL* ]]
