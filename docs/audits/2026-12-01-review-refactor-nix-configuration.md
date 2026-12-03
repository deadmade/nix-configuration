# Review: refactor-nix-configuration

branch: refactor-nix-configuration ← main (72664b8), 52 files (+228 −907, plus −12,003 in `docs/superpowers/`), 8 commits

Checks (latest run, b738801, tree clean apart from untracked `.serena/`, `flow.md`, `plan.md`):
`nix flake check --no-build` → passed; `prek run --all-files` → all 6 hooks passed; `drvs.sh` → home drvs identical
to baseline, 4 nixos drvs + devShell differ only as Task 4/5 explain.

Lenses: correctness + risk + security + lean (one opus agent); docs + naming (one sonnet agent); verifier (sonnet).
Correctness used the neutral brief (untracked run files, so the built-in review's scope didn't apply).

## Findings

| #  | severity | where | finding | evidence | fix (recommended) | bucket |
| -- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1  | high | `modules/nixos/desktop/packages.nix:26` | Weekly `nh clean all --keep-since 4d --keep 3` deletes the `.direnv` GC root once the flake is idle for 4 days; GC then frees prek and the hooks fail again with `prek: not found` until a shell re-enters the repo. `docs/decisions.md:158` claims the opposite. | confirmed: `nh clean user --dry --keep-since 1s --keep 3` lists `.direnv/flake-profile-…` as DEL; with `--keep-one` it is OK | add `--keep-one` to `clean.extraArgs` (changes the nh-clean unit on deadPc/deadConvertible) | fix before merge |
| 2  | medium | `CLAUDE.md:18` | Hooks are shared by worktrees but `.pre-commit-config.yaml` is a per-tree gitignored symlink; a worktree without the dev shell fails every commit (`config file not found`). Docs say "one-time `direnv allow`". | confirmed: scratch repo on the shared hooks, `git commit -m "feat: valid message"` → exit 1 | say `direnv allow` (or `nix develop`) once per checkout/worktree | worth doing |
| 3  | medium | `docs/decisions.md:86` | Nvidia note says nixpkgs 26.05 ships 595.71.05 and to drop the pin when nixpkgs catches up; on 26.11 stable is 620.73.04, so the 595.99.02 pin is now a downgrade. | confirmed: `nix eval …deadPc…nvidiaPackages.stable.version` → `620.73.04` | update the note now; dropping the pin is a follow-up needing a boot test | worth doing |
| 4  | medium | `docs/architecture.md:41` | Says "nixpkgs 26.05 is the default"; flake tracks `nixos-26.11`. | confirmed: `flake.nix:28` | drop the version number | worth doing |
| 5  | medium | `CLAUDE.md:33` | Says to keep the local `neovim-config` flake-input toggle; commit 286a378 (your carried work) removed it. | confirmed: `git show 286a378 -- flake.nix` | restore the commented toggle, or drop the clause if removed on purpose | worth doing |
| 6  | medium | `hosts/deadPc/config.nix:73` | rtkit/pipewire repeat `desktop/base.nix`; `users.users.deadmade` repeats `core/user.nix` (extraGroups evaluates with duplicates); `autoLogin` lines are defaults/unused. | confirmed: extraGroups → `["networkmanager","wheel","networkmanager","wheel","dialout"]` | delete lines 73–87 (changes deadPc's users JSON only) | worth doing |
| 7  | medium | `modules/home-manager/core/nixConfig.nix:12` | HM `nix` block repeats system nix settings on the only two HM hosts (both NixOS). | confirmed: system values equal | delete the `nix` block (changes both home drvs) | worth doing |
| 8  | low | `hosts/deadT3/config.nix:73` | `trusted-users = ["root"]` duplicates the default. | confirmed: evaluates to `["root","root"]` | delete the line (changes deadT3's nix.conf) | worth doing |
| 9  | low | `flake/modules/per-system.nix:12` | `flake-checker.enable = false;` is the default. | confirmed: git-hooks `hook.nix` default false | delete (drv-identical) | worth doing |
| 10 | low | `README.md:8` | Lists module domain `arion`, which doesn't exist. | confirmed: `ls modules/nixos` | drop `arion` | worth doing |
| 11 | low | `.envrc:1` | After one `direnv allow`, `cd` runs the devShell hook (`pkgs/helium/check.sh` from the tree), also on an untrusted checked-out branch. | confirmed: shellHook in `per-system.nix` | none; don't check out untrusted branches with direnv active | worth doing |
| 12 | low | `modules/nixos/desktop/ai.nix:7` | Local `t3code-desktop` shadows the stock attribute of the same name but is a node-augmented override. | confirmed: different drvs | rename `t3code-desktop-with-node` | worth doing |
| 13 | low | `docs/features/refactor-nix-configuration/drvs.sh` | Name undersells it (also prints module lists, deploy nodes); `baseline.txt` doesn't say of what. | confirmed: script output | `outputs.sh` / `outputs.baseline.txt` | worth doing |

Dropped: 0.

Gate 2, review-code: report approved 2026-12-01.
Picks: 1, 2, 3, 4, 5, 9, 10

Fixed 2026-12-01: 1, 2, 3, 4, 5, 9, 10 (fresh fix check: all PASS; drvs: only the nh-clean unit on deadPc/deadConvertible changed)

## Tasks

## Rulings

- 2026-12-01: lenses combined into two agents plus a verifier (user picked "3 agents"); correctness used the neutral
  brief because the tree had untracked run files. Confirmed 2026-12-01.

## Parking lot

## Deviations

## Skipped

- pstack `interrogate`: offered, declined (user picked "3 agents"). Accepted 2026-12-01.
- Real builds, aarch64 eval/build, deploys, a real `nh clean`: not run. Accepted 2026-12-01.

## Run verdict

Worked as a whole: yes; clean: yes (user, 2026-12-01; recorded in the run's flow.md).
