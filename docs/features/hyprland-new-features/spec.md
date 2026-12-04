# Hyprland new features: spec

## Goal

Adopt the light Hyprland 0.55–0.57 additions that improve daily window handling on deadPc, with no extra GPU/CPU cost. Nothing is broken today; this is polish.

## Scope

In (shared module `modules/home-manager/windowManager/hyprland/config.nix`, so deadConvertible inherits them):

1. **Focus returns to the last-used window on close:** `input.focus_on_close = 2` (MRU; default 0 = next tile candidate).
2. **No focus stealing in gaps:** `input.follow_mouse_shrink = <px>` (dead zone at window edges; works with the existing `follow_mouse = 1`). Value: `8` (user picked in the grill).
3. **Hide the groupbar of a single-window group:** `group.groupbar.disable_when_only = true`.
4. **Group-aware window moves:** the eight existing `SUPER + SHIFT + left/right/up/down` and `SUPER + SHIFT + h/j/k/l` binds in `-- 12. Move window` get `group_aware = true`: moving toward a grouped window joins its group, moving a grouped window leaves the group in that direction, otherwise the window moves as today. Groups are still created with `SUPER + G`. Directional searches cross monitors (`binds:window_direction_monitor_fallback` stays on, user accepted). Descriptions unchanged. (Changed in plan review round 1 from eight new `SUPER + CTRL + <dir>` `into_or_create_group` binds: user picked the smaller option.)
5. **Pop one window out of its group:** `SUPER + CTRL + G` → `hl.dsp.window.move({ out_of_group = true })`, in `-- 5. Window state` next to `SUPER + G` (which dissolves the whole group). Unbound today.

Out: VRR, tearing, direct scanout, HDR/10-bit (no gaming here, no HDR screens), blur variants, wobble and other effects (GPU/CPU cost), scrolling and monocle layouts, `cursor.warp_on_monitor_change`, deadConvertible touch/gesture features, Lua automation, hyprshutdown, ecosystem tools.

## Seams

- Per-host hardware settings: resolved in `hosts/<host>/home.nix`; never seen by the shared hyprland module. (None are added in this change.)
- Workflow preferences: resolved in the shared hyprland `config.nix`; never seen by host files.

## Constraints

- Keep `require("noctalia")` literal and the `-- N. Title` headings (docs/decisions.md `#hyprland`).
- No case-duplicate keysyms: `h/j/k/l` lowercase only, as in the existing sections.
- `SUPER + CTRL + G` is unbound today (verified: config.nix binds only `SUPER + CTRL + S`).

## Verification

- `nix flake check`; deadPc and deadConvertible home `activationPackage` build (NixOS toplevels cannot change: home-manager is standalone, `flake/modules/home.nix:12`).
- After `nhs` on deadPc: `hyprctl getoption input:focus_on_close` → 2, `input:follow_mouse_shrink` → 8, `group:groupbar:disable_when_only` → true; `hyprctl configerrors` empty; `hyprctl binds -j | grep -c "Move window out of group"` → 1; manual check: SUPER+SHIFT+arrow toward a group joins it, SUPER+SHIFT+arrow on a grouped window leaves the group in that direction, SUPER+SHIFT+arrow between plain windows moves as before, SUPER+CTRL+G takes the focused window out and leaves the rest grouped.

## Pictures

None needed: a small change to one file with no new boundary.

## Facts this rests on

- Measured on deadPc (Hyprland 0.57.2): the three option paths exist with defaults 0 / 0 / false (`hyprctl getoption`).
- Verified: option meanings from the 0.57.0 wiki Config options page. `move({ direction, group_aware = true })` routes to `moveWindowOrGroup` (0.57.2 source `src/config/lua/bindings/LuaBindingsDispatchers.cpp:812`, `src/config/shared/actions/ConfigActions.cpp` `moveWindowOrGroup`); its join/leave/move behaviour is inferred from reading that function, not run.
- Assumed: 8 px dead zone feels right; tune after use.
- Verified: `move({ window?, out_of_group })`, `true` for directionless (0.57.0 Dispatchers page).

## Change after build (2026-12-04)

The user does not use window groups. Items 3, 4 and 5 are replaced by: remove all Hyprland window-group config from `config.nix` (groupbar block, SUPER+G, SUPER+CTRL+G, `group_aware`). Items 1 and 2 stay.
