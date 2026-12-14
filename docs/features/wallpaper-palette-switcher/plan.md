# Wallpaper palette switcher: plan

<!-- glance -->
```
Plan: Wallpaper palette switcher: plan · 7 tasks · ~712 lines · 32 files
 1  [1 Ship the eleven palettes]
 2  [2 Fetch the paired images… ←1]
 3  [3 Bind both videos to the… ←2]
 4  [4 Drop panel favorites wh… ←3]
 5  [5 Rebuild and check the l… ←4]  [6 Let bat follow the swit… ←4]
 6  [7 Let the prompt follow t… ←6]

#  does                                                          files  adds                            size
1  Moves the eleven palette files into the Hyprland module and…  14     `modules/home-manager/windowM…  ~530
2  Downloads the nine paired images at build time into family …  5      `modules/home-manager/windowM…  ~90
3  Declares a favorite on each video's thumbnail path, so pick…  4      nothing new                     ~20
4  Extends the activation step that already removes the settin…  3      nothing new                     ~35
5  Applies Tasks 3–4 to the running deadPc session and checks …  0      nothing new                     ~0
6  Replaces the community `bat` template, whose `apply.sh` fai…  4      `programs.noctalia.settings.t…  ~25
7  Maps the starship palette's segment colours to the active p…  2      nothing new                     ~12
```
<!-- /glance -->

## Design

### Wiring map

| kind | where | what | req |
| --- | --- | --- | --- |
| entry point | `modules/home-manager/windowManager/hyprland/noctalia.nix:585` | `wallpaper` settings: gains the `favorite` list built from the pairs, one entry per paired image and one per video's thumbnail path, each naming its custom palette | R2, R3, R4 |
| module touched | `modules/home-manager/windowManager/hyprland/noctalia.nix:10` | `let`: imports the pairs from `wallpaper-pairs.nix`; the video favorites use `mangleCacheName`, already here | R1, R3 |
| module touched | `modules/home-manager/windowManager/hyprland/noctalia.nix:25` | beside the recursive `~/.config/wallpapers` link: one `home.file` per fetched image under `red/`, `green/`, `dusk/` | R1 |
| module touched | `modules/home-manager/windowManager/hyprland/noctalia.nix:30` | `programs.noctalia`: gains `customPalettes`, one per file in `palettes/` | R2, R10 |
| module touched | `modules/home-manager/windowManager/hyprland/noctalia.nix:613` | `noctaliaThemeOverride`: also strips `[[wallpaper.favorite]]` and `favorite = …` from `settings.toml` (D11, D17), so a stale copy saved by a GUI star can't shadow the Nix list | |
| module touched | `docs/decisions.md:9` | `#desktop`: "the palette … no longer follows the wallpaper" becomes untrue; gains the wallpaper sources and the GUI-star rule | R9 |
| module touched | `docs/decisions.md:39` | `#noctalia-plugins`: "the still … only serves the picker thumbnail (the palette is fixed)" becomes untrue; gains the Stop-first rule (D14) and the pinned still tiles (D18) | R3 |
| module touched | `docs/features/desktop-redesign/check.sh:77` | its `fixtures` array gains the favorites cases, so one runner tests the one activation snippet (D17) | |
| call site | `modules/home-manager/windowManager/hyprland/noctalia.nix:203` | `colors_changed` hook runs `_G.noctalia_apply()` on every palette change | R2 |
| must not change | `modules/home-manager/windowManager/hyprland/noctalia.nix:167` | `theme`: built-in Catppuccin stays the global palette that every wallpaper without a favorite falls back to | R4 |
| must not change | `modules/home-manager/windowManager/hyprland/noctalia.nix:621` | `noctaliaMpvpaperThumbnail` keeps seeding only the anime-girl still; the mpvpaper panel writes the kaneki-abyss one itself (D19) | R3 |
| must not change | `modules/home-manager/windowManager/hyprland/config.nix:416` | `_G.noctalia_apply` recolours border, glow and background from `noctalia.colors`; works for any palette | R2 |
| must not change | `modules/home-manager/windowManager/hyprland/noctalia.nix:212` | bar shape: 26 px flat strip, `capsule = false`, groups at opacity 0 | |
| must not change | `modules/home-manager/windowManager/hyprland/noctalia.nix:173` | the template list: every templated app follows whichever palette is active | R6 |
| must not change | `flake/lib/theme.nix:4` | Stylix `base16Scheme` (static, for apps Noctalia can't template) | |
| must not change | upstream noctalia-dev/noctalia@a7117a5f49069c0f539a000b96eadbd76d655309 `src/config/config_service.cpp:1765` | favorites are read from the merged config, so Nix-declared ones count | R2 |
| must not change | upstream noctalia-dev/noctalia@a7117a5f49069c0f539a000b96eadbd76d655309 `src/config/config_overrides.cpp:2378` | a favorite's `custom_palette` key | R2 |
| new file | `modules/home-manager/windowManager/hyprland/wallpaper-pairs.nix` | the pairs as data: per paired image its path under `wallpapers/`, URL, hash and palette name; per video its file name and palette name | R1, R9 |
| new file | `modules/home-manager/windowManager/hyprland/palettes/` | the eleven palette JSON files from this design (`docs/features/wallpaper-palette-switcher/palettes/`) | R5, R7, R10 |
| new file | `docs/features/wallpaper-palette-switcher/check.sh` | the feature's PASS/FAIL check over both hosts | |

### Flow

```flow
you     @1,1  You                                 {stage 2}
panel   @2,1  Wallpaper panel | image or video    {key, stage 2}
config  @3,1  Noctalia config | favorites         {stage 1}
nos     @4,1  nos | config.toml, palettes, files  {new, stage 1}
theme   @3,2  Theme service | custom palette      {stage 3}
apps    @2,2  Templates + hook | apps, Hyprland   {stage 3}
nos -> config: writes                 {new, stage 1}
you -> panel: picks                   {stage 2}
panel -> config: setWallpaper         {hot, stage 2}
config -> theme: favorite's palette   {new, hot, stage 3}
theme -> apps: colors_changed         {hot, stage 3}
stage 1: A rebuild writes the favorites, the palettes and the wallpaper files.
stage 2: You pick a wallpaper or a video in its panel.
stage 3: Its favorite's palette recolours the shell, the apps and Hyprland.
```

### Files

```files
+ modules/home-manager/windowManager/hyprland/wallpaper-pairs.nix  the pairs as data: path, source URL and hash, palette name
+ modules/home-manager/windowManager/hyprland/palettes/RiceDarkestKnight.json  red
+ modules/home-manager/windowManager/hyprland/palettes/RiceGhost.json  red
+ modules/home-manager/windowManager/hyprland/palettes/RiceMardu.json  red
+ modules/home-manager/windowManager/hyprland/palettes/RiceKanekiAbyss.json  red, the second video
+ modules/home-manager/windowManager/hyprland/palettes/RiceGarden.json  green
+ modules/home-manager/windowManager/hyprland/palettes/RiceColourFlow.json  green
+ modules/home-manager/windowManager/hyprland/palettes/RiceDecayGreen.json  green
+ modules/home-manager/windowManager/hyprland/palettes/RiceCarAtDusk.json  dusk, the anime-girl-near-car video
+ modules/home-manager/windowManager/hyprland/palettes/RiceLateNight.json  dusk
+ modules/home-manager/windowManager/hyprland/palettes/RiceRocketDusk.json  dusk
+ modules/home-manager/windowManager/hyprland/palettes/RiceDinerDusk.json  dusk
+ docs/features/wallpaper-palette-switcher/check.sh  the feature's check
~ modules/home-manager/windowManager/hyprland/noctalia.nix  customPalettes, fetched images, favorites built from the pairs
    ~ wallpaper  gains favorite
    ~ noctaliaThemeOverride  also strips wallpaper favorites
~ docs/features/wallpaper-palette-switcher/palette-check.mjs  also checks the family base
~ docs/features/desktop-redesign/check.sh  favorites fixtures for the shared activation step
~ docs/decisions.md  #desktop and #noctalia-plugins: the palette follows paired wallpapers; sources; GUI-star, Stop-first and still-tile rules
~ GLOSSARY.md  Wallpaper pair and Palette family
modules/home-manager/windowManager/hyprland/noctalia.nix uses modules/home-manager/windowManager/hyprland/wallpaper-pairs.nix
modules/home-manager/windowManager/hyprland/noctalia.nix uses modules/home-manager/windowManager/hyprland/palettes/RiceDarkestKnight.json
```

### Seams

- Active palette: resolved in Noctalia's theme service, from the favorite of the most recently applied wallpaper; never seen by `config.nix` (Hyprland reads `noctalia.colors`), the app templates, or any Nix module.
- Wallpaper → palette pairing: resolved in `wallpaper-pairs.nix` (data); `noctalia.nix` only maps it to Noctalia settings; never seen by `config.nix`, the palette files or the templates.

### Decisions

- **D1** What do wallpapers without a pair show? → The global palette, built-in Catppuccin (Mocha), unchanged (user, 2026-12-14).
- **D2** How are the palettes written? → In full by hand, all 15 roles and 22 terminal colours each, one per wallpaper (user, 2026-12-14: "A").
- **D3** Where do the paired wallpaper files come from? → `pkgs.fetchurl` at build time from the pinned URLs and hashes in `wallpaper-files.md`; Garden with `curlOptsList = ["-H" "Referer: https://www.pixiv.net/"]`; no artwork in git (user, 2026-12-14: "1").
- **D4** Which wallpapers? → Eight pairs (eleven after D16): Darkest Knight, The Ghost (red); Garden, Colour Flow (green); Car at Dusk (the anime-girl-near-car video), Late Night, Rocket Dusk, Diner Dusk (dusk). XADE dropped (no original found); Late Night and Diner Dusk use the rice's own file, Colour Flow the watermarked Wallhaven copy (my call, stated, not objected to).
- **D5** Who picks the colours? → Sampled from each wallpaper in this design, delivered as `palettes/<Name>.json`, judged live by the user after the build (user, 2026-12-14).
- **D6** Contrast floors → body text 7:1 on `surface`; accent, secondary text and `error` 4.5:1 on `surface`; accent 3:1 on `surface_container`; `outline_variant` 3:1 on `surface` and on `surface_container`; every ANSI colour but black 4.5:1 on the terminal background and within 40° of its usual hue; `bright.black` 3:1. Checked by `palette-check.mjs` (my call).
- **D7** Palette files: JSON or Nix attrsets? → JSON files in `modules/home-manager/windowManager/hyprland/palettes/`, passed as paths to `programs.noctalia.customPalettes` (the module links a path as-is, `nix/home-module.nix:27-34`), so the checked files are the shipped files (my call).
- **D8** Transitions → stay `["fade"]` (`docs/decisions.md` `#noctalia-plugins`: others fight the monitor zoom-out); the research's "widen the transitions" is dropped (my call).
- **D9** Where do the fetched images go? → `~/.config/wallpapers/{red,green,dusk}/<name>.<ext>` beside the recursive link, so the panel can be browsed by family; at the panel root all favorites are pinned anyway (my call; reason added after plan review).
- **D10** Palette names and grouping → `Rice<Name>` with `base` = `Rice Red`, `Rice Green`, `Rice Dusk`; the user saw the names on the preview; the anime-girl-near-car video's palette is `RiceCarAtDusk` (my call).
- **D11** Favorites saved from the panel → `noctaliaThemeOverride` also deletes `[[wallpaper.favorite]]` tables and a `favorite = …` key under `[wallpaper]` from `settings.toml` on every rebuild that changes the Home Manager generation, like `[theme]`, and keeps `[wallpaper.last]`, `[wallpaper.monitors.*]` and `[wallpaper.default]` (R8 needs them); stars and per-favorite palette edits made in the panel don't survive such a rebuild (user, 2026-12-14; builder check). Corrected at review (Fix 5): the step runs on every Home Manager activation, so also at each boot.
- **D12** desktop-redesign Task 4 → finished first (`/implement desktop-redesign`), before this build (user, 2026-12-14).
- **D13** Where are the wallpaper sources recorded (R9)? → a short table in `docs/decisions.md` `#desktop`: wallpaper, source URL, artist, stated terms (user, 2026-12-14).
- **D14** A video plays and the user picks an image → the user presses Stop in the mpvpaper panel first, then picks the image; nothing new is built, the rule goes into `docs/decisions.md` (user, 2026-12-14; builder check). Consequence: the seeded `"*"` video assignment shows the Car at Dusk still at every login (`mpvpaper_service.luau:411-420`), so after the rebuild the default look is the Car at Dusk palette, not Catppuccin. Corrected at review (Fix 4): only until Stop is first pressed; Stop empties the assignments and the seed runs only when that file is absent.
- **D15** A download source disappears → accepted: a fresh install or a rebuild after garbage collection fails until that pair is removed or re-pointed; written into `docs/decisions.md` (user, 2026-12-14; builder check).
- **D16** More pairs → eleven in all: add the `kaneki-abyss` video, hyprdots Decay-Green's wallpaper and Narmis-E's wallpaper, each located, hash-pinned and given its own sampled palette like the eight (user, 2026-12-14). Result: Mardu and Kaneki Abyss (red), Decay Green (green).
- **D17** Plan review: a star saves a copy of the whole list (Nix pairs included), which goes stale only after a later Nix edit; keep Task 4's strip? → Keep it, as a guard for G3 (not R8); its fixtures join desktop-redesign's `fixtures` array instead of a copied runner (user, 2026-12-14).
- **D18** Plan review: every favorite is pinned at the panel root, including the two video thumbnail tiles; picking one while the other video plays applies the wrong palette → document in `docs/decisions.md` `#noctalia-plugins` and accept; Task 5 looks at them live (user, 2026-12-14).
- **D19** Plan review: the kaneki-abyss still → not committed; its favorite names the cache path the mpvpaper panel writes when it opens (`panel.luau:166-199`); a pick within about a second of first opening the panel plays without the switch (user, 2026-12-14).
- **D20** Plan review: unrelated uncommitted work in the tree → committed or set aside by the user before Task 1; Task 1 starts by checking that only this run's files are uncommitted (user, 2026-12-14).
- **D21** Plan review, the remaining fixes → applied as recommended, stated to the user with the findings and not objected to: fixture trailing newlines; star before the Task 5 rebuild; an R4 live step; `git add -N` for new files; `curlOptsList = img.curlOptsList or []`; G4 checks the tracked wallpaper count; `palette-check.mjs` checks `base`; the copied `config validate` line dropped (desktop-redesign's script prints it); one live pick at the end of Task 2; names: "paired" for the feature's images and "pick" only for the click, `wallpaper-pairs.nix`, images get `path`, the check's cache-path helper is `thumbPath`, "rebuild" instead of "switch" in headings, the glossary's "Palette family" reworded (my call; confirmed at Gate 2).

## Global Constraints

- Active palette: resolved in Noctalia's theme service, from the favorite of the most recently applied wallpaper; never seen by `config.nix` (Hyprland reads `noctalia.colors`), the app templates, or any Nix module.
- Wallpaper → palette pairing: resolved in `wallpaper-pairs.nix` (data); `noctalia.nix` only maps it to Noctalia settings; never seen by `config.nix`, the palette files or the templates.
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- Stack skill: none in `stack-packs.md` matches this repo (Nix); none is loaded.
- Host scope: the shared `windowManager.hyprland` module both hosts import (deadPc, deadConvertible); never `hosts/*/home.nix`.
- The global palette stays `theme.source = "builtin"`, `builtin = "Catppuccin"`, `mode = "dark"` (D1); transitions stay `["fade"]` (D8); the bar settings and the template lists don't change.
- No third-party image enters git (D3): every paired image is a `pkgs.fetchurl` with the pinned URL and SRI hash from [wallpaper-files.md](wallpaper-files.md) (rows 1–3, 5–8 "Pins for fetchurl", rows 9–10 "Added pairs"); for rows 6 and 8 use the rice's own file (the raw GitHub URL), not the Wallhaven one.
- Palette files are the JSON files from this design, unchanged except by a recorded deviation; `node docs/features/wallpaper-palette-switcher/palette-check.mjs <files>` exits 0 on them.
- Every new file Nix reads is `git add -N`'d before the first eval that needs it (untracked files are invisible to the flake, `CLAUDE.md`).
- No restating comments; durable why goes to `docs/decisions.md`. No private values (`CLAUDE.md` "Private data"); the username comes from `vars.username` as in `noctalia.nix`.
- Commits: one Conventional Commits sentence, no co-author lines; stage only the task's own paths with `git add -- <paths>`; never `git add -A`.
- Every task ends with `bash docs/features/wallpaper-palette-switcher/check.sh .` and `bash docs/features/desktop-redesign/check.sh .` printing no `FAIL` line for the checks that exist so far.

## Test seams

- `docs/features/wallpaper-palette-switcher/check.sh` (new, Task 1) over `nix eval --raw .#nixosConfigurations.<host>.config --apply '<expr>'` for deadPc and deadConvertible, plus `palette-check.mjs` on the shipped palettes and `git ls-files wallpapers`: catches a missing or misnamed palette or family, a favorite naming a palette that isn't registered, an image outside its family folder, a third-party image committed, the global palette or transitions changing, a video favorite whose path differs from the plugin's thumbnail path; misses what only runs live (Noctalia applying a favorite, the mpvpaper plugin, how it looks).
- `bash docs/features/desktop-redesign/check.sh .`: the existing structural check plus its `noctaliaThemeOverride` fixture runner, which gains the favorites cases (Task 4); catches the extended activation step leaving favorites, breaking the `[theme]` strip or touching other tables; misses Noctalia's own serialisation (the fixture shapes come from a toml++ 3.4.0 run in plan review).
- Host builds (`nix build .#nixosConfigurations.<host>.config.system.build.toplevel --no-link`): fetch every image (hash mismatch, dead URL, pixiv `Referer`) and build `config.toml` through `config validate`; miss runtime behaviour.
- The live session after `nos` (Noctalia's wallpaper and mpvpaper panels, `hyprctl getoption general:col.active_border`, `settings.toml`): catches a favorite not applying, the video thumbnail path not matching the plugin's, a GUI star surviving; needs the live system rebuilt.

## Review Focus

- A favorite whose `custom_palette` names a file Noctalia can't find falls back to the built-in `Noctalia` palette, not Catppuccin (`docs/user/theming/index.mdx`, `custom_palette`): every favorite's palette must be a registered `customPalettes` key. Owned by Task 2 (check line "every favorite names a registered palette").
- Starring writes `[[wallpaper.favorite]]` blocks after `[wallpaper.monitors.*]`; un-starring the last one writes `favorite = []` under an indented `[wallpaper]`; both go, and `[wallpaper.last]` / `[wallpaper.monitors.*]` stay byte-identical. Owned by Task 4 (fixtures).
- The video favorite's path must equal the plugin's thumbnail path byte for byte (`CACHE_DIR .. "/" .. path:gsub("[^%w]", "_") .. ".jpg"`, `mpvpaper_service.luau:413`), or the video plays with Catppuccin. Owned by Task 3 (check line built from the same mangling).
- Fresh install or garbage-collected store: the build downloads all nine images; Garden needs the pixiv `Referer` header or it gets 403. Owned by Task 2 (host build step).
- deadConvertible's single eDP-1 output: the same favorites apply there; nothing in `hosts/*/home.nix` changes. Owned by Task 1 (check.sh runs every line for both hosts).

---

### Task 1: Ship the eleven palettes

**Does:** Moves the eleven palette files into the Hyprland module and registers each one with Noctalia, so they appear in its palette picker grouped by family; adds the feature's check script.
**Delivers:** R5, R7, R10
**Depends on:** none
**Adds:** `modules/home-manager/windowManager/hyprland/palettes/*.json` (11 files); `programs.noctalia.customPalettes.<Name>` for each; `docs/features/wallpaper-palette-switcher/check.sh`
**Size:** ~530

**Files:**
- Create: `modules/home-manager/windowManager/hyprland/palettes/RiceDarkestKnight.json`
- Create: `modules/home-manager/windowManager/hyprland/palettes/RiceGhost.json`
- Create: `modules/home-manager/windowManager/hyprland/palettes/RiceMardu.json`
- Create: `modules/home-manager/windowManager/hyprland/palettes/RiceKanekiAbyss.json`
- Create: `modules/home-manager/windowManager/hyprland/palettes/RiceGarden.json`
- Create: `modules/home-manager/windowManager/hyprland/palettes/RiceColourFlow.json`
- Create: `modules/home-manager/windowManager/hyprland/palettes/RiceDecayGreen.json`
- Create: `modules/home-manager/windowManager/hyprland/palettes/RiceCarAtDusk.json`
- Create: `modules/home-manager/windowManager/hyprland/palettes/RiceLateNight.json`
- Create: `modules/home-manager/windowManager/hyprland/palettes/RiceRocketDusk.json`
- Create: `modules/home-manager/windowManager/hyprland/palettes/RiceDinerDusk.json`
- Modify: `modules/home-manager/windowManager/hyprland/noctalia.nix`
- Modify: `docs/features/wallpaper-palette-switcher/palette-check.mjs`
- Create: `docs/features/wallpaper-palette-switcher/check.sh`

```files
~ modules/home-manager/windowManager/hyprland/noctalia.nix  registers the palettes
    ~ programs.noctalia  gains customPalettes
```

- [ ] **Step 1: Check the starting point (D12, D20)**

Run: `grep -E '^phase:' docs/features/desktop-redesign/flow.md; git status --porcelain`
Expected: desktop-redesign is past `execute` (its Task 4 done); every uncommitted path is under `docs/features/wallpaper-palette-switcher/` or is `GLOSSARY.md`. Otherwise stop and ask the owner to finish desktop-redesign and commit or set aside the rest.

- [ ] **Step 2: Write the check script with the palette lines**

`check.sh` follows `docs/features/desktop-redesign/check.sh` (same `ok` helper, both hosts, `sed` host prefix, exit 1 on any FAIL). First lines:

```nix
(ok "R10 eleven palettes registered"
  (attrNames (hm.programs.noctalia.customPalettes or {}) == [
    "RiceCarAtDusk" "RiceColourFlow" "RiceDarkestKnight" "RiceDecayGreen" "RiceDinerDusk" "RiceGarden"
    "RiceGhost" "RiceKanekiAbyss" "RiceLateNight" "RiceMardu" "RiceRocketDusk"]))
(ok "keep: global palette built-in Catppuccin, dark"
  ((s.theme.source or "") == "builtin" && (s.theme.builtin or "") == "Catppuccin" && (s.theme.mode or "") == "dark"))
(ok "keep: transitions fade only" ((s.wallpaper.transition or null) == ["fade"]))
```

After the eval loop, one line: `node docs/features/wallpaper-palette-switcher/palette-check.mjs modules/home-manager/windowManager/hyprland/palettes/*.json` → `PASS/FAIL R5 R7 R10 palettes readable, ANSI hues kept, family base set`. In `palette-check.mjs` add one check: `p.base` is one of `"Rice Red"`, `"Rice Green"`, `"Rice Dusk"`.

- [ ] **Step 3: Run it to see the palette lines fail**

Run: `bash docs/features/wallpaper-palette-switcher/check.sh .`
Expected: `FAIL deadPc R10 eleven palettes registered` (and for deadConvertible), the palette-check line `FAIL` (no files there yet), the `keep:` lines `PASS`.

- [ ] **Step 4: Move the palettes and register them**

Move `docs/features/wallpaper-palette-switcher/palettes/*.json` to `modules/home-manager/windowManager/hyprland/palettes/` with `mv` (they are untracked), update the run's link in flow.md Artifacts, and `git add -N modules/home-manager/windowManager/hyprland/palettes`. In `noctalia.nix` set `programs.noctalia.customPalettes` from the directory listing: `builtins.readDir ./palettes`, each `<Name>.json` → `<Name> = ./palettes/<Name>.json;` (`lib.removeSuffix ".json"`), so a new palette is one new file.

- [ ] **Step 5: Run the checks**

Run: `bash docs/features/wallpaper-palette-switcher/check.sh . && bash docs/features/desktop-redesign/check.sh .`
Expected: no `FAIL` line in either.

- [ ] **Step 6: Commit**

```bash
git add -- modules/home-manager/windowManager/hyprland/palettes modules/home-manager/windowManager/hyprland/noctalia.nix docs/features/wallpaper-palette-switcher/check.sh docs/features/wallpaper-palette-switcher/palette-check.mjs
git commit -m "feat(noctalia): ship eleven one-accent palettes for the wallpaper pairs"
```

### Task 2: Fetch the paired images and bind each to its palette

**Does:** Downloads the nine paired images at build time into family folders under `~/.config/wallpapers/`, declares one wallpaper favorite per image that applies its palette when the image is picked, and proves one pick on the live desktop.
**Delivers:** R1, R2, R4, R6, R9
**Depends on:** Task 1
**Adds:** `modules/home-manager/windowManager/hyprland/wallpaper-pairs.nix` (attrset `{ images = [ { path; url; hash; palette; curlOptsList ? [] } ]; videos = [ { file; palette; } ]; }`); `settings.wallpaper.favorite`
**Size:** ~90

**Files:**
- Create: `modules/home-manager/windowManager/hyprland/wallpaper-pairs.nix`
- Modify: `modules/home-manager/windowManager/hyprland/noctalia.nix`
- Modify: `docs/features/wallpaper-palette-switcher/check.sh`
- Modify: `docs/decisions.md`
- Modify: `GLOSSARY.md`

```files
~ modules/home-manager/windowManager/hyprland/noctalia.nix  fetches the images and declares the favorites
    ~ home.file  one entry per fetched image
    ~ wallpaper  gains favorite
```

**Interfaces:**
- Consumes: the `customPalettes` keys from Task 1.
- Produces: `wallpaper-pairs.nix` evaluates (plain `import`, no arguments) to `{ images; videos; }`; `videos` is `[]` until Task 3.

- [ ] **Step 1: Add the check lines**

```nix
(ok "R1 nine images under their family folders"
  (filter (n: match "\\.config/wallpapers/(red|green|dusk)/.*" n != null) (attrNames hm.home.file) == [
    ".config/wallpapers/dusk/diner-dusk.webp" ".config/wallpapers/dusk/late-night.jpg" ".config/wallpapers/dusk/rocket-dusk.jpg"
    ".config/wallpapers/green/colour-flow.jpg" ".config/wallpapers/green/decay-green.png" ".config/wallpapers/green/garden.png"
    ".config/wallpapers/red/darkest-knight.jpg" ".config/wallpapers/red/mardu.png" ".config/wallpapers/red/the-ghost.png"]))
(ok "R2 every image has a favorite with a custom palette"
  (let fav = s.wallpaper.favorite or [];
   in length (filter (f: match ".*/\\.config/wallpapers/(red|green|dusk)/.*" f.path != null) fav) == 9
      && all (f: (f.palette_source or "") == "custom") fav))
(ok "R2 every favorite names a registered palette"
  (all (f: hm.programs.noctalia.customPalettes ? ${f.custom_palette or ""}) (s.wallpaper.favorite or [])))
```

Add `filter length attrNames` to the script's `inherit (builtins)` line. After the eval loop, one line with a single label: `ok`-style `PASS/FAIL G4 no paired image is tracked`, PASS when `git ls-files wallpapers | wc -l` is `29` (the 27 images and 2 videos tracked today).

- [ ] **Step 2: Run it to see the new lines fail**

Run: `bash docs/features/wallpaper-palette-switcher/check.sh .`
Expected: `FAIL … R1 nine images …`, `FAIL … R2 every image has a favorite …`; Task 1's lines and G4 `PASS`.

- [ ] **Step 3: Write `wallpaper-pairs.nix` and map it in `noctalia.nix`**

`images`, in this order (path under `wallpapers/` → palette; URL and hash from wallpaper-files.md, the row in brackets):

| path | palette | source row |
| --- | --- | --- |
| `red/darkest-knight.jpg` | RiceDarkestKnight | 1 |
| `red/the-ghost.png` | RiceGhost | 2 |
| `red/mardu.png` | RiceMardu | 10 |
| `green/garden.png` | RiceGarden | 3, `curlOptsList = ["-H" "Referer: https://www.pixiv.net/"]` |
| `green/colour-flow.jpg` | RiceColourFlow | 5 |
| `green/decay-green.png` | RiceDecayGreen | 9 |
| `dusk/late-night.jpg` | RiceLateNight | 6 (rice file) |
| `dusk/rocket-dusk.jpg` | RiceRocketDusk | 7 |
| `dusk/diner-dusk.webp` | RiceDinerDusk | 8 (rice file) |

`git add -N modules/home-manager/windowManager/hyprland/wallpaper-pairs.nix`. In `noctalia.nix`: `pairs = import ./wallpaper-pairs.nix;` in the `let`. For each image, `home.file.".config/wallpapers/${img.path}".source = pkgs.fetchurl { inherit (img) url hash; curlOptsList = img.curlOptsList or []; name = "wallpaper-" + baseNameOf img.path; };`. `settings.wallpaper.favorite` = one `{ path = "/home/${vars.username}/.config/wallpapers/${img.path}"; palette_source = "custom"; custom_palette = img.palette; }` per image (no `theme_mode`: the global `dark` applies).

- [ ] **Step 4: Build both hosts (downloads every image)**

Run: `nix build --no-link .#nixosConfigurations.deadPc.config.system.build.toplevel .#nixosConfigurations.deadConvertible.config.system.build.toplevel`
Expected: success; no hash mismatch, no 403.

- [ ] **Step 5: Record it in `docs/decisions.md` `#desktop` and `GLOSSARY.md`**

Rewrite the palette paragraph (`docs/decisions.md:9`): the global palette is built-in Catppuccin, and each paired wallpaper switches to its own palette through a Nix-declared favorite; the pairs live in `wallpaper-pairs.nix`, the palettes in `palettes/`. Add the sources table (D13): wallpaper, source URL, artist (or "not stated"), stated terms, from wallpaper-files.md. Add D15 in one sentence. `GLOSSARY.md` already holds "Wallpaper pair" and "Palette family" (written in this design); check they still match what was built and commit them here.

- [ ] **Step 6: Run the checks**

Run: `bash docs/features/wallpaper-palette-switcher/check.sh . && bash docs/features/desktop-redesign/check.sh .`
Expected: no `FAIL` line.

- [ ] **Step 7: Commit**

```bash
git add -- modules/home-manager/windowManager/hyprland/wallpaper-pairs.nix modules/home-manager/windowManager/hyprland/noctalia.nix docs/features/wallpaper-palette-switcher/check.sh docs/decisions.md GLOSSARY.md
git commit -m "feat(noctalia): fetch the paired wallpapers and apply each one's palette when it is picked"
```

- [ ] **Step 8: Prove one pick live (R2, R4)**

Run: `nos` (Home Manager–only change; `CLAUDE.md` allows `nos` on nix-mineral hosts for dotfile changes; if deadPc was not rebuilt after the D20 commits and they carry system changes, run `sudo nixos-rebuild boot --flake .#deadPc` and reboot instead). Press Stop in the mpvpaper panel, pick `red/darkest-knight.jpg` in the wallpaper panel, then run `hyprctl getoption general:col.active_border`.
Expected: the bar turns crimson on slate and the gradient contains `e53a67`. Then pick `misty-boat.jpg`: the bar returns to Mocha and `e53a67` is gone (R4). If the pick doesn't switch, stop: the favorite → palette chain (read from source only) doesn't hold, and Tasks 3–4 wait for a decision.

### Task 3: Bind both videos to their palettes

**Does:** Declares a favorite on each video's thumbnail path, so picking a video in the mpvpaper panel, or the login start, applies that video's palette.
**Delivers:** R3
**Depends on:** Task 2
**Adds:** nothing new
**Size:** ~20

**Files:**
- Modify: `modules/home-manager/windowManager/hyprland/wallpaper-pairs.nix`
- Modify: `modules/home-manager/windowManager/hyprland/noctalia.nix`
- Modify: `docs/features/wallpaper-palette-switcher/check.sh`
- Modify: `docs/decisions.md`

```files
~ modules/home-manager/windowManager/hyprland/noctalia.nix  video favorites
    ~ wallpaper  gains the video favorites
```

**Interfaces:**
- Consumes: `pairs.videos` shape from Task 2.

- [ ] **Step 1: Add the check line**

```nix
(ok "R3 each video has a favorite on its plugin thumbnail path"
  (let fav = s.wallpaper.favorite or [];
       thumbPath = file: "/home/deadmade/.cache/noctalia/mpvpaper/"
         + replaceStrings ["/" "." "-"] ["_" "_" "_"] "/home/deadmade/.config/wallpapers/video/${file}" + ".jpg";
   in all (v: any (f: f.path == thumbPath v.file && f.custom_palette == v.palette) fav)
        [{file = "anime-girl-near-car.mp4"; palette = "RiceCarAtDusk";} {file = "kaneki-abyss.mp4"; palette = "RiceKanekiAbyss";}]))
```

(`thumbPath` mirrors the plugin's `path:gsub("[^%w]", "_")`; the video paths contain only letters, digits, `/`, `.` and `-`.)

- [ ] **Step 2: Run it to see it fail**

Run: `bash docs/features/wallpaper-palette-switcher/check.sh .`
Expected: the new line `FAIL`; earlier lines `PASS`.

- [ ] **Step 3: Add the videos and their favorites**

`videos = [ { file = "anime-girl-near-car.mp4"; palette = "RiceCarAtDusk"; } { file = "kaneki-abyss.mp4"; palette = "RiceKanekiAbyss"; } ];`. In `noctalia.nix`, `settings.wallpaper.favorite` gains `{ path = "${config.xdg.cacheHome}/noctalia/mpvpaper/${mangleCacheName "/home/${vars.username}/.config/wallpapers/video/${v.file}"}.jpg"; palette_source = "custom"; custom_palette = v.palette; }` per video. `noctaliaMpvpaperThumbnail` and `videoWallpaper` stay as they are (D19).

- [ ] **Step 4: Record it in `docs/decisions.md` `#noctalia-plugins`**

Rewrite the still sentence (`docs/decisions.md:39`): the cached still is the picker thumbnail and the path each video's favorite names; the anime-girl one is seeded for login, the panel writes the others when it opens (D19). Add D14 in one sentence (Stop first; the login look is the Car at Dusk palette) and D18 in one sentence (the two thumbnail tiles pinned at the panel root are the videos' palette hooks, not wallpapers to pick).

- [ ] **Step 5: Run the checks**

Run: `bash docs/features/wallpaper-palette-switcher/check.sh . && bash docs/features/desktop-redesign/check.sh .`
Expected: no `FAIL` line.

- [ ] **Step 6: Commit**

```bash
git add -- modules/home-manager/windowManager/hyprland/wallpaper-pairs.nix modules/home-manager/windowManager/hyprland/noctalia.nix docs/features/wallpaper-palette-switcher/check.sh docs/decisions.md
git commit -m "feat(noctalia): apply each video's palette when it plays"
```

### Task 4: Drop panel favorites when the Home Manager generation changes

**Does:** Extends the activation step that already removes the settings window's `[theme]` overrides so it also removes favorites saved from the wallpaper panel, keeping the Nix list in charge after a rebuild (G3, D17; no requirement of its own).
**Delivers:** none (guards G3, D17)
**Depends on:** Task 3
**Adds:** nothing new
**Size:** ~35

**Files:**
- Modify: `modules/home-manager/windowManager/hyprland/noctalia.nix`
- Modify: `docs/features/desktop-redesign/check.sh`
- Modify: `docs/decisions.md`

```files
~ modules/home-manager/windowManager/hyprland/noctalia.nix  activation also strips favorites
    ~ noctaliaThemeOverride  strips [[wallpaper.favorite]] and favorite = …
```

- [ ] **Step 1: Add the fixtures to desktop-redesign's `fixtures` array**

Cases (before → after; every "before" ends in `\n`, and every rewritten "after" ends in `\n` because gawk ends the last record with one):

- `favorites stars`: `[lockscreen]\nenabled = false\n\n[wallpaper.last]\npath = "/x.jpg"\n\n[[wallpaper.favorite]]\npath = "/a.jpg"\n\n[[wallpaper.favorite]]\npath = "/b.jpg"\npalette_source = "custom"\ncustom_palette = "X"\n` → `[lockscreen]\nenabled = false\n\n[wallpaper.last]\npath = "/x.jpg"\n\n`
- `favorites unstarred all`: `[wallpaper]\nfavorite = []\n\n    [wallpaper.last]\n    path = "/x.jpg"\n` → `[wallpaper]\n\n    [wallpaper.last]\n    path = "/x.jpg"\n`
- `favorites and theme`: `[theme]\nsource = "custom"\n\n[wallpaper.monitors.DP-3]\npath = "/m.jpg"\n\n[[wallpaper.favorite]]\npath = "/a.jpg"\n` → `[wallpaper.monitors.DP-3]\npath = "/m.jpg"\n\n`

The existing `no theme` and `absent` cases already cover "nothing to strip".

- [ ] **Step 2: Run it to see the new fixtures fail**

Run: `bash docs/features/desktop-redesign/check.sh .`
Expected: `FAIL deadPc R4 fixture favorites stars`, `favorites unstarred all`, `favorites and theme`; the existing fixtures `PASS`.

- [ ] **Step 3: Extend `noctaliaThemeOverride`**

The `grep -Eq` guard also matches `^[[:space:]]*\[\[wallpaper\.favorite\]\]` and `^[[:space:]]*favorite[[:space:]]*=`; the awk sets `skip` for a `[[wallpaper.favorite]]` header as for a theme header, tracks whether the current table is `[wallpaper]`, and drops a `favorite = …` line inside it. Every other line is printed unchanged.

- [ ] **Step 4: Record it in `docs/decisions.md` `#desktop`**

Extend the GUI-overrides paragraph: a star saves a copy of the whole favorites list to `settings.toml`, which shadows the Nix list once the pairs change; so the step also deletes `[[wallpaper.favorite]]` and `favorite = []` on every rebuild that changes the Home Manager generation. Declare favorites in `wallpaper-pairs.nix`; don't star in the panel.

- [ ] **Step 5: Run the checks**

Run: `bash docs/features/wallpaper-palette-switcher/check.sh . && bash docs/features/desktop-redesign/check.sh .`
Expected: no `FAIL` line.

- [ ] **Step 6: Commit**

```bash
git add -- modules/home-manager/windowManager/hyprland/noctalia.nix docs/features/desktop-redesign/check.sh docs/decisions.md
git commit -m "fix(noctalia): drop wallpaper favorites saved from the panel so the declared pairs stay in charge"
```

### Task 5: Rebuild and check the live desktop

**Does:** Applies Tasks 3–4 to the running deadPc session and checks what only the live desktop shows: both videos recolour, the choice survives a restart, a panel star is dropped by the rebuild, and the pinned thumbnail tiles look as D18 says.
**Delivers:** R3, R4, R6, R8
**Depends on:** Task 4
**Adds:** nothing new
**Size:** ~0

**Files:** none (verification only)

- [ ] **Step 1: Star before the rebuild**

Star any wallpaper in the panel, then run `grep -c 'wallpaper.favorite' ~/.local/state/noctalia/settings.toml`.
Expected: `≥ 1`.

- [ ] **Step 2: Rebuild**

Run: `nos` (its Home Manager generation is new, since Tasks 3–4 changed it), then the same grep; then pick `anime-girl-near-car.mp4` in the mpvpaper panel.
Expected: `0`; the video plays in the Car at Dusk palette (`hyprctl getoption general:col.active_border` contains `e15c61`). `noctalia msg color-scheme-get` only echoes the config (desktop-redesign D19), so it can't show a favorite's palette.

- [ ] **Step 3: Pick the other video (R3)**

In the mpvpaper panel, pick `kaneki-abyss.mp4`.
Expected: the video plays and the gradient contains `fa3e44` (Kaneki Abyss primary).

- [ ] **Step 4: Image, then an old wallpaper (R4, R6)**

Press Stop, pick `green/garden.png`: the bar turns green and a new ghostty window uses the palette. Pick `misty-boat.jpg`: the desktop returns to Mocha.

- [ ] **Step 5: Restart (R8)**

Pick `dusk/rocket-dusk.jpg`, then run `systemctl --user restart noctalia`.
Expected: the same wallpaper and palette come back.

- [ ] **Step 6: Look at the pinned tiles (D18)**

Open the wallpaper panel root.
Expected: eleven pinned tiles, two of them the videos' thumbnails; nothing else to do.

### Task 6: Let bat follow the switch

**Does:** Replaces the community `bat` template, whose `apply.sh` fails on every switch at `touch ~/.config/bat/config` (Home Manager links that file read-only), with a user template that renders the same `bat.tmTheme` from a pinned copy of noctalia-dev/community-templates and runs `bat cache --build` as its post hook, so bat shows the active pair's colours.
**Delivers:** R6 (bat)
**Depends on:** Task 4
**Added:** 2026-12-14, by the user's decision "Apps that don't follow the switch".
**Adds:** `programs.noctalia.settings.theme.templates.user.bat` (`input_path` from `pkgs.fetchFromGitHub` noctalia-dev/community-templates rev `14349fc22bac47dcce24c1c0eba0511e8cbfbbd6`, `output_path` `~/.config/bat/themes/noctalia.tmTheme`, `post_hook` = bat's `cache --build`); `"bat"` leaves `community_ids`
**Size:** ~25

**Files:**
- Modify: `modules/home-manager/windowManager/hyprland/noctalia.nix`
- Modify: `docs/features/wallpaper-palette-switcher/check.sh`
- Modify: `docs/features/desktop-redesign/check.sh`
- Modify: `docs/decisions.md`

- [ ] **Step 1: Add the check line, and update desktop-redesign's template-ids line** (it pins `community_ids` with `bat`): `R6 bat theme from a pinned user template that rebuilds bat's cache`: `community_ids` lacks `"bat"`, `user.bat.input_path` matches `.*-source/bat/bat\.tmTheme`, `user.bat.output_path` ends in `/bat/themes/noctalia.tmTheme`, `user.bat.post_hook` matches `.*/bin/bat cache --build`.
- [ ] **Step 2: Run check.sh, see the new line FAIL.**
- [ ] **Step 3: Implement** in `noctalia.nix`: drop `"bat"` from `community_ids`; add `user.bat` beside `user.starship` with `post_hook = "${lib.getExe config.programs.bat.package} cache --build"`. `programs.bat.config.theme = "noctalia"` (`terminal/zsh.nix`) stays.
- [ ] **Step 4: Record it in `docs/decisions.md` `#desktop`:** the community list loses bat; bat is a pinned user template because the community hook can't write HM's read-only bat config.
- [ ] **Step 5: Run both checks** (no FAIL) and build deadPc.
- [ ] **Step 6: Commit** `fix(noctalia): theme bat from a pinned user template so its cache rebuilds on every palette change`.

### Task 7: Let the prompt follow the accent

**Does:** Maps the starship palette's segment colours to the active palette's accent roles, so the prompt takes each pair's accent: `peach` (directory) and `mauve` (time) → `primary`, `green` (git) and `blue` (docker) → `secondary`, `teal` (languages) → `tertiary`; `base`, `mantle`, `surface0`, `text`, `red` and `lavender` stay as they are. Under the global Catppuccin palette the prompt takes Catppuccin's accent roles too.
**Delivers:** user decision (extends R6 to the prompt's segment colours)
**Depends on:** Task 6
**Added:** 2026-12-14, by the user's decision "Apps that don't follow the switch".
**Adds:** nothing new
**Size:** ~12

**Files:**
- Modify: `modules/home-manager/terminal/starship/noctalia-palette.tmpl`
- Modify: `docs/features/wallpaper-palette-switcher/check.sh`

- [ ] **Step 1: Add the check line** (bash, after the eval loop): `R6 prompt segments use the accent roles`: `noctalia-palette.tmpl` maps `peach` and `mauve` to `colors.primary`, `green` and `blue` to `colors.secondary`, `teal` to `colors.tertiary`.
- [ ] **Step 2: Run check.sh, see it FAIL.**
- [ ] **Step 3: Change the five lines** and the template's header comment (it says the tokens are the 16 ANSI colours).
- [ ] **Step 4: Run both checks** (no FAIL).
- [ ] **Step 5: Commit** `feat(starship): colour the prompt segments with the active palette's accent`.
- [ ] **Step 6 (live, with Tasks 6–7):** after `nos`, pick a paired image: a new prompt line takes its accent; `bat` on a file shows its colours; the noctalia journal shows no bat hook failure. Contrast measured in design: every pair's primary, secondary and tertiary read ≥ 4.7:1 on its terminal background.
