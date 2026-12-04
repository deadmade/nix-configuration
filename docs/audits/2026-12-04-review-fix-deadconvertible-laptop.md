# Review: fix/deadconvertible-laptop

branch: fix/deadconvertible-laptop ← main (7ef156d), 4 tracked files +102 −20 uncommitted, plus `docs/features/deadconvertible-laptop/check.sh`; called inline by /fix `deadconvertible-laptop`.

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1 | med | `docs/features/deadconvertible-laptop/check.sh:34-37` | The `$(A && echo; B && echo) \|\| …` block takes its status from the home eval only; a failing NixOS eval drops checks 1, 3 (libinput), 5, 6 and the script exits 0, with `2>/dev/null` hiding why. | confirmed: correctness lens ran a copy with the host renamed → only PASS lines, exit 0; verifier reproduced the shape (`false && echo; printf 'PASS x' && echo` → exit 0). | Run the two evals as `n=$(A) && h=$(B) \|\| { echo "FAIL eval"; exit 1; }`; keep stderr visible. | fix before merge |
| 2 | low | `docs/decisions.md:179` | Says `vars.ownerSshKey` is authorized on deadPi, deadT3 and deadMon; the diff adds deadConvertible (`hosts/deadConvertible/config.nix:79`), and the line claims to map which key reaches which host. | confirmed: quote at :179, grep finds the key at `hosts/deadConvertible/config.nix:79`. | Add deadConvertible to the list. | fix before merge |
| 3 | med | `hosts/deadConvertible/home.nix:80-159` | Until the saved `[lockscreen_widgets]` in `~/.local/state/noctalia/settings.toml` is deleted on the laptop, the saved `widget_order` drops the new backdrop/clock/date and the saved login box keeps session buttons; the step lives only in the run's flow.md. | confirmed in Noctalia source: `config_service.cpp:1576-1577` (arrays replace), `:365-388` (unlisted widgets dropped), `config_overrides.cpp:1200-1210` (save writes `widget_order`); not run on the laptop. | Carry the one-time deletion in the final handoff (and any PR body). | worth doing |
| 4 | low | `docs/decisions.md:55` | The moved sentence justifies distinct descriptions but not why a host's binds need their own heading (they would fall under shared `-- 13.`). | confirmed: deleted comment held that reason; no other source states it. | Append "(otherwise they fall under the shared block's last heading)". | worth doing |
| 5 | low | `docs/decisions.md:41` | "Lock still runs at 900s; monitors handle their own power-save" now reads as shared-wide; the laptop locks at 300 s and blanks at 360 s. | confirmed: `hosts/deadConvertible/home.nix:68-71` vs `:41`. | "On deadPc, lock still runs at 900s…". | worth doing |
| 6 | low | `modules/nixos/desktop/wayvnc.nix:7` | 5900 is open only on tailscale0 and no doc says so. | confirmed: eval → global `[22,7236,7250]`, `tailscale0` `[5900]`; no docs/*.md mentions wayvnc. | One clause on the deadConvertible Hosts line. | worth doing |
| 7 | low | `hosts/deadConvertible/home.nix:80-159` | The eDP-1 widgets are hand copies of the shared DP-3 ones (`noctalia.nix:383-485`); a later shared edit drifts silently. | confirmed (maintainability); reading the option from the host module recurses (measured). | A widget function in `flake/lib/` used by both modules, or accept the copy. | worth doing |

Dropped: 1 (docking/projector re-creating the snapshot: Hyprland removes the wl_output global of a mirrored monitor, `src/managers/ProtocolManager.cpp:113-118`; the mirror rule predates the diff).

Picks: 1, 2, 3, 4, 5, 6 (7 parked)

Fixed 2026-12-04: 1 (copies with the NixOS host or the home config name broken: before `PASS 2/3/4` only, exit 0; after `FAIL eval`, exit 1; real tree 7 PASS, exit 0; fix check PASS)
Fixed 2026-12-04: 2 (fix check PASS: `ownerSshKey` grep finds exactly deadPi, deadT3, deadMon, deadConvertible)
Fixed 2026-12-04: 3 (no code: the one-time `[lockscreen_widgets]` deletion is carried in the run's final handoff)
Fixed 2026-12-04: 4 (fix check PASS; wording nit moved the parenthetical next to "own numbered heading")
Fixed 2026-12-04: 5 (fix check PASS: deadPc lock 900 / screen-off off, laptop lock 300 / screen-off 360)
Fixed 2026-12-04: 6 (fix check PASS: decisions.md:151)

## Tasks

- Fix 1: base 82f0f6e5ba842eb6b241009e56f938fce18e04d1, untracked at start: this audit file, check.sh, flow.md; files clean (check.sh)
- Fix 2, 4, 5, 6: base 82f0f6e5ba842eb6b241009e56f938fce18e04d1, untracked at start: as Fix 1; files clean (docs/decisions.md)
- Fix 3: no files

## Rulings

- 2026-12-04, Fix 1: stderr left visible (nix's "Using saved setting" lines now show on passing runs) — the cause of an eval failure must be visible — cost if wrong: cosmetic noise.
- 2026-12-04, Fix 4: parenthetical placed after "own numbered heading" on the fix check's nit — "otherwise" read as applying to the descriptions — cost if wrong: none.

## Parking lot

## Deviations

## Skipped

- Lenses tests, naming-pattern, naming-meaning, naming-domain: skipped by the user's pick (only test is the proven eval check; only widget ids added; no glossary).
- pstack interrogate: offered, declined by the user.
- Built-in `code-review`: not run, tree has uncommitted work; correctness took the neutral ponytail brief.

## Run verdict
