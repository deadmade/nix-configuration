---
flow: refactor
phase: done
now: Done: kept on refactor-nix-configuration.
---

# Nix configuration cleanup: flow

## Request

Hey, is there  good and easy way to clean up my complete configuration? Goal wold be to make it leaner, easier to manage, add conventional commits and other githooks back to it etc

## Artifacts

- Baseline derivations: see **Grounding**.
- Plan: [plan.md](plan.md)

## Gates

- Gate 1, plan approved: 2026-12-01, execution: native
- Gate 2, review-code: report approved 2026-12-01 (picks 1, 2, 3, 4, 5, 9, 10)

## Skipped

- pstack `interrogate`: offered, declined by the user. Accepted 2026-12-01.
- Real builds, aarch64 eval, deploys, a real `nh clean`: not run. Accepted 2026-12-01.
- Task 7 `git branch -d` ×4: blocked by the dcg guard, handed to the user. Accepted 2026-12-01.

## Grounding

**Suite.** The repo has no tests; the behaviour check is evaluation. "Behaviour unchanged" = every host and home
configuration evaluates to the same `.drv` path (identical derivation ⇒ identical system). Measured 2026-12-01 on
`72664b8` **plus the uncommitted working tree** (26.11 bump, dropped deadWsl/deadServer/deadRetro, nixsecauditor,
solaar, element, forgejo-cli):

| output | drv |
| --- | --- |
| deadPc | `bvzl4raiv63n9man1jnbl0sx3rzg03r7-nixos-system-deadPc-26.11.20261130.8ffbc60.drv` |
| deadConvertible | `1dvy554g0ign9iwxwz6ga44rkrh18fs8-nixos-system-deadConvertible-26.11.20261130.8ffbc60.drv` |
| deadPi | `r95x7rabn6xryx8pgdmagk9483d142l5-nixos-system-deadpi-sd-card-26.11.20261130.8ffbc60.drv` |
| deadT3 | `lbng41mkcj2h0hhwdkdk22xk5fv10082-nixos-system-deadT3-26.11.20261130.8ffbc60.drv` |
| home@deadPc | `hsdiqx5x2nsiv9ghz5azz5ylwgp9l87j-home-manager-generation.drv` |
| home@deadConvertible | `wvkphcyp80nphx3nnibs411z7lc3ifkk-home-manager-generation.drv` |
| devShell (x86_64) | `hpc66684h57asyc6xn0q6yqd4xy9xjwa-nix-shell.drv` |

`nix flake check --no-build`: passed (only the expected unknown-output warnings).

**Git hooks (measured).** `flake/modules/per-system.nix` still configures alejandra, convco, merge-conflict,
large-file, end-of-file-fixer, trufflehog via cachix/git-hooks (prek). The installed `.git/hooks/*` point at
`/nix/store/ri1dl37…-prek-0.3.11`, which has been garbage-collected, and `prek` is not on PATH outside `nix develop`:
`.git/hooks/commit-msg` exits 127 (`prek: not found`). No `.envrc`, so the dev shell (and hook reinstall) only happens
on a manual `nix develop`. HM `coding.direnv` (nix-direnv) is already on deadPc and deadConvertible.

**Dead code (verified by grep / deadnix / statix).**

- Modules imported by no host: `nixosModules.gaming.{gamescope,steam}`, `nixosModules.virtualization.vmware`,
  `homeManagerModules.gaming`, `homeManagerModules.flatpak` (only user of input `nix-flatpak`).
- `modules/nixos/desktop/jetbrains.nix` evaluates to an empty `systemPackages`; its `plugins`/`pycharm` bindings are
  unused (only user of input `nix-jetbrains-plugins`).
- deadnix: unused args in `hosts/deadConvertible/hardware-configuration.nix:7`, `hosts/deadPc/home.nix:3,5`,
  `modules/nixos/core/security.nix:1`, `modules/nixos/core/grub2-bootloader.nix:2`,
  `modules/home-manager/terminal/fastfetch.nix:3`, `modules/home-manager/windowManager/hyprland/config.nix:3`.
- `experimental-features` set three times (`core/defaults.nix`, `core/optimize.nix`, `desktop/base.nix`);
  `inputs.home-manager.nixosModules.home-manager` imported in `core/packages.nix` and `desktop/packages.nix` although
  home configs are standalone (no `home-manager.users` anywhere); empty lists in `core/user.nix`,
  `core/security.nix`, `desktop/bluetooth.nix`, `core/homeConfig.nix`, `core/nixConfig.nix`.
- `systems` listed twice in `flake/modules/constants.nix`.
- The `claude-code-with-node` wrapper is duplicated in `modules/nixos/desktop/ai.nix` and `hosts/deadT3/config.nix`.
- statix: 30-odd `repeated_keys` (style only), one `empty_list_concat`, one `manual_inherit_from`, one `empty_pattern`.

**Thin coverage.** The drv check covers every host and home output. Not covered: the exported
`nixosModules`/`homeManagerModules` attrsets (deleting a module removes an export, intended), `deploy.nodes`,
aarch64 devShell, and the hooks themselves (checked by running them, not by eval).

## Findings

## Options

### Base

Picked: carry the uncommitted work into the branch (user, 2026-12-01). Plan Task 1 commits it as the branch's first
commit, so the cleanup commits stay separate.

### Scope

Picked: revive git hooks, delete unused modules, derivation-identical tidy, repo housekeeping (user, 2026-12-01).
Host layer: keep flat import lists, no shared workstation list. Hooks: deadnix only, no statix.

### Shape

- Delete modules no host imports (gaming ×2, vmware, hm gaming, hm flatpak, no-op jetbrains) and the inputs only they
  use (`nix-flatpak`, `nix-jetbrains-plugins`).
- In place: drop unused args, empty lists, the unused `systems` module arg, the unused home-manager NixOS module.
- `experimental-features` set once (`core/defaults.nix`); `claude-code-with-node` defined once
  (`core/claude-code.nix`, imported by deadPc, deadConvertible, deadT3).
- `.envrc` + nix-direnv keeps the prek hooks alive; deadnix joins the hook set.
- `docs/superpowers/` deleted; merged branches and the clean `nix-secrets-manager` worktree pruned on confirmation.

No seam lines: no cross-cutting concern is added.

### Size

Picked: local (user, Gate 1, 2026-12-01).

Recommended: **local**. Deletions and in-place edits; no module boundary or host-wiring changes (the one new module
replaces two copies). Plan review is for restructurings, so it does not run.

## Plan review

Not run: local size.

## Tasks

Untracked at every task start: `.serena/`, this run's `flow.md`, `plan.md` (left out of every check).

- Task 1: base 72664b8, files clean (size 2 files, harness + baseline; base commit 286a378 is the carried user work)
- Task 2: base 4528097, files clean (size 236 of ~170)
- Task 3: base 9d5d4c8, deviation (file: `docs/architecture.md`), see Deviations; otherwise files clean (size 84 of ~60)
- Task 4: base 2cc8ba9, files clean (size 47 of ~45)
- Task 5: base 61de421, files clean (size 6 of ~20)
- Task 6: base 9443d70, deviation (file: `README.md`), see Deviations; otherwise files clean
- Task 7: no files; worktree removed, `git branch -d` ×4 blocked by the user's dcg guard and handed to the user

Ledger: `.superpowers/sdd/plan/progress.md`. Equality evidence per task: `drvs.sh` output vs the previous task's,
`leafdiff` for Task 4 (nix.conf: only `experimental-features` deduped; desktop `system-path`: same 459 / 433 package
paths, order only, other attrs identical; deadPi/deadT3 `system-path` identical; `claude-code-with-node` drv
unchanged).

## Rulings

- 2026-12-01, Task 1: the base commit ran through `nix develop`, whose hooks reformatted the user's
  `modules/home-manager/core/git.nix` with alejandra before committing — the repo's own formatter rule — the user's
  file differs in whitespace from what they wrote. Confirmed 2026-12-01.
- 2026-12-01, Task 1: `drvs.sh` unwraps flake-parts' `{_class,_file,imports}` wrapper to list registry names — the
  exported attrset is wrapped by flake-parts — a wrong unwrap would hide a removed export (checked: names match the
  files on disk). Confirmed 2026-12-01.
- 2026-12-01, Task 4: verified the nix.conf/system-path change with a scratch `leafdiff.sh` (not committed) instead of
  raw `nix-diff`, whose output hides structured-attrs contents — an unseen attribute change would slip by (checked:
  "other attrs identical"). Confirmed 2026-12-01.
- 2026-12-01, Task 5: hook check outside the shell used `PATH=/run/current-system/sw/bin`, not `/usr/bin:/bin` — NixOS
  has no coreutils there, and git runs hooks with the system PATH — none. Confirmed 2026-12-01.
- 2026-12-01, Finish: /review-code serves as executing-plans' final whole-branch review, not a second one — two
  independent whole-branch reviews of a drv-verified diff duplicate cost — one fresh read fewer. Confirmed 2026-12-01.

## Parking lot

- `modules/nixos/desktop/packages.nix`: `programs.nh.flake = "/home/deadmade/nix-configuration"` but the repo lives
  at `~/projects/nix-configuration` (behaviour change, not a refactor). — done: points at `~/projects/nix-configuration`
- `flake.nix`: `gitluxe.url = "git+file:///home/deadmade/projects/gitluxe"` only evaluates on this machine. — done: `git+ssh://git@github.com/deadmade/gitluxe` (private repo), locked to the same rev
- `hosts/*/home.nix`: per-host `updateNix` alias duplicates `nosf`/`nhsf`. — done: removed (only deadConvertible had it)
- No CI workflow in the repo (remote still has dependabot branches for GitHub Actions). — won't do: workflows were removed on purpose in cf506f5; the two `origin/dependabot/*` branches are stale
- `hosts/deadPc/config.nix:73-87`: rtkit/pipewire/user/autoLogin repeat module settings (review #6, not picked). — done: deleted; extraGroups now `["networkmanager","wheel","dialout"]`
- `modules/home-manager/core/nixConfig.nix:12`: HM `nix` block repeats system settings (review #7, not picked). — done: `nix` block deleted; HM no longer writes `~/.config/nix/nix.conf`
- `hosts/deadT3/config.nix:73`: `trusted-users = ["root"]` duplicates the default (review #8, not picked). — done: deleted
- `modules/nixos/desktop/ai.nix:7`: rename `t3code-desktop` → `t3code-desktop-with-node` (review #12, not picked). — done: renamed
- `hosts/deadPc/config.nix:123`: drop the NVIDIA 595.99.02 pin (26.11 ships 620.73.04) after a test boot. — done: pin removed, evaluates to 620.73.04 on 7.3.6; test boot pending (`nixos-rebuild boot`)
- `flake.nix`: stylix tracks `master`; switch to `release-26.11` once it exists. — still parked: upstream has no `release-26.11` yet (latest `release-26.05`, checked 2026-12-01)
- flows skill (`build-feature/scripts/glance.mjs`, `diagrams/scripts/*.mjs`): assume `node` on PATH; on this NixOS host
  they needed `nix shell nixpkgs#nodejs`. Fix through `writing-skills`. — follow-up
- flows skill (`diagrams/scripts/render.mjs`): the page uses `70vh`, which T3's `html_render` rejects, so the gate
  could only link the file. Fix through `writing-skills`. — follow-up

## Deviations

### Task 3: `docs/architecture.md` not on the Files list

Status: decided 2026-12-01: fix it (separate `docs:` commit 2cc8ba9). Confirmed 2026-12-01.

Removing the `systems` module argument left architecture.md:11 naming it.

### Task 6: `README.md` not on the Files list

Status: decided 2026-12-01: drop the clause in the Task 6 commit. Confirmed 2026-12-01.

README.md:11 still described `docs/superpowers/` after its deletion.

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| Delete unused modules and the inputs only they use | Task 2 | `flake.nix:38`, `hosts/hosts.nix:14` (lines removed) | `drvs.sh`: 7 drvs identical, registries lose only the deleted modules |
| Drop unused args, empty lists, `systems` arg, unused HM NixOS module | Task 3 | `modules/nixos/core/packages.nix:1`, `flake/lib/host-args.nix:1` | `drvs.sh` identical to Task 2; deadnix 0 |
| `experimental-features` once; claude wrapper once | Task 4 | `modules/nixos/core/defaults.nix:10`, `modules/nixos/core/claude-code.nix:1` | `leafdiff.sh`: nix.conf dedupe only; system-path order only |
| Hooks kept alive by nix-direnv; deadnix added | Task 5 | `.envrc:1`, `flake/modules/per-system.nix:11` | commit-msg outside shell: bad → 1, good → 0; `prek run --all-files` green |
| `docs/superpowers/` gone; merged branches and stale worktree pruned | Task 6, 7 | `docs/README.md:5` | `rg docs/superpowers` → none; `git worktree list` |
| Behaviour unchanged | all | — | `drvs.sh` green on base (`baseline.txt`) and on the branch (only Task 4/5's explained lines differ) |

## Review

Verdict: 1 to fix before merge (13 confirmed, 0 dropped). Audit:
[2026-12-01-review-refactor-nix-configuration.md](../../audits/2026-12-01-review-refactor-nix-configuration.md).
Picks 1, 2, 3, 4, 5, 9, 10 fixed (staged): `nh clean --keep-one`, worktree note, Nvidia/26.11 doc, neovim-toggle
clause, `flake-checker` no-op, `arion`. Fresh fix check: all PASS. Drvs: only the nh-clean unit on the desktops changed.

## Learned

- Solutions note: `docs/solutions/git-hooks-prek-not-found.md` (why hooks die and how to spot it).
- CLAUDE.md Commands: the drvPath refactor check, and that `nix derivation show` is needed to see inside a leaf.
- Memory: `dcg-blocks-branch-delete` (hand `git branch -d` to the user; redirect only to literal paths).
- Parked: two flows-skill fixes (node on PATH, vh units); see Parking lot.

## Run verdict

Worked as a whole: yes; clean: yes (user, 2026-12-01).
