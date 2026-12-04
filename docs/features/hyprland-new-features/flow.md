---
flow: feature
phase: done
now: Done: committed on main (built in place at the user's request; no branch to finish).
---

# Hyprland new features: flow

## Request

Hey, is it possible to analye all the features of hyprland and make a plan to utilze the new ones that make sense?

## Artifacts

- Prior art: [prior-art.md](prior-art.md)

- Spec: [spec.md](spec.md)
- Plan: [plan.md](plan.md)
- ADRs:
- Glossary:

## Gates

- Gate 1, spec approved: 2026-12-04. Reopened 2026-12-04: plan review S1 changed spec item 4 to group_aware moves (user decision). Approved again 2026-12-04 (with Gate 2).
- Gate 2, plan approved: 2026-12-04, execution: native

## Skipped

- Plan review: the four angles ran as two reviewers (Correctness+Fit on opus, Simpler+Naming on sonnet) for a ~12-line plan; no fable model offered. All four angles still ran. Accepted by the user 2026-12-04.
- /review-code and /learn: skipped by the user 2026-12-04 (final diff +2 settings, −14 lines of group config, verified live). Not checked: no independent final review of the build. Accepted by the user 2026-12-04.

## Grounding

- Measured: running Hyprland 0.57.2 (`hyprctl version`), package `pkgs.unstable.hyprland`, `configType = "lua"` (modules/home-manager/windowManager/hyprland/default.nix:33-39).
- Shared config: modules/home-manager/windowManager/hyprland/config.nix (dwindle, groups, blur/shadow/glow/motion_blur, screen_shader, spring curves, one 3-finger workspace gesture, layer rules for Noctalia, 4 window rules, `-- N. Title` keybind sections 1–13 in `extraConfig`).
- Host overrides: hosts/deadPc/home.nix (3 monitors, one 240 Hz, NVIDIA per `#nvidia`), hosts/deadConvertible/home.nix (eDP-1, section 14 laptop keys, Noctalia idle).
- Constraints (docs/decisions.md `#hyprland`): keep `require("noctalia")` literal; keep `-- N. Title` cheatsheet headings; no case-duplicate keysyms; `dim_inactive` off; no blur on `noctalia-wallpaper`; hyprexpo/hyprtrails/hyprwinwrap/hyprspace/hypr-dynamic-cursors dead; hyprsplit is a Lua lib.
- Noctalia covers launcher, notifications, lock, idle, OSD, screenshots, window switcher, clipboard: Hyprland ecosystem tools overlapping these are out.
- No GLOSSARY.md or docs/adr/ in the repo; durable decisions go to docs/decisions.md.
- Prior run docs/features/hyprland-start-warnings: moved to start-hyprland, fixed one deprecated option.

## Prior art

- Report: [prior-art.md](prior-art.md), Hyprland 0.50–0.57.2 in four buckets (layout/workflow, touch/convertible, display/render, Lua automation) plus pitfalls.
- Source check (fresh opus agent): 53 confirmed, 2 not supported by the cited page (true elsewhere; fixed), 0 couldn't open, 13 uncited (10 are [inferred] fit claims). Added from it: #16792 in 0.57.2 likely fixes the scrolling shutdown segfault; `cm_auto_hdr` is a likely trigger of the 0.57 fullscreen blink; hyprshutdown `--vt` needs passwordless sudo.

## Findings

- Measured 2026-12-04 after `nh home switch .` (exit 0): `hyprctl configerrors` empty; focus_on_close int 2; follow_mouse_shrink int 8; disable_when_only true; "Move window out of group" bind 1; modmask 68 binds 2. alejandra -c exit 0; both home activationPackages build; `nix flake check` exit 0.
- Measured 2026-12-04 after Task 2 switch (exit 0): configerrors empty; focus_on_close 2; follow_mouse_shrink 8; disable_when_only default false; 0 binds mention group; modmask 68 binds 1. alejandra -c 0; both home builds 0.

## Options

### Scope

Picked: deadPc focus, lightweight only: focus/group tweaks (focus_on_close=2, follow_mouse_shrink, groupbar disable_when_only) and move-into-group binds.

User: focus only on deadPc (deadConvertible barely used), no gaming, nothing CPU/RAM-heavy. Offered: A small knobs (lite), B per-host curated incl. VRR + convertible touch + scrolling trial (recommended before the scope cut), C everything incl. tearing/Lua automation/effects. After the cut, offered a multi-select: focus & group tweaks (rec), move-into-group binds, scrolling layout on one workspace, cursor warp on monitor change. Rejected: scrolling layout, cursor warp, VRR, everything for deadConvertible.

### Placement

Picked: shared hyprland module (deadConvertible inherits harmlessly). Rejected: deadPc-only in hosts/deadPc/home.nix (splits workflow settings).

## Plan review

### Round 1

Two reviewers (Correctness+Fit, opus; Simpler+Naming, sonnet). 0 blocking, 6 should-fix (after merging duplicates: 5), 6 consider. None dropped.

- F1 bind-count grep returns 0 (Lua binds hide args; both reviewers, measured). Decided: grep descriptions/modmask. Changed Step 5.
- F2 `$SCRATCH` unset + toplevel diff can't fail (standalone HM). Decided: drop drvs.sh baseline, keep home builds, merge tasks. Plan now 1 task.
- F3 directional search crosses monitors (`window_direction_monitor_fallback` on). Decided: accept; expectations corrected.
- S1 `group_aware = true` on existing SUPER+SHIFT moves instead of 8 new SUPER+CTRL binds. Decided: group_aware (the smaller option, against my recommendation to keep the new binds). Spec item 4 changed; SUPER+CTRL+G kept.
- N1 "Move window into group" label. Decided "Join or create group …", moot after S1.
- Considers (all applied): description-uniqueness wording, `alejandra <file>` not `nix fmt`, add `nix flake check`, "groupbar" consistently. Not applied: slug rename (N3).
- Fix check (fresh sonnet agent): F1, F2, F3, S1, N1 and considers all PASS; its outer-edge wording nit was applied. No fresh-eyes round: no new task order, module or library.

## Tasks

Task 1: base 1ff10d62317714e09ad9c8f6b20b1f0762b903c4, untracked at start: docs/features/hyprland-new-features/{flow,plan,prior-art,spec}.md; files clean (size 20 of ~12, under 2x; adds match).
Task 2: base = Task 1 working tree (uncommitted, built in place); files clean (only config.nix; net diff vs Task 1 base: +2 −14).

## Rulings

- 2026-12-04, Task 1: built on main, not a branch or worktree — the user said "just do it on main pls" — if wrong, the commit lands directly on main; unrelated uncommitted changes (flake.lock, modules/nixos/desktop/packages.nix, pkgs/helium/default.nix) stay unstaged. — confirmed
- 2026-12-04, Task 1: ran alejandra via `nix shell nixpkgs#alejandra` (not on PATH outside the dev shell) — same formatter the hooks use — none. — confirmed

## Parking lot

## Deviations

### Remove all window-group config

Status: decided 2026-12-04: remove the groupbar block, SUPER+G, SUPER+CTRL+G and group_aware; keep focus_on_close and follow_mouse_shrink. Added as Task 2. Confirmed at Decide.

After trying it and asking how groups work, the user said they do not use groups. Options offered: remove all window-group config (recommended: SUPER+G gone makes the rest dead config) or only undo this run's additions. Noctalia bar widget "group:" entries are unrelated and untouched.

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| Focus returns to last-used window on close | Task 1 | modules/home-manager/windowManager/hyprland/config.nix:15 | `hyprctl getoption input:focus_on_close` → 2 (measured) |
| Focus dead zone in gaps | Task 1 | modules/home-manager/windowManager/hyprland/config.nix:16 | `hyprctl getoption input:follow_mouse_shrink` → 8 (measured) |
| No window-group config | Task 2 | modules/home-manager/windowManager/hyprland/config.nix (block and binds removed) | `rg -i group` on the file empty; 0 group binds (measured) |

## Review

Skipped by the user (see Skipped).

## Learned

Skipped by the user (see Skipped).

## Run verdict

Worked as a whole: yes; clean: yes (user, 2026-12-04).
