# Review: fix/hyprland-reload-resize

branch: fix/hyprland-reload-resize ← main (7ef156d), 3 files +25 −57 uncommitted, plus the new docs/features/hyprland-reload-resize/check.sh (108 lines); inline in /fix run [hyprland-reload-resize](../features/hyprland-reload-resize/flow.md), execution native.

Intent: the four causes and `Picked:` lines in that run's flow.md (**Findings**, **Options**).

Checks (the caller's latest run, tree `7ef156d` + uncommitted fix): `nix flake check` all checks passed (x86_64-linux); `alejandra --check` and `deadnix --fail` on `config.nix` exit 0; deadPc and deadConvertible `activationPackage` build; `check.sh .` exit 0, six PASS; fresh-agent proof red on the base for the three bugs.

Lenses: three combined agents (user's pick): correctness + risk (opus, neutral correctness brief because the tree is uncommitted, so the built-in code review doesn't apply), lean + tests + naming-pattern + naming-meaning (sonnet), docs + security (opus). Verifier: one fresh opus agent.

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1 | med | `docs/features/hyprland-reload-resize/check.sh:50-51` | The test Hyprland starts without `HYPRLAND_NO_SD_VARS=1`; if libseat ever opens a session (a TTY login, seatd), it runs `systemctl --user import-environment` + `start hyprland-session.target` at start and `stop graphical-session.target` on the cleanup SIGTERM, taking down the live session's services. | plausible: `Compositor.cpp:798-815`, `:546-558` gated by `hasSession() && !HYPRLAND_NO_SD_VARS && !MANAGERPID`; aquamarine 0.16.0 `DRM.cpp:296-322` keeps the session after DRM fails, `Backend.cpp:242`; today libseat fails (seat held, no seatd). | Add `HYPRLAND_NO_SD_VARS=1` to the test instance's `env`. | fix before merge |
| 2 | low | `check.sh:46-56`, `:21` | Instance discovery takes the first new instance (`head -1`) without checking it is this run's; two concurrent runs drive and kill each other's test Hyprland, and a live session restarted inside the poll window would be driven, reloaded and killed. | confirmed: line 56 `head -1`, line 21 `kill "$pid"`; hyprctl `instances` sorts by time. | Accept only an instance whose `/proc/<pid>/cmdline` contains `--config $cfg`. | fix before merge |
| 3 | low | `docs/decisions.md:59` | "Hyprland only allows those with `debug:damage_tracking = 0`" overstates: it raises an error overlay and still runs the shader, and `pointer_size`/`pointer_switch_time`/`pointer_inactive_timeout` are not checked. | confirmed: `OpenGL.cpp:1059-1085`, `:843`, `:1360`; `Shader.cpp:282,290,292`. | "Hyprland raises a config error for `time` and most `pointer_*` uniforms unless `debug:damage_tracking = 0` …" | fix before merge |
| 4 | low | `docs/decisions.md:59` | "Hyprland #14679, closed 'not planned'" reads as a maintainer decision; the bot auto-closed it 8 s after filing because the reporter ticked the template's close box, and it is one report (0.55, NVIDIA, bitdepth 10 + cm wide). | confirmed: `gh issue view 14679`: created 20:07:09Z, closed 20:07:17Z by github-actions, body "- [x] Yes, I want this issue to be closed." | Say what it is: a single report, auto-closed, never triaged; keep the advice. | fix before merge |
| 5 | low | `check.sh:83`, `:104-106` | Config errors are only echoed before the reload; a reload that aborts the Lua file before the autostart code would let check 6 pass with the bug present. | plausible: no reload-only error found; base run shows check 6 catches the bug today. | Assert empty `hctl configerrors` before and after the reload. | worth doing |
| 6 | low | `check.sh:102` | The startup wait is anchored at instance discovery, not `hyprland.start` (first frame): a start more than 3 s late gives a false FAIL on checks 5 and 6 (never a false PASS). | plausible: `t0` at line 66; no run has shown it. | Poll `browser.log` up to ~30 s for the first line. | worth doing |
| 7 | low | `check.sh:46,56,65,68` | `"$hypr/bin/hyprctl"` spelled out four times before `hctl` exists; pid and socket read by two identical queries. | confirmed: lines 46-70. | Define `hctl` first; one query for pid and socket. | worth doing |
| 8 | low | `check.sh:19,52,65` | `pid`/`parentpid` don't say whose process; run-together where the repo writes snake_case (`pkgs/helium/check.sh:8` `ttl_minutes`). | confirmed. | `hypr_pid`, `labwc_pid`. | worth doing |
| 9 | low | `check.sh:46` | `before` holds instance signatures but reads like a time. | confirmed. | `instances_before`. | worth doing |
| 10 | low | `check.sh` (file name) | Same name as `pkgs/helium/check.sh`, which decisions.md calls bare "`check.sh`"; the new file is always cited by path, so it confuses no one yet. | confirmed. | Rename to `reload-resize-check.sh` (and the links in flow.md). | worth doing |

Picks: 1, 2, 3, 4, 5, 6, 7, 8, 9 (Gate 2, 2026-12-04; 10 left)

Fixed 2026-12-04: 1
Fixed 2026-12-04: 2
Fixed 2026-12-04: 3
Fixed 2026-12-04: 4
Fixed 2026-12-04: 5
Fixed 2026-12-04: 6
Fixed 2026-12-04: 7
Fixed 2026-12-04: 8
Fixed 2026-12-04: 9

Fix check (fresh agent): all nine PASS; rewritten check.sh exit 0 on the fixed tree (8 PASS) and exit 1 on 7ef156d with exactly the three bug FAILs; an injected bad config key fails both config-error checks; HYPRLAND_NO_SD_VARS=1 seen in the test Hyprland environ. Not shown: that it suppresses the session-target calls (no libseat session in the nested run). Finding 3 nit (the overlay error is not a `configerrors` entry) fixed by "shows an error".

Dropped: 0. Not a finding: the risk lens's "a reload before the bar maps cancels the autostart" (confirmed, `Renderer.cpp:2293-2298`, `ConfigManager.cpp` reload) is the cost stated and accepted at Gate 1 for fix 1.

## Tasks

Fix 1-9: recorded in the /fix run's flow.md (base ab27928), files clean.

## Rulings

## Parking lot

## Deviations

## Skipped

- built-in `code-review` correctness lens: the tree is uncommitted, so the neutral ponytail brief ran instead.
- naming-domain lens: no glossary and no spec.
- pstack `interrogate`: offered (execution ran natively), the user declined.

## Run verdict

worked as a whole: yes; clean: yes (2026-12-04)
