# Home Manager as a NixOS module: spec

## Goal

One build output and one switch per machine. Home Manager for `deadmade` is evaluated inside `nixosConfigurations.<host>` (the home-manager NixOS module), so `nos` / `nixos-rebuild` applies system and home together. `homeConfigurations` disappears.

Why (owner): "The split always fucks me and gives me nothing."

## Non-goals

- No change to what any Home Manager or NixOS module configures (theme, packages, programs stay the same).
- No multi-user support; `deadmade` is the only Home Manager user.
- Keeping a standalone `nh home switch` path (the "both outputs" approach was rejected).

## Design (approach B, picked by the owner)

1. **New NixOS module `modules/nixos/core/home-manager.nix`.** Imports `inputs.home-manager.nixosModules.home-manager` and sets:
   - `home-manager.useGlobalPkgs = true`
   - `home-manager.useUserPackages = true`
   - `home-manager.backupFileExtension = "hm-backup"` (first switch moves files the standalone setup left behind instead of failing)
   - `home-manager.extraSpecialArgs = {inherit inputs outputs vars;}` (the host's filtered args, so Home Manager modules see exactly what they see today)
2. **Hosts.** `hosts/deadPc/config.nix` and `hosts/deadConvertible/config.nix` import `outputs.nixosModules.core.home-manager` and set `home-manager.users.${vars.username} = ./home.nix;`. deadPi, deadMon, deadT3 don't import it and stay Home Manager-free.
3. **Flake wiring.** Delete `flake/modules/home.nix` and its import in `flake.nix`. Drop `homeModule` and `enableHome` from `hosts/hosts.nix`.
4. **One package set.** `modules/nixos/core/defaults.nix` applies all four overlays (`builtins.attrValues outputs.overlays`), so `additions` (helium, lumo, ai-usagebar) and `flake-inputs` (`pkgs.inputs.*`) exist on the NixOS side too. Delete `modules/home-manager/core/nixConfig.nix` and its imports in both host `home.nix` (with `useGlobalPkgs` its `nixpkgs.*` is an evaluation error since Home Manager 26.11).
5. **Stylix, once.** The NixOS stylix module's `homeManagerIntegration` (`autoImport`, `followSystem`, both default on) supplies the Home Manager module and the theme. `modules/home-manager/core/stylix.nix` drops its `inputs.stylix.homeModules.stylix` import and the `theme.nix` merge and keeps only the Home Manager `targets.*` toggles (followSystem does not copy targets).
6. **Standalone leftovers.**
   - `modules/home-manager/core/homeConfig.nix`: drop `home.username`, `home.homeDirectory` (set by the NixOS module from `users.users`) and `programs.home-manager.enable` (no-op as a submodule). Keep `home.stateVersion = "24.11"`.
   - `modules/nixos/desktop/packages.nix`: drop the `home-manager` package.
   - `modules/home-manager/core/aliases.nix`: drop `nhs` and `nhsf`.
7. **Docs and live checks.** Update CLAUDE.md, README.md, `docs/architecture.md`, `docs/decisions.md` (a section on why Home Manager is a NixOS module and the traps: no `nixpkgs.*` in Home Manager modules, no manual Stylix Home Manager import), `docs/install-from-iso.md` (step 7 goes away). Live check scripts that read `homeConfigurations` move to `nixosConfigurations.<host>.config.home-manager.users.deadmade`: `docs/features/refactor-nix-configuration/drvs.sh`, `docs/features/hyprland-reload-resize/check.sh`, `docs/features/session-environment/findings.sh`.

## Decisions settled in the grill (2026-12-08)

- **Base.** The owner's uncommitted lumo/helium/flake.lock work is committed on `main` as its own commit before the branch is cut; "before" measurements are taken on that commit.
- **Check scripts.** Only the three live scripts above move to the new paths. `docs/features/low-severity-cleanup/check.sh` and `docs/features/deadconvertible-laptop/check.sh` stay as history of finished runs.
- **Durable why.** A `#home-manager` section in `docs/decisions.md`, no ADR folder or glossary.
- **Backups.** `backupFileExtension = "hm-backup"`, `overwriteBackup` left off: a second collision on the same path fails the activation, which is accepted.
- **Bar for home files.** Criterion 3 below, not "it builds".

## Seams

- Home Manager enablement per host: resolved in each host's `hosts/<host>/config.nix` (imports `core.home-manager`, sets `home-manager.users`); never seen by `flake/modules/*`, `hosts/hosts.nix`, Home Manager modules.
- Package set and overlays: resolved in `modules/nixos/core/defaults.nix`; never seen by Home Manager modules.
- Theme: resolved in `modules/nixos/desktop/stylix.nix` (+ `flake/lib/theme.nix`); never seen by `modules/home-manager/core/stylix.nix` (targets only).
- Flake args to Home Manager (`inputs`, `outputs`, `vars`): resolved in `modules/nixos/core/home-manager.nix` (`extraSpecialArgs`); never seen by `flake/modules/*`.

## Success criteria (checked)

1. `nix flake check` passes; `homeConfigurations` is gone.
2. deadPi, deadMon, deadT3 `toplevel.drvPath` unchanged (measured before/after).
3. deadPc and deadConvertible toplevels build. Their built `home-manager.users.deadmade.home-files` tree equals the old `homeConfigurations."deadmade@<host>".config.home-files` tree (`diff -r`) except for these accepted differences (plan review round 1, measured on a scratch copy; accepted by the owner 2026-12-08): new Home Manager fontconfig files under `.config/fontconfig/conf.d/` (Home Manager follows NixOS `fonts.fontconfig.enable` under `useUserPackages`); `.zshenv`/`.zprofile` pointing at a new `hm-session-vars.sh`; `.config/environment.d/10-home-manager.conf` with the NixOS `i18n.glibcLocales` archive and `/etc/profiles/per-user/deadmade` in place of `~/.nix-profile`. Any other difference goes to the owner.
4. The Hyprland runtime check (`docs/features/hyprland-reload-resize/check.sh`) and `session-environment/findings.sh` pass against the new paths (`findings.sh` F1's expected string is updated: it has been stale since the `claude` alias was dropped).

## Migration (owner, once per machine, after the branch lands)

- deadPc (nix-mineral): `nixos-rebuild boot` + reboot. `home-manager-deadmade.service` activates Home Manager; colliding files become `*.hm-backup`. A later dotfile-only change can use `nos` (switch); boot + reboot stays the rule for system changes (`#nix-mineral`).
- deadConvertible is not reinstalled on the disko layout yet, so its pre-switch check refuses `nos`; it gets Home Manager with the reinstall (`hosts/install.sh` → `nixos-install --flake` now builds Home Manager too, activated on first boot). Until then its standalone Home Manager stays as it is.
- **Rollback across the change.** The first activation removes the standalone `home-manager-path` from the user profile, and Hyprland and noctalia come from there. Booting a pre-change generation therefore starts no desktop. Recovery from a TTY: `nix profile rollback` on the user profile (or switch Home Manager from a pre-change checkout). That rollback exists only while `programs.nh.clean`'s timer (`--keep-since 4d --keep 3`) keeps the old profile generation.
- Afterwards the old standalone generations (`~/.local/state/nix/profiles/home-manager*`) stay as GC roots until removed by hand; then `nh clean`.

## Pictures

Before and after (from the code read in grounding):

```mermaid
flowchart LR
  subgraph Before
    HN[hosts.nix enableHome/homeModule] --> HM[flake/modules/home.nix]
    HM --> HC[homeConfigurations deadmade@host]
    HN --> NS[flake/modules/hosts.nix]
    NS --> NC[nixosConfigurations host]
  end
```

```mermaid
flowchart LR
  subgraph After
    HS[flake/modules/hosts.nix] --> NC2[nixosConfigurations host]
    NC2 --> CFG[hosts/host/config.nix]
    CFG --> CHM[core.home-manager module]
    CHM --> U[home-manager.users.deadmade = home.nix]
  end
```

File map (predicted):

```files
+ modules/nixos/core/home-manager.nix  imports the HM NixOS module, sets useGlobalPkgs, useUserPackages, backupFileExtension, extraSpecialArgs
- flake/modules/home.nix  homeConfigurations output goes away
~ flake.nix  drops the import of flake/modules/home.nix
~ hosts/hosts.nix  drops homeModule and enableHome
~ hosts/deadPc/config.nix  imports core.home-manager, sets home-manager.users
~ hosts/deadConvertible/config.nix  imports core.home-manager, sets home-manager.users
~ hosts/deadPc/home.nix  drops the nixConfig import
~ hosts/deadConvertible/home.nix  drops the nixConfig import
~ modules/nixos/core/defaults.nix  applies all four overlays
- modules/home-manager/core/nixConfig.nix  nixpkgs.* is an error under useGlobalPkgs
~ modules/home-manager/core/stylix.nix  keeps only HM targets; module and theme come from NixOS
~ modules/home-manager/core/homeConfig.nix  drops username, homeDirectory, programs.home-manager
~ modules/home-manager/core/aliases.nix  drops nhs and nhsf
~ modules/nixos/desktop/packages.nix  drops the home-manager CLI
~ docs/features/refactor-nix-configuration/drvs.sh  reads HM via nixosConfigurations
~ docs/features/hyprland-reload-resize/check.sh  reads HM via nixosConfigurations
~ docs/features/session-environment/findings.sh  reads HM via nixosConfigurations
~ CLAUDE.md  one output, nhs gone
~ README.md  one output
~ docs/architecture.md  wiring and overlays
~ docs/decisions.md  #home-manager section
~ docs/install-from-iso.md  step 7 goes away
hosts/deadPc/config.nix uses modules/nixos/core/home-manager.nix
hosts/deadConvertible/config.nix uses modules/nixos/core/home-manager.nix
```

Still referencing the removed parts after the change (left as history, by decision): `docs/features/low-severity-cleanup/check.sh`, `docs/features/deadconvertible-laptop/check.sh`, and older runs' flow/plan notes.
