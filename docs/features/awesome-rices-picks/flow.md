---
flow: research
phase: done
now: Done: report approved 2026-12-14; next is /design-feature docs/features/awesome-rices-picks/research.md with P2 (wallpaper files, licences, sources) in its request.
---

# Rices from awesome-rices similar to knightfallxz's Hyprland configs: research

## Request

> Hey, could we analyze this repo: https://github.com/zemmsoares/awesome-rices and pick themes that are similar than this: https://github.com/knightfallxz/Hyprland-Custom-Configuration/tree/master

Clarified (2026-12-14): the look to match is "dark + one red accent" and the "island bar style"; the user attached three of knightfallxz's screenshots: Darkest Knight (crimson-pink on dark grey islands, Batman wallpaper), The Ghost (red on pure black, flat bar without islands), Garden (green accent on dark islands over an anime landscape). Purpose: "use them as inspiration and later adopt some of them".

**Question:** Which rices listed in awesome-rices look most like those three (dark surfaces, one saturated accent taken from the wallpaper, small dark island modules or a flat strip with monospace text, an uncluttered artwork-led desktop), and which of their elements could this repo adopt on Noctalia + Hyprland?

**Constraints:** stack stays Noctalia bar, Hyprland, Luciole, Nix-built (no Waybar/eww port as files); a rice counts only if it has a screenshot and public dotfiles; desktop-redesign's fixed Catppuccin Mocha palette is the current look (the references use a wallpaper-matched accent instead, which reopens that choice); no private data.

**What would change what we build:** a short ranked list (about 5–8) with, per rice, what is similar and which elements (accent colour, bar shape, font, wallpaper, borders) map onto Noctalia/Hyprland knobs; a later `/design-feature` adopts the chosen elements.

## Artifacts

- Report: [research.md](research.md)
- Catalogue + papers: [literature.md](literature.md) (opus, 127 entries read, ~30 repos opened incl. the completeness pass; corrected after the source check)
- Prior art: [prior-art.md](prior-art.md) (sonnet, 723 words; corrected after the source check)
- Source check + completeness pass: workflow `rices-source-check`, 2026-12-14 (two opus checkers on prior-art.md, three sonnet checkers on literature.md, one sonnet agent judging the dead-thumbnail entries)
- Claim vote round one: workflow `rices-claim-vote` (opus + fable), 16/16 rows stand
- Re-scan on wallpaper or palette similarity (after the user narrowed Q1): workflow `rices-rescan-wallpaper-palette` (3 opus scanners, 3 sonnet verifiers; resumed after a T3 restart), 53 qualified, all verified candidates confirmed; results in literature.md "Re-scan"
- Ready-made switcher search: workflow `ready-made-theme-switchers` (Noctalia plugin catalogues + ecosystem, each verified by a second model): 126 confirmed, 1 not supported (unused)

## Gates

- Gate 1, report approved: 2026-12-14

## Skipped

## Grounding

- Reuses the Grounding of [desktop-redesign](../desktop-redesign/flow.md) (2026-12-13), whose Tasks 1–3 have since landed (53f7207, f1a03be, 4370f5e); Task 4 (live switch) is still open there.
- Today's look after those commits: Noctalia bar as a 26 px edge strip, `scale = 0.85`, no capsules, `background_opacity = 0.88` (modules/home-manager/windowManager/hyprland/noctalia.nix:218-226); shell font Adwaita Sans (noctalia.nix:100); palette Noctalia built-in `Catppuccin` (noctalia.nix:169); Hyprland `border_size = 1`, rounding 12, glow, gentle `grade.frag` screen shader (config.nix:27,49,84,98); monospace font JetBrainsMono Nerd Font (flake/lib/theme.nix:22); Papirus-Dark with Catppuccin folders.
- Reference rice (knightfallxz/Hyprland-Custom-Configuration, README fetched 2026-12-14): Arch + Hyprland, Waybar, dunst, kitty, wofi, lf/ranger; six variants (Darkest Knight, Catppuccin, The Ghost, The Fall, Garden, Galaxy). Shared traits seen in its screenshots: near-black surfaces, one saturated accent per variant (crimson in three, lavender, green), monospace bar text, small separate rounded "island" modules or a flat transparent strip, a dark artwork wallpaper whose highlight colour is the accent, translucent terminals with an accent border.
- Our stack differs: Noctalia (not Waybar), Luciole (not lf/ranger), Nix-built config; a rice's dotfiles port as design (palette, bar shape, font, wallpaper), not as files.


## Prior art

- **1. Hand-picked palette, one stylesheet per look** (knightfallxz `master`, hyprforge): exact accent, manual per wallpaper.
- **2. Wallpaper-generated scheme** (Fami-PL on Noctalia, wallust, Caelestia, live-bg): no upkeep; single-hue only with a monochrome generator (Noctalia `m3-monochrome`); needs a still frame for a video wallpaper.
- **3. Palette picked in the shell, roles remapped** (shifaz-dev: `capsule_fill = "error"`): stays in Noctalia; collides with urgent-workspace colour unless `urgent_color` is set.
- **Hybrid** (sample a still frame once, freeze it as a custom palette): no repo found; fits the video wallpaper [inferred].
- Source check: prior-art.md 36 confirmed, 8 inferences follow, 1 not supported, 3 inferences do not follow, 6 cite nothing, 0 could not open; literature.md 37 confirmed, 13 follow, 6 not supported, 9 do not follow, 4 cite nothing, 0 could not open (one abstract 403). Both reports corrected; no approach rests on an unsupported claim. Completeness-pass rows E16–E21 were not source-checked.

## Evidence

Score = the catalogue's own five-trait tally (dark surfaces, one wallpaper-matched accent, islands or flat strip, monospace bar, uncluttered art-led desktop; 0 / 0.5 / 1 each).

| # | claim | source | type | strength | mark | checked |
|---|---|---|---|---|---|---|
| E1 | knightfallxz: The Ghost is a flat strip; Darkest Knight and Garden use islands | [README](https://github.com/knightfallxz/Hyprland-Custom-Configuration/tree/master) | system design | Med | [source] | source check: confirmed; vote 3/3 confirmed |
| E2 | TKK13909: dark lightning photo, purple accent from it, flat strip with dark rounded chips, mono; 4.5 | [README](https://github.com/TKK13909/dotfiles), [screen4](https://github.com/TKK13909/dotfiles/raw/main/screens/screen4.png) | system design | Med | [source] | source check: confirmed; vote 3/3 confirmed |
| E3 | rikod3: dark forest art, small dark islands, mono, several icon hues; 4 | [README](https://github.com/rikod3/wayland-dotfiles), [ss4](https://github.com/rikod3/wayland-dotfiles/raw/main/preview/ss4.png) | system design | Med | [source] | source check: corrected; vote 2/2 confirmed |
| E4 | blue-monday: red icons, neutral text, dark bar, pywal-derived; bright busy wallpaper; 3.5 | [README](https://github.com/LoneWolf4713/blue-monday.dots) | system design | Med | [source] | source check: corrected; vote 2/2 confirmed |
| E6 | new-wave: separate dark rounded mono islands, multi-hue icons; 3 | [README](https://github.com/LoneWolf4713/new-wave) | system design | Med | [source] | source check: confirmed; vote 3/3 confirmed |
| E10 | Multi-hue capsules are a counter-pattern (Horizon, auspicious-dots) | [Horizon](https://github.com/zoddDev/Horizon), [auspicious-dots](https://github.com/LoneWolf4713/auspicious-dots) | system design | Med | [source] | source check: corrected |
| E12 | Light-on-dark legibility worsens as characters get smaller | [doi:10.1177/0018720813515509](https://doi.org/10.1177/0018720813515509) | controlled experiment | Med | [source] | source check: confirmed |
| E14 | With luminance contrast fixed, hue doesn't change reading; saturated pairs rated lower | [doi:10.1177/001872089003200204](https://doi.org/10.1177/001872089003200204) | controlled experiment | Med | [source] | source check: corrected; vote 2/2 confirmed |
| E16 | probe2k: empty near-black desktop, low-key art, thin flat mono strip, accent 0.5; 4.5 | [repo](https://github.com/probe2k/bspwm_rice), [shot](https://i.redd.it/537zsfxm47h71.png) | system design | Med | [source] | not source-checked; vote 2/2 confirmed |
| E18 | AdiKsOnDev HyprValley "Code RED": Hyprland, near-black + red, red-filled pills, four one-accent sibling variants; 3.5 | [repo](https://github.com/AdiKsOnDev/HyprValley) | system design | Med | [source] | not source-checked; vote 2/2 confirmed |
| E21 | TKK13909 dotfiles public on GitLab; the screenshot only on the abandoned GitHub copy | [GitLab](https://gitlab.com/TKK13909/dotfiles), [GitHub](https://github.com/TKK13909/dotfiles) | system design | Med | [source] | not source-checked; vote 2/2 confirmed |
| E22 | knightfallxz Darkest Knight: transparent bar, islands = bg `#0f1014` + radius 10 + margin 15, text `#ff005f`, JetBrainsMono Nerd Font; no border/shadow; palettes hand-picked | [stylebatman.css](https://raw.githubusercontent.com/knightfallxz/Hyprland-Custom-Configuration/master/waybar/stylebatman.css) | system design | Med | [source] | source check: confirmed; vote 3/3 confirmed |
| E23 | Noctalia 5.7 bar: islands via `capsule` / `[[bar.X.capsule_group]]` (`fill`, `radius`, `padding`, `widget_spacing`); flat full-width strip needs `margin_ends = 0`; `color`/`icon_color` take a role or hex | [bar](https://docs.noctalia.dev/noctalia/v5.7.0/bar/) | vendor docs | Med | [source] | source check: confirmed; vote 3/3 confirmed |
| E24 | Noctalia custom palette: `source = "custom"`, `palettes/X.json`, 16 roles + terminal; one accent = primary/secondary/tertiary alike | [palette](https://docs.noctalia.dev/noctalia/v5.7.0/theming/palette/) | vendor docs | Med | [source] + [inferred] | source check: confirmed; inference follows; vote 3/3 confirmed |
| E25 | Noctalia wallpaper source reads images only; `m3-monochrome` is single-hue; another wallpaper app sets an image via `noctalia msg wallpaper-set` | [theming](https://docs.noctalia.dev/noctalia/v5.7.0/theming/), [FAQ](https://docs.noctalia.dev/noctalia/v5.7.0/getting-started/faq/) | vendor docs | Med | [source] | source check: confirmed; vote 3/3 confirmed |
| E26 | live-bg extracts a frame from an mpvpaper video and runs matugen on it | [live-bg](https://github.com/Yuki638/live-bg) | system design | Med | [source] | source check: confirmed; vote 3/3 confirmed |
| E27 | `error` as accent collides with `urgent_color`'s default; fixable by setting `urgent_color` | [workspaces](https://docs.noctalia.dev/noctalia/v5.7.0/bar/widgets/workspaces/) | vendor docs | Med | [inferred] | source check: corrected; vote 2/2 confirmed |
| E28 | Contrast: `#ff005f` on `#0f1014` 4.9:1, `#8b0000` on black 2.1:1, `#323c43` inactive workspace 1.7:1 | WCAG formula (recomputed by the checker) | theory | Low | [inferred] | source check: cites nothing (recomputed); vote 2/2 confirmed (4.905 / 2.098 / 1.687) |

**Claim vote, round one (2026-12-14, opus + fable, the 16 rows the options name):** all 16 stand; no `not supported` verdict. Details the verifiers added: in Code RED only the active workspace pill is red-filled (E18, opus); TKK13909's chips sit directly on the wallpaper with no strip behind them (E2, fable); E14 was judged from the abstract only (full text paywalled). **Didn't survive:** none.

**Claim vote, round two (2026-12-14, opus + fable, the 7 web-sourced rows the picked options list, E35–E41):** 6 stand (E35, E36, E37, E40, E41 at 3/3; E39 at 2/2), 1 didn't survive (E38). Rows from this repo or its pinned inputs (E43–E48) were skipped as the rule says and stay `not voted`.

**Didn't survive:**

- E38 (as written: "hyprdots Decay-Green: near-black slate UI with one mint-green accent; ships per-theme wallpapers"). opus: "the repo's main tree (471 paths, not truncated) has no wallpaper image files. Themes and their wallpapers are pulled from the external hyde-themes repo, so 'the repo ships wallpapers per theme' is not shown." fable: "the wallpaper part is not shown: the README says 'All our official themes are stored in a separate repository' (hyde-themes)". Both confirmed the palette half (near-black slate, one mint-green accent). The picked Palettes / Inspiration options used E38 for the green palette, so they go back to grilling once (see Options).

Other rows (E5, E7–E9, E11, E13, E15, E17, E19, E20) are in [literature.md](literature.md); no option rests on them.

Rows added in grilling (user asked 2026-12-14: "would it be possible to have aan awesome wallpaper swittcher?"). Sources are the pinned Noctalia input and plugin sources read in this repo's store paths, so round two skips them; they stay `not voted`.

| # | claim | source | type | strength | mark | checked |
|---|---|---|---|---|---|---|
| E29 | Noctalia 5.7 has a built-in wallpaper picker panel with thumbnails (bar widget `wallpaper`, `noctalia msg panel-toggle wallpaper`), rotation, and 12 transitions (`wipe`, `disc`, `honeycomb`, `vortex`, `pixel`, `melt`, `crt`, …) | noctalia source `docs/user/desktop/wallpaper.mdx:43-57,89-107`, `docs/user/bar/widgets/wallpaper.mdx` | vendor docs | Med | [source] | not voted |
| E30 | A wallpaper *favorite* can carry its own palette preset (`palette_source`, `custom_palette`, `theme_mode`); applying that wallpaper applies its preset, also via IPC and rotation | `docs/user/desktop/wallpaper.mdx:132-169`; `src/config/config_overrides.cpp:2414-2419` (favorite writes `custom_palette`) | vendor docs + code | Med | [source] | not voted |
| E31 | `wallpaper_changed` hook fires after a persisted wallpaper change, with `NOCTALIA_WALLPAPER_PATH` | `docs/user/automation/hooks.mdx:17,88-105` | vendor docs | Med | [source] | not voted |
| E32 | The installed `noctalia/mpvpaper` plugin has its own video picker panel (thumbnails, per-output, slideshow) and sets a per-video cached still frame as Noctalia's wallpaper (`cachePath(videoPath)`, `noctalia.setWallpaper`) | official-plugins@f5d7f80 `mpvpaper/README.md`, `mpvpaper/mpvpaper_service.luau:250-272` | code | Med | [source] | not voted |
| E33 | Today the repo uses only the `fade` transition and no rotation | `modules/home-manager/windowManager/hyprland/noctalia.nix:589-593` | code | Med | [source] | not voted |
| E34 | Whether the plugin's `setWallpaper` of a video's still frame applies a favorite's palette preset is not documented; only a run here settles it | E30 + E32 | — | Low | [inferred] | answered by E47 from source; a run still confirms it |

Rows from the re-scan on wallpaper or palette (full table in [literature.md](literature.md) "Re-scan"); each was re-opened and confirmed by a sonnet verifier in the workflow. The round-two vote is still to come.

| # | claim | source | type | strength | mark | checked |
|---|---|---|---|---|---|---|
| E35 | XADE: near-black rainy anime wallpaper lit by one orange-red light; near-black UI with coral-red labels | [repo](https://github.com/imxade/dotbin), [wall1](https://codeberg.org/XADE/dotbin/wiki/raw/assets/wall1.png) | system design | Med | [source] | rescan verify: confirmed; vote 3/3 confirmed |
| E36 | Narmis-E hyprland-dots: near-black monochrome UI with one red accent (Hyprland) | [repo](https://github.com/Narmis-E/hyprland-dots), [shot](https://user-images.githubusercontent.com/109248529/221400035-32215c77-6bc4-4779-b318-4b7d46604a7e.png) | system design | Med | [source] | rescan verify: confirmed; vote 3/3 confirmed |
| E37 | 1amSimp1e late-night: wallpaper of a girl by a car with headlights on a wet road at slate dusk | [preview](https://raw.githubusercontent.com/iamverysimp1e/dots/late-night-%F0%9F%8C%83/ScreenShots/HyprLand/preview.png) | system design | Med | [source] | rescan verify: confirmed; vote 3/3 confirmed |
| E38b | hyprdots Decay-Green screenshot: near-black slate UI, one mint-green accent (E38 narrowed after round two) | [shot](https://raw.githubusercontent.com/prasanthrangan/hyprdots/main/Source/assets/theme_decay_1.png) | system design | Med | [source] | not voted (added after round two) |
| E39 | adilhyz: wet dusk street, red neon, red tail lights; pastel UI | [gif](https://github.com/adilhyz/dotfiles-v1/raw/master/preview/z.gif) | system design | Med | [source] | vote 2/2 confirmed |
| E40 | sudoharun generic: slate-blue dusk to a pink horizon, one flame | [shot](https://github.com/sudo-harun/dotfiles/raw/main/assets/generic1.png) | system design | Med | [source] | rescan verify: confirmed; vote 3/3 confirmed |
| E41 | gibranlp QARSlp: dark navy wallpaper with one green glow | [shot](https://github.com/gibranlp/QARSlp/blob/develop/screenshots/QARSlp2.png?raw=true) | system design | Med | [source] | rescan verify: confirmed; vote 3/3 confirmed |

Rows added for the user's "is this easily doable with nix without strange things?" (2026-12-14), read in this repo and the pinned Noctalia input; round two skips them.

| # | claim | source | type | strength | mark | checked |
|---|---|---|---|---|---|---|
| E43 | Noctalia's own Home Manager module has `programs.noctalia.customPalettes.<name>` (an attrset becomes `~/.config/noctalia/palettes/<name>.json`), and a palette change restarts the Noctalia service | noctalia `nix/home-module.nix:111-125,136-141,169-174` | code | Med | [source] | not voted (repo source) |
| E44 | Wallpapers already come from the repo: `wallpapers/` is linked to `~/.config/wallpapers`, videos included and tracked as binary (11 and 13 MB) | `modules/home-manager/windowManager/hyprland/noctalia.nix:24-27`, `.gitattributes` | code | Med | [source] | not voted (repo source) |
| E45 | The repo already computes the mpvpaper plugin's cache name (`mangleCacheName`) and installs a still at that path | `noctalia.nix:11-17,620-626`; plugin `mpvpaper_service.luau:250-252` | code | Med | [source] | not voted (repo source) |
| E46 | `settings.toml` loads last and wins; starring a tile in the panel saves the active preset there | noctalia `docs/user/configuration/index.mdx:106-118`, `docs/user/desktop/wallpaper.mdx:167` | vendor docs | Med | [source] | not voted (repo source) |

Rows from the ready-made switcher search (workflow `ready-made-theme-switchers`; catalogue search sonnet → opus verifier 66/66 confirmed; ecosystem search opus → sonnet verifier 60 confirmed, 1 not supported, a version number for linux-wallpaperengine that no option uses).

| # | claim | source | type | strength | mark | checked |
|---|---|---|---|---|---|---|
| E47 | Noctalia's favorites are a ready-made per-wallpaper palette switcher, and a plugin's `noctalia.setWallpaper()` (what mpvpaper calls with a video's cached still) goes through the same `setWallpaperPath → notifyWallpaperChange → ThemeService::onWallpaperChange` path as the picker; so a favorite on that still switches the palette when the video is picked. Read, not run. | noctalia `src/config/config_service.cpp`, `src/theme/theme_service.cpp`, `src/app/application_services.cpp`; mpvpaper `mpvpaper_service.luau` | code | Med | [source] | switcher verify: confirmed; not voted (pinned source). Resolves E34 except for the run |
| E48 | Video caveats: the still must exist before the click (seed one per video, as the repo already does for one); GIFs get no still, so no palette switch; "Stop" uses one per-output frame for all videos; on deadPc's several monitors the last applied output decides the one palette | same files + `noctalia.nix:620-626` | code | Med | [source] | switcher verify: confirmed; not voted |
| E49 | `theblackdon/theme-switcher` (community plugin): a carousel of themes, each a palette (custom allowed) plus wallpapers, with IPC `next`/`random`. Images only; applies via `color-scheme-set`, which writes `[theme]` into settings.toml, which this repo's `noctaliaThemeOverride` strips on every `nos`. Not in the pinned community rev | plugin README/apply.luau (fetched copy); `noctalia.nix:613-617` | code | Med | [source] + [inferred] | switcher verify: confirmed; not voted (fetched copy) |
| E50 | `m4sc/profile-switcher`: profiles (palette + wallpapers, optional schedule) as TOML; images only; same `[theme]` clash | plugin README/apply.luau (fetched copy) | code | Med | [source] | switcher verify: confirmed; not voted |
| E51 | Outside Noctalia: HyDE/hydenix replaces the desktop and hydenix is in maintenance mode; Caelestia, end-4 and DankMaterialShell replace the shell; waypaper, waytrogen and matugen/wallust need hand-written glue or generate palettes instead of hand-picking them; Stylix or HM specialisations switch only by rebuild or activation | sources listed in the workflow output | mixed | Low–Med | [source] + [inferred] | switcher verify: confirmed; not voted |

## Options

### Inspiration set

Picked (2026-12-14, user "Q1 yes"): B, one or two rices per trait. Then narrowed by the user: "its not important to match all the astetics. Just similar wallpaper or similar colkour plate!", so a rice qualifies on a similar wallpaper or a similar palette alone; a re-scan of the list on those two traits runs (see Artifacts). Revised (2026-12-14, user "Q6 yes"): wallpaper and palette pairs from the re-scan. Red: XADE (E35), Narmis-E (E36), with Darkest Knight and The Ghost. Green: hyprdots Decay-Green (E38), gibranlp (E41), with Garden. Dusk like the current wallpaper: 1amSimp1e late-night (E37), sudoharun (E40), adilhyz (E39), d-solis (E42). The island examples drop out because the bar shape stays.

- **A – score-ranked top 6**: TKK13909, probe2k, rikod3, HyprValley Code RED, blue-monday, new-wave. For: E2, E16, E3, E18, E4, E6. Against: E21 (TKK's screenshot only on an abandoned copy), E16/E18 not yet checked.
- **B – one rice per trait you named**: dark + red → HyprValley Code RED (E18) and blue-monday (E4); islands → new-wave (E6) and rikod3 (E3); restraint/flat strip → probe2k (E16). For: maps to the clarified look. Against: no single rice carries the whole look (E1 is still the best match).
- **C – lite: keep knightfallxz itself as the only reference** (no listed rice scores 5; E1, E22 give exact values). For: E22. Against: user asked for picks from the list.

→ Recommendation: B, because the user asked for "dark + one red accent" and "island bar style", and no listed rice has both; one strong example per trait is easier to borrow from.

### Accent source when adopting

Picked (2026-12-14, user "A"): A, a hand-picked single accent as a custom Noctalia palette, replacing desktop-redesign's stock Catppuccin Mocha.

- **A – hand-picked single accent as a custom Noctalia palette** (knightfallxz's method, e.g. a crimson near `#ff005f` on near-black). For: E22, E24, E28. Against: replaces Catppuccin Mocha picked yesterday in desktop-redesign; manual per wallpaper.
- **B – wallpaper-derived single hue** (`m3-monochrome` from a still frame of the video). For: E25, E26. Against: accent not chosen; video needs a frame step (E25).
- **C – lite: keep Catppuccin Mocha, tint only the bar icons/workspaces with one hex** (per-widget `icon_color` takes hex, E23). For: E23, E14 (icon accent, neutral text). Against: Mocha's other accents stay elsewhere; not the full one-accent look.

→ Recommendation: C first, then A if it isn't enough: smallest change, keeps yesterday's palette decision, and per E23 the bar alone carries most of the reference look.

### Bar shape

Picked (2026-12-14, user: "keep my current bar shape I like it but of course change the colours"): B, keep the flat strip; only its colours change.

- **A – islands**: `capsule_group`s with dark fill, radius ~10, gaps (Darkest Knight, Garden, new-wave; E22, E23, E6).
- **B – keep the flat strip** (The Ghost, probe2k; E1, E16), only change tint and font.
- **C – lite: flat strip + two dark chip groups at the ends** (TKK13909; E2, E23).

→ Recommendation: A, because "island bar style" is what the user named, and Noctalia 5.7 does it natively (E23).



### Surfaces

Picked (2026-12-14, user: "Adjust to wallpaper?"): each wallpaper's palette sets its own near-black surfaces, tinted toward that wallpaper's shadows, e.g. warm near-black for red and slate near-black for dusk. Offered: near-black `#0f1014` everywhere (recommended before the switcher), Mocha `#1e1e2e`, `#11111b`. With a palette per wallpaper (E30, E43) the surface roles belong to each palette anyway.

### Palettes

Re-grill (2026-12-14, E38 didn't survive round two): hyprdots ships no Decay-Green wallpaper (it lives in HyDE-Project/hyde-themes, unverified). Offered: keep Decay-Green as palette inspiration only (E38b) with the gibranlp and Garden wallpapers for the green family (recommended), or drop it. Answer (2026-12-14): palette only, as recommended.

Picked (2026-12-14, user: "I honestly like all of them could we add all that you identified?"): every identified wallpaper gets its own palette: the red family (XADE E35, Narmis-E E36, the knightfallxz Darkest Knight and Ghost wallpapers), the green family (hyprdots Decay-Green E38, gibranlp E41, Garden), and the dusk family (the current video, 1amSimp1e E37, sudoharun E40, adilhyz E39). d-solis and dragoshr1234 drop out: their repos are gone and the screenshots are too small to use as wallpapers (862×517, 1366×768) [inferred]. Offered: three palettes (red, green, dusk).
### Wallpaper switcher

Picked (2026-12-14, user: "lets go with A"): Noctalia's own favorites as the switcher (revised option A below): Noctalia's wallpaper panel for images and the mpvpaper panel for videos, each wallpaper or video still bound to its own custom palette, all declared in Nix (`customPalettes` + `wallpaper.favorite`); no plugin to add, no GUI starring.

- **A – video switcher with a palette per video**: keep the installed mpvpaper picker (E32); for each video, a Noctalia favorite on its cached still frame carries a hand-picked one-accent `custom_palette` (E30), so switching video switches the palette. For: E30, E32, keeps videos and Q2's hand-picked palettes. Against: E34 (unverified that the plugin's switch applies the favorite's preset); Noctalia's transitions likely don't apply to video switches [inferred].
- **B – image switcher with a palette per wallpaper**: Noctalia's own picker + favorites with custom palettes + all 12 transitions (E29, E30). For: fully documented, the fancy transitions. Against: still images only; the video wallpaper goes.
- **C – lite: picker + transitions, one global palette**: add the `wallpaper` bar widget and widen `transition` beyond `fade` (E29, E33); one hand-picked palette for every wallpaper. For: two config lines. Against: the accent won't match every wallpaper.

→ Recommendation: A, with C's transitions for any still images, because it keeps the video wallpaper and gives each wallpaper its own matching accent; E34 is one runtime check in /design-feature, and B is the fallback if it fails.

Revised options (2026-12-14, after the user asked "are there already ready made theme switchers I dont really want to create one myself"):

- **A – Noctalia's own favorites are the switcher** (E47, E48, E43): nothing to build or install. Pick an image in Noctalia's wallpaper panel, or a video in the mpvpaper panel, and its palette follows. Nix declares only `customPalettes` and the `wallpaper.favorite` list. Against: the video caveats in E48; don't star wallpapers in the GUI (E46).
- **B – `theblackdon/theme-switcher` plugin** (E49): a dedicated theme carousel with next/random keybinds. Against: images only; its palette is stripped on every `nos` unless the repo stops owning the palette; needs the community pin bumped.
- **C – lite**: the picker plus transitions, one palette for everything (E29, E33).
- Ruled out: HyDE/hydenix, other shells, waypaper-style glue, specialisations (E51).

→ Recommendation: A, because it is already a ready-made switcher inside the shell you run, keeps videos, and stays fully declarative; B adds nothing A lacks except a carousel, and fights the repo's palette handling.
## Parking lot

- P1 `docs/features/desktop-redesign/`: Task 4 (live switch to stock Catppuccin Mocha) is still open while this report replaces that palette; decide whether to finish it first or fold it into the next design. **Decision (2026-12-14): follow-up.**
- P2 `wallpapers/`: the picked wallpapers are third-party art; check their licences, or keep them out of the public repo, before committing any (report open question 2). **Decision (2026-12-14): do now** (into the /design-feature request); the user asked to reference where each wallpaper came from, done as research.md "Wallpaper sources".
- P3 skill fix, flows `research-feature/references/literature.md`: the prompt requires 5–10 papers even for a visual-catalogue question; let the agent say papers don't apply and spend its effort on the catalogue. **Decision (2026-12-14): follow-up.**
- P4 skill fix, flows `references/prior-art.md` and `research-feature/references/literature.md`: briefs that judge web screenshots should carry the fetch traps (camo 403s, expiring private-user-images, ~10 images per web-mcp fetch). The catalogue skipped 21 entries as "dead"; most images were alive (completeness pass, E16–E21). **Decision (2026-12-14): follow-up.**

## Learned

- Memory `prefers-ready-made-over-self-built.md` (feedback): check built-ins and plugin catalogues before proposing glue; flag anything non-declarative.
- Memory `github-screenshot-fetch-traps.md` (reference): camo 403s, expiring private-user-images, web-mcp fetch caps images. Cost: 21 entries wrongly skipped.
- Nothing for CLAUDE.md, GLOSSARY.md or docs/solutions/: the Noctalia favorites facts (undocumented `custom_palette` key, `settings.toml` replaces arrays wholesale) belong in docs/decisions.md once a design adopts them; they are in research.md until then.
