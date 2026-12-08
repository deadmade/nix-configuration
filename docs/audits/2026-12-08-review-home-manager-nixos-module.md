# Review: home-manager-nixos-module

branch: home-manager-nixos-module ← main (merge-base a3cac3b), 30 files, +152 −117, 6 commits + untracked run records

Checks (latest run, commit 69a06ba, tree: only the untracked run folder): `nix flake check` passed; `docs/features/home-manager-nixos-module/check.sh` 12/12 PASS; `drvs.sh` no FAIL; `hyprland-reload-resize/check.sh` 8/8 PASS; `session-environment/findings.sh` 3/3 PASS; `deadconvertible-hardening/check.sh` 40 PASS; `deadpi-hardening/check.sh` no FAIL; `nix fmt -- --check .` clean.

Lenses: correctness + risk (opus, neutral brief: untracked run records rule out the built-in review), lean + spec (opus), tests (pr-test-analyzer), docs + CLAUDE.md audit (sonnet), naming domain/pattern/meaning (sonnet); combined per the owner's pick of 5 agents. Verifier: one fresh sonnet agent.

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1   | low | `docs/architecture.md:30`, `CLAUDE.md:20` | Says Home Manager is built inside "each" NixOS system / "every host's" toplevel contains it; only deadPc and deadConvertible import `core.home-manager`. | confirmed: `hosts/deadPc/config.nix:19`, `hosts/deadConvertible/config.nix:21` are the only importers; spec Design 2 | "inside the NixOS systems of hosts that import `core.home-manager` (deadPc, deadConvertible)"; CLAUDE.md "(on deadPc and deadConvertible it contains Home Manager)" | worth doing |
| 2   | low | `docs/features/home-manager-nixos-module/check.sh:12` | `session_vars` returns a file path, not variables. | plausible: `echo "…/etc/profile.d/hm-session-vars.sh"`; call site passes it to `norm` as a file | rename `session_vars_file` | worth doing |

Dropped: 5 (no concrete wrong-result case): `home-manager` in `baseInputs` for every host; time-bound decisions bullets; CLAUDE.md lacking the HM eval path; `baseline.txt` name; `dir`/`ev` names.

Settled: `flake/lib/theme.nix` has one importer, inline it — spec.md:25, spec.md:44, plan.md:35
Settled: `check.sh:58` evaluates dconf twice — flow.md Parking lot (Minor 4)
Settled: `backupFileExtension` not covered by check.sh — plan.md:63 (Review Focus 1), spec.md:37
Settled: nh-clean rollback note too pessimistic — spec.md:58, plan.md:198
Settled: label "session variables unchanged" hides normalisation — plan.md:94-96
Settled: `norm` also deletes lines — plan.md:94, flow.md:79
Settled: `base-home-files-*` vs `baseline-*` naming — plan.md:86-88

Picks: 1, 2 (Gate 3, review-code: report, 2026-12-08)
Fixed 2026-12-08: 1 (fix check PASS: both lines now name deadPc and deadConvertible)
Fixed 2026-12-08: 2 (fix check PASS; `bash -n` clean; check.sh re-run 12/12 PASS)

## Tasks

- Fix 1: base 69a06ba, untracked at start: run folder, this audit file; files clean (CLAUDE.md, docs/architecture.md; 2 lines).
- Fix 2: base 69a06ba; files clean (check.sh; 4 lines).

## Rulings

## Parking lot

## Deviations

## Skipped

- built-in `code-review` for the correctness lens: the tree has untracked run records, so the neutral brief ran.
- pstack `interrogate` (offered because execution was native): declined by the owner; the final whole-branch review (fable) had already run.

## Run verdict
