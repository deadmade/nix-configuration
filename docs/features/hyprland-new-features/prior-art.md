# Hyprland 0.50 to 0.57.2: prior art

**Source check (2026-12-04):** 53 confirmed, 2 not supported by the cited page (true on another cited page; corrected below), 0 couldn't open, 13 uncited (10 are [inferred] fit judgements resting on repo context).

**Gaps:**
- The fetch tool rejected wiki.hypr.land and hypr.land ("unsupported content type"). I read them with curl plus a local HTML-to-text script, so admonition boxes may be flattened.
- No 0.57.2 wiki snapshot exists. Docs below are the versioned 0.57.0 wiki (W = `https://wiki.hypr.land/0.57.0/`); 0.57.1/0.57.2 changes appear only in release notes.
- Releases 0.50-0.54 were read as GitHub API JSON; I did not open PR threads.
- User-opened issues are auto-closed by a bot that redirects to Discussions ([bot comment](https://api.github.com/repos/hyprwm/Hyprland/issues/16710/comments)), so "closed" is not "fixed". Discussion listings are JS-only; I read only the threads cited; the source check found maintainer replies in them (noted below).
- Nothing found: new user-facing XWayland options in 0.50-0.57 (fixes only); NVIDIA-specific tearing, explicit-sync or direct-scanout guidance (the [NVIDIA page](https://wiki.hypr.land/0.57.0/nvidia/) is a stub pointing to distro wikis).

## Releases (user-facing additions)

Sources: [0.50](https://api.github.com/repos/hyprwm/Hyprland/releases/tags/v0.50.0), [0.51](https://api.github.com/repos/hyprwm/Hyprland/releases/tags/v0.51.0), [0.52](https://api.github.com/repos/hyprwm/Hyprland/releases/tags/v0.52.0), [0.53](https://api.github.com/repos/hyprwm/Hyprland/releases/tags/v0.53.0), [0.54](https://api.github.com/repos/hyprwm/Hyprland/releases/tags/v0.54.0), [0.55](https://github.com/hyprwm/Hyprland/releases/tag/v0.55.0), [0.56-0.57.2](https://github.com/hyprwm/Hyprland/releases), official news [0.55](https://hypr.land/news/update55), [0.56](https://hypr.land/news/update56), [0.57](https://hypr.land/news/update57).

- **0.50**: monitor v2 syntax with HDR rules, auto HDR, `maxwidth` mode, multi-GPU DRM lease, `noscreenshare` rule, ext-workspace.
- **0.51**: configurable trackpad gestures, per-device scroll factor, `cursor:invisible`, `novrr` rule, dpms animation.
- **0.52**: fullscreen set/unset, device input `rotation`, `modal` prop, more CM options.
- **0.53**: window-rule syntax overhaul (breaking), `on_focus_under_fullscreen`, groupbar blur, `quirks:prefer_hdr`.
- **0.54**: layouts rewritten; scrolling layout (its wiki page exists in 0.54, not 0.53 [inferred: introduced here]); `cursor_zoom` gesture; DS/VRR/tearing fixes.
- **0.55**: Lua config and layout API, springs, ICC, FP16 CM, glow, device tags/binds, `auto_consuming`, scrolling expel/consume and `scroll_move`. Removed `cm_fs_passthrough`.
- **0.56**: scrolling `fit_into_view`/`inhibit_scroll`; Lua live gestures, key events, REPL; tonemap; `no_auto_hdr`; no breaking changes.
- **0.57**: `.conf` dropped; blur variants; wobble; workspace screen-share; `config.unload`, `get_devices()`, minimize events; `warp_on_monitor_change`; `swallow_focus_click`; `tablet.enabled`.
- **0.57.1/0.57.2**: NVIDIA black-screen fix, `max_bpc` follows bitdepth, RT scheduling removed.

## 1. Layout and workflow

- **Scrolling layout per workspace** (0.54; wrap/expel 0.55; fit 0.56). Column tape, set via `layout = "scrolling"` in a workspace rule, plus `scroll_move` gesture. Fits the 1920x1200 laptop and narrow dwindle splits [inferred]. Bad fit for now: 0.57.0/0.57.1 segfault on shutdown with any scrolling workspace, with other 0.57 scrolling regressions linked ([#16874](https://github.com/hyprwm/Hyprland/discussions/16874)) [source]; A maintainer marked it a duplicate of #16746 and pointed to #16792, which ships in 0.57.2 ("algo/scroll: remove redundant cleanup of FS lists when compositor shutdown requested") [source]; not re-tested here. Layout-handled fullscreen needs `movefocus_cycles_fullscreen` or layout `focus` [source: [scrolling](https://wiki.hypr.land/0.57.0/configuring/layouts/scrolling-layout/)]. Untested with hyprsplit [inferred]. Per-workspace rules: [W workspace rules](https://wiki.hypr.land/0.57.0/configuring/core/rules/workspace-rules/).
- **Monocle layout**. One window fills the workspace; `cycle_next` does not work, use `hl.dsp.layout("cyclenext")` [source: [monocle](https://wiki.hypr.land/0.57.0/configuring/layouts/monocle-layout/)]. Introduction release not stated in notes I read. Fits tablet-style use [inferred].
- **Focus and pointer knobs** (0.53-0.57): `on_focus_under_fullscreen`, `focus_on_close = 2`, `follow_mouse_shrink`, `swallow_focus_click`, `cursor.warp_on_monitor_change`. Low risk, reversible; suit three monitors [inferred]. [Config options](https://wiki.hypr.land/0.57.0/configuring/core/config-options/), Input, Cursor, Misc.
- **Rule extras**: tags, `persistent_size`, `no_initial_focus`, `exec_cmd(cmd, {rules})` to launch onto a workspace. Static effects run once, so title changes need an event [source: [window rules](https://wiki.hypr.land/0.57.0/configuring/core/rules/window-rules/), [dispatchers](https://wiki.hypr.land/0.57.0/configuring/core/dispatchers/)].
- **Group polish** (0.55-0.56): `disable_when_only`, `middle_click_close`, `move({into_or_create_group})`. Same pages.

## 2. Touch and convertible

- **Touchscreen edge swipe**: `gestures.workspace_swipe_touch` (+`_invert`) [source: Config options, Gestures]. Cheap fit.
- **Pen/touch routing**: `touchdevice.output`/`transform`, per-device `rotation` (0.52), `tablet.enabled` (0.57), `hide_on_touch` [source: Config options, [Devices](https://wiki.hypr.land/0.57.0/configuring/core/devices/)]. Pen only if the panel has one.
- **Switch binds** `switch:on:<name>` plus `hl.get_devices()` (0.57, per release notes #16429) for lid or tablet-mode hooks; logind lid settings may conflict [source: [Switches](https://wiki.hypr.land/0.57.0/configuring/core/binds/switches/)]. No fetched wiki page covers accelerometer auto-rotate or a tablet-mode event [inferred]; an external tool is needed.
- **Trackpad**: `drag_3fg`, `clickfinger_behavior` (Config options, `input.touchpad`); more `hl.gesture` actions (4-finger special, pinch `cursor_zoom`, live Lua gestures). The wiki calls these "trackpad gestures" [source: [Gestures](https://wiki.hypr.land/0.57.0/configuring/core/binds/gestures/)], so multi-finger touchscreen gestures presumably need a plugin [inferred]. hyprgrass is a C++ plugin labelled alpha ([third-party summary](https://hysenlabs.com/projects/horriblename-hyprgrass), blog), the same dead-end class as C++ hyprsplit [inferred].
- **Battery**: `render.new_render_scheduling` (aimed at underpowered devices), `misc.disable_autoreload` ("might save on battery"), disabling blur [source: Config options, [Performance](https://wiki.hypr.land/0.57.0/configuring/extra/performance/)]. Conflicts with the current blur/glow/motion-blur stack [inferred].

## 3. Display and render quality

- **VRR** (`misc.vrr = 3`, per-monitor `vrr`): the wiki says the `no_vrr` rule only works at vrr 2/3 (0.54 notes say vrr 1 works too: docs and notes disagree); `cursor.no_break_fs_vrr` may need hardware cursors off [source: Window rules, Config options]. Fits the 240 Hz panel if it supports adaptive sync [inferred]. No NVIDIA-specific VRR caveat found; 0.54 fixed VRR mouse motion [source: 0.54 notes].
- **Tearing**: `allow_tearing` plus `immediate` rule. Experimental; only fullscreen with nothing else visible; artifacts blamed on the driver [source: [Tearing](https://wiki.hypr.land/0.57.0/configuring/extra/tearing/)]. Games only [inferred].
- **Direct scanout** (`render.direct_scanout = 2`): wiki advises off if glitches appear [source: Config options, Render]. Games only [inferred].
- **10-bit / CM / HDR**: `bitdepth = 10` warns about 8bit+FRC eye strain and capture failures; `cm = hdr` is "experimental"; ICC is incompatible with HDR gaming [source: [Colors](https://wiki.hypr.land/0.57.0/configuring/core/monitors/colors/)]. `cm_auto_hdr` already defaults to 1. A [forum report](https://forum.hypr.land/t/hdr-in-mpv-has-limited-dynamic-range-when-render-cm-enabled-true/2079) has mpv HDR range limited with CM on an NVIDIA laptop. Skip unless a monitor is truly HDR [inferred].
- **Eye candy** (0.56-0.57): blur variants ("may significantly increase GPU and CPU usage" [source: Config options, Blur]), wobble, `blur.proportional`, gradient glow. Poor fit on top of 3-pass blur plus motion blur [inferred].
- **hyprsunset**: CTM night light not captured by screenshots; `ctm_animation` auto-disables on NVIDIA [source: [hyprsunset](https://wiki.hypr.land/0.57.0/hypr-ecosystem/user/hyprsunset/), Config options]. Fit unknown: I did not check Noctalia's night light.
- **hyprshutdown**: graceful exit; `--vt N` "fixes NVIDIA+SDDM black screen" but needs passwordless sudo for `chvt` [source: [hyprshutdown](https://wiki.hypr.land/0.57.0/hypr-ecosystem/user/hyprshutdown/)]. Candidate for the logout path [inferred].
- **Workspace screen-share** (0.57): pick a workspace as source in browser or meeting dialogs, in Hyprland and XDPH [source: [0.57 news](https://hypr.land/news/update57)]. Fits the three-monitor desktop [inferred]; 0.57.0 also fixed screenshare crashes after monitor removal [source: 0.57.0 notes].
- **Other ecosystem tools, no clear gain**: [hyprpolkitagent](https://wiki.hypr.land/0.57.0/hypr-ecosystem/user/hyprpolkitagent/) is required for GUI privilege prompts, so only check which agent runs now; [hyprqt6engine](https://wiki.hypr.land/0.57.0/hypr-ecosystem/user/hyprqt6engine/) replaces qt6ct, while Stylix owns Qt theming here [inferred]; [hyprland-guiutils](https://wiki.hypr.land/0.57.0/hypr-ecosystem/dev/hyprland-guiutils/) succeeds qtutils (0.52 option rename). Launcher, lock, idle and screenshot tools overlap Noctalia [inferred].

## 4. Lua automation

- **Events** via `hl.on`: `monitor.added/removed/layout_changed`, `window.title/urgent/bell`, `workspace.special_active`, `screenshare.state`, `keybinds.submap`, `config.unload` [source: [Events](https://wiki.hypr.land/0.57.0/configuring/core/advanced-configuration/events/)]. Fits dock/undock on the convertible [inferred].
- **Runtime toggles** with `hl.get_config`/`hl.config` for a "performance mode" bind; prop refresh is deferred and `exec_scheduled_prop_refresh_immediately` overuse may slow things [source: [Lua utilities](https://wiki.hypr.land/0.57.0/configuring/core/advanced-configuration/lua-utilities/)].
- **Toggleable rules**: layer rules return `set_enabled()` handles; dynamic effects settable via `set_prop` [source: [Layer rules](https://wiki.hypr.land/0.57.0/configuring/core/rules/layer-rules/), Dispatchers].
- **Custom layouts** `hl.layout.register` (0.55) [source: [Custom layouts](https://wiki.hypr.land/0.57.0/configuring/layouts/custom-layouts/)]. Niche; upkeep cost [inferred].
- Avoid new `dpms`/`force_idle` automation: the wiki warns against binding them directly [source: Dispatchers]; repo `docs/decisions.md` records Hyprland dying after dpms-off on deadPc.

## Pitfalls across buckets

- **Fullscreen modeset since 0.57.0**: same-mode DRM modeset on each fullscreen enter/exit, black screen on NVIDIA 4K ([#16710](https://api.github.com/repos/hyprwm/Hyprland/issues/16710)) and blink on Intel ([#16756](https://github.com/hyprwm/Hyprland/discussions/16756)); fix status unknown. In #16756 a maintainer asks "isnt that just auto hdr" and users blame 0.57 offering HDR to fullscreen surfaces (0.57.0 notes: "cm: offer HDR to a fullscreen surface as the auto HDR trigger") [source], so `render.cm_auto_hdr` is a likely trigger; the #16710 reporter had auto HDR off, so these may be two bugs [inferred].
- **RT scheduling SIGKILL**: 0.57.0 requested RT via rtkit; a long driver call got the compositor killed ([#16801](https://github.com/hyprwm/Hyprland/discussions/16801)); 0.57.2 stopped acquiring RT [source: release notes].
- **NVIDIA 620.73.04 + kernel 7.3.5 + 0.57.2**: one forum report of a slow/black session, fixed by rolling both back ([thread](https://forum.hypr.land/t/black-screen-with-cursor-after-nvidia-updates/2189)). deadPc uses that driver per `docs/decisions.md` [inferred relevance].
