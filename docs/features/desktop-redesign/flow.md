---
flow: feature
phase: execute
now: Waiting for you: Tasks 1–3 are committed on desktop-redesign; Task 4 (remove the live trial files, switch deadPc, check the live desktop) needs your sudo password or your own `nos`; /implement desktop-redesign resumes it.
---

# Desktop redesign: flow

## Request

Hey, so im a bit unhappy with the current design of my dekstop. Its nice but its just not giving me the edge yk. It would be awesome to have a smaller top bar [screenshot of the current Noctalia bar] (so smaller font or whatever and maybe propery integrated icons without the round borders) then having like more awesome eye candy with great shaders etc and also theming for like my file explorer and stuff

## Artifacts

- Prior art: [prior-art.md](prior-art.md) (running)

- Spec: [spec.md](spec.md)
- Plan: [plan.md](plan.md) (4 tasks; glance block at the top)
- ADRs: none (no decision met domain-modeling's three conditions; durable why goes to docs/decisions.md)
- Glossary: none added (GLOSSARY.md holds installer terms; "GUI overrides" and "live trial" are run-local and defined in plan.md D23)
- Mockups (scratchpad, not kept): bar shapes on the wallpaper, folder icon comparison; Gate 1 page.

## Gates

- Gate 1, spec and Design section approved: 2026-12-13 Reopened 2026-12-13: palette switched to stock Catppuccin, grade and glyph tint dropped, Catppuccin folders, workspace accent (plan review round 1). Approved again 2026-12-13. Reopened 2026-12-13: R6 narrowed to folders 22 px and up (fresh-eyes finding D24); approved by the user's answer to D24 the same day.
- Gate 2, plan approved: 2026-12-13, execution: native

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
- GLOSSARY.md exists but holds only installer terms; no docs/adr/. Durable why goes to docs/decisions.md. (Corrected 2026-12-13: an earlier line said there was no GLOSSARY.md.)
- Prior desktop runs: docs/features/hyprland-new-features (done 2026-12-04, Hyprland features), docs/features/hyprland-reload-resize.

## Prior art

- Report landed (sonnet agent, 787 words): [prior-art.md](prior-art.md). Bar: flat strip / grouped islands (current look) / edge-integrated. Eye candy: native-only / shader library + presets / per-window shader plugin (Hypr-DarkWindow). App theming: template push / palette-aware icon theme (Tela, Colloid) / recoloured Papirus copy (community `papirus-icons` template) / regenerated theme (dux-icons). Pitfalls: `time` shaders need `damage_tracking = 0`; `borderangle` loop renders at refresh rate constantly; Papirus folders likely not recoloured by Luciole.
- Source check (three independent opus checkers, one per section): 51 confirmed, 11 inferences follow, 3 not supported, 4 inferences do not follow, 5 cite nothing, 0 could not open. Report corrected: unsupported claims relabelled (repo context, user request, unsourced judgement); no approach rests on an unsupported claim.

## Findings

### Plan review round 1

Four fresh reviewers (correctness fable, fit opus, simpler sonnet, naming sonnet). 23 findings, 0 blocking, 11 should-fix, 12 consider; 4 duplicates merged (spike cleanup ×3), none dropped. Each became an open decision D12–D23 in plan.md.

- Should-fix: palette name collides with the `dark` variant (D14); "Catppuccin Mocha" names two palettes (D23); `color-scheme-get` only echoes config (D19); Task 1 deletes the palette the GUI overrides still select, nothing checks the trial is gone (D17); `grep -A3 borderangle` misses `style:`, reload reset unverified (D20); Colloid also re-icons Noctalia and R7 misses dconf (D12); decisions.md:15 and :35 keep wallpaper-palette reasons (D22); Tasks 2–4 shown parallel but share check.sh and decisions.md (D16).
- Consider: activation name, "GUI state", Task 2 heading, spike/trial/preview, check.sh label shape, local `n`, Review Focus bullet 5 (D23); gawk edges, state path (D21); check.sh lines throw before the change (D23); `[lockscreen] enabled = false` leftover (D13); literal-value check lines (D18); hand-transcribed palette (D15).
- Decisions (2026-12-13): D12 accept (moot after the icon change); D13 keep `[lockscreen] enabled = false`; D14 `CatppuccinMochaCrust`, then moot; D15/D18 JSON file and lean checks, palette part moot; D16, D17, D19–D23 applied as recommended. Mid-round the user reopened the palette (see Options → Palette): stock Catppuccin, no bar outline, no grade change, Catppuccin Papirus folders, minimal workspaces with a focused accent.
- What changed: spec R1–R4 reworded, R6 (grade) and R8 (glyph tint) dropped to non-goals, R7 → R6 Catppuccin folders; Design section: palette, icon, grade, border-leaf, workspace rows and D1–D23; tasks now 1 → 2 → 3 → 4 (old Tasks 3 and 4 merged, grade removed). Gate 1 reopened.
- Fix check (fresh opus agent): F1–F11 all PASS; all 13 check lines evaluate on both hosts (measured), fixtures pass when run. Neighbour breaks it found (missing `inherit (builtins)`, screen-corners row under `#hyprland`, template-id prose, a false reload reason, a Luciole grep that already passes) were fixed (D25, D27).
- Fresh eyes (opus + sonnet, no history): 0 blocking; should-fix: Task 4's "no warning" is unobservable from `nos` (journal only), `$TMPDIR` unset for the screenshot; consider: 16 px Papirus folders not recoloured (D24, R6 narrowed, Gate 1 item), `config validate` only warns on misspelled keys (D26), toml++ indented sub-tables untested, a fallback path that could touch the real file, stale line numbers, GLOSSARY.md exists. All decided by the user and applied (D24–D27). No plan-shape change, so no further fresh-eyes round.

## Options

Why (user, 2026-12-13): "a beautiful eye candy desktop combined with great colours which are not boring, vibrant, in the cyberpunk / purple accent colours etc but not overly complicated as well good informations and not to crowded".

### Colour source

Picked: a fixed palette from Noctalia, pushed to every themed app; colours no longer follow the wallpaper. Revised 2026-12-13 (plan review): Noctalia's built-in Catppuccin instead of a custom palette file.

- Offered: fixed neon palette (recommended: always vibrant, one coherent palette); wallpaper drives it with a neon wallpaper (look varies per image); wallpaper palette plus neon Hyprland borders only (smallest, but bar/apps drift from borders).

### Palette

Picked: a darker Catppuccin Mocha, tried live against the neon draft and stock Mocha: Noctalia's built-in Catppuccin accents (mauve `#cba6f7` primary, peach `#fab387` secondary, teal `#94e2d5` tertiary, Mocha terminal colours) with surfaces dropped to crust `#11111b` and mantle `#181825`, outline `#313244`. The user asked to try "catppuchin mocha for the whole system", then "darken the whole theme a bit". **Revised 2026-12-13 after plan review:** the user found the colours "too over the place"; a single purple family (pink secondary, lavender tertiary), mauve glyph and tray tints, a palette-mapped wallpaper shader and a crust T3 Code theme were tried live, then dropped: "just go plain old catppuccin mocha". Picked: stock Catppuccin Mocha (Noctalia built-in, base `#1e1e2e`).

- Offered: neon (purple/magenta/cyan on near-black), stock Catppuccin Mocha, Mocha base with neon accents, even darker (pure black).
- Stylix's fallback base16 stays Catppuccin Mocha, which now matches the system palette.

### Bar background

Picked: `background_opacity = 0.88` (was 0.62 in the spike, 0.4 today); "darken top bar". Revised: no outline (the bar border went with "set everything to default"), 0.88 kept.

### Hosts

Picked: deadPc and deadConvertible both get the look (shared modules, no per-host split).

### Border animation

Picked: static gradient; the `borderangle` loop goes (Hyprland docs: `*angle` loops render at refresh rate constantly).

### Bar contents

Picked: keep every widget, just smaller (user's own answer over the offered "keep only some" choices).

### Bar shape

Picked: A, edge strip (26 px, full width, fused to the top edge, concave inner corners, no capsules, neon outline), after rendered mockups of today / A / B floating slim / C square HUD on the real wallpaper.

- Offered: A edge strip (recommended), B floating slim bar, C square HUD strip.

### Eye candy

Picked after trying each live: neon borders + glow at 1 px border (was 2) with glow range 5 (was 8); the neon colour grade (saturation 1.12, contrast 1.05, purple lift in shadows, no `time`). Dropped after trying: liquid-glass `acrylic` blur ("I just dont see it"), window wobble. Ruled out up front: animated full-screen shaders (need `debug:damage_tracking = 0`, full repaint of three monitors). Revised: the neon grade is dropped; the current gentle grade stays.

### Bar details (from the live spike)

Picked: square top corners flush with the screen, which needs Noctalia's rounded screen corners (`shell.screen_corners`) off, since they clipped the bar; bar icons tinted with the cyan accent (`icon_color = "tertiary"`); tray icons keep the apps' own colours (tinting them "looks shit"; symbolic variants dropped the clipboard icon and Element/Discord have none). Revised: no glyph tint; workspaces minimal with only the focused one in mauve, occupied in text colour, empty dimmed (user: "show an indicator where I am"; focus_hint pill offered and declined).

### Folder icons

Picked: Colloid (purple, dark), whose folder SVGs carry `current-color-scheme` (measured in the built theme), so Luciole paints them in the palette primary; GTK/Qt apps show Colloid's own purple. Revised: Papirus Dark with `catppuccin-papirus-folders` (Mocha, blue).

- Offered: Colloid (recommended), Papirus with nixpkgs `color = "violet"` (smallest change, fixed violet), keep blue Papirus. Shown as a rendered comparison of the real SVGs.

### Luciole translucency

Picked: none. Tried live at `background_opacity = 0.82`, dropped by the user; spike file removed.

## Spike (throwaway)

Agreed 2026-12-13: try the look live in the running session; nothing in the repo; not building, does not pass Gate 2.

- Hyprland: `hyprctl eval 'hl.config({ decoration = { blur = { variant = "acrylic" } } })'` (measured: `variant` reads back `int: 8`). Reverts on reload.
- Noctalia: backup of `~/.local/state/noctalia/settings.toml` and `color-scheme-get` (`wallpaper vibrant`) in the session scratchpad `spike/`; temporary `~/.config/noctalia/zz-preview.toml` (edge strip: thickness 26, scale 0.85, capsule off, groups at opacity 0, border primary 1 px, minimal workspaces, sysmon visualization none, compact net speeds) and `~/.config/noctalia/palettes/NeonDriftPreview.json`; `noctalia msg color-scheme-set custom NeonDriftPreview`. Revert: delete both files, restore the settings.toml backup, `noctalia msg color-scheme-set wallpaper vibrant`.
- Measured by screenshot: the bar went slim and pill-free, the neon palette reached the bar and the Hyprland border (via the `colors_changed` hook).
- Finding for the plan: `~/.local/state/noctalia/settings.toml` (GUI state) holds `[theme] source = "wallpaper"` and `[lockscreen] enabled = false`, and GUI state overrides config files (Noctalia docs/user/configuration/index.mdx). A palette set only in the Nix config would be shadowed.

## Plan review

## Tasks

Branch `desktop-redesign`, made in place (user's choice 2026-12-13). Ledger: `.superpowers/sdd/plan/progress.md`.

- Task 1: base a49c786 (stash of the run folder's uncommitted docs; HEAD 11878f0), untracked then: spec.md — files clean, size 128 of ~90, adds as listed; commit 53f7207, check.sh all PASS, both hosts build
- Task 2: base 23da2bd (HEAD 53f7207), untracked then: spec.md — files clean (flow.md is this run's bookkeeping), size 80 of ~80, adds as listed; commit f1a03be, check.sh 29/29 PASS, a weakened table regex fails 3 fixtures (measured), both hosts build
- Task 3: base 0e1efba (HEAD f1a03be), untracked then: spec.md — files clean, size 26 of ~30, adds nothing; commit 4370f5e, check.sh 35/35 PASS, hyprland-reload-resize check all PASS, both hosts build, built package links Papirus-Dark 22/48 px `folder.svg` to `folder-cat-mocha-blue.svg` (measured)
- Task 4: base 4370f5e, verification only

## Rulings

## Parking lot

- `~/.local/state/noctalia/settings.toml`: also holds `[lockscreen] enabled = false` from earlier GUI use, which shadows the config's lockscreen settings; what it switches off was not checked. Not touched by D2 (only `[theme]` is removed).

## Deviations

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |

## Review

## Learned

## Run verdict
