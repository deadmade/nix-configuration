---
flow: feature
phase: done
now: Done: merged locally into main (merge commit; main had gained 17132f3, docs only). Switch deadPc with nixos-rebuild boot + reboot.
---

# Home Manager as NixOS module: flow

## Request

Hey, lets merge nix and home-manager to one output. This seperation gives me no benefit and always fucks me in the ass!

Follow-up (why): "so essentialy as far as I understand is there are two options. Having seperate outputs for nix and one for homemanager or combining them to have one. The split always fucks me and gives me nothing, so I would like to have the second option"

## Artifacts

- Prior art: [prior-art.md](prior-art.md)

- Spec: [spec.md](spec.md)
- Plan: [plan.md](plan.md)
- ADRs:
- Glossary:

## Gates

- Gate 1, spec approved: 2026-12-08. Reopened 2026-12-08: criterion 3 (accepted home-file differences) and Migration (rollback, deadConvertible) changed by plan review; approved again 2026-12-08 with Gate 2.
- Gate 2, plan approved: 2026-12-08, execution: native
- Gate 3, review-code: report: 2026-12-08 (picks 1, 2; both fixed, fix check PASS)

## Skipped

## Grounding

From one Explore agent (code read, not evaluated; HM 26.11 / Stylix sources read from the store, revs unconfirmed):

- Wiring: `flake/modules/hosts.nix` (specialArgs = `flake/lib/host-args.nix`), `flake/modules/home.nix` (homeManagerConfiguration, extraSpecialArgs, `enableHome` filter). `homeModule`/`enableHome` read only in `home.nix`. HM NixOS module does not inherit NixOS specialArgs, so `home-manager.extraSpecialArgs = hostArgs hostConfig` is needed (host `home.nix` uses `outputs` in `imports`).
- pkgs: `modules/home-manager/core/nixConfig.nix` sets all four overlays + allowUnfree; NixOS `modules/nixos/core/defaults.nix` sets only `unstable-packages` + `modifications` (imported by all 5 hosts). With `useGlobalPkgs`, HM asserts `nixpkgs.overlays/config` unset → nixConfig.nix must go and `additions` must reach NixOS pkgs (helium, lumo, ai-usagebar). Nothing in modules reads `pkgs.inputs.*`; only check scripts.
- Stylix: HM module imported by hand in `modules/home-manager/core/stylix.nix:7`; NixOS stylix `autoImport` would add a second copy once HM NixOS module is loaded → likely read-only-option clash (inferred). `followSystem` copies fonts/cursor/image/scheme, not `targets.*`.
- Flake-input HM modules (stylix, nix-index-database, noctalia) only need `inputs` as specialArg. `rider.nix` imported by no host (inferred dead).
- Standalone-only bits: `homeConfig.nix` username/homeDirectory/`programs.home-manager.enable`, `home-manager` package in `modules/nixos/desktop/packages.nix:13`, `nhs`/`nhsf` aliases.
- Docs/scripts referencing `homeConfigurations`: CLAUDE.md, README.md, docs/architecture.md, docs/install-from-iso.md, docs/decisions.md, `docs/features/{refactor-nix-configuration/drvs.sh, hyprland-reload-resize/check.sh, low-severity-cleanup/check.sh, deadconvertible-laptop/check.sh, session-environment/findings.sh}`.
- HM-free hosts (deadPi, deadMon, deadT3) must stay HM-free: gate on `enableHome`.
- No GLOSSARY.md, no docs/adr/.

## Prior art

[prior-art.md](prior-art.md). Approaches: A builder wiring (ryan4yin), B shared NixOS module + per-host `home-manager.users` (Misterio77, EmergentMind), C both outputs (ez-configs; rejected by the goal). Key constraints: `useGlobalPkgs` makes HM `nixpkgs.*` an error since 26.11; Stylix `autoImport` + `followSystem` (targets not copied, except qt.platform); collisions need `backupFileExtension`; standalone `home-manager-*-link` generations stay until removed by hand.
Source check: 33 confirmed, 3 not supported or mis-cited (fixed), 0 couldn't open; 2 overstated inferences fixed.

## Findings

## Options

### How Home Manager joins the system build

Picked: B, a normal NixOS module `modules/nixos/core/home-manager.nix` that deadPc and deadConvertible import by name, with `useGlobalPkgs` (all overlays on the NixOS side) and Stylix inherited from NixOS.

- A, wiring in `flake/modules/hosts.nix` driven by `homeModule` in hosts.nix: rejected, keeps HM glue in flake code.
- Lite, A without `useGlobalPkgs`: rejected, keeps the split package set and a second nixpkgs eval.
- C, both outputs: rejected, contradicts the goal.
- Recommendation was B.

## Plan review

### Round 1 (2026-12-08): correctness (opus), fit (sonnet), simpler (fable), naming (sonnet)

No blocking findings; none dropped. Correctness and fit both built a scratch copy with Task 2 applied (measured).

- F1 should-fix (correctness 2, fit 1, simpler 2, naming 1): `home-files` drv will differ at Task 2 for known reasons: HM fontconfig turns on (useUserPackages + NixOS fontconfig), locale archive = NixOS trimmed `i18n.glibcLocales`, session paths move to `/etc/profiles/per-user/deadmade`, `home-manager` pkg gone. Hyprland/GTK/Stylix outputs byte-identical. Baseline rewrite in Task 3 makes the line meaningless.
- F2 should-fix (correctness 4): first activation with useUserPackages removes `home-manager-path` from the user profile; booting a pre-change generation on deadPc then has no Hyprland/noctalia. Undocumented.
- F3 should-fix (correctness 1, simpler 1): `nix eval .#homeConfigurations` hangs >5 min on base and any error counts as PASS; check.sh must turn eval errors into FAIL lines; three of five line types duplicate drvs.sh or pin constants.
- F4 should-fix (fit 2): `session-environment/findings.sh` F1 already fails on base (stale since cd20ea9); Review Focus 5 claims coverage it lacks.
- F5 should-fix (correctness 5, fit 3): Task 5 Step 7 grep `homeModule` matches `homeModules`, can never return no hits.
- F6 should-fix (fit 4): deadConvertible disko pre-switch check refuses `nos` until the reinstall; status unknown.
- F7 should-fix (fit 5): `docs/install-from-iso.md:10` refers to step 7; install now builds HM in `nixos-install`.
- Consider: baseline drvs can be GC'd (add roots); worktree needs `direnv allow`; pre-step commit also carries the ladybird line; dotfile-change workflow on deadPc undocumented; overlays could stay HM-only (measured: HM-free drvs unchanged anyway); Task 2 Step 1 no-op; naming: full check.sh paths, Task 4 heading, "Stylix's NixOS module", avoid "merge".

Decisions (owner, 2026-12-08): apply all recommendations; deadConvertible not yet reinstalled (gets Home Manager with the reinstall). F1 changes spec criterion 3 and Migration (reopens Gate 1 for those items; recorded on the Gate 1 line).

Fix check 1 (sonnet): PASS F1, F2, F5, F6, F7; FAIL F3 (pruning half), F4 (Review Focus 5 overclaimed); new N1 (fontconfig allowlist must name the directory), N2 (Stylix values in session files not compared), N3 (`step 7` token matched nothing), N4 (nh clean runs on a timer), N5 (whole-file .zshrc allowlist; flow.md is the coordinator's), N6 (install doc pointed at a missing step). All edited.
Fix check 2 (sonnet): PASS F3, N1, N3, N4, N5, N6; normalisation measured to make base and new session files equal. FAIL F4/N2 again (hm-session-vars.sh, fontconfig default fonts and dconf not compared) → second attempt goes to the owner at Gate 2: check.sh now also compares `hm-session-vars.sh` normalised, `dconf.settings` against `baseline-dconf-<h>.json`, and checks the fontconfig names the theme fonts; Review Focus 5 names what stays uncaught. N4 follow-up: recovery also names `nh home switch` from a pre-change checkout.
No fresh-eyes round: no change to task order, modules or libraries.

## Tasks

Pre-step: owner's pending work committed on main as 7e51519; main then gained a3cac3b (another session merged deadconvertible-hardening); branch `home-manager-nixos-module` cut from a3cac3b in `.claude/worktrees/home-manager-nixos-module`.

- Task 1: base a3cac3b, untracked at start: flow.md, plan.md, prior-art.md, spec.md (run folder); files clean (size 74 of ~75). check.sh on base: 3 PASS (HM-free toplevels), 9 FAIL as expected, exit 1. Commit 5017211.
- Task 2: base 5017211, untracked at start: run folder only; files clean (11 files, size 113 of ~70, under 2x; adds: `modules/nixos/core/home-manager.nix` only). check.sh 12/12 PASS; raw `diff -rq` on deadPc showed exactly the 4 accepted paths (fontconfig dir with `10-hm-fonts.conf`, `52-hm-default-fonts.conf`; `.zshenv`, `.zprofile`, `10-home-manager.conf`); `nix flake check` all checks passed; deadPc + deadConvertible toplevels built. Commit 4e43386.
- Task 3: base 4e43386; files clean (4 files, size 10 of ~15). check.sh failed only on `.zshrc` for both hosts; `diff` showed exactly the `nhs`/`nhsf` alias lines removed; check.sh now compares `.zshrc` with those two lines dropped from the base side; 12/12 PASS; HM `home.username` = deadmade, `homeDirectory` = /home/deadmade; flake check passed. Commit e814b29.
- Task 4: base e814b29; files clean (3 files, size 9 of ~10). findings.sh F1/F2/F3 PASS; drvs.sh no FAIL; hyprland-reload-resize/check.sh 8/8 PASS. Commit 66509a9.
- Task 5: base 66509a9; files clean (7 files, size 59 of ~60). Stale-reference grep: 4 hits, all deliberate (see Rulings). Commit 3756ad9.
- Final whole-branch review (fable): ready with fixes; Critical none; Important 1 → deviation → Task 6; Minors 1, 3, 4 parked; Minor 2 (packages/activation/session vars not in check.sh) compared by hand by the reviewer, only expected differences — deferred. Measured by the reviewer: check.sh 12/12, flake check, both toplevels, hyprland 8/8, findings.sh, drvs.sh; `nixpkgs.*` in an HM module fails evaluation; check.sh bites (cursor size, followSystem off, HM-free overlay change).
- Task 6: base 3756ad9; files clean (1 file, size 2 of ~2). deadconvertible-hardening/check.sh: exit 0, 40 PASS, no FAIL. Commit 69a06ba.

## Rulings

- 2026-12-08, Task 1: amended the Task 1 commit to carry check.sh's executable bit (chmod ran after staging) — same content, mode only — none.
- 2026-12-08, Task 1: baselines recorded on a3cac3b, which includes the concurrently merged deadconvertible-hardening — the branch is cut from it, so it is the honest base — if wrong, HM-free toplevel lines would compare against a commit the branch doesn't contain; it does.
- 2026-12-08, Task 3: `.zshrc` compared with the two `nhs`/`nhsf` alias lines dropped from the base side (owner-approved plan Step 4) — measured diff was exactly those lines — a later alias change would still FAIL, as intended.
- 2026-12-08, Task 5: the Step 7 grep's remaining hits (`CLAUDE.md:12`, `docs/architecture.md:11`, `docs/decisions.md:90,96`) are deliberate statements that `homeConfigurations` is gone and how to migrate (`nh home switch` from a pre-change checkout), not stale references — kept — a reader skimming might misread them as live commands; the text says otherwise.
- 2026-12-08, Task 5: CLAUDE.md and decisions.md name both nix-mineral hosts (deadPc, deadConvertible) for boot + reboot, because the concurrently merged deadconvertible-hardening made deadConvertible a nix-mineral host — follows the base, not the plan's deadPc-only wording — none.
- 2026-12-08, execution: progress kept in flow.md's Tasks section, not an SDD workspace ledger under `.superpowers/sdd/` — flow.md is what Decide reads — none.

## Parking lot

- `docs/decisions.md` `#home-manager`: with `useUserPackages` the user profile is filtered by `environment.pathsToLink`, so `share/` entries like the Stylix KDE colour scheme, ghostty's nautilus extension and vim runtime files are no longer on `XDG_DATA_DIRS` (final review Minor 1; nothing found broken). Document it, or add `pathsToLink`.
- `docs/features/home-manager-nixos-module/check.sh`: header should say it is a one-shot migration check tied to this machine's `~/.cache` roots (final review Minor 3); `dconf.settings` evaluated twice (Minor 4).
- `.gitignore`: `.claude/worktrees/` is not ignored, so the main checkout shows `?? .claude/` while this worktree exists (using-git-worktrees wants it ignored).

## Deviations

### deadconvertible-hardening/check.sh still reads homeConfigurations

Status: decided 2026-12-08: A, fixed as Task 6

Final review (fable, Important): `docs/features/deadconvertible-hardening/check.sh:108` reads `homeConfigurations` and now exits 1 ("does not provide attribute"). `docs/decisions.md` `#deadconvertible-hardening` names it as that section's live check. It arrived with the concurrent merge a3cac3b, after the spec listed the three live scripts, so no task lists it (deviation class 4: a file no task lists).

- A (recommended): one-line path change to `.#nixosConfigurations.deadConvertible.config.home-manager.users.deadmade`, as a new Task 6; the reviewer measured 40 PASS lines with exactly that substitution.
- B: leave it broken and park it.

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| One output and one switch per host; `homeConfigurations` gone (spec Goal, Design 1-3) | Task 2 | `modules/nixos/core/home-manager.nix:11`, `hosts/deadPc/config.nix:41`, `hosts/deadConvertible/config.nix:41` | `check.sh` "homeConfigurations is gone"; `nix flake check`; both toplevels built |
| HM-free hosts stay HM-free and unchanged (Design 2, criterion 2) | Task 2 | `hosts/hosts.nix` (no `enableHome`), `modules/nixos/core/defaults.nix:3` | `check.sh` "<h> toplevel unchanged" ×3 |
| One package set, all overlays in NixOS (Design 4) | Task 2 | `modules/nixos/core/defaults.nix:3`, `modules/nixos/core/home-manager.nix:13` | `nix flake check` (useGlobalPkgs assertion); `check.sh` home-files lines |
| Stylix once, HM inherits (Design 5) | Task 2 | `modules/home-manager/core/stylix.nix:2` | `check.sh` home files, session variables, dconf, fontconfig lines |
| Home files equal except accepted differences (criterion 3) | Task 1, 2, 3 | `docs/features/home-manager-nixos-module/check.sh:22` | `check.sh` 12/12 PASS |
| Standalone leftovers removed (Design 6) | Task 3 | `modules/home-manager/core/homeConfig.nix:2`, `modules/home-manager/core/aliases.nix:3`, `modules/nixos/desktop/packages.nix` | `check.sh` `.zshrc` compare; eval `home.username`/`homeDirectory` |
| Live checks read the new paths (Design 7, criterion 4) | Task 4, 6 | `docs/features/hyprland-reload-resize/check.sh:8`, `docs/features/session-environment/findings.sh:10`, `docs/features/deadconvertible-hardening/check.sh:108`, `docs/features/refactor-nix-configuration/drvs.sh` | hyprland check 8/8; findings.sh 3/3; hardening check 40 PASS; drvs.sh no FAIL |
| Docs describe one output, why and migration (Design 7, Migration) | Task 5 | `docs/decisions.md:86`, `CLAUDE.md:12`, `docs/architecture.md:11` | stale-reference `rg` (deliberate hits only) |

## Review

/review-code (inline, Phases 1-6): verdict ready, 0 fix before merge, 2 worth doing (low); 5 dropped, 7 settled by recorded decisions. Audit: [docs/audits/2026-12-08-review-home-manager-nixos-module.md](../../audits/2026-12-08-review-home-manager-nixos-module.md).

## Learned

- `CLAUDE.md` Checks, "Host-config regression check" bullet: test a flake output's presence with `nix eval --impure --expr '(builtins.getFlake (toString ./.)).outputs ? <name>'` (about 1 s), not `nix eval .#<name>` (evaluates the whole value; hung >5 min here).
- Memory `enterworktree-base-is-origin`: `EnterWorktree` by name branches from origin/main and misses local commits; cut with `git worktree add -b` and enter by `path`.
- Already covered, not re-saved: the worktree command guard (memory `dcg-blocks-branch-delete`), `python3` via `nix shell` (memory `shell-functions-not-in-bash-scripts`).

## Run verdict

Ship (owner, 2026-12-08). Decisions: rulings, Task 6 deviation confirmed; Parking lot items stay parked. Checks on the final tree (measured): flake check, check.sh 12/12, drvs.sh no FAIL, hyprland 8/8, findings.sh 3/3, deadconvertible-hardening 40/40, deadpi-hardening 17/17, fmt clean. Skipped: built-in code-review (untracked files), pstack interrogate (declined). Not checked: a real `nos`/boot on either machine, first boot after an ISO install. Branch: merge locally into main.
