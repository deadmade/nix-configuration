# An extra browser window opens ~15 s after every Hyprland reload

- **Seen:** 2026-12-04, review finding on `modules/home-manager/windowManager/hyprland/config.nix`; reproduced with
  `docs/features/hyprland-reload-resize/check.sh` (`reload does not launch the browser again: expected 1, got 2`).
- **Cause:** a reload (`hyprctl reload`, `nhs` with a changed `hyprland.lua`) runs `cleanTimers()` and
  `clearEvents()`, rebuilds the Lua state and reruns the whole file (Hyprland 0.57.2
  `src/config/lua/ConfigManager.cpp:609-730`). The browser autostart's `layer.opened` subscription and 15 s fallback
  timer sat at top level, so each reload armed them again; the bar was already mapped, and the fallback launched the
  browser. The same reload model made `hl.define_submap("resize", "reset", …)` look fine in review while its string
  second argument (an auto-reset target, `LuaBindingsToplevel.cpp:241-252`) ended resize mode after one key.
- **Fix:** the autostart lives in `hl.on("hyprland.start", …)`, which fires once per process
  (`src/render/Renderer.cpp:2293-2298`); the submap is `hl.define_submap("resize", fn)`. Branch
  `fix/hyprland-reload-resize`.
- **Spot it next time:** any one-shot side effect (exec, timer, subscription) at the top level of the Lua config
  reruns on every reload. Run `bash docs/features/hyprland-reload-resize/check.sh .` after changing autostart, binds
  or submaps: it runs the built `hyprland.lua` in a separate nested Hyprland and never touches the live session.
  Setting it up cost wrong turns: `HYPRLAND_HEADLESS_ONLY=1` alone crashes (`no allocator available`: the live session
  holds the DRM seat), sway and weston offer `xdg_wm_base` v5 where aquamarine binds v6 (labwc works), `wtype` keys
  match no bind unless `input:resolve_binds_by_sym = true`, a fork of the test Hyprland can hang before exec, and
  `HYPRLAND_NO_SD_VARS=1` keeps it off the user's session targets.
