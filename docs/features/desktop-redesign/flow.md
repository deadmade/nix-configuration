---
flow: feature
phase: brainstorm
now: Waiting for you to say what "the edge" looks like; prior art is checked, options come after your answer.
---

# Desktop redesign: flow

## Request

Hey, so im a bit unhappy with the current design of my dekstop. Its nice but its just not giving me the edge yk. It would be awesome to have a smaller top bar [screenshot of the current Noctalia bar] (so smaller font or whatever and maybe propery integrated icons without the round borders) then having like more awesome eye candy with great shaders etc and also theming for like my file explorer and stuff

## Artifacts

- Prior art: [prior-art.md](prior-art.md) (running)

- Spec:
- Plan: [plan.md](plan.md) (Design section only until Gate 1)
- ADRs:
- Glossary:

## Gates

- Gate 1, spec and Design section approved:
- Gate 2, plan approved:

## Skipped

## Grounding

- Bar: Noctalia 5.7.0 (`/nix/store/…-source/VERSION`, input `noctalia` at flake.nix:85). One bar `default`, top, full length (`margin_ends = 0`), `background_opacity = 0.4`, `capsule = true` with `capsule_thickness = 0.78`, four `capsule_group`s (sys, media, status, time) at opacity 0.55, `padding = 12`, `widget_spacing = 8` (modules/home-manager/windowManager/hyprland/noctalia.nix:214-272). No `thickness`, `scale`, `font_scale`, `capsule_radius` or `border` set, so defaults apply: thickness 34, scale 1.0, automatic pill radius (verified: Noctalia docs/user/bar/index.mdx, example.toml:410-435).
- Noctalia 5.7 bar knobs that answer "smaller, no round borders" (verified, docs/user/bar/index.mdx): `thickness`, `scale`, `font_scale` (0.2–2.5), `font_weight`, `font_family`, `capsule` (off = icons sit on the bar), `capsule_radius` (0 = square), `capsule_border`, `border`/`border_width`, `radius*`, `concave_edge_corners`, per-widget `scale`/`font_scale`/`show_glyph`, sysmon/network compact formats.
- Global shell: `shell.font_family = "Adwaita Sans"`, `panel.transparency_mode = "glass"`, `screen_corners` 32 px (noctalia.nix:100-165). Noctalia also has `shell.corner_radius_scale` (0 square … 2) and `accessibility.font_scale` (example.toml:8-13), unset here.
- Eye candy already on (modules/home-manager/windowManager/hyprland/config.nix:48-105): rounding 12 / power 2.4, blur 6×3 with vibrancy and xray, shadow, `decoration.glow` with primary→secondary gradient (set at runtime by `_G.noctalia_apply`, config.nix:419-447), `motion_blur`, `screen_shader` = shaders/grade.frag (saturation 1.06, contrast 1.03), animated `borderangle` loop, spring curves, Noctalia layer rules with blur (config.nix:352-384). Wallpaper is an mpvpaper video.
- Constraints (docs/decisions.md `#hyprland`, `#desktop`, `#noctalia-plugins`): screen shader must not use `time`/`pointer_*` (needs `debug:damage_tracking = 0`); no vignette (per-monitor seams); 8-bit sRGB or the shader may vanish (Hyprland #14679); hyprexpo/hyprtrails/hyprwinwrap/hyprspace/hypr-dynamic-cursors dead on 0.57; `dim_inactive` off; no blur on `noctalia-wallpaper`; `require("noctalia")` literal and `-- N. Title` headings stay; idle screen-off off on deadPc (NVIDIA crash); lockscreen widgets must stay a normalizeSnapshot fixed point.
- File manager: Luciole 1.1.0 (`programs.luciole.enable`, noctalia.nix:23), no `settings` set; palette from Noctalia's `luciole` template (`~/.config/luciole/colors.toml`, measured present). Luciole knobs (verified, luciole docs/user/configuration.md): `background_opacity`, `corner_radius_scale`, icon sizes, density; folder icons recolour with `primary` when the icon theme declares `FollowsColorScheme=true`. Papirus-Dark declares it (measured: `grep` on its index.theme), but whether Papirus folders actually recolour is unverified. Font comes from GTK `settings.ini` (Adwaita Sans 11, flake/lib/theme.nix:41-44).
- GTK/Qt: adw-gtk3-dark + Papirus-Dark (modules/home-manager/desktop/gtk.nix:9-17), `GTK_THEME` repeated in modules/nixos/desktop/base.nix:6; Noctalia gtk3/gtk4/qt templates colour them; qt5ct/qt6ct Fusion with the Noctalia palette (modules/home-manager/desktop/qt.nix).
- Hosts: shared modules are used by deadPc and deadConvertible (both import `windowManager.hyprland`, `desktop.gtk`, `desktop.qt`). deadConvertible overrides lockscreen and idle in its home.nix.
- Checks available: `docs/features/hyprland-reload-resize/check.sh` (nested Hyprland run of the built `hyprland.lua`), host `drvPath` eval, `nix flake check`.
- No GLOSSARY.md or docs/adr/; durable why goes to docs/decisions.md.
- Prior desktop runs: docs/features/hyprland-new-features (done 2026-12-04, Hyprland features), docs/features/hyprland-reload-resize.

## Prior art

- Report landed (sonnet agent, 787 words): [prior-art.md](prior-art.md). Bar: flat strip / grouped islands (current look) / edge-integrated. Eye candy: native-only / shader library + presets / per-window shader plugin (Hypr-DarkWindow). App theming: template push / palette-aware icon theme (Tela, Colloid) / recoloured Papirus copy (community `papirus-icons` template) / regenerated theme (dux-icons). Pitfalls: `time` shaders need `damage_tracking = 0`; `borderangle` loop renders at refresh rate constantly; Papirus folders likely not recoloured by Luciole.
- Source check (three independent opus checkers, one per section): 51 confirmed, 11 inferences follow, 3 not supported, 4 inferences do not follow, 5 cite nothing, 0 could not open. Report corrected: unsupported claims relabelled (repo context, user request, unsourced judgement); no approach rests on an unsupported claim.

## Findings

## Options

Why (user, 2026-12-13): "a beautiful eye candy desktop combined with great colours which are not boring, vibrant, in the cyberpunk / purple accent colours etc but not overly complicated as well good informations and not to crowded".

### Colour source

Picked: a fixed hand-made neon cyberpunk palette (near-black surfaces, neon purple primary, magenta and cyan accents), loaded by Noctalia from a custom palette file and pushed to every themed app; colours no longer follow the wallpaper.

- Offered: fixed neon palette (recommended: always vibrant, one coherent palette); wallpaper drives it with a neon wallpaper (look varies per image); wallpaper palette plus neon Hyprland borders only (smallest, but bar/apps drift from borders).

### Bar contents

Picked: keep every widget, just smaller (user's own answer over the offered "keep only some" choices).

### Bar shape

Picked: A, edge strip (26 px, full width, fused to the top edge, concave inner corners, no capsules, neon outline), after rendered mockups of today / A / B floating slim / C square HUD on the real wallpaper.

- Offered: A edge strip (recommended), B floating slim bar, C square HUD strip.

### Eye candy

Picked (on paper, being tried live): neon borders + glow, liquid-glass blur (`acrylic`), window wobble, neon colour grade. Ruled out up front: animated full-screen shaders (need `debug:damage_tracking = 0`, full repaint of three monitors).

## Spike (throwaway)

Agreed 2026-12-13: try the look live in the running session; nothing in the repo; not building, does not pass Gate 2.

- Hyprland: `hyprctl eval 'hl.config({ decoration = { blur = { variant = "acrylic" } } })'` (measured: `variant` reads back `int: 8`). Reverts on reload.
- Noctalia: backup of `~/.local/state/noctalia/settings.toml` and `color-scheme-get` (`wallpaper vibrant`) in the session scratchpad `spike/`; temporary `~/.config/noctalia/zz-preview.toml` (edge strip: thickness 26, scale 0.85, capsule off, groups at opacity 0, border primary 1 px, minimal workspaces, sysmon visualization none, compact net speeds) and `~/.config/noctalia/palettes/NeonDriftPreview.json`; `noctalia msg color-scheme-set custom NeonDriftPreview`. Revert: delete both files, restore the settings.toml backup, `noctalia msg color-scheme-set wallpaper vibrant`.
- Measured by screenshot: the bar went slim and pill-free, the neon palette reached the bar and the Hyprland border (via the `colors_changed` hook).
- Finding for the plan: `~/.local/state/noctalia/settings.toml` (GUI state) holds `[theme] source = "wallpaper"` and `[lockscreen] enabled = false`, and GUI state overrides config files (Noctalia docs/user/configuration/index.mdx). A palette set only in the Nix config would be shadowed.

## Plan review

## Tasks

## Rulings

## Parking lot

## Deviations

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |

## Review

## Learned

## Run verdict
