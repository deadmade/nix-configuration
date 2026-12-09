# Move the repo's own packages to NixOS Implementation Plan

<!-- glance -->
```
Plan: Move the repo's own packages to NixOS · 1 tasks · ~12 lines · 4 files
 1  [1 Move lumo and ai-usageb…]

#  does                                                          files  adds         size
1  Installs `lumo` and `ai-usagebar` from NixOS and removes th…  4      nothing new  ~12
```
<!-- /glance -->

**Goal:** Packages defined in `pkgs/` (`lumo`, `ai-usagebar`) are installed by NixOS, not Home Manager.

**Scope:** `pkgs/` holds four packages; only `lumo` (deadPc) and `ai-usagebar` (both desktop hosts) are installed, both via `home.packages`. `helium` and `claude-science` are installed nowhere. Scope was set by the user's answer ("these: pkgs/"), after a first run that moved every `home.packages` entry was reverted.

## Global Constraints

- Behaviour doesn't change: tests that passed before still pass.
- Package installation resolved in NixOS modules; never seen by `modules/home-manager/*`.
- One implementation gets no interface; no option nobody sets.

## Test seams

- `docs/features/refactor-home-packages/pkgnames.sh .`: per desktop host, system, home and fonts package names and their union. Catches a package dropped or duplicated; misses runtime PATH.

### Task 1: Move lumo and ai-usagebar

**Does:** Installs `lumo` and `ai-usagebar` from NixOS and removes them from Home Manager.
**Depends on:** none
**Adds:** nothing new
**Size:** ~12

**Files:**

- Modify: `modules/nixos/desktop/packages.nix`
- Modify: `hosts/deadPc/config.nix`
- Modify: `hosts/deadPc/home.nix`
- Modify: `modules/home-manager/windowManager/hyprland/default.nix`

- [ ] `ai-usagebar` into `desktop/packages.nix`; `pkgs.lumo` into `deadPc/config.nix`; delete both from `home.packages` and the unused `pkgs` argument.
- [ ] `pkgnames.sh` union equals the baseline on both hosts; `home` has neither name; `nix flake check` passes.
