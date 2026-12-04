# Review: session-environment

branch: fix/session-environment ← main (`7ef156d`), 8 files (6 tracked +13 −6, 2 new under `docs/features/session-environment/`), uncommitted. Called inline by /fix; execution ran natively.

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1   | med | `docs/features/session-environment/check.sh:13-35` | `ok=1` and `f1=1` mean failed, while `fail` on line 4 has the opposite polarity; the names read as booleans. | confirmed: line 18 `{ echo "  F2 $h: …"; ok=1; }`; line 13 `f1=1; [[ … ]] && f1=0` (naming.md Meaning, misleading) | rename `ok`/`f1` to `status`/`f1_status` (0 = pass) | fix before merge |
| 2   | med | `docs/decisions.md` | No entry records why `DOCKER_HOST` is `environment.variables` + `/etc/environment.d` instead of `environment.sessionVariables`, or which mechanism reaches what; a later cleanup can merge it back and reintroduce the pam_env bug. check.sh isn't wired into `nix flake check`. | confirmed: `grep -n -i 'podman\|DOCKER_HOST\|sessionVariables\|environment.d\|pam_env' docs/decisions.md` matches only the ebook2audiobook line; CLAUDE.md "Durable why goes in `docs/decisions.md`" | add a `## Session environment` entry: sessionVariables = pam_env + set-environment, literal values only; variables = shells; environment.d = user manager, expands `${VAR}`; HM home.sessionVariables = zsh only | worth doing |
| 3   | low | `modules/nixos/desktop/base.nix:6`, `docs/decisions.md:7,15` | `GTK_THEME` repeats the theme name outside `desktop/gtk.nix`, but decisions.md says the theme name lives in gtk.nix; changing `gtk.theme.name` alone would leave every app forced to the old theme. | confirmed: decisions.md:15 "GTK theme name, icons, and fonts live in `desktop/gtk.nix`"; Files line lacks base.nix. The "delete GTK_THEME as redundant" variant was not supported (GTK4 loads adw-gtk3-dark's `gtk-4.0/gtk.css` under it; the request named it) | add base.nix to the Desktop Files line and one sentence: change both together | worth doing |
| 4   | low | `docs/features/session-environment/check.sh:18` | F2's pam clause passes when the pam eval fails (empty output, no match); only deadT3 lacks F3's second guard. | plausible: a copy with `pam/environmentX` printed eval errors then `PASS F2` (F3 FAILed) | `p=$(pam "$h"); [ -n "$p" ] \|\| { …; ok=1; }` then grep `$p` | worth doing |
| 5   | low | `docs/features/session-environment/check.sh` | Bare name `check.sh` already means `pkgs/helium/check.sh` (always exits 0) in decisions.md:112 and `flake/modules/per-system.nix:44`. | confirmed: `git ls-files '*.sh'`; decisions.md:112 | rename (e.g. `findings.sh`) and update flow.md references | worth doing |
| 6   | low | `CLAUDE.md` "Read before editing" | No pointer to `#claude-code` or to a session-environment entry, though `aliases.nix:8` and `podman.nix:22-25` now carry uncommented coupling. | plausible: list has no such row (the `#claude-code` gap predates the diff) | one row once #2 exists: session variables / podman DOCKER_HOST / `claude` alias → `#session-environment` `#claude-code` | worth doing |
| 7   | low | `docs/decisions.md:136` | Doesn't say why `~/.local/bin` stays on PATH, which is the tempting alternative fix. | plausible: reason exists only as rejected option B in flow.md | add: dropping it from sessionPath would drop anything else installed there; the alias is the narrower fix | worth doing |
| 8   | low | `docs/features/session-environment/flow.md` (Options, Regression check) | Says F2 and F3 eval only deadPc's pam/environment; check.sh checks deadPc, deadConvertible, deadT3 (F2) and deadPc, deadConvertible (F3), plus `environment.variables`. | confirmed: check.sh:17, :30 | correct the host lists | worth doing |
| 9   | low | `docs/features/session-environment/check.sh:5-6` | `pam` returns a host's `/etc/pam/environment` text; `res` prints the verdict and latches `fail`. | plausible (naming.md Meaning, vague) | `pam_environment`, `report` | worth doing |
| 10  | low | activation (`base.nix:4-7`, removed HM lines) | After `nos`/`nhs`, new terminals in the running session lack `NIXOS_OZONE_WL`/`GTK_THEME` until re-login: Hyprland has `__NIXOS_SET_ENVIRONMENT_DONE=1`, `/etc/zshenv:8` then skips set-environment, and pam_env runs only at login. Not a defect; any move out of Home Manager has this window. | confirmed: `/proc/<Hyprland>/environ`, `/etc/zshenv:8` | note in the commit: switch both, then re-login (or `nixos-rebuild boot` + reboot) | worth doing |

Dropped: 1 (check.sh:2 header comment: a purpose line like drvs.sh:2, not a restating comment), plus two sub-claims (#3's "delete GTK_THEME", #9's `gen`/`hf`/`w`/`p`).

- Gate 2, review-code: report: 2026-12-04

Picks: 1, 2, 3, 4, 5, 6, 7, 8, 9, 10

Fix check (fresh agent, 2026-12-04): PASS on all ten; findings.sh exit 0; a copy with `pam/environmentX` now prints
"pam/environment did not evaluate" and `FAIL F2`. Its nit on "login shell" in decisions.md was corrected in place.
Finding 10 is fixed by the `#session-environment` paragraph plus a line in the commit message.

Fixed 2026-12-04: 1
Fixed 2026-12-04: 2
Fixed 2026-12-04: 3
Fixed 2026-12-04: 4
Fixed 2026-12-04: 5
Fixed 2026-12-04: 6
Fixed 2026-12-04: 7
Fixed 2026-12-04: 8
Fixed 2026-12-04: 9
Fixed 2026-12-04: 10

## Tasks

Fix 1-10 are recorded in the run's flow.md (`docs/features/session-environment/flow.md`), under **Tasks**.

## Rulings

- 2026-12-04, review: naming-pattern and naming-meaning ran as one agent — about a dozen new names — the two kinds saw each other's findings.

## Parking lot

## Deviations

## Skipped

- security lens: no input parsing, auth, network, secrets or dependencies in the diff.
- naming-domain lens: no glossary and no spec.
- built-in `code-review` for correctness: uncommitted and untracked work, so the neutral brief ran.
- interrogate: the user declined, 2026-12-04.

## Run verdict

Recorded in the run's flow.md: worked as a whole: yes; clean: yes.
