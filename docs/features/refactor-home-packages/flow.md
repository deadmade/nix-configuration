---
flow: refactor
phase: finish
now: Waiting for you: confirm the narrowed result and say whether to commit.
---

# Move home.packages to NixOS: flow

## Request

(Clarified later: only the packages defined in `pkgs/`; see plan.md.)

Hey, could we convert all the pkgs we define to just normal nixos and not homemanager pls?!

## Artifacts

- [plan.md](plan.md)
- [pkgnames.sh](pkgnames.sh): characterization check (package names by side, per desktop host)

## Gates

- Gate 1, shape, size and plan: 2026-12-09, execution: native. Reopened: first build moved every home.packages entry (wrong scope, reverted); scope narrowed to pkgs/ by the user, same day

## Skipped

- /review-code and /learn: not run. 58-line move, no branch to review against (built in place on main at the user's request); the check covers package presence only.

- Plan review: not run, size is local.

## Grounding

- Suite: the repo has no test suite. The behaviour here is "the same packages are installed for the user". Characterization: `docs/features/refactor-home-packages/pkgnames.sh .` (measured, ~12 s) prints system, home and fonts package names for deadPc and deadConvertible; the union of the three per host must not change. Base: working tree at `a545174` plus the user's uncommitted luciole/yazi work.
- `home.packages` definitions (verified by `rg`): `hosts/deadPc/home.nix:28` (lumo), `hosts/deadConvertible/home.nix:31` (empty), `modules/home-manager/windowManager/hyprland/default.nix:13` (hyprpicker, mpvpaper, mpv, socat, ffmpeg-headless, sqlite, ai-usagebar, playerctl), `core/git.nix:19` (forgejo-cli), `desktop/qt.nix:34` (qt5ct), `terminal/ghostty.nix:41` and `terminal/kitty/default.nix:55` (jetbrains-mono), `terminal/zsh.nix:72` (empty), `coding/rider.nix:36` (rider, module imported by no host).
- Both desktop hosts import `outputs.nixosModules.desktop.packages` (`hosts/deadPc/config.nix:35`, `hosts/deadConvertible/config.nix:33`); `core.packages` is imported by every host, so it is the wrong home for desktop-only tools.
- Thin coverage: nothing runs the desktop tools on PATH. The check covers presence in the closure, not that the Hyprland/noctalia config finds them at runtime (PATH moves from the HM profile to `/run/current-system/sw`, inferred equivalent for the user session).
- The working tree has uncommitted user changes in `hosts/*/home.nix` (yazi import removed), hyprland, noctalia, packages.nix and flake.lock.

## Options

### Shape

Packages listed under `home.packages` move to NixOS: the eight Hyprland helper tools, `forgejo-cli` and `qt5ct` into `modules/nixos/desktop/packages.nix` `environment.systemPackages`; `jetbrains-mono` into `fonts.packages` there; `lumo` into `hosts/deadPc/config.nix`. Empty lists and the two moved `jetbrains-mono` entries are deleted from the HM modules. `home.sessionVariables.FJ_FALLBACK_HOST` stays in HM (not a package). `programs.*.package` (ghostty, hyprland, qt6ct) are unchanged: they are options of HM program modules, not package lists.

Seam: package installation is resolved in the NixOS modules (`desktop.packages`, host config); never seen by the HM modules, which keep only config.

Picked: lumo and ai-usagebar to NixOS; nothing else

### Size

Recommended: local (a move between existing modules, no new module or boundary).

Picked: local

### Rider

`coding/rider.nix` defines rider but no host imports it, so nothing installs it today. Options: leave it (recommended: inert, and its `.ideavimrc` file is HM-only, so converting splits one module in two with nothing to measure); or move the package into a new NixOS module and keep `.ideavimrc` in HM.

Picked: leave rider.nix as is

## Plan review

Not run (local).

## Tasks

Task 1: done, base.txt measured (8 lines), files clean.
Task 2 (redone after the scope change): files clean, 4 code files + decisions.md.

## Rulings

- 2026-12-09, build location: the user said "just stay here", so the build stays on main in place, no branch or worktree — the project rule is never to build on the default branch — a branch can be cut from the result later.

## Parking lot

## Deviations

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| no home.packages left | 2 | modules/nixos/desktop/packages.nix:14, hosts/deadPc/config.nix:73 | pkgnames.sh: `home` has no moved names |
| behaviour unchanged | 1, 2 | whole diff | pkgnames.sh union identical on both hosts; nix flake check green |

## Review

## Learned

## Run verdict
