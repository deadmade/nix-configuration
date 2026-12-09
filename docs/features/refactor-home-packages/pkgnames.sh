#!/usr/bin/env bash
# Prints, per desktop host, the sorted package names installed by NixOS (system, fonts) and Home Manager, and their union.
cd "${1:-.}" || exit 1
names='ps: builtins.sort builtins.lessThan (map (p: p.name or p.pname or "?") ps)'
for h in deadPc deadConvertible; do
  for side in system home fonts; do
    case $side in
      system) attr='config.environment.systemPackages';;
      home) attr='config.home-manager.users.deadmade.home.packages';;
      fonts) attr='config.fonts.packages';;
    esac
    printf '%s.%s: ' "$h" "$side"
    nix eval --json ".#nixosConfigurations.$h.$attr" --apply "$names" 2>&1 | tail -1
  done
  printf '%s.union: ' "$h"
  nix eval --json ".#nixosConfigurations.$h.config" --apply 'c: let n = ps: map (p: p.name or p.pname or "?") ps; in builtins.attrNames (builtins.listToAttrs (map (x: {name = x; value = true;}) (n c.environment.systemPackages ++ n c.home-manager.users.deadmade.home.packages ++ n c.fonts.packages)))' 2>&1 | tail -1
done
