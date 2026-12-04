# Hyprland new features Implementation Plan

<!-- glance -->
```
Plan: Hyprland new features · 2 tasks · ~28 lines · 2 files
 1  [1 Focus, groupbar and gro…]
 2  [2 Remove window groups ←1]

#  does                                                          files  adds                            size
1  Makes closed windows hand focus to the last-used window, ad…  1      config keys `input.focus_on_c…  ~12
2  Removes every Hyprland window-group piece: the groupbar sty…  1      nothing new                     ~16
```
<!-- /glance -->

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add three focus/groupbar settings, make the existing move binds group-aware, and add one ungroup bind in the shared Hyprland module.

**Architecture:** Plain additions to the existing `settings.config` attrset and to two bind sections (`-- 5. Window state`, `-- 12. Move window`) in `extraConfig` of one file. No new files, options or modules.

**Tech Stack:** Nix (home-manager `wayland.windowManager.hyprland`, `configType = "lua"`), Hyprland 0.57.2 Lua config.

**Spec:** [spec.md](spec.md)

## Global Constraints

- Per-host hardware settings: resolved in `hosts/<host>/home.nix`; never seen by the shared hyprland module.
- Workflow preferences: resolved in the shared hyprland `config.nix`; never seen by host files.
- Keep `require("noctalia")` literal and the `-- N. Title` headings (docs/decisions.md `#hyprland`).
- No case-duplicate keysyms: `h/j/k/l` lowercase only, as in the existing sections.
- No restating comments (CLAUDE.md `## Comments`).
- Every new bind has a `description`; a description may repeat within its own section (arrow/hjkl pairs) but must not repeat or start with a description from another section (the cheatsheet files a bind under the first matching section).
- Format with `alejandra <file>` on the changed file only (the tree has an unrelated uncommitted change); commit messages are Conventional Commits, one sentence.
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- Stack skill: none (no stack pack for Nix).

## Test seams

- `nix eval .#homeConfigurations."deadmade@deadPc".config.wayland.windowManager.hyprland.settings.config.<path>`: catches a value set at the wrong attr path or with the wrong type; misses whether Hyprland accepts it.
- `nix build` of `homeConfigurations."deadmade@<host>".activationPackage` for deadPc and deadConvertible, plus `nix flake check`: catches Nix eval/format errors; misses Lua runtime errors.
- `hyprctl getoption` / `hyprctl configerrors` / `hyprctl binds -j` after `nh home switch .` on deadPc: catches options Hyprland rejects, Lua errors and a missing bind; misses whether the dispatchers behave as described (the manual check covers that). Lua binds show `HL.Dispatcher(move)` with a numeric arg, so binds are found by description.

## Review Focus

- `SUPER + CTRL + G` collides with nothing: `hyprctl binds -j | grep -c '"modmask": 68'` → 2 (the existing CTRL+S plus the new one).
- SUPER+SHIFT+move between two plain windows still swaps/moves them as before (manual check).
- At an inner monitor edge, SUPER+SHIFT+move crosses to the adjacent monitor (`window_direction_monitor_fallback` on, accepted); at the outer edge a plain window does nothing and a grouped window leaves its group (manual check).
- deadConvertible still evaluates: its activationPackage builds.

---

### Task 1: Focus, groupbar and group binds

**Does:** Makes closed windows hand focus to the last-used window, adds an 8 px focus dead zone at window edges, hides the groupbar of single-window groups, lets SUPER+SHIFT+direction move windows into and out of groups, and adds SUPER+CTRL+G to take one window out of its group.
**Depends on:** none
**Adds:** config keys `input.focus_on_close`, `input.follow_mouse_shrink`, `group.groupbar.disable_when_only`; one bind `SUPER + CTRL + G`
**Size:** ~12

**Files:**
- Modify: `modules/home-manager/windowManager/hyprland/config.nix`

- [ ] **Step 1: Add the settings**

In `settings.config.input` (after `sensitivity = 0;`): `focus_on_close = 2;` and `follow_mouse_shrink = 8;`.
In `settings.config.group.groupbar` (after `blur = true;`): `disable_when_only = true;`.

- [ ] **Step 2: Make the move binds group-aware**

In `extraConfig` section `-- 12. Move window`, add `group_aware = true` to each of the eight `hl.dsp.window.move({ direction = "…" })` tables. Descriptions unchanged.

- [ ] **Step 3: Add the ungroup bind**

In section `-- 5. Window state`, directly after the `mainMod .. " + G"` bind: `hl.bind(mainMod .. " + CTRL + G", hl.dsp.window.move({ out_of_group = true }), { description = "Move window out of group" })`.

- [ ] **Step 4: Format, evaluate and build**

Run: `alejandra modules/home-manager/windowManager/hyprland/config.nix`
Run: `nix eval --json .#homeConfigurations.'"deadmade@deadPc"'.config.wayland.windowManager.hyprland.settings.config.input --apply 'i: { inherit (i) focus_on_close follow_mouse_shrink; }'` → `{"focus_on_close":2,"follow_mouse_shrink":8}`; same path `.group.groupbar.disable_when_only` → `true`.
Run: `nix build --no-link .#homeConfigurations.'"deadmade@deadPc"'.activationPackage .#homeConfigurations.'"deadmade@deadConvertible"'.activationPackage` → exit 0.
Run: `nix flake check` → exit 0 (the informational warnings about custom outputs are expected).

- [ ] **Step 5: Apply on deadPc and verify in Hyprland** (needs the user's go-ahead: it reloads the live session's config)

Run: `nh home switch .`, then `hyprctl configerrors`, `hyprctl getoption input:focus_on_close`, `hyprctl getoption input:follow_mouse_shrink`, `hyprctl getoption group:groupbar:disable_when_only`, `hyprctl binds -j | grep -c '"description": "Move window out of group"'`, `hyprctl binds -j | grep -c '"modmask": 68'`.
Expected: no config errors; `int: 2`, `int: 8`, `bool: true`; `1`; `2`.
Manual (the user): SUPER+SHIFT+right toward a grouped window joins it; SUPER+SHIFT+left on a grouped window leaves the group; between two plain windows it moves as before; SUPER+CTRL+G pops the focused window out, the rest stay grouped; a single-window group shows no groupbar.

- [ ] **Step 6: Commit** (on the user's yes)

```bash
git add -- modules/home-manager/windowManager/hyprland/config.nix
git commit -m "feat(hyprland): add MRU focus on close, a focus dead zone, group-aware moves and an ungroup bind"
```

### Task 2: Remove window groups

**Depends on:** Task 1
**Added:** 2026-12-04, by the user's decision "Remove all window-group config".
**Does:** Removes every Hyprland window-group piece: the groupbar styling block (with `disable_when_only`), the SUPER+G and SUPER+CTRL+G binds, and `group_aware` on the SUPER+SHIFT moves.
**Adds:** nothing new
**Size:** ~16

**Files:**
- Modify: `modules/home-manager/windowManager/hyprland/config.nix`

- [x] **Step 1:** delete `settings.config.group`, the two group binds in `-- 5. Window state`, and `group_aware = true` in `-- 12. Move window`; `rg -i group` on the file returns nothing.
- [x] **Step 2:** `alejandra -c`, build both home activationPackages, `nix flake check`.
- [x] **Step 3:** `nh home switch .`; `hyprctl configerrors` empty, `group:groupbar:disable_when_only` back to default `false`, no bind mentions a group, modmask-68 binds back to 1.
