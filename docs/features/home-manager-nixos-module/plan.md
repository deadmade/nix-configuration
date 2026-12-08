# Home Manager as a NixOS module: implementation plan

<!-- glance -->
```
Plan: Home Manager as a NixOS module: implementation plan · 6 tasks · ~232 lines · 30 files
 1  [1 Baseline and regression…]
 2  [2 Build Home Manager insi… ←1]
 3  [3 Remove standalone-only … ←2]  [4 Point the check scripts… ←2]  [6 Point the deadConvertib… ←2]
 4  [5 Docs ←3,4]

#  does                                                          files  adds                            size
1  Records today's derivations and built home files, and adds …  4      `docs/features/home-manager-n…  ~75
2  Moves deadPc's and deadConvertible's Home Manager into thei…  11     `modules/nixos/core/home-mana…  ~70
3  Deletes the settings, package and aliases that only made se…  4      nothing new                     ~15
4  Makes the three check scripts still in use read Home Manage…  3      nothing new                     ~10
5  Makes every doc still in use describe one output per host, …  7      `docs/decisions.md` section `…  ~60
6  Makes the hardening check that arrived with the concurrent …  1      nothing new                     ~2
```
<!-- /glance -->

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build Home Manager for `deadmade` inside `nixosConfigurations.<host>` so one output and one switch cover each machine; `homeConfigurations` goes away.

**Architecture:** A new NixOS module `modules/nixos/core/home-manager.nix` imports the home-manager NixOS module with `useGlobalPkgs`; deadPc and deadConvertible import it and set `home-manager.users.deadmade = ./home.nix`. All overlays move to NixOS `core/defaults.nix`; Stylix's NixOS module supplies the Home Manager Stylix module and theme.

**Tech Stack:** Nix flakes, flake-parts, NixOS 26.11, home-manager release-26.11, Stylix, nh.

**Spec:** [spec.md](spec.md)

## Global Constraints

- Home Manager enablement per host: resolved in each host's `hosts/<host>/config.nix` (imports `core.home-manager`, sets `home-manager.users`); never seen by `flake/modules/*`, `hosts/hosts.nix`, Home Manager modules.
- Package set and overlays: resolved in `modules/nixos/core/defaults.nix`; never seen by Home Manager modules.
- Theme: resolved in `modules/nixos/desktop/stylix.nix` (+ `flake/lib/theme.nix`); never seen by `modules/home-manager/core/stylix.nix` (targets only).
- Flake args to Home Manager (`inputs`, `outputs`, `vars`): resolved in `modules/nixos/core/home-manager.nix` (`extraSpecialArgs`); never seen by `flake/modules/*`.
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- No custom `mkOption`, no profile layer (CLAUDE.md). No restating comments; durable why goes in `docs/decisions.md`.
- `backupFileExtension = "hm-backup"`; `overwriteBackup` stays unset. `home.stateVersion` stays `"24.11"`.
- Private data never enters the repo (CLAUDE.md "Private data"): no IPs, domains, device names in scripts, docs or commit messages.
- Untracked files are invisible to flake evaluation: `git add` new files before any `nix eval`/`nix build`.
- Commit messages: Conventional Commits, one sentence, no co-author lines; stage with `git add -- <paths>`.
- Stack skill: none (no stack pack for Nix in `stack-packs.md`).

## Before Task 1 (coordinator)

Grill decision Q1: commit the owner's pending work on `main` so the branch starts clean.

- [ ] On `main`: `git add -u && git add -- pkgs/lumo/check.sh pkgs/lumo/default.nix pkgs/lumo/update.sh`
- [ ] `git commit -m "feat: package lumo, add ladybird to deadPc, bump flake inputs and update helium."` (show the file list and message to the owner first)
- [ ] `git status --short` on `main` shows only `docs/features/home-manager-nixos-module/`.
- [ ] After the worktree is cut: run `direnv allow` there once (CLAUDE.md: commits fail on the missing `.pre-commit-config.yaml` otherwise).

## Test seams

- `nix eval` / `nix build` on `nixosConfigurations.<host>` through `docs/features/home-manager-nixos-module/check.sh` (PASS/FAIL lines, the repo's host-config regression convention). Catches: `homeConfigurations` gone, Home Manager only on deadPc/deadConvertible, unchanged HM-free toplevels, generated home files equal to the standalone ones except the accepted differences. Misses: activation at runtime (file collisions, the `home-manager-deadmade` unit, rollback across the change).
- `nix flake check`. Catches: evaluation errors in every output, including the `useGlobalPkgs` `nixpkgs.*` assertion and a Stylix double import. Misses: anything that evaluates but is wrong.
- `nix build .#nixosConfigurations.<host>.config.system.build.toplevel` for deadPc and deadConvertible. Catches: build failures of the system with Home Manager inside. Misses: activation.
- `docs/features/hyprland-reload-resize/check.sh` and `docs/features/session-environment/findings.sh`. Catch: the generated Hyprland config and zsh environment still behave at runtime (nested Hyprland, zsh in a clean env). Miss: the rest of the desktop session.

## Review Focus

1. First switch on a machine that still has standalone-managed files: activation must move collisions to `*.hm-backup`, not fail. Not testable here (needs a live activation); Task 2's module sets `backupFileExtension = "hm-backup"`, and the owner's migration notes (Task 5) say what to expect.
2. Rollback across the change on deadPc: the first activation removes the standalone `home-manager-path`, so a pre-change generation boots without a desktop. Not testable here; Task 5 documents the recovery.
3. A Home Manager module that sets `nixpkgs.*` must fail evaluation, not be silently ignored: `nix flake check` after Task 2 deletes `nixConfig.nix` (a leftover import fails there).
4. HM-free hosts (deadPi aarch64, deadMon, deadT3) must not change when all overlays move into `defaults.nix`: `check.sh` compares their toplevel drvs with the baseline (Task 1, Task 2).
5. Stylix values on the Home Manager side must still be the theme's though they now come from Stylix's NixOS module (`homeManagerIntegration.followSystem`): `check.sh` compares the built home files with the standalone ones byte for byte except `.config/fontconfig` (new) and three session files (compared normalised), compares `hm-session-vars.sh` normalised, `dconf.settings` exactly, and checks the new fontconfig names the theme's fonts (Task 1, Task 2). Not caught: a Stylix change that only alters a store hash inside a normalised file, and fontconfig content beyond the four font names.

---

### Task 1: Baseline and regression check

**Does:** Records today's derivations and built home files, and adds a PASS/FAIL script that compares the system with Home Manager inside against them.
**Depends on:** none
**Adds:** `docs/features/home-manager-nixos-module/check.sh`, `docs/features/home-manager-nixos-module/baseline.txt`, `docs/features/home-manager-nixos-module/baseline-dconf-deadPc.json`, `docs/features/home-manager-nixos-module/baseline-dconf-deadConvertible.json`
**Size:** ~75

**Files:**

- Create: `docs/features/home-manager-nixos-module/check.sh`
- Create: `docs/features/home-manager-nixos-module/baseline.txt`
- Create: `docs/features/home-manager-nixos-module/baseline-dconf-deadPc.json`
- Create: `docs/features/home-manager-nixos-module/baseline-dconf-deadConvertible.json`

- [ ] **Step 1: Record the baseline** on the base commit (before any other change):
  - `baseline.txt`, one `name drvPath` line each for `deadPi`, `deadMon`, `deadT3`: `nix eval --raw .#nixosConfigurations.<h>.config.system.build.toplevel.drvPath`.
  - `baseline-dconf-<h>.json` for deadPc and deadConvertible: `nix eval --json '.#homeConfigurations."deadmade@<h>".config.dconf.settings'` (Stylix's GNOME fonts, gtk theme and background live there, not in home-files).
  - The standalone home files of deadPc and deadConvertible, built and kept as GC roots outside the repo (the branch can't rebuild them once `homeConfigurations` is gone, and `nh clean` would collect them): `nix build --out-link ~/.cache/home-manager-nixos-module/base-home-files-<h> '.#homeConfigurations."deadmade@<h>".config.home-files'`.
- [ ] **Step 2: Write `check.sh [flake-dir]`** (bash, `cd "${1:-.}"`, reads `baseline.txt` from its own directory; every `nix` call that errors prints a FAIL line instead of aborting the script; exits 1 on any FAIL). Lines:
  - `homeConfigurations is gone`: `nix eval --impure --expr '(builtins.getFlake (toString ./.)).outputs ? homeConfigurations'` prints `false` (measured by review: ~1 s, `true` today). Not `nix eval .#homeConfigurations`, which runs for minutes and fails for any reason.
  - `<h> toplevel unchanged` for deadPi, deadMon, deadT3: drvPath equals `baseline.txt`.
  - `<h> home files differ only as accepted` for deadPc, deadConvertible (a missing `home-manager.users.deadmade` fails it too): build `nixosConfigurations.<h>.config.home-manager.users.deadmade.home-files`, `diff -rq` it against `~/.cache/home-manager-nixos-module/base-home-files-<h>`. Allowed (spec criterion 3):
    - `.config/fontconfig` only in the new tree (the base has no `.config/fontconfig`, so `diff -rq` reports the directory, not its files);
    - `.zshenv`, `.zprofile`, `.config/environment.d/10-home-manager.conf` differing, but equal once both sides are normalised: `/nix/store/<32-char hash>-` → `/nix/store/HASH-`, `/home/deadmade/.nix-profile` → `/etc/profiles/per-user/deadmade`, and lines containing `LOCALE_ARCHIVE` dropped.
    Any other differing path, or a normalised difference, is a FAIL that prints it.
  - `<h> session variables unchanged` for deadPc, deadConvertible: the `hm-session-vars.sh` each `.zshenv` sources (`grep -o '/nix/store/[a-z0-9]\{32\}-hm-session-vars.sh'`, then its `etc/profile.d/hm-session-vars.sh`), base vs new, equal after the same normalisation (Stylix's `XCURSOR_*` live there).
  - `<h> dconf unchanged` for deadPc, deadConvertible: `nix eval --json …home-manager.users.deadmade.dconf.settings` equals `baseline-dconf-<h>.json`.
  - `<h> fontconfig names the theme fonts` for deadPc, deadConvertible: the new tree's `.config/fontconfig/conf.d/52-hm-default-fonts.conf` contains each of the NixOS `config.stylix.fonts.{monospace,sansSerif,serif,emoji}.name`.
- [ ] **Step 3: Run it on the base commit:** `git add` both files, `bash docs/features/home-manager-nixos-module/check.sh .`. Expected: the three `toplevel unchanged` lines PASS; `homeConfigurations is gone` and the per-host home lines FAIL (printed, not aborted); exit 1.
- [ ] **Step 4: Commit** `git add -- docs/features/home-manager-nixos-module/check.sh docs/features/home-manager-nixos-module/baseline.txt docs/features/home-manager-nixos-module/baseline-dconf-deadPc.json docs/features/home-manager-nixos-module/baseline-dconf-deadConvertible.json` and `git commit -m "test: add the Home Manager inside NixOS regression check and its baseline."`

### Task 2: Build Home Manager inside the NixOS system

**Does:** Moves deadPc's and deadConvertible's Home Manager into their NixOS configurations with one shared package set and one Stylix theme, and deletes the standalone output.
**Depends on:** Task 1
**Adds:** `modules/nixos/core/home-manager.nix` (registry name `outputs.nixosModules.core.home-manager`)
**Size:** ~70

**Files:**

- Create: `modules/nixos/core/home-manager.nix`
- Delete: `flake/modules/home.nix`
- Delete: `modules/home-manager/core/nixConfig.nix`
- Modify: `flake.nix`
- Modify: `hosts/hosts.nix`
- Modify: `hosts/deadPc/config.nix`
- Modify: `hosts/deadConvertible/config.nix`
- Modify: `hosts/deadPc/home.nix`
- Modify: `hosts/deadConvertible/home.nix`
- Modify: `modules/nixos/core/defaults.nix`
- Modify: `modules/home-manager/core/stylix.nix`

- [ ] **Step 1: `modules/nixos/core/home-manager.nix`**, a module `{inputs, outputs, vars, ...}` that imports the upstream `inputs.home-manager.nixosModules.home-manager` and sets `home-manager.useGlobalPkgs = true`, `useUserPackages = true`, `backupFileExtension = "hm-backup"`, `extraSpecialArgs = {inherit inputs outputs vars;}`.
- [ ] **Step 2: Hosts.** In `hosts/deadPc/config.nix` and `hosts/deadConvertible/config.nix` add `outputs.nixosModules.core.home-manager` to `imports` (after `core.defaults`) and set `home-manager.users.${vars.username} = ./home.nix;` (add `vars` to the module's arguments if missing). In `hosts/hosts.nix` delete every `homeModule` and `enableHome` line. In `flake.nix` delete `./flake/modules/home.nix` from `imports`; delete that file.
- [ ] **Step 3: One package set.** `modules/nixos/core/defaults.nix`: `nixpkgs.overlays = builtins.attrValues outputs.overlays;`. Delete `modules/home-manager/core/nixConfig.nix` and its import line in both host `home.nix`.
- [ ] **Step 4: Stylix once.** `modules/home-manager/core/stylix.nix` becomes `{ stylix.targets = { …the existing block unchanged… }; }`: drop the `inputs.stylix.homeModules.stylix` import, the `theme.nix` merge, `enable` and `autoEnable` (Stylix's NixOS module supplies the Home Manager module through `homeManagerIntegration.autoImport` and the values through `followSystem`), and the now-unused `pkgs`/`inputs` arguments.
- [ ] **Step 5: Verify.** `git add -- modules/nixos/core/home-manager.nix` (new file) then:
  - `bash docs/features/home-manager-nixos-module/check.sh .` → every line PASS, exit 0. Any other home-file difference is a deviation for the owner: stop.
  - `nix flake check` → no errors (the known informational warnings for custom outputs are expected).
  - `nix build --no-link .#nixosConfigurations.deadPc.config.system.build.toplevel .#nixosConfigurations.deadConvertible.config.system.build.toplevel` → exits 0.
- [ ] **Step 6: Commit** the task's files by path: `git commit -m "feat: build Home Manager as a NixOS module so each host has one output and one switch."`

### Task 3: Remove standalone-only leftovers

**Does:** Deletes the settings, package and aliases that only made sense for standalone Home Manager.
**Depends on:** Task 2
**Adds:** nothing new
**Size:** ~15

**Files:**

- Modify: `modules/home-manager/core/homeConfig.nix`
- Modify: `modules/nixos/desktop/packages.nix`
- Modify: `modules/home-manager/core/aliases.nix`
- Modify: `docs/features/home-manager-nixos-module/check.sh`

- [ ] **Step 1:** `homeConfig.nix`: delete `home.username`, `home.homeDirectory`, `programs.home-manager.enable`. Keep `home.stateVersion = "24.11"`.
- [ ] **Step 2:** `packages.nix`: delete `home-manager` from `environment.systemPackages`.
- [ ] **Step 3:** `aliases.nix`: delete `nhs` and `nhsf`.
- [ ] **Step 4: Verify the one expected difference.** `bash docs/features/home-manager-nixos-module/check.sh .` → only the two `home files differ only as accepted` lines FAIL, naming the zsh rc file that holds `home.shellAliases`. `diff` that file between the base tree and the new tree → exactly the `nhs` and `nhsf` alias lines removed. In `check.sh`, compare that file after dropping those two alias lines from the base side (not a whole-file allowlist entry). The coordinator records this as a Ruling in flow.md. Re-run `check.sh` → all PASS. `nix flake check` → no errors. `nix eval --raw .#nixosConfigurations.deadPc.config.home-manager.users.deadmade.home.username` → `deadmade`; `.home.homeDirectory` → `/home/deadmade`.
- [ ] **Step 5: Commit** by path: `git commit -m "refactor: drop standalone Home Manager settings, the home-manager CLI and the nhs aliases."`

### Task 4: Point the check scripts still in use at nixosConfigurations

**Does:** Makes the three check scripts still in use read Home Manager inside `nixosConfigurations`, and runs them.
**Depends on:** Task 2
**Adds:** nothing new
**Size:** ~10

**Files:**

- Modify: `docs/features/refactor-nix-configuration/drvs.sh`
- Modify: `docs/features/hyprland-reload-resize/check.sh`
- Modify: `docs/features/session-environment/findings.sh`

- [ ] **Step 1:** `drvs.sh`: delete the `home@<h>` loop (the toplevel drv now contains Home Manager).
- [ ] **Step 2:** `hyprland-reload-resize/check.sh`: `hm='nixosConfigurations.deadPc.config.home-manager.users.deadmade'`.
- [ ] **Step 3:** `session-environment/findings.sh`: build `'.#nixosConfigurations.deadPc.config.home-manager.users.deadmade.home-files'`; F1 expects `claude is /run/current-system/sw/bin/claude` (the alias it looked for was dropped in `cd20ea9`; review measured F1 failing on the base for that reason).
- [ ] **Step 4: Verify.** `bash docs/features/refactor-nix-configuration/drvs.sh .` prints no `FAIL`; `bash docs/features/hyprland-reload-resize/check.sh .` passes; `bash docs/features/session-environment/findings.sh .` exits 0 (all PASS).
- [ ] **Step 5: Commit** by path: `git commit -m "test: read Home Manager through nixosConfigurations in the check scripts still in use."`

### Task 5: Docs

**Does:** Makes every doc still in use describe one output per host, and records why, the traps and the migration in decisions.md.
**Depends on:** Task 3, Task 4
**Adds:** `docs/decisions.md` section `## Home Manager` (anchor `#home-manager`)
**Size:** ~60

**Files:**

- Modify: `CLAUDE.md`
- Modify: `README.md`
- Modify: `docs/architecture.md`
- Modify: `docs/decisions.md`
- Modify: `docs/install-from-iso.md`
- Modify: `docs/solutions/touchpad-two-finger-click-left-click.md`
- Modify: `docs/solutions/hyprland-reload-reruns-lua-config.md`

- [ ] **Step 1: CLAUDE.md.** Commands: drop `nhs`, `nhsf`, the `home-manager switch` command; `nos`/`nosf` cover Home Manager, and a dotfile-only change on deadPc may use `nos` (boot + reboot stays the rule for system changes). Refactor check: drop the `homeConfigurations…activationPackage` clause. Overlays line: all four overlays everywhere. Add `home-manager / useGlobalPkgs / stylix home-manager integration → #home-manager` to "Read before editing".
- [ ] **Step 2: README.md** line 18: delete the `home-manager switch` command.
- [ ] **Step 3: docs/architecture.md.** Line 11: `hosts.nix` builds `nixosConfigurations` only; Home Manager comes from `core.home-manager` with the same `{inputs, vars, outputs}` via `extraSpecialArgs`. Line 24: host `config.nix` sets `home-manager.users.deadmade = ./home.nix`; `hosts/hosts.nix` fields without `homeModule`, `enableHome`. Line 30: Stylix's NixOS module supplies the Home Manager Stylix module and its values (`autoImport`, `followSystem`); the Home Manager side only toggles targets. Line 41: all four overlays in `defaults.nix`; Home Manager uses the system `pkgs`.
- [ ] **Step 4: docs/decisions.md.** New `## Home Manager` section (Files: `modules/nixos/core/home-manager.nix`, `modules/home-manager/core/stylix.nix`, `modules/nixos/core/defaults.nix`):
  - one output per host, because two switches drifted;
  - `useGlobalPkgs`: a Home Manager module setting `nixpkgs.*` fails evaluation (home-manager 26.11); overlays go in `defaults.nix`;
  - never re-add `inputs.stylix.homeModules.stylix` (`autoImport` already adds it; a second copy clashes); `followSystem` does not copy `targets.*`;
  - Home Manager follows NixOS for fontconfig and `i18n.glibcLocales` under `useUserPackages`, and its profile is `/etc/profiles/per-user/deadmade`;
  - a dotfile-only change may use `nos`; system changes on deadPc stay boot + reboot;
  - migration: the first switch moves collisions to `*.hm-backup` (a second collision on the same path fails); it removes the standalone `home-manager-path`, so booting a pre-change generation starts no desktop — recover from a TTY with `nix profile rollback` on the user profile, or `nh home switch` from a checkout of the pre-change commit; the profile rollback exists only while `programs.nh.clean`'s timer (`--keep-since 4d --keep 3`) keeps the old profile generation; old standalone generations under `~/.local/state/nix/profiles/home-manager*` are removed by hand; deadConvertible gets Home Manager inside NixOS with its disko reinstall (its pre-switch check refuses `nos` until then).
  Also: line 13, the Stylix theme is set once in NixOS and inherited by Home Manager. Lines 216-217: drop `enableHome = false`. Line 250: `nosf` only.
- [ ] **Step 5: docs/install-from-iso.md:** delete section 7; line 10's "steps 2 and 7" becomes step 2 only; add one line to section 3: the install now builds Home Manager too, activated on first boot by `home-manager-deadmade.service`.
- [ ] **Step 6: docs/solutions.** Touchpad: the eval path becomes `.#nixosConfigurations.<host>.config.home-manager.users.deadmade.wayland…`. Hyprland reload: `nhs` → `nos`.
- [ ] **Step 7: Verify.** `rg -n 'homeConfigurations|enableHome|homeModule\b|nhs\b|nhsf|nh home|home-manager switch|nixConfig\.nix|steps 2 and 7|^## 7' --glob '!docs/features/**' --glob '!docs/audits/**' .` → no hits.
- [ ] **Step 8: Commit** by path: `git commit -m "docs: describe Home Manager as a NixOS module and record why."`

### Task 6: Point the deadConvertible hardening check at nixosConfigurations

**Does:** Makes the hardening check that arrived with the concurrent merge read deadConvertible's Home Manager inside `nixosConfigurations`.
**Depends on:** Task 2
**Added:** 2026-12-08, by the user's decision "deadconvertible-hardening/check.sh still reads homeConfigurations".
**Adds:** nothing new
**Size:** ~2

**Files:**

- Modify: `docs/features/deadconvertible-hardening/check.sh`

- [ ] **Step 1:** line 108: `.#nixosConfigurations.deadConvertible.config.home-manager.users.deadmade`.
- [ ] **Step 2: Verify.** `bash docs/features/deadconvertible-hardening/check.sh .` exits 0, no FAIL line.
- [ ] **Step 3: Commit** by path: `git commit -m "test: read deadConvertible's Home Manager through nixosConfigurations in the hardening check."`
