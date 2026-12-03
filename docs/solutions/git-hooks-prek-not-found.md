# Every git commit fails with `prek: not found` (exit 127)

- **Seen:** 2026-12-01, `.git/hooks/commit-msg` → `exec: prek: not found`. The hook pointed at a garbage-collected
  `/nix/store/…-prek-0.3.11`.
- **Cause:** git-hooks.nix installs `.git/hooks/*`, which exec prek by absolute store path. Nothing GC-rooted that
  path, and outside `nix develop` prek isn't on PATH either. With `.envrc` + nix-direnv the dev shell is rooted, but
  `nh clean … --keep-since 4d` (`modules/nixos/desktop/packages.nix`) also deletes direnv roots unless `--keep-one` is
  passed.
- **Fix:** `.envrc` (`use flake`) plus `--keep-one` in `programs.nh.clean.extraArgs`. Branch
  `refactor-nix-configuration`, Task 5 and review fix 1.
- **Spot it next time:** `nh clean user --dry --keep-since 1s --keep 3 --keep-one | rg nix-configuration/.direnv/flake-profile`
  must say `OK`. A new worktree needs `direnv allow` once, or commits fail on the missing `.pre-commit-config.yaml`.
