# CLAUDE.md

Personal NixOS + Home Manager flake (`deadPc`, `deadConvertible`, `deadT3`, `deadPi`, `deadMon`). Built on flake-parts. Full write-up: [`docs/architecture.md`](docs/architecture.md). Decisions and traps: [`docs/decisions.md`](docs/decisions.md). Index: [`docs/README.md`](docs/README.md).

## Commands

Rebuild uses `nh`, aliased in `modules/home-manager/core/aliases.nix`:

- `nos` → `nh os switch .`
- `nosf` — same with `--update`

Home Manager is a NixOS module (`#home-manager`), so `nos` applies system and home together; there is no `homeConfigurations` output. Lower-level: `sudo nixos-rebuild switch --flake .#<host>` (needs the GitHub SSH key for `nix-private`; see `#private-repo`). On nix-mineral hosts (`deadPc`, `deadConvertible`) prefer `nixos-rebuild boot` + reboot so the prior generation stays bootable; a dotfile-only change may use `nos`.

Checks and formatting:

- `nix flake check` — custom outputs (`nixosModules`, `homeManagerModules`, …) emit informational warnings; expected
- `nix fmt .` / `alejandra` — formatter (bare `nix fmt` hands alejandra stdin and fails with "unexpected end of file"). Git hooks (alejandra, deadnix, convco, trufflehog, merge-conflict, large-file, end-of-file) install when the dev shell loads: `.envrc` does that on `cd` after `direnv allow`, which each checkout and worktree needs once (without it, commits there fail on the missing `.pre-commit-config.yaml`), or run `nix develop`. Commit messages must be Conventional Commits
- `nix develop` — `lazygit`, `ripgrep`, `curl`, `helium-update`, `lumo-update`; Claude sessions load it through direnv hooks once `.envrc` is allowed (`#claude-code`)
- jj: once the main checkout has `.jj/` it is colocated and HEAD is detached, so commit there with `jj commit` and push with `jj push`, which runs the git hooks jj itself never runs (`#jujutsu`). `git worktree add` worktrees stay plain git with branches and hooks
- Hyprland runtime check: `bash docs/features/hyprland-reload-resize/check.sh .` runs deadPc's built `hyprland.lua` in a separate Hyprland nested in headless labwc (never the live session) and checks resize mode, the workspace overview, reload and swallow; extend it when changing autostart, binds or submaps. Top-level Lua reruns on every reload (`docs/solutions/hyprland-reload-reruns-lua-config.md`)
- Refactor check: every host's `nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath` must be unchanged (on deadPc and deadConvertible it contains Home Manager); `docs/features/refactor-nix-configuration/drvs.sh` prints them all. When one changes, `nix-diff old new` names the leaf derivation, but `nix derivation show` (`.derivations[].structuredAttrs`) is needed to see what inside it changed
- Host-config regression check (no NixOS test harness): a script printing PASS/FAIL lines from `nix eval --raw .#nixosConfigurations.<host>.config --apply '<expr>'`, e.g. `docs/features/deadpi-hardening/check.sh`. Prove a line bites by applying the same expression to `(nixosConfigurations.<host>.extendModules { modules = [<mutation>]; }).config`. To test whether a flake output exists, use `nix eval --impure --expr '(builtins.getFlake (toString ./.)).outputs ? <name>'` (about 1 s); `nix eval .#<name>` evaluates the whole value (minutes) and fails for any reason. In `<expr>`, `builtins.tryEval` doesn't catch a missing attribute (use `or` fallbacks) and a regex can't contain `\{` (use `[{]`)
- Installer stick: `nix run .#make-stick -- <device> <key>`, or for Ventoy an ISO with the secrets inside, `nix run .#make-iso -- <key> <out.iso>`; the guide is `docs/install-from-iso.md`. Checks in `docs/features/reliable-install/`: `check.sh` (config), `make-stick-test.sh` (needs root), and the VM test, `nix build --impure --expr 'import ./docs/features/reliable-install/vm-test.nix { flake = builtins.getFlake (toString ./.); }'`

## Architecture (short)

Wiring lives in `flake/modules/`. `exports.nix` builds registries from `modules/` via `flake/lib/registry.nix` (`foo.nix` → attr; dir with `default.nix` → one module; dir without → nested registry). Hosts import modules by name; there is no profile layer and no custom `mkOption`. Inside any module, `outputs` is this repo's registry.

**Add a module:** create the `.nix` under the right domain, then add `outputs.nixosModules.<domain>.<name>` (or home-manager equivalent) to **each host** that should get it. If it reads `inputs.<flake>`, add that input to those hosts' `inputs` list in `hosts/hosts.nix`. Untracked files are invisible to flake evaluation.

**Add a host:** entry in `hosts/hosts.nix` (with its `inputs` allowlist) plus `hosts/<name>/`. (`installer` in `nixosConfigurations` is not a host.) A deploy host also needs `<name>.ip` in nix-private (`#private-repo`).

Overlays: all four (`additions` for custom `pkgs/`, `flake-inputs` for `pkgs.inputs.<flake>`, `modifications`, `unstable-packages` for `pkgs.unstable.*`) are applied once in `modules/nixos/core/defaults.nix`; Home Manager uses the system `pkgs` and must not set `nixpkgs.*`. Shared Stylix base: `flake/lib/theme.nix`.

Private data comes from the private flake input `nix-private` via `vars` (`flake/modules/constants.nix`); see `#private-repo`.

## Private data

Private data never enters this repo: not in code, comments, docs, run notes or commit messages.

- **Private values:** IP addresses of home hosts and services, MACs, email addresses, domains and hostnames under the owner's domains, locations, SSH key comments, usernames on devices or services this repo's config does not define.
- **Secrets:** password hashes, passwords, API keys, tokens and other credentials.
- **Homelab topology:** the owner's own device and instance names, which services and containers run where, cluster namespaces and workloads, prose describing weaknesses or reachability of specific home hosts (including where a credential or key file sits), statements about whether a specific credential was rotated or is still live, alert rules, rule tests and dashboards written for the home network.
- **Where it goes:** values → nix-private `settings.nix` (home-network values under `homelab`), read as `vars.*`; homelab files → nix-private files exposed as paths in `settings.nix`; secrets → sops-encrypted files in nix-private `secrets/`, never `settings.nix` (readable in the Nix store).
- **Stays public:** product and vendor names in code, generic role words (nas, bmc, hypervisor, cluster), ports, the Matrix receiver's room-mapping key, account names this repo's own config defines, this repo's NixOS host names (also retired ones, where they name the config), public upstream URLs, browser extension and theme IDs, disk UUIDs, the username `deadmade`, the commit author identity, config that is itself a weakness.

## Comments

Do not add restating comments. Durable why goes in `docs/decisions.md`. Keep shebangs and the numbered `-- N. Title` headings in Hyprland `extraConfig` (the cheatsheet plugin parses them).

## Read before editing

- noctalia / hyprland / stylix / theme / gtk / qt → `docs/decisions.md` `#desktop` `#noctalia-plugins` `#hyprland`
- OpenRGB / deadPc LED colours → `#desktop`
- nix-mineral → `#nix-mineral`
- home-manager / `useGlobalPkgs` / stylix home-manager integration → `#home-manager`
- deadConvertible hardening / nix-mineral on the laptop → `#deadconvertible-hardening`
- helium → `#helium`
- jj / jujutsu / `jj push` → `#jujutsu`
- nixcord / discord phoenix / sunbird plugins → `#nixcord`
- lumo → `#lumo`
- rider / jetbrains plugins / dotnet SDK → `#rider`
- librewolf prefs that won't stick → `#librewolf`
- brave / chromium policies / force-installed browser extensions → `#brave-origin`
- session variables / `DOCKER_HOST` / `claude` on PATH / `~/.local/bin` → `#session-environment` `#claude-code`
- deadPc nvidia pin → `#nvidia`
- deadPi kernel / deploy timeouts / deploy access (sshd, sudo, SD image) / data mounts / rest-server auth → `#deadpi`
- sops / nix-private / deadPi password / home network, deadMon, IPs, domains → `#private-repo`
- disko / lanzaboote / secure boot / TPM unlock / install → `#disk-encryption-and-secure-boot`, `docs/install-from-iso.md`
- installer / make-stick → `#disk-encryption-and-secure-boot`
- deadConvertible black screen / amdgpu in the initrd / `safe-display` → `#disk-encryption-and-secure-boot` `#deadconvertible-hardening`
