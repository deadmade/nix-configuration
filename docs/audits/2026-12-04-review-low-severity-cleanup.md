# Review: low-severity-cleanup

branch: fix/low-severity-cleanup ← main (7ef156d), 9 files, +12 −20 uncommitted + 2 untracked (`docs/features/low-severity-cleanup/{check.sh,flow.md}`). Intent: `docs/features/low-severity-cleanup/flow.md` (Findings, `Picked:` lines). Execution ran natively.

Checks (latest run, HEAD 7ef156d, tree = the 9 modified files + run folder): `check.sh` 10 × PASS; `drvs.sh` vs baseline — only deadPc, deadConvertible, home@deadPc, home@deadConvertible changed; `nix flake check --no-build` passed; `nix fmt -- --check modules overlays` clean.

Lenses: two combined agents (opus: correctness [neutral ponytail brief; built-in code-review needs a committed tree], security, risk, lean; sonnet: docs + instruction files, tests, naming-pattern). Verified by one fresh agent.

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1   | med | `docs/features/low-severity-cleanup/check.sh:21-23` | A failed `nix eval` prints none of the seven eval lines and no FAIL: `jq` exits 0 on empty input, no `pipefail`, stderr discarded. | confirmed: `nix eval --expr 'throw "x"' 2>/dev/null \| jq … \|\| echo "FAIL eval"` prints nothing, rc 0; `check.sh` in an empty dir printed only three PASS lines | capture the eval (`if out=$(nix eval … 2>&1)`), else print `FAIL eval: <last line>` | fix before merge |
| 2   | low | `check.sh:25-30` | F3-overlay-no-system-warning prints PASS when its eval fails; F5/F6 print PASS when grep exits 2 (file missing). | confirmed: empty-dir run printed `PASS F3-overlay-no-system-warning`, `PASS F5…`, `PASS F6…` | PASS only on eval exit 0 and no warning; PASS for F5/F6 only on grep status 1 | fix before merge |
| 3   | low | `docs/features/ssh-keys-secrets/flow.md:104` | Still says "Q2, Q10 and Q12 void" after the diff removed Q12's definition from line 100. | confirmed: `rg Q12 docs/features/ssh-keys-secrets/` → only line 104 | "Q2 and Q10 void" | fix before merge |
| 4   | low | `check.sh:13` | F2 doesn't assert `RestartSec`, whose stated reason is the 100 ms respawn loop under `startLimitIntervalSec = 0`; deleting it still passes. | confirmed: eval `{RestartSec = 1; startLimitIntervalSec = 0;}`, `DefaultRestartUSec=100ms` | add `&& logiops.serviceConfig.RestartSec == 1` | worth doing |
| 5   | low | `CLAUDE.md:30`, `docs/architecture.md:41` | Pre-existing: present `pkgs.inputs.<flake>` and `additions` without saying NixOS doesn't apply them. | confirmed: eval `nixos_has_inputs = false`, `hm_has_inputs = true`; `defaults.nix:3-6` vs `nixConfig.nix:3` | scope them "Home Manager only" | worth doing |
| 6   | low | `hosts/deadPc/config.nix:83` | `nvidia-container-toolkit.enable` is now explained nowhere (the deleted Ebook2audiobook section was its only prose). | confirmed: rg finds no other mention or `nvidia.com/gpu` user | decide: drop the setting or add a line to `#nvidia` (already parked) | worth doing |

Dropped: 1 (naming `F4a-grub-fontSize`: it is the literal option name, no failure follows), plus half of #5 (architecture.md:37 is still accurate).

- Gate 2, review-code: report: 2026-12-04

Picks: 1, 2, 3, 4, 5

Fixed 2026-12-04: 1 (empty dir → `FAIL eval: …`; throwing module → `FAIL eval: error: boom-test`)
Fixed 2026-12-04: 2 (empty dir → `FAIL …: <error>` / `cannot read`, no PASS)
Fixed 2026-12-04: 3 (`rg Q12 docs/features/ssh-keys-secrets/` → no hits)
Fixed 2026-12-04: 4 (copy without `RestartSec = 1;` → `FAIL F2-logiops`)
Fixed 2026-12-04: 5 (all 7 configs evaluated: `pkgs.inputs`/`pkgs/` packages only in the two Home Manager configs)

Fix check (fresh sonnet agent): all five fixed, none introduces a new problem; current tree 10 × PASS, original-base files 10 × FAIL with no `FAIL eval`.

## Tasks

- Fix 1, Fix 2, Fix 4: base 0eecf9e; untracked at start: run folder + this audit file; Files `docs/features/low-severity-cleanup/check.sh` — files clean
- Fix 3: base 0eecf9e; Files `docs/features/ssh-keys-secrets/flow.md` — files clean
- Fix 5: base 0eecf9e; Files `CLAUDE.md`, `docs/architecture.md` — files clean

## Rulings

## Parking lot

- `docs/features/low-severity-cleanup/check.sh`: exits 0 even when it prints FAIL lines (same convention as `drvs.sh`); only the printed lines show a failure.

## Deviations

## Skipped

- naming-domain, naming-meaning: no glossary/spec, no names added in source or tests.
- Built-in `code-review` for correctness: the tree has uncommitted work; the neutral brief ran instead.

## Run verdict
