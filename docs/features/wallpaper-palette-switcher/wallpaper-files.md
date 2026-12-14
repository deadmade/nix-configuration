# Wallpaper files: originals, artists, terms

Checked 2026-12-14. Goal: a stable direct URL per picked wallpaper so a `pkgs.fetchurl` can pull it instead of committing third-party art to this public repo. Starting list: [`../awesome-rices-picks/research.md`](../awesome-rices-picks/research.md), section "Wallpaper sources".

Method: GitHub tree API and a blobless clone of every rice repo (all branches, full history); then the image the rice shows was matched to a bare file, either by name or by a perceptual comparison against Wallhaven and pixiv thumbnails (a match was only accepted when the next-best candidate scored several times worse). Where a Wallhaven file has the same sha256 as the repo file, it is marked "byte-identical". Wallhaven metadata comes from its public API (`https://wallhaven.cc/api/v1/w/<id>`).

## Table

| # | wallpaper | direct URL (pinned) | original source | artist | licence/terms (quoted) | resolution | fetchurl-stable? |
|---|---|---|---|---|---|---|---|
| 1 | knightfallxz "Darkest Knight" (Batmobile and Batman in fog). Correction: the file is `assets/batman.jpg`, not `wallhaven-g77rjq.jpg` | `https://raw.githubusercontent.com/knightfallxz/Hyprland-Custom-Configuration/d9d5636e5a2d907443c782ef6ce5bcdbe70049cb/assets/batman.jpg` | Wallhaven [o31qk7](https://wallhaven.cc/w/o31qk7), byte-identical, `https://w.wallhaven.cc/full/o3/wallhaven-o31qk7.jpg` | not stated (Wallhaven uploader `2tgz`, source field empty; tags Batman, Batmobile, The Batman (2022)) | none on the page. Wallhaven terms only say the uploader keeps rights: "You retain any and all of your rights to any Content you submit" | 3840x2160 JPEG, 7,072,964 B | yes (commit-pinned raw, and Wallhaven full) |
| 2 | knightfallxz "The Ghost" (red and black Simon "Ghost" Riley art) | `https://raw.githubusercontent.com/knightfallxz/Hyprland-Custom-Configuration/d9d5636e5a2d907443c782ef6ce5bcdbe70049cb/assets/ghost.png` | Wallhaven [3lzjev](https://wallhaven.cc/w/3lzjev), byte-identical, `https://w.wallhaven.cc/full/3l/wallhaven-3lzjev.png` | not stated (Wallhaven uploader `ishimuradesigns`, source field empty; tagged Call of Duty: Modern Warfare 2) | none on the page. Wallhaven terms as in row 1 | 3840x2160 PNG, 12,841,247 B | yes |
| 3 | knightfallxz "Garden Theme" (green rainy road, girl in green hood, mountain, lightning) | `https://i.pximg.net/img-original/img/2023/01/14/22/06/13/104516580_p0.png` (needs `Referer: https://www.pixiv.net/`, 403 without). Not in the knightfallxz repo | pixiv [104516580](https://www.pixiv.net/en/artworks/104516580) "雨に沿って 心は隠って" (posted 2023-01-14), matched from the README screenshot, which also carries an "@OshinoUomi" watermark | Uomi (`@OshinoUomi`, pixiv user 11065404). pixiv's API returns `aiType: 2` for the work (its AI-generated marker, as I understand it) and the artist's X bio describes AI plus hand work | X bio, https://x.com/OshinoUomi: "個人壁紙利用はご自由に" (personal wallpaper use is free) and "イラストの無断転載/使用ご遠慮ください" (please do not repost or use illustrations without permission; the bio then says retweets are fine) | 2000x1337 PNG (3:2), 3,685,431 B | no: pixiv needs a Referer header and the work can be deleted; no mirror found |
| 4 | XADE (near-black rainy anime girl in gas mask with rifle, orange-red light) | not found. Neither `imxade/dotbin` nor `XADE/dotbin` (all branches, full history) contains the image; `wall1.png` on the wiki is a 1366x768 desktop screenshot | not found. The screenshot carries a "VK.COM/RAIDYHD" watermark (a VK wallpaper community and Wallhaven uploader `RaidyHD`, who writes "if you use my wallpaper please specify me"); a collector's mark, not shown to be the artist | not found | none found | screenshot only: 1366x768 | n/a |
| 5 | gibranlp QARSlp (dark navy, black cat and a glass of green liquid, green smoke) | not in the repo. Best stable copy: `https://w.wallhaven.cc/full/0j/wallhaven-0j8lwp.jpg` (a re-upload with the artist's watermark) | DeviantArt [colour flow](https://www.deviantart.com/apofiss/art/colour-flow-192914680), Jan 10, 2011; Wallhaven [0j8lwp](https://wallhaven.cc/w/0j8lwp) names it as its source | Apofiss (DeviantArt `apofiss`); the screenshot's vertical edge text reads "apofiss.deviantart.com" | DeviantArt page shows only "© 2011 - 2026 Apofiss" and no Creative Commons licence, so all rights reserved | DeviantArt original 1920x1080, 1.23 MB; Wallhaven copy 1920x1080 JPEG, 201,212 B, watermarked | copy: yes, but watermarked and a re-upload by a deleted account. DeviantArt original: no (token-signed download) |
| 6 | 1amSimp1e "late-night" (girl with a gun by a car with headlights, wet road, blue dusk) | `https://raw.githubusercontent.com/1amSimp1e/dots/a11acc96632daa5b9fb646e09094675bcf7dc599/configs/hypr/wallpapers/night.jpg` (branch `late-night-🌃`, 1920x1080) | pixiv [53773742](https://www.pixiv.net/en/artworks/53773742) "ADO16" (2015-11-28). The rice file is a downscale of Wallhaven [lm38ep](https://wallhaven.cc/w/lm38ep), `https://w.wallhaven.cc/full/lm/wallhaven-lm38ep.png` (PSNR 51.8 dB against it) | DANGERDROP (pixiv user 341407). The image's own caption reads "(C) 2015 ASTG \| http://dangerdrop.tumblr.com/" | no licence found. Only the caption above, so all rights reserved. The repo's GPL-3.0 licence covers the repo's own files, not this art | rice file 1920x1080 JPEG, 614,112 B; Wallhaven 3840x2160 PNG, 3,964,932 B; pixiv original 2048x1024 PNG, 1,304,908 B (letterboxed) | repo pinned raw: yes. Wallhaven: yes. pixiv: no (Referer needed) |
| 7 | sudoharun "generic" (slate-blue dusk to pink horizon, one rocket flame) | `https://raw.githubusercontent.com/sudoharun/dotfiles/e862059d3d3851625eb1c126994834e4e4ad8d13/config/hypr/wallpaper.jpg` (branch `generic`) | Wallhaven [o561j7](https://wallhaven.cc/w/o561j7), byte-identical, `https://w.wallhaven.cc/full/o5/wallhaven-o561j7.jpg`; its source field is `https://www.pixiv.net/en/users/3434849` | Gracile (pixiv 3434849, gracile.jp) | artist's own page https://www.gracile.jp/about: "Personal use: Free of charge. No permission is required." and "Commercial use: A usage fee will apply. Please contact me in advance." | 5640x2400 JPEG, 1,293,258 B | yes (commit-pinned raw, and Wallhaven full) |
| 8 | adilhyz (wet dusk street, red neon "Bendic Diner", red tail lights; first frame of `preview/z.gif`) | `https://raw.githubusercontent.com/adilhyz/dotfiles-v1/a2e449809cb8c648c9100d688c7a5d04ce771ac0/config/bspwm/rices/aing/walls/wall-01.webp` (a blue-slate colour-graded 3840x2160 variant) | ungraded original on Wallhaven [6d6kgl](https://wallhaven.cc/w/6d6kgl), `https://w.wallhaven.cc/full/6d/wallhaven-6d6kgl.png`; its source field is `https://theguideartists.com/index.php/art-featured/japanese-artists/190-tamaki` (now 404, readable on the Wayback Machine) | Tamaki (Tokyo; `@ta_ma_ky`), by that source link only. Not confirmed by the artist | none found. The feature page only says "I live in Tokyo. I like pictures of dusk and rain." | rice file 3840x2160 WebP, 307,194 B; Wallhaven original 1920x1080 PNG, 3,646,313 B | yes (commit-pinned raw, and Wallhaven full) |

Wallhaven's own terms (https://wallhaven.cc/terms) give no licence for the art: "You retain any and all of your rights to any Content you submit" and "other users of the Service ... may also use your Content subject to these Terms". A Wallhaven link is a stable host, not a licence.

## Pins for fetchurl

sha256 of the bytes each row would fetch (SRI form is the `hash` argument):

| # | url | sha256 (SRI) |
|---|---|---|
| 1 | the row 1 raw URL | `sha256-4hF6wnBuZiERk3oCWC5GvW2qWLnuUPHwApghCycACRU=` |
| 2 | the row 2 raw URL | `sha256-TsXinlcRk9927bGcNKEqEi+8bNhQ6oswM39iz7wgsh8=` |
| 3 | the pixiv original (with Referer) | `sha256-/XYIz8OnCSyjGWIBOcASIHYLsnR5aLOROsMbp01QUVc=` |
| 5 | `https://w.wallhaven.cc/full/0j/wallhaven-0j8lwp.jpg` | `sha256-wwoelxIB3LhsGRTze7oE4MiL6iPIzUdfulF0Rqf2+t8=` |
| 6 | the row 6 raw URL (rice file) | `sha256-/RacUhAo2qO3ZzymjcpPECCcnmrjTHS1TdPto/TbxW4=` |
| 6 | `https://w.wallhaven.cc/full/lm/wallhaven-lm38ep.png` | `sha256-FVjVscWM2NdalwsthaoS5/XPiUo/kZWksX1ULaQpHHU=` |
| 7 | the row 7 raw URL | `sha256-SRobjf119biBRqjPcp9dBuH0LTQtU/lDMJC/jWre2eI=` |
| 8 | the row 8 raw URL (graded) | `sha256-s4RJgd7FJdGMCf1eMRkexkhBPV3w99AjuJnI9X2vbpY=` |
| 8 | `https://w.wallhaven.cc/full/6d/wallhaven-6d6kgl.png` | `sha256-FLR39dX08ol7pfvGCU/B6eMx9LcE1BNWDJetVuZpP3M=` |

## Notes per row

### 1. Darkest Knight

- Repo: https://github.com/knightfallxz/Hyprland-Custom-Configuration. The default branch is `Hypr-Config-3.0` and has none of the picked wallpapers in `assets/` (only screenshots, corrected by the source check); the picked images live on `master` (tip `d9d5636e5a2d907443c782ef6ce5bcdbe70049cb`, 2023-04-10). Branches: `master`, `Vagabond`, `Hypr-Config-3.0`. The repo has no licence (`license: null`).
- The research table is wrong about the file. The README (https://raw.githubusercontent.com/knightfallxz/Hyprland-Custom-Configuration/master/README.md) lists "Wallpaper: `/assets/wallhaven-g77rjq.jpg` `/assets/ghost.png`", but the "Darkest Knight" screenshot (https://user-images.githubusercontent.com/107239398/224466747-ba5b8c9c-ea2a-4b2a-a1c1-3820c874364e.png) shows the Batmobile image, and `hypr/hyprland.conf` on master has `exec = swaybg -i ~/Pictures/Wallpapers/batman.jpg`. So the file is `assets/batman.jpg`.
- `wallhaven-g77rjq.jpg` is a different picture: Hangmoon's painterly sunset "This is the life on MARS" (DeviantArt https://www.deviantart.com/hangmoon/art/This-is-the-life-on-MARS-628206346, 4000x2250, published Aug 14, 2016, "Painted in Paintstorm Studio"; Wallhaven https://wallhaven.cc/w/g77rjq, 3265x1837, 1,018,275 B, `https://w.wallhaven.cc/full/g7/wallhaven-g77rjq.jpg`, byte-identical to the repo file, sha256 `c5b7d0faa5c9c42b5e3b5dcafc29f3d2ba217cc04ab0ca02a947f476c0499fd5`). It is not a Batman image and has a watermark; it is not one of the picks.
- Batman match: `curl`ed both and `sha256sum` agrees (`e2117ac2...0915`). Wallhaven page https://wallhaven.cc/w/o31qk7 (uploaded 2021-07-13) names no artist and no source.
- Not traced: who made the render. Wallhaven tags only say Batman, Robert Pattinson, Batmobile, The Batman (2022).

### 2. The Ghost

- Same repo and commit as row 1. The README screenshots https://user-images.githubusercontent.com/107239398/214760985-49abe680-e4b7-4099-a440-86ff07c2121e.png and https://user-images.githubusercontent.com/107239398/214392260-ff9cafe5-1910-40e8-822d-348ce57115c3.png use it, and early `hyprland.conf` commits point `swaybg` at `ghost.png`.
- Found the original by file size on Wallhaven's search API (12,841,247 B), then confirmed with sha256 (`4ec5e29e...b21f`). Page https://wallhaven.cc/w/3lzjev, uploaded 2022-12-28, uploader `ishimuradesigns`. An uploader is not shown to be the artist; no source link is given.
- The character is Activision's (Call of Duty: Modern Warfare 2), so this is fan art of a third-party character on top of the artist's own rights.

### 3. Garden Theme

- Not in the repo: the Garden-era tree (`adba5bd`, 2023-02-14) holds `ImagesShowcase`, `Snow-valley`, `ghost`, `wallhaven-g77rjq` and the `apatheia`, `detox-life` and `winter` wallpaper folders; `batman.jpg` and `812738.png` (the Galaxy theme's low-poly planets) come later. I compared the screenshot with the 32 images under 6 MB on `master` (best score 0.71, against 0.24 for the true source). Not compared: the large `Sakura`, `PlanetRed`, `DivineTouch`, `flower`, `batman` and `ghost` files (the last two are known to be other pictures). The `hyprland.conf` of that time points `swaybg` at `ghost.png` and names no Garden wallpaper.
- Screenshot used: https://user-images.githubusercontent.com/107239398/218796171-0a421c4d-6ea4-42e2-8203-f8942f3df8b0.png (1920x1080). Its bottom-left corner carries "@OshinoUomi". Pulled the artist's 900 public pixiv works (https://www.pixiv.net/en/users/11065404) as thumbnails and compared the centre square with the screenshot: work 104516580 scored 0.24, the next best 0.72. Then downloaded the original and viewed it: same scene.
- Terms: the quoted X bio comes from https://x.com/OshinoUomi (read through the search result and https://x.com/OshinoUomi/status/1693618893179195503). The first half permits personal wallpaper use, which matches this use; the second half asks for no unauthorised reposting, which argues for fetching rather than committing. Translations are mine.

### 4. XADE

- Checked: https://github.com/imxade/dotbin (mirror) and https://codeberg.org/XADE/dotbin (`main`, `determinate-nix`, `combine_bt_devices`, `nh`), the full history of the Codeberg clone, and the wiki (https://codeberg.org/XADE/dotbin/wiki, pages Home and NixOS). The only wallpapers ever committed are in `.config/wall/`: `2Dstreet.png`, `Mostima-1-Nord.png`, `black-hole.png`, `black.jpg`, `building_moon_night.jpg`, `gruv_waifu.jpg`, `mood-sky-sunset.jpg`. None is the gas-mask girl.
- `wall1.png` (https://codeberg.org/XADE/dotbin/wiki/raw/assets/wall1.png) is a 1366x768 desktop dated "21 September 2021" with a conky panel over the right quarter and a "VK.COM/RAIDYHD" mark at the bottom right. `wall2.png` on the same wiki page is a red pagoda under a moon signed "Yassin"; the repo's `building_moon_night.jpg` (3840x2160, `.config/wall/`) is that image. It is a different wallpaper from the picked one, and I did not trace its source or terms.
- Two perceptual searches of Wallhaven (about 900 thumbnails from gas-mask, girls-with-guns, tactical and rain queries, left 70 percent of the screenshot only) found nothing within range (best score 0.47, where real matches here scored under 0.25). Wallhaven user https://wallhaven.cc/user/RaidyHD uploads edited wallpapers and asks to be credited, so the mark names a re-poster, not the artist.
- The repo's `.LICENSE` is GPL-3.0 and covers the dotfiles, not third-party art.

### 5. QARSlp

- Repo: https://github.com/gibranlp/QARSlp, default branch `develop` (`06045240ab03ac58a0ad23446391c472b86ba6a2`), deprecated in favour of SpectrumOS (README). The cat image is nowhere in its history; the history holds other wallpapers (e.g. `Wallpapers/wall.jpg`, a "HARDCODING" desk scene, and several `wallhaven-*` files), none the judged image (corrected by the source check).
- The screenshot https://github.com/gibranlp/QARSlp/blob/develop/screenshots/QARSlp2.png?raw=true (1920x1080) shows the cat. Its left edge has faint vertical text reading "apofiss.deviantart.com". Wallhaven https://wallhaven.cc/w/0j8lwp matched at 0.012 (next best 0.42) and lists `http://apofiss.deviantart.com/art/colour-flow-192914680` as its source. DeviantArt page https://www.deviantart.com/apofiss/art/colour-flow-192914680: "Published: Jan 10, 2011", "Image size 1920x1080px 1.23 MB", "polished speedpaint ... used paint tool sai and photoshop for colour correction", "© 2011 - 2026 Apofiss". The page's structured data has a copyright notice and no licence property; a Creative Commons link in its HTML belongs to a recommended work by another artist.
- A third-party mirror (https://www.wallcoo.net/digital-art/colour-flow-by-apofiss/) also hosts it, as a 1920x1080 WebP; not used.
- Apofiss (https://www.deviantart.com/apofiss) sells wallpaper sizes through Patreon and Gumroad per other works' descriptions, which suggests clean copies are paid (my inference). I did not read the profile for any stated wallpaper licence.

### 6. late-night

- Repo: https://github.com/1amSimp1e/dots (GPL-3.0, default `main`). Branch `late-night-🌃` tip `a11acc96632daa5b9fb646e09094675bcf7dc599`; the only wallpaper there is `configs/hypr/wallpapers/night.jpg`, added in the initial commit (2023-02-16). The README screenshot is `ScreenShots/HyprLand/preview.png` (1920x3240, three desktops over this wallpaper).
- Searched Wallhaven by perceptual match (about 380 thumbnails): [95mq51](https://wallhaven.cc/w/95mq51) (1920x1080 PNG, uploader `gayforgod`, no source) and [lm38ep](https://wallhaven.cc/w/lm38ep) (3840x2160 PNG, uploader `Ixoye1337`, source `https://www.pixiv.net/artworks/53773742`) both showed this art; the rice file is closest to lm38ep (PSNR 51.8 dB against it downscaled to 1080p, versus 40.5 dB for 95mq51).
- pixiv https://www.pixiv.net/en/artworks/53773742: title "ADO16", user DANGERDROP (https://www.pixiv.net/en/users/341407), posted 2015-11-28, tags "original, dustydeck, BMC". The pixiv image is letterboxed 2:1; the Wallhaven 16:9 file is a crop of its left ~63%, upscaled about 2.95x (corrected by the source check: the pixiv image shows more of the scene, not less). Both are Wallhaven-tagged "Dangerdrop".
- Artist's terms (found at review): the pixiv profile says no use, reprint or upload without permission, all rights reserved. https://dangerdrop.tumblr.com/ did not respond.

### 7. generic

- Repo: https://github.com/sudoharun/dotfiles (no licence). Branches: `main`, `generic`, `gruvbox`, `modernish`, `noka`, `retroesque`, `test`, `wallpapers`. The README screenshot `assets/generic1.png` on `main` is `assets/hyprland1.png` on `generic` (tip `e862059d3d3851625eb1c126994834e4e4ad8d13`), 1920x1080 over this wallpaper. The same bytes sit on the `wallpapers` branch as `wallpapers/Cool/ooh-la-la.jpg` (same size, 1,293,258 B). `github.com/sudo-harun/dotfiles` from the research table redirects (301) to `sudoharun/dotfiles`; the old login is gone (corrected by the source check).
- Found by perceptual comparison against all 382 Wallhaven items tagged Gracile (match 0.087 on thumbnails; next best 0.28), then confirmed: sha256 of the Wallhaven file equals the repo file (`491a1b8d...ded9e2`). Wallhaven https://wallhaven.cc/w/o561j7 (uploaded 2023-07-31, uploader `jrmnt`).
- Artist terms: https://www.gracile.jp/about, quoted in the table. Redistribution through a public repo is not mentioned; personal use is, which fits a fetch at build time.

### 8. adilhyz

- Repo: https://github.com/adilhyz/dotfiles-v1 (no licence), branches `master` (`a2e449809cb8c648c9100d688c7a5d04ce771ac0`) and `artix`. `preview/z.gif` (1366x768, 6 frames) first frame matches `preview/aing.webp` (0.014) and the rice's `config/bspwm/rices/aing/walls/wall-01.webp` (0.12; next best 0.62), which is the bare wallpaper. The README is https://raw.githubusercontent.com/adilhyz/dotfiles-v1/master/README.md; it credits no artwork.
- The repo file is a darker, slate-blue grade of the art; the Wallhaven file is a saturated cobalt version (PSNR 22 dB between them), so a fetch from Wallhaven gives a different look from what the rice shows. The repo file is 3840x2160 while the Wallhaven file I found is 1920x1080, so the repo file is probably upscaled (not checked).
- Found by perceptual comparison (about 80 thumbnails from diner and wet-street queries): Wallhaven https://wallhaven.cc/w/6d6kgl (uploaded 2024-06-05, uploader `Pc7`).
- Artist: Wallhaven's source field leads to a page that is 404 today. Wayback copy (https://web.archive.org/web/20190119150635/http://theguideartists.com/index.php/art-featured/japanese-artists/190-tamaki) is a feature on the Japanese illustrator Tamaki (links `http://ta-ma-ky.tumblr.com/` and `https://twitter.com/ta_ma_ky`; pixiv.me/ta_ma_ky). Its twenty gallery images, fetched through Wayback, do not include the diner (best score 0.41), so the attribution rests on the Wallhaven uploader's source link. Tamaki's style (wet roads, cars, dusk) is consistent, which is not proof.

## Other facts worth knowing

- Wallhaven `w.wallhaven.cc/full/...` URLs answered 200 to a plain `curl` with no Referer or cookie, for every Wallhaven file I fetched. pixiv's `i.pximg.net` answered 403 without a Referer and 200 with `Referer: https://www.pixiv.net/`.
- Wallhaven and the rice repos are third-party hosts: a deleted upload or a force-pushed repo breaks the fetch, but the pinned sha256 makes that fail loudly rather than serve a different file.
- None of the artists' pages found grants redistribution. Only Gracile (row 7) and Uomi (row 3, "personal wallpaper use") state a wallpaper-use permission, both for personal use.

Not checked: the artist of rows 1 and 2, any wallpaper terms on Apofiss' DeviantArt profile or Patreon, Dangerdrop's tumblr, Tamaki's own pages, the XADE image beyond two Wallhaven searches (no pixiv, VK, ArtStation or Reddit search), whether Nix `fetchurl` can send the pixiv Referer in your Nix version, and the original source of the "HARDCODING", "Yassin" and Hangmoon images that were not on the pick list.

## Source check

Workflow `wallpaper-files-source-check` (2026-12-14, two independent opus checkers, rows 1–4 and 5–8): 48 confirmed, 12 inferences follow, 4 not supported, 0 inferences do not follow, 1 cites nothing (row 4's perceptual Wallhaven search, not reproduced), 0 could not open. All 9 fetchurl pins measured and match (pixiv with a Referer header). The 4 not-supported claims were side details (rows 1, 5, 6, 7) and are corrected above; no row's URL, artist or terms changed. Checkers added: knightfallxz master's `hyprland.conf` also runs a second swaybg on another image; the Uomi bio's "no reposting" sentence was seen only in a search snippet.

## Added pairs (2026-12-14, D16)

Workflow `more-wallpaper-palettes`: one opus locator per image, one fresh opus reviewer each (source and palette). Reviewer verdicts on the source claims: 18 confirmed, 1 inference follows, 1 not supported (Decay-Green's artist, corrected below), 1 could not open (an aggregator date, not relied on), 1 cites nothing (kaneki-abyss provenance, a file already in the repo).

| # | wallpaper | direct URL (pinned) | original source | artist | licence/terms | resolution | fetchurl-stable? |
|---|---|---|---|---|---|---|---|
| 9 | hyprdots "Decay-Green" (desaturated studio room, green-glowing CRT showing "SIGNAL LOST") | `https://raw.githubusercontent.com/HyDE-Project/hyde-themes/b5daf8e2717cdac23fcd3a7909869130b2877049/Configs/.config/hyde/themes/Decay%20Green/wallpapers/moments_before_desk.png` | HyDE-Project/hyde-themes branch `Decay-Green` (only commit touching it: "porting Decay-Green", 2024-04-09); a green-tinted recolour of a full-colour render "Signal Lost" found only on wallpaper aggregators | signed in the image's bottom-right corner, roughly "…Fahrner", dated 2017.10 (first name and portfolio unverified; corrected by the reviewer, the locator had "not found") | not stated; hyde-themes has `license: null` | 1920x1080 PNG, 573,554 B | yes (commit-pinned raw) |
| 10 | Narmis-E "Mardu" (dark abstract circuit board, faint red lines) | `https://raw.githubusercontent.com/Narmis-E/hyprland-dots/a353fc3954631b42c325e016ddb5bbc72d842000/mardu/wallpaper/pcb.png` | the rice repo itself | not stated | not stated; the repo has no top-level licence | see the pin | yes (commit-pinned raw) |
| 11 | `kaneki-abyss` video | already tracked: `wallpapers/video/kaneki-abyss.mp4` | not recorded in this repo | not checked | not checked | video, 13 MB | n/a (in the repo) |

Pins: row 9 `sha256-E8J0IrfRZ1KfK+ygCgt86gjHSyRBza+aDF6/umxFYkU=`, row 10 `sha256-bEDuNv5nB0goMrEX5TmIaYWg8Ygwyb3Ae2XtWu5zySY=` (both measured by the locator and re-measured by the reviewer).
