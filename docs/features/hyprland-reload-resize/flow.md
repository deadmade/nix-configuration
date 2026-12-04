---
flow: fix
phase: done
now: Done: PR handed over for fix/hyprland-reload-resize.
---

# Hyprland reload and resize fixes: flow

## Request

/flows:fix hyprland-reload-resize, run in worktree branch `fix/hyprland-reload-resize`. Findings from a full-repo /code-review on 2026-12-04:

1. `modules/home-manager/windowManager/hyprland/config.nix:463`: the `layer.opened` subscription and 15 s one-shot timer sit at top level of the Lua config. A reload clears timers/events, rebuilds Lua state and reruns the file; the bar is already mapped, so the fallback timer runs `hl.exec_cmd(browser)` and an extra LibreWolf window opens ~15 s after every reload. Suggested fix: wrap in `hl.on("hyprland.start", function() … end)`.
2. `modules/home-manager/windowManager/hyprland/config.nix:525`: a string second argument to `hl.define_submap` is an auto-reset target copied onto every bind, so resize mode (SUPER+R) ends after one key press. Suggested fix: `hl.define_submap("resize", function() … end)`.
3. (lower severity) `enable_swallow` in config.nix is a setting that does nothing (verify against the pinned Hyprland); fix or remove.
4. (lower severity) `modules/home-manager/windowManager/hyprland/shaders/grade.frag`: restating comments that break the CLAUDE.md comment rule.

Constraints: no switch, no push; eval and build only; commits one Conventional-Commit sentence, no co-author lines, only at Decide; ask before anything that reloads Hyprland or opens windows.

## Artifacts

- Input: the findings above (code review, 2026-12-04)
- Reproduction and regression check: [check.sh](check.sh)

## Gates

- Gate 1, cause approved: 2026-12-04 (fix 1 A, fix 2 A, fix 3 A, fix 4 A)
- Gate 2, review-code: report: 2026-12-04 (picks 1-9)

## Skipped

- review-code: built-in `code-review` lens not used (uncommitted tree); neutral correctness brief ran. Accepted 2026-12-04.
- review-code: naming-domain lens (no glossary, no spec). Accepted 2026-12-04.
- review-code: pstack `interrogate` offered, declined by the user. Accepted 2026-12-04.
- Not exercised at runtime: the Noctalia bar path of the autostart, deadConvertible's config, real 10-bit output behaviour of the shader.

## Grounding

Pinned Hyprland: 0.57.2 (`pkgs.unstable.hyprland`, `modules/home-manager/windowManager/hyprland/default.nix:34`), source `/nix/store/0qnwcm4i62lj90fx9mc7vwjk3s1qrisz-source`; the live deadPc runs the same build (`hyprctl version`, commit 11cbc6c). The built `hyprland.lua` of this worktree's base is byte-identical to the live `~/.config/hypr/hyprland.lua` (measured, `diff`).

Code path: `config.nix` `settings` and `extraConfig` → Home Manager writes one `hyprland.lua` (startup block `hl.on("hyprland.start", …)`, shutdown block, then `extraConfig`). Shared by deadPc and deadConvertible (`hosts/*/home.nix` import `windowManager.hyprland`); nothing else references the touched lines (`rg`). `git log -S` puts all four in the fresh-history root `6194e83`: no recent change to suspect.

- Reload (verified, `src/config/lua/ConfigManager.cpp:609-730`): `reload()` runs `cleanTimers()`, `m_eventHandler->clearEvents()`, `clearBinds()`, `reinitLuaState()`, then re-executes the whole file.
- `hyprland.start` (verified, `src/config/lua/LuaEventHandler.cpp:157`, `src/render/Renderer.cpp:2293-2298`): emitted once per process from a `static bool once` on the first rendered frame, never on reload. Home Manager's own startup block already relies on it.
- Submaps (verified, `src/config/lua/bindings/LuaBindingsToplevel.cpp:234-263`, `:97`; `src/keybinds/Manager.cpp:641-643`): a string second argument to `hl.define_submap` becomes `m_currentSubmapReset`, copied into every bind defined inside as `submapReset`; after any such bind fires, `setSubmap(RESET)` runs. hyprtester asserts it (`hyprtester/test.lua:234`, `hyprtester/src/tests/main/keybinds.cpp:645-650`: `submap3` with `"reset"` is back at `default` after one bind).
- Swallow (verified, `src/desktop/view/window/WindowSwallowController.cpp:47-53`): `findCandidate()` returns nothing when `misc:swallow_regex` is empty, whatever `misc:enable_swallow` says; the regex defaults to empty (`src/config/values/ConfigValues.cpp:582`).
- Upstream: no issue needed; each behaviour is the documented/tested one, the config misuses it.

## Findings

Reproduction: [`check.sh`](check.sh) builds this flake's deadPc `home-files` and pinned Hyprland, copies the generated `hyprland.lua` with Home Manager's startup/shutdown blocks removed (they restart `hyprland-session.target`) and `browser` swapped for `echo launch >> browser.log`, runs it in a separate Hyprland nested in a headless labwc (Hyprland cannot take the DRM seat the live session holds, its headless backend needs a parent allocator, and sway/weston only offer `xdg_wm_base` v5), then drives it with `wtype` and `hyprctl` on that instance only. The live session was never reloaded.

Run on base `7ef156d` (`bash docs/features/hyprland-reload-resize/check.sh .`, exit 1):

```
config errors:
misc:enable_swallow bool: true, misc:swallow_regex str: [[EMPTY]]
PASS SUPER+R enters resize mode: resize
FAIL resize mode survives one resize key: expected resize, got default
PASS Escape leaves resize mode: default
PASS browser launches once at startup (no bar): 1
FAIL reload does not launch the browser again: expected 1, got 2
```

1. **Reload launches the browser again** — reproduced (measured). Cause: the `layer.opened` subscription and the 15 s one-shot timer run at file top level; reload clears and re-creates both, the bar is already mapped so no `layer.opened` comes, and the new timer's fallback calls `hl.exec_cmd(browser)` 15 s later.
2. **Resize mode exits after one key** — reproduced (measured). Cause: `hl.define_submap("resize", "reset", …)` gives every bind inside it `submapReset = "reset"`, so the first `h` returns to `default`.
3. **`enable_swallow` does nothing** — confirmed (measured: `swallow_regex` empty on the live session and the test instance; verified: `findCandidate()` bails on an empty regex). Swallowing has never happened with this config.
4. **Restating comments in `grade.frag`** — confirmed by reading (verified): section banners, `// Contrast around mid grey.`, `// 1.0 = untouched`, the tuning prose; the header and vignette paragraphs hold durable why that CLAUDE.md puts in `docs/decisions.md`. The vignette branch is dead (`VIGNETTE = 0.0`).

Harness notes: wtype's private keymap only matches binds with `input:resolve_binds_by_sym = true` (verified, `src/keybinds/Manager.cpp:208`), set by `hyprctl eval` before the key checks; a fork of the test Hyprland can hang in a futex before exec, so cleanup `pkill -9`s by the run's unique `--config` path.


Phase 4 runs (author's), `bash docs/features/hyprland-reload-resize/check.sh .`:

- Red, base `7ef156d` plus the swallow check: exit 1, FAIL swallow dead config, FAIL resize mode survives one key, FAIL reload launches the browser again.
- After fix 1: reload PASS (1 launch), resize and swallow still FAIL.
- After fix 2: resize PASS, swallow still FAIL.
- After fix 3 and after fix 4: exit 0, all six PASS, config errors empty.
- `grade.frag`: `glslang -S frag` exit 0 for the old and the new file (a broken file exits 2).

Full suite on the final tree (uncommitted on `7ef156d`): `nix flake check` "all checks passed!" (x86_64-linux; aarch64-linux omitted by flake check); `alejandra --check` and `deadnix --fail` on `config.nix` exit 0; `homeConfigurations."deadmade@deadPc"` and `"deadmade@deadConvertible"` `activationPackage` build.


Phase 5 proof (fresh agent, scratch worktree of `bc9d3e5` = `git stash create` of the fixed tree, check.sh copied in; removed afterwards): with the fix, exit 0 and all six PASS; with `config.nix`, `grade.frag`, `docs/decisions.md` restored to `7ef156d`, exit 1 with FAIL on exactly "enable_swallow is not dead config", "resize mode survives one resize key" and "reload does not launch the browser again" (expected 1, got 2); config errors empty and no abort in both; no leftover test processes. Holds.

## Options

### Fix 1: browser autostart on reload

Picked: A, wrap the autostart subscription and timer in hl.on("hyprland.start", …).

- **A (recommended):** wrap the `autostartSub` subscription and the timer (`config.nix:452-465`) in `hl.on("hyprland.start", function() … end)`. Runs once per Hyprland process, as Home Manager's startup block does. Cost: a reload in the first seconds after login, before the bar maps, drops the autostart (inferred from `cleanTimers`/`clearEvents`). Files: `config.nix`, `check.sh`.
- B: drop the 15 s fallback timer only. A reload no longer launches anything, but a Noctalia restart that remaps the bar launches the browser again (inferred). Not recommended.

### Fix 2: resize submap

Picked: A, hl.define_submap("resize", function() … end).

- **A (only option):** `hl.define_submap("resize", function() … end)`; Escape and Return already reset. Files: `config.nix`, `check.sh`.

### Fix 3: `enable_swallow`

Picked: A, delete enable_swallow; check.sh asserts swallow is off or has a regex.

- **A (recommended):** delete `enable_swallow = true`. Behaviour unchanged (swallowing never worked). Files: `config.nix`, `check.sh` (asserts swallow is either off or has a regex).
- B: keep it and add `swallow_regex = "^(com\\.mitchellh\\.ghostty)$"` (class measured from `hyprctl clients`). GUI apps started from a ghostty window then hide that terminal on both hosts: a new behaviour nobody has tried here.

### Fix 4: `grade.frag` comments

Picked: A, strip restating comments and the dead vignette code; durable why to docs/decisions.md #hyprland.

- **A (recommended):** delete the restating comments and the dead vignette code (`VIGNETTE`, `VIGNETTE_ONSET`, the `if` branch; output identical since it never ran), keep one-line whys the code cannot show, and move the durable why (no `time`/`pointer_*` uniforms because of damage tracking; issue #14679 on 10-bit/wide-colour outputs; no vignette because the shader runs per monitor) into `docs/decisions.md` `#hyprland`. Files: `grade.frag`, `docs/decisions.md`. No test (prose and dead code); `check.sh` shows the shader still loads (config errors empty).
- B: comments only, keep the dead vignette code and its why in the shader.

## Plan review

## Tasks

- Fix 1-9 (review picks): base ab27928, untracked at start: docs/audits/2026-12-04-review-fix-hyprland-reload-resize.md, docs/features/hyprland-reload-resize/{check.sh,flow.md}, files clean (check.sh, docs/decisions.md)

- Task 1 (fix 1): base 7ef156d, untracked at start: docs/features/hyprland-reload-resize/{check.sh,flow.md}, files clean
- Task 2 (fix 2): base 6de3ae3, untracked at start: docs/features/hyprland-reload-resize/{check.sh,flow.md}, files clean
- Task 3 (fix 3): base 1a504e0, untracked at start: docs/features/hyprland-reload-resize/{check.sh,flow.md}, files clean
- Task 4 (fix 4): base af51cb1, untracked at start: docs/features/hyprland-reload-resize/{check.sh,flow.md}, files clean

## Rulings

- A. 2026-12-04, Task 4: kept two one-line whys in grade.frag (LIFT for the dark wallpaper palette, Rec.709 luma) — CLAUDE.md allows the why the code cannot show — if wrong: two comment lines to delete. — confirmed
- B. 2026-12-04, Fix 3: reworded decisions.md "raises a config error" to "shows an error" after the fix check's nit — the warning is an on-screen overlay, not a `hyprctl configerrors` entry — if wrong: one word. — confirmed

## Parking lot

- C. `docs/features/hyprland-reload-resize/check.sh`: rename to `reload-resize-check.sh` (review finding 10, left at Gate 2; collides by name with `pkgs/helium/check.sh`). — follow-up
- D. `docs/features/hyprland-reload-resize/check.sh`: covers deadPc only and only the 15 s fallback path; the bar path (`layer.opened noctalia-bar-default`) and deadConvertible are not run. — drop

## Deviations

### decisions.md also records the why for fixes 1-3

Status: decided 2026-12-04: keep the paragraph — confirmed

Task 4 (whose Files list holds `docs/decisions.md`) added, beyond the grade.frag why it was picked for, a paragraph under `#hyprland` on fixes 1-3: the browser autostart lives in `hyprland.start` because reload reruns the file; a string second argument to `hl.define_submap` is a reset target; `misc:enable_swallow` does nothing without `misc:swallow_regex`. Tasks 1-3 did not list `docs/decisions.md`. CLAUDE.md says durable why goes there, and each is a trap a later edit could walk back into.

- Keep it (recommended): the traps stay documented where CLAUDE.md sends readers.
- Remove the paragraph: decisions.md holds only the shader why the pick named.

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| Fix 1: reload reran the top-level autostart and launched the browser again | Task 1 | `modules/home-manager/windowManager/hyprland/config.nix:451` | check.sh "reload does not launch the browser again", "browser launches once at startup (no bar)", "reload loads without errors" |
| Fix 2: `"reset"` argument made resize mode exit after one key | Task 2 | `modules/home-manager/windowManager/hyprland/config.nix:514` | check.sh "resize mode survives one resize key", "SUPER+R enters resize mode", "Escape leaves resize mode" |
| Fix 3: `enable_swallow` dead without `swallow_regex` | Task 3 | `modules/home-manager/windowManager/hyprland/config.nix:31` (setting removed) | check.sh "enable_swallow is not dead config" |
| Fix 4: restating comments and dead vignette in the shader | Task 4 | `modules/home-manager/windowManager/hyprland/shaders/grade.frag:1`, `docs/decisions.md:59` | none (prose and dead code); `glslang` compiles it, check.sh "config loads without errors" |
| Deviation a: why for fixes 1-3 in decisions.md | Task 4 | `docs/decisions.md:61` | none (prose) |
| Review picks 1-9: check.sh hardening, decisions.md wording | Fix 1-9 | `docs/features/hyprland-reload-resize/check.sh:46-67`, `docs/decisions.md:59` | fresh fix check: rerun red on 7ef156d, green on the fix |

## Review

Verdict at the report: 4 to fix before merge (review-code Gate 2). Picks 1-9 fixed and confirmed by a fresh fix-check agent (all PASS; check.sh red on 7ef156d, green on the fix); 10 (rename check.sh) left.

Audit: [docs/audits/2026-12-04-review-fix-hyprland-reload-resize.md](../../audits/2026-12-04-review-fix-hyprland-reload-resize.md). Lenses: three combined agents (user's pick).

## Learned

- `docs/solutions/hyprland-reload-reruns-lua-config.md`: the reload root cause (top-level Lua reruns), the submap reset trap, and the test-harness wrong turns.
- `CLAUDE.md` (Checks and formatting): one line on `check.sh` as the Hyprland runtime check.
- Already written in the build: `docs/decisions.md` `#hyprland` (autostart in `hyprland.start`, submap reset argument, swallow regex, shader why).

## Run verdict

worked as a whole: yes; clean: yes (2026-12-04)
