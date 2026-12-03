# Nix configuration cleanup Implementation Plan

<!-- glance -->
```
Plan: Nix configuration cleanup · 7 tasks · ~12345 lines · 45 files
 1  [1 Base commit and charact…]
 2  [2 Delete unused modules a… ←1]
 3  [3 Derivation-identical ti… ←2]
 4  [4 Deduplicate nix setting… ←3]  [5 Revive the git hooks ←3]
 5  [6 Drop superseded plannin… ←5]
 6  [7 Prune merged branches a… ←6]

#  does                                                          files  adds                            size
1  Commits the user's pending work as the base, then records e…  2      `docs/features/refactor-nix-c…  ~40
2  Removes the modules no host imports, the no-op jetbrains mo…  11     nothing new                     ~170
3  Removes unused function arguments, empty lists, the unused …  17     nothing new                     ~60
4  Sets `experimental-features` once and defines the node-wrap…  8      `modules/nixos/core/claude-co…  ~45
5  Makes the existing Conventional-Commits/format/secret hooks…  4      `.envrc`; hook `deadnix`        ~20
6  Deletes `docs/superpowers/`, which `docs/README.md` already…  2      nothing new                     ~12010
7  Removes local branches already merged into main and the cle…  1      nothing new                     ~0
```
<!-- /glance -->

> **For agentic workers:** Use superpowers:executing-plans or subagent-driven-development task-by-task. Steps use `- [ ]`.

**Goal:** Make the flake leaner (dead modules, inputs, args and duplicates gone) and get the Conventional Commits /
lint git hooks working again, without changing what any host builds.

**Architecture:** Deletions and in-place edits only; no new layer. "Unchanged" is proven by evaluating every host's
derivation path before and after (`drvs.sh`); the two tidy items that legitimately change a derivation are explained
line by line with `nix-diff`.

Hooks today vs after Task 5 (measured: the prek store path is gone, so `commit-msg` exits 127):

```mermaid
flowchart LR
  commit[git commit] --> hook[.git/hooks/commit-msg]
  hook --> prek[prek store path]
  gc[nix-collect-garbage] -. deletes today .-> prek
  envrc[.envrc use flake] --> direnv[nix-direnv GC root]
  direnv -->|keeps alive| prek
  prek --> checks[convco, alejandra, deadnix, trufflehog]
```

**Tech Stack:** Nix flakes, flake-parts, NixOS, Home Manager, cachix/git-hooks.nix (prek), nix-direnv.

**Spec:** `flow.md` → **Grounding** and **Options** (`### Shape`) in this folder.

## Global Constraints

- Behaviour doesn't change: tests that passed before still pass. Here: every `drvs.sh` line equals `baseline.txt`,
  except the lines a task names as expected to change, and those diffs are only what the task names.
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- No profile layer: hosts keep flat import lists (`docs/architecture.md`, user decision 2026-12-01).
- Hooks: deadnix is added; statix is not (user decision 2026-12-01).
- Conventional Commits for every commit (repo rule); messages are one sentence, no co-author lines.
- Do not add restating comments (CLAUDE.md). Durable why goes in `docs/decisions.md`.
- `flake.lock`: only remove nodes of removed inputs (`nix flake lock`); never `nix flake update`.
- Untracked files are invisible to flake evaluation: `git add` new/deleted paths before evaluating.
- No stack pack applies (Nix).

## Test seams

- `docs/features/refactor-nix-configuration/drvs.sh`: drvPaths of the 4 `nixosConfigurations`, 2
  `homeConfigurations`, the x86_64 devShell, plus attr names of `nixosModules`, `homeManagerModules`, `deploy.nodes`.
  Catches any change in what a host builds or what the flake exports. Misses aarch64 devShell and build-time failures.
- `nix run nixpkgs#nix-diff -- <baseline drv> <new drv>`: explains an expected drv change. Catches extra, unexpected
  differences hiding behind an expected one. Misses nothing within that drv; reads only one pair at a time.
- `nix flake check --no-build`: evaluates every output (packages, apps, deploy, checks). Catches eval errors outside
  the host outputs. Misses build failures.
- The installed hooks (`.git/hooks/commit-msg`, `prek run --all-files`): catches whether hooks run at all and whether
  they reject a non-conventional message. Misses hook behaviour in shells without the nix-direnv GC root.

## Review Focus

- A removed input still named in some host's `inputs` allowlist → eval error "attribute missing" (Task 2 flake check).
- `flake.lock` silently bumping other inputs during `nix flake lock` → every drv changes (Task 2 drv check).
- Hooks working once but breaking again after `nix-collect-garbage` (Task 5 step: GC root check).
- A first `prek run --all-files` reformatting tracked files (end-of-file-fixer, alejandra) → drvs change (Task 5).
- deadnix hook flagging the leftover lambda args Task 3 was meant to remove → first commit blocked (Task 5).

---

### Task 1: Base commit and characterization harness

**Does:** Commits the user's pending work as the base, then records every host's derivation as the reference.
**Depends on:** none
**Adds:** `docs/features/refactor-nix-configuration/drvs.sh`, `docs/features/refactor-nix-configuration/baseline.txt`
**Size:** ~40

**Files:**
- Create: `docs/features/refactor-nix-configuration/drvs.sh`
- Create: `docs/features/refactor-nix-configuration/baseline.txt`

- [ ] **Step 1:** On branch `refactor-nix-configuration` (made in place, carrying the dirty tree), commit the carried
  work: `git add -u` (it already holds the staged host deletions; `.serena/` and the run folder stay out), message
  `chore: move to nixos 26.11 and retire deadWsl, deadServer and deadRetro`.
- [ ] **Step 2:** Write `drvs.sh` (bash, arg = repo dir): one `name value` line per output, in this order: `deadPc`,
  `deadConvertible`, `deadPi`, `deadT3` (`…config.system.build.toplevel.drvPath`), `home@deadPc`,
  `home@deadConvertible` (`homeConfigurations."deadmade@<h>".activationPackage.drvPath`), `devShell`
  (`devShells.x86_64-linux.default.drvPath`), `nixosModules`, `homeManagerModules`, `deployNodes`
  (`nix eval --json … --apply` that lists attr names recursively for the two registries, top-level names for
  `deploy.nodes`). Eval errors print `FAIL <last stderr line>`.
- [ ] **Step 3:** Run it twice into `baseline.txt` and a temp file; `diff` → no output. The seven drv lines equal
  the table in flow.md **Grounding**.
- [ ] **Step 4:** Commit `drvs.sh` and `baseline.txt`: `test: record derivation baseline for the cleanup`.

### Task 2: Delete unused modules and their inputs

**Does:** Removes the modules no host imports, the no-op jetbrains module, and the two flake inputs only they used.
**Depends on:** Task 1
**Adds:** nothing new
**Size:** ~170

**Files:**
- Delete: `modules/nixos/gaming/gamescope.nix`
- Delete: `modules/nixos/gaming/steam.nix`
- Delete: `modules/nixos/virtualization/vmware.nix`
- Delete: `modules/nixos/desktop/jetbrains.nix`
- Delete: `modules/home-manager/gaming/default.nix`
- Delete: `modules/home-manager/flatpak/default.nix`
- Modify: `hosts/deadConvertible/config.nix`
- Modify: `hosts/hosts.nix`
- Modify: `flake.nix`
- Modify: `flake.lock`
- Modify: `docs/architecture.md`

- [ ] **Step 1:** Delete the six files; drop `outputs.nixosModules.desktop.jetbrains` from deadConvertible's imports,
  `"nix-jetbrains-plugins"` from deadConvertible's `inputs` in `hosts/hosts.nix`, and the `nix-flatpak` and
  `nix-jetbrains-plugins` blocks from `flake.nix`. `git add -u`.
- [ ] **Step 2:** `nix flake lock`; `git diff flake.lock` shows only removed nodes (no `rev`/`narHash` change on
  any remaining input).
- [ ] **Step 3:** `docs/architecture.md:23`: the module-dir list loses `flatpak`, `gaming`.
- [ ] **Step 4:** `drvs.sh` vs `baseline.txt`: the 7 drv lines identical; `nixosModules` loses
  `desktop.jetbrains`, `gaming.*`, `virtualization.vmware`; `homeManagerModules` loses `flatpak`, `gaming`; nothing
  else differs. `nix flake check --no-build` passes.
- [ ] **Step 5:** Commit: `refactor: drop modules and inputs no host uses`.

### Task 3: Derivation-identical tidy

**Does:** Removes unused function arguments, empty lists, the unused `systems` module argument and the home-manager
NixOS module that standalone home configs never use.
**Depends on:** Task 2
**Adds:** nothing new
**Size:** ~60

**Files:**
- Modify: `hosts/deadConvertible/hardware-configuration.nix`
- Modify: `hosts/deadPc/home.nix`
- Modify: `modules/nixos/core/security.nix`
- Modify: `modules/nixos/core/grub2-bootloader.nix`
- Modify: `modules/home-manager/terminal/fastfetch.nix`
- Modify: `modules/home-manager/windowManager/hyprland/config.nix`
- Modify: `modules/nixos/core/user.nix`
- Modify: `modules/nixos/desktop/bluetooth.nix`
- Modify: `modules/home-manager/core/homeConfig.nix`
- Modify: `modules/home-manager/core/nixConfig.nix`
- Modify: `modules/nixos/core/packages.nix`
- Modify: `modules/nixos/desktop/packages.nix`
- Modify: `modules/nixos/core/localization.nix`
- Modify: `flake/modules/constants.nix`
- Modify: `flake/lib/host-args.nix`
- Modify: `flake/modules/hosts.nix`
- Modify: `flake/modules/home.nix`

- [ ] **Step 1:** Remove every deadnix finding (`nix run nixpkgs#deadnix -- --exclude .worktrees .` → no output);
  `hardware-configuration.nix` keeps its `nixos-generate-config` shape otherwise.
- [ ] **Step 2:** Remove empty lists/no-op concat: `users.users.*.packages = []`, empty `imports = []`, empty
  `environment.systemPackages`/`home.packages`, `nixConfig.nix`'s `[] ++` and empty `permittedInsecurePackages`.
  statix's `manual_inherit_from` (`flake/modules/hosts.nix:13`) and `empty_pattern` (`localization.nix:1`) too.
- [ ] **Step 3:** `systems`: `constants.nix` keeps only the top-level flake-parts `systems`; drop `systems` from
  `_module.args`, `host-args.nix` (param and `inherit`) and its callers in `flake/modules/{hosts,home}.nix`.
- [ ] **Step 4:** Remove `inputs.home-manager.nixosModules.home-manager` and the four `home-manager.*` settings from
  `core/packages.nix` and the import from `desktop/packages.nix`; drop args that become unused. If the deadPc or
  deadConvertible drv changes, revert this step only and report it as a deviation with the `nix-diff`.
- [ ] **Step 5:** `drvs.sh` vs Task 2's output: all lines identical. `nix flake check --no-build` passes.
- [ ] **Step 6:** Commit: `refactor: remove unused arguments, empty lists and the unused home-manager nixos module`.

### Task 4: Deduplicate nix settings and the claude-code wrapper

**Does:** Sets `experimental-features` once and defines the node-wrapped `claude` once, accepting the two derivation
changes this causes and proving they are nothing more.
**Depends on:** Task 3
**Adds:** `modules/nixos/core/claude-code.nix` (`nixosModules.core.claude-code`)
**Size:** ~45

**Files:**
- Modify: `modules/nixos/core/optimize.nix`
- Modify: `modules/nixos/desktop/base.nix`
- Create: `modules/nixos/core/claude-code.nix`
- Modify: `modules/nixos/desktop/ai.nix`
- Modify: `hosts/deadT3/config.nix`
- Modify: `hosts/deadPc/config.nix`
- Modify: `hosts/deadConvertible/config.nix`
- Modify: `docs/decisions.md`

- [ ] **Step 1:** `experimental-features` stays only in `core/defaults.nix` (every host imports it). Today `nix.conf`
  lists it 3× (desktops) / 2× (deadPi, deadT3), measured.
- [ ] **Step 2:** Move the `claude-code-with-node` `symlinkJoin` (identical in `ai.nix` and `deadT3/config.nix`) to
  `core/claude-code.nix` as `environment.systemPackages = [claude-code]`, reading `inputs.llm-agents`. `ai.nix` keeps
  `agents` for t3code/codex/opencode2/ccstatusline. deadPc, deadConvertible, deadT3 import
  `outputs.nixosModules.core.claude-code` (all three already allow `llm-agents`). `docs/decisions.md` "AI" section:
  file reference becomes `core/claude-code.nix`.
- [ ] **Step 3:** `git add` the new file; `drvs.sh`. Expected: the four nixos drvs change; home and devShell lines
  identical; `nixosModules` gains `core.claude-code`. For each of the four, `nix-diff <baseline> <new>` shows only
  (a) `nix.conf`'s `experimental-features` losing the duplicates and (b) for deadPc/deadConvertible/deadT3 the order of
  `system-path`'s paths. The `claude-code-with-node` drv path itself is unchanged. Anything else → deviation.
- [ ] **Step 4:** `nix flake check --no-build` passes. Commit: `refactor: set experimental features and the claude
  wrapper in one place each`.

### Task 5: Revive the git hooks

**Does:** Makes the existing Conventional-Commits/format/secret hooks run again and keep running, and adds deadnix.
**Depends on:** Task 3
**Adds:** `.envrc`; hook `deadnix`
**Size:** ~20

**Files:**
- Create: `.envrc`
- Modify: `flake/modules/per-system.nix`
- Modify: `CLAUDE.md`
- Modify: `docs/decisions.md`

- [ ] **Step 1:** Baseline: `.git/hooks/commit-msg <file with "bad message">` → exit 127 `prek: not found`
  (measured in Grounding).
- [ ] **Step 2:** `.envrc` = `use flake`. Add `deadnix.enable = true;` to the `hooks` set in `per-system.nix`.
- [ ] **Step 3:** `git add .envrc`; `direnv allow`; enter the dir (or `direnv exec . true`). The shellHook reinstalls
  `.git/hooks/*` pointing at a live prek path; `nix-store --gc --print-roots | grep nix-configuration/.direnv` shows
  the root that keeps it alive.
- [ ] **Step 4:** Outside the dev shell (`env -i PATH=/usr/bin:/bin`): `commit-msg` with `bad message` → non-zero,
  convco error; with `chore: test` → exit 0.
- [ ] **Step 5:** `prek run --all-files` (from the dev shell) passes without modifying files. If a hook rewrites a
  tracked file, show the diff: whitespace/EOF fixes in docs are fine; any change under `modules/`, `hosts/`, `pkgs/`
  must keep `drvs.sh` at Task 4's output, else deviation.
- [ ] **Step 6:** `drvs.sh`: only the `devShell` line differs from Task 4's output.
- [ ] **Step 7:** `CLAUDE.md` Commands: hooks come from `.envrc` (`direnv allow` once) and include deadnix.
  `docs/decisions.md`: one paragraph: hooks exec a store path, so the nix-direnv GC root is what keeps them working
  after garbage collection.
- [ ] **Step 8:** Commit (through the hooks, no `--no-verify`): `build: run git hooks from direnv and add deadnix`.

### Task 6: Drop superseded planning docs

**Does:** Deletes `docs/superpowers/`, which `docs/README.md` already marks "not current truth"; git history keeps it.
**Depends on:** Task 5
**Adds:** nothing new
**Size:** ~12010

**Files:**
- Delete: `docs/superpowers/`
- Modify: `docs/README.md`

- [ ] **Step 1:** `git rm -r docs/superpowers`; remove its line from `docs/README.md`.
- [ ] **Step 2:** `rg -n "docs/superpowers"` outside `docs/features/` → no hits. `drvs.sh` equals Task 5's output.
- [ ] **Step 3:** Commit: `docs: remove superseded design and plan artifacts`.

### Task 7: Prune merged branches and the stale worktree

**Does:** Removes local branches already merged into main and the clean `nix-secrets-manager` worktree, each only
after the user confirms it.
**Depends on:** Task 6
**Adds:** nothing new
**Size:** ~0

**Files:**
- (none; git refs and `.worktrees/` only)

- [ ] **Step 1:** List, for confirmation one by one: `git branch -d` for `feat/claude-science-self-contained`,
  `feat/deadT3`, `feat/podman-migration`, `feat/test-project-with-django` (all in `git branch --merged main`, measured);
  `git worktree remove .worktrees/nix-secrets-manager` (clean; its branch, 1 commit ahead of main, is kept).
  `feat/nix-secrets` (5 unmerged commits) is not touched.
- [ ] **Step 2:** Run only the confirmed ones; `git branch`, `git worktree list` show the result.
