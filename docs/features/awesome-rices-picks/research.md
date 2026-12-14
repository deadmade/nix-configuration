# Rices from awesome-rices similar to knightfallxz's: research report

Run: [flow.md](flow.md). Search reports: [literature.md](literature.md) (catalogue, papers, re-scan), [prior-art.md](prior-art.md) (how the look is built, Noctalia 5.7 facts).

## Question

Which rices in [zemmsoares/awesome-rices](https://github.com/zemmsoares/awesome-rices) resemble [knightfallxz's](https://github.com/knightfallxz/Hyprland-Custom-Configuration/tree/master) Darkest Knight, The Ghost and Garden variants, and which of their elements can this repo adopt? The user narrowed "similar" to "just similar wallpaper or similar colour palette", for inspiration first and adoption later. The stack stays as it is: Noctalia 5.7 bar and shell, Hyprland 0.57, Luciole, everything built from Nix. The bar keeps its current shape; only its colours change. No private data enters the repo. The answer decides what a later `/design-feature` builds: which wallpapers and palettes, and how switching between them works.

## Answer

Adopt the rices as **wallpaper + palette pairs** in three families:

- **red:** XADE, Narmis-E, Darkest Knight, The Ghost
- **green:** Decay-Green's palette (hyprdots), with the gibranlp and Garden wallpapers
- **dusk:** the current video, 1amSimp1e late-night, sudoharun, adilhyz

Each wallpaper gets its own hand-picked palette: one saturated accent on a near-black surface tinted toward that wallpaper. Switching needs no new tool: Noctalia's own wallpaper *favorites* bind a palette to each wallpaper, so choosing one in Noctalia's wallpaper panel, or a video in the installed mpvpaper panel, recolours the desktop (E47). Nix declares it all through `programs.noctalia.customPalettes` and `settings.wallpaper.favorite` (E43). No listed rice matches the whole reference look; this pairing keeps what the user asked for and nothing that fights the bar they like.

## Evidence

The full table with every row's `checked` value is in [flow.md](flow.md) under **Evidence** (E1–E51); the rows the picks rest on:

| # | claim | source | type | setting | result | transfers here? | strength | checked |
|---|---|---|---|---|---|---|---|---|
| E1 | The Ghost is a flat strip; Darkest Knight and Garden use islands | [knightfallxz README](https://github.com/knightfallxz/Hyprland-Custom-Configuration/tree/master) | system design | Hyprland + Waybar | screenshots viewed | yes: The Ghost matches the kept flat bar | Med | 3/3 confirmed |
| E22 | Darkest Knight: `#ff005f` text on `#0f1014`, JetBrainsMono Nerd Font, hand-picked palette | [stylebatman.css](https://raw.githubusercontent.com/knightfallxz/Hyprland-Custom-Configuration/master/waybar/stylebatman.css) | system design | Waybar CSS | exact values | yes: seed for the red palette | Med | 3/3 confirmed |
| E23 | Noctalia bar `color`/`icon_color` take a role or hex; a flat strip is `capsule = false`, `margin_ends = 0` | [Noctalia bar docs](https://docs.noctalia.dev/noctalia/v5.7.0/bar/) | vendor docs | Noctalia 5.7.0 | documented | yes: the bar keeps its shape and takes palette roles | Med | 3/3 confirmed |
| E24 | Custom palette = `palettes/<name>.json`, 16 roles; one accent = primary/secondary/tertiary alike | [palette docs](https://docs.noctalia.dev/noctalia/v5.7.0/theming/palette/) | vendor docs | Noctalia 5.7.0 | documented + inferred | yes | Med | 3/3 confirmed |
| E28 | `#ff005f` on `#0f1014` = 4.9:1; `#8b0000` on black = 2.1:1 | WCAG 2.1 formula | theory | computed | recomputed by two verifiers | yes: keep accents bright | Low | 2/2 confirmed |
| E35 | XADE: near-black rainy anime wallpaper, one orange-red light, coral-red UI | [repo](https://github.com/imxade/dotbin), [wall1](https://codeberg.org/XADE/dotbin/wiki/raw/assets/wall1.png) | system design | bspwm | screenshot viewed | yes: red pair | Med | 3/3 confirmed |
| E36 | Narmis-E: near-black monochrome UI, one red accent | [repo](https://github.com/Narmis-E/hyprland-dots) | system design | Hyprland | screenshot viewed | yes: red palette | Med | 3/3 confirmed |
| E37 | 1amSimp1e late-night: girl by a car with headlights, wet road, slate dusk | [preview](https://raw.githubusercontent.com/iamverysimp1e/dots/late-night-%F0%9F%8C%83/ScreenShots/HyprLand/preview.png) | system design | Hyprland | screenshot viewed | yes: dusk pair, near the current wallpaper | Med | 3/3 confirmed |
| E38b | hyprdots Decay-Green screenshot: near-black slate UI, one mint-green accent (narrowed from E38) | [shot](https://raw.githubusercontent.com/prasanthrangan/hyprdots/main/Source/assets/theme_decay_1.png) | system design | Hyprland | screenshot viewed | yes: green palette inspiration | Med | not voted (added after round two); both round-two verifiers described this in their quotes |
| E39–E41 | adilhyz (wet dusk street, red neon), sudoharun (slate-to-pink dusk), gibranlp (dark navy, green glow) | links in [literature.md](literature.md) | system design | bspwm, Qtile | screenshots viewed | yes: wallpapers | Med | E39 2/2, E40 and E41 3/3 confirmed |
| E43 | Noctalia's Home Manager module has `customPalettes.<name>`, and a change restarts the service | noctalia `nix/home-module.nix:111-174` | code | pinned input | read | yes: palettes declared in Nix | Med | repo source, not voted |
| E46 | `settings.toml` loads last and wins; starring in the panel writes the favorites there | noctalia `docs/user/configuration/index.mdx:106-118` | vendor docs | pinned input | read | yes: rule "don't star in the GUI" | Med | repo source, not voted |
| E47 | Favorites switch the palette with the wallpaper, also when a plugin calls `setWallpaper` (what mpvpaper does with a video's still) | noctalia `src/config/config_service.cpp`, `src/theme/theme_service.cpp`; mpvpaper `mpvpaper_service.luau` | code | pinned input | read, not run | yes: the switcher | Med | verifier confirmed; repo source, not voted |
| E48 | Video caveats: still must exist before the click; GIFs don't switch; Stop uses one shared frame; on several monitors the last pick decides the palette | same + `noctalia.nix:620-626` | code | pinned input | read | yes: design constraints | Med | verifier confirmed; not voted |
| E49 | `theblackdon/theme-switcher` plugin: theme carousel, images only, its palette is stripped by `noctaliaThemeOverride` on every `nos` | plugin source (fetched copy) | code | community plugin | read | no: fights the repo | Med | verifier confirmed; not voted |
| E51 | HyDE/hydenix, Caelestia, end-4, DMS replace the shell; waypaper, matugen and wallust need glue or generate palettes | sources in the workflow output | mixed | — | read | no | Low–Med | verifier confirmed; not voted |

Papers (E12–E15, [literature.md](literature.md)) are thin: four studies, one a preprint, none on status bars or red. They support bright accent text that isn't small on dark backgrounds, and find no hue effect on reading speed (E14).

**Vote.** Round one (opus + fable, 16 rows): all stood, none split. Round two (opus + fable, the 7 web-sourced rows the picks list): 6 stood, 1 didn't survive. Rows from this repo or its pinned inputs (E43–E51) are not voted; one verifier each confirmed them. Quotes are in flow.md.

**Didn't survive:** E38 as written ("… ships per-theme wallpapers"). opus: "the repo's main tree (471 paths, not truncated) has no wallpaper image files. Themes and their wallpapers are pulled from the external hyde-themes repo"; fable agrees. The palette half stands as E38b; the green family takes its wallpapers from gibranlp and Garden.

## Options

### Inspiration set (picked: wallpaper + palette pairs)

- **Pairs by family** (picked): red, green and dusk, as in the Answer. For: E35–E41, E1, E22. Against: no single rice carries the whole look. Effort: S (choose wallpaper files).
- Score-ranked top 6 on the full five-trait look (TKK13909, probe2k, rikod3, HyprValley Code RED, blue-monday, new-wave): superseded once the user dropped bar and font from "similar".
- Lite: knightfallxz alone (E1, E22).

### Accent source (picked: hand-picked custom palettes)

- **One hand-picked custom palette per wallpaper** (picked): `customPalettes`, accent sampled from the wallpaper, near-black surfaces tinted per wallpaper. For: E22, E24, E28, E43. Against: replaces desktop-redesign's stock Catppuccin Mocha; the palettes have to be written by hand. Effort: M (about 10 palettes × 16 roles; generating them from one accent each would shrink this).
- Wallpaper-generated single hue (`m3-monochrome`): no hand-picking, but the accent is not chosen (E25, E26).
- Lite: keep Mocha and give only the bar icons one hex (E23).

### Bar (picked: keep the current flat strip, recolour it)

- For: E1 (The Ghost is a flat strip), E23. Effort: none beyond the palette.

### Switcher (picked: Noctalia's own favorites)

- **Favorites** (picked): Noctalia's wallpaper panel for images and the mpvpaper panel for videos. Each wallpaper, or each video's still, is bound to its palette in `wallpaper.favorite`. For: E47, E43, E30. Against: E48 caveats, E46 (no starring in the GUI). Effort: S–M (one favorite and one seeded still per video).
- `theblackdon/theme-switcher` plugin: a carousel, but images only, and its palette is undone on every `nos` (E49).
- Lite: picker + transitions + one palette (E29, E33).
- Ruled out: other shells and frameworks, glue tools, specialisations (E51).

## Recommendation

Build the favorites switcher with one custom palette per wallpaper, in the three families; widen the wallpaper `transition` list beyond `fade` for image switches (E33). It is the only option that keeps the video wallpaper, needs no new tool and stays declarative.

What would change it:

- A run shows a video switch does *not* apply the favorite (E47 is read, not run): fall back to image wallpapers for the switcher (option B of the earlier Q4), or a `wallpaper_changed` hook (E31).
- The user wants to star wallpapers in the GUI: then the repo has to strip `wallpaper.favorite` from `settings.toml` like it does `[theme]`, or own the favorites in the GUI instead of Nix.
- Writing ~10 palettes by hand proves too slow: generate each palette from one accent hex in Nix, or use `m3-monochrome` for some wallpapers.

## Open questions

1. **Runtime check (a measurement here):** does a Nix-declared favorite on `~/.cache/noctalia/mpvpaper/<mangled>.jpg` switch the palette when that video is picked in the mpvpaper panel (E47, E48)? Does `noctalia config validate` (`checkConfig`) accept `wallpaper.favorite` with `custom_palette`?
2. **Wallpaper files:** the picks are other people's art in their repos, and this repo is public. Is committing them fine, or should wallpapers live outside git (e.g. a private input or a download step)? Videos are 11–13 MB each.
3. **desktop-redesign overlap:** that run still has Task 4 (live switch to stock Catppuccin Mocha) open. Finish it first, or fold it into the design that replaces its palette?
4. **Apps outside Noctalia's templates:** Stylix keeps a static Catppuccin Mocha base16 scheme for apps Noctalia doesn't template (`docs/decisions.md`). Those won't follow a runtime palette switch. Is that acceptable?
5. **Several monitors (deadPc):** one palette for all screens, decided by the last pick (E48). Fine?
6. **Exact hex values** per wallpaper are sampled during the design, not here.

Not checked: nothing was run on the live desktop; the video-to-palette chain is read from source only. Rows E43–E51 come from the pinned sources and were checked by one verifier, not voted. Third-party wallpaper licences were not checked.

## Wallpaper sources

Where each picked wallpaper or palette came from (user, 2026-12-14: "pls reference where we took them"). These links show the rice that uses each wallpaper, not the original artwork. Finding the bare image file, its artist and its licence is part of the design (Parking lot P2). None of these files is in this repo yet.

| family | used for | rice (where we found it) | image we judged | original wallpaper file / artist |
|---|---|---|---|---|
| red | wallpaper + palette | knightfallxz "Darkest Knight" — [repo](https://github.com/knightfallxz/Hyprland-Custom-Configuration/tree/master) | README screenshot | the README names `/assets/wallhaven-g77rjq.jpg` (a Wallhaven file name); artist not checked |
| red | wallpaper + palette | knightfallxz "The Ghost" — same repo | README screenshot | the README names `/assets/ghost.png`; artist not checked |
| red | wallpaper + palette | XADE — [imxade/dotbin](https://github.com/imxade/dotbin) | [wall1.png](https://codeberg.org/XADE/dotbin/wiki/raw/assets/wall1.png) (a full desktop screenshot, not the bare wallpaper) | not located |
| red | palette only | Narmis-E "Mardu (Red + Black + White)" — [hyprland-dots](https://github.com/Narmis-E/hyprland-dots) | [screenshot](https://user-images.githubusercontent.com/109248529/221400035-32215c77-6bc4-4779-b318-4b7d46604a7e.png) | — |
| green | wallpaper + palette | knightfallxz "Garden Theme" — same repo as above | README screenshot | not located |
| green | palette only | hyprdots "Decay-Green" — [prasanthrangan/hyprdots](https://github.com/prasanthrangan/hyprdots) (theme lives in HyDE-Project/hyde-themes) | [theme_decay_1.png](https://raw.githubusercontent.com/prasanthrangan/hyprdots/main/Source/assets/theme_decay_1.png) | — |
| green | wallpaper | gibranlp QARSlp (deprecated) — [repo](https://github.com/gibranlp/QARSlp) | [QARSlp2.png](https://github.com/gibranlp/QARSlp/blob/develop/screenshots/QARSlp2.png?raw=true) | the screenshot carries an "apofiss" (DeviantArt) watermark per the round-two verifier; not checked further |
| dusk | wallpaper | current video `wallpapers/video/anime-girl-near-car.mp4` (already in this repo) | `modules/home-manager/assets/mpvpaper-anime-girl-near-car.jpg` | origin not recorded in this repo |
| dusk | wallpaper | 1amSimp1e "late-night" — [1amSimp1e/dots](https://github.com/1amSimp1e/dots) | [preview.png](https://raw.githubusercontent.com/iamverysimp1e/dots/late-night-%F0%9F%8C%83/ScreenShots/HyprLand/preview.png) | not located |
| dusk | wallpaper | sudoharun "generic" — [sudoharun/dotfiles](https://github.com/sudoharun/dotfiles/tree/main) | [generic1.png](https://github.com/sudo-harun/dotfiles/raw/main/assets/generic1.png) | not located |
| dusk | wallpaper | adilhyz — [dotfiles-v1](https://github.com/adilhyz/dotfiles-v1) | [z.gif](https://github.com/adilhyz/dotfiles-v1/raw/master/preview/z.gif) (first frame) | not located |
