---
flow: feature
phase: finish
now: Waiting for you: the Tasks 6–7 live check (`nos`, pick a pair, new terminal: segments take the accent, success arrow green; `bat` on a file). Then /learn and Decide.
---

# Wallpaper palette switcher: flow

## Request

> /flows:design-feature docs/features/awesome-rices-picks/research.md

From the approved report ([research.md](../awesome-rices-picks/research.md), approved 2026-12-14): adopt the awesome-rices picks as wallpaper + palette pairs in three families (red, green, dusk), each wallpaper with its own hand-picked one-accent custom Noctalia palette, switched by Noctalia's own wallpaper favorites (images in the wallpaper panel, videos in the mpvpaper panel), all declared in Nix (`programs.noctalia.customPalettes` + `settings.wallpaper.favorite`). The bar keeps its shape. Carried in from that run's parking lot: P2, wallpaper files, licences and sources (decided "do now").

## Artifacts

- Prior art: [research.md](../awesome-rices-picks/research.md) (approved research report; its [prior-art.md](../awesome-rices-picks/prior-art.md) and [literature.md](../awesome-rices-picks/literature.md) were source-checked in that run, so no new prior-art agent)
- Wallpaper files: [wallpaper-files.md](wallpaper-files.md) (sonnet, 7 of 8 located, XADE not found; source check `wallpaper-files-source-check`, two opus checkers: 48 confirmed, 12 inferences follow, 4 not supported (side details, corrected), 1 cites nothing, 0 could not open; all 9 fetchurl hashes measured and match)

- Spec: [spec.md](spec.md) (builder check, fresh opus: 3 questions: GUI favorites strip (→ D11 detail), video vs image switching (→ D14, R2/R3 reworded), dead download URLs (→ D15))
- Palettes: [modules/home-manager/windowManager/hyprland/palettes/](../../../modules/home-manager/windowManager/hyprland/palettes/) (11 JSON files, moved there by Task 1) and the checker [palette-check.mjs](palette-check.mjs): workflow `wallpaper-palettes` (8 opus authors, 8 fresh opus reviewers): 2 good, 6 fix. Applied: outline_variant raised in all 8 (3:1 on surface_container too, added to the checker), hover hue pulled toward the accent in Colour Flow, Rocket Dusk and Diner Dusk. Not applied: Car at Dusk primary lift and a 4.5:1 floor for the accent on surface_container. Reviewers assumed the bar background is surface_container, but Noctalia paints the bar with `surface` (`src/shell/bar/bar.cpp:3314`). Checker: all 8 exit 0 (measured). Preview page in the scratchpad, not kept.
- Plan: [plan.md](plan.md) (5 tasks; glance block at the top)

- Glossary: GLOSSARY.md gains "Wallpaper pair" and "Palette family" (uncommitted)
- ADRs: none (no decision met the three conditions; durable why goes to docs/decisions.md)

## Gates

- Gate 1, spec and Design section approved: 2026-12-14. Reopened 2026-12-14: plan review D17 (strip relabelled, fixtures moved), D19 (no kaneki still), D21 (names, `path` field); approved 2026-12-14
- Gate 2, plan approved: 2026-12-14, execution: native. Reopened 2026-12-14: added Tasks 6–7 (owner report, Deviations "Apps that don't follow the switch"); approved 2026-12-14
- Gate 3, review-code: report approved: 2026-12-14 (Picks: 1–7)
- Tasks 6–7 review: report approved: 2026-12-14 (Picks: A–E)

## Skipped

- Task 5 Steps 1–2 live star strip: not checked (no star reached settings.toml before the rebuild); covered by the three fixtures in desktop-redesign/check.sh.

## Grounding

- Reuses the research run's **Grounding** ([flow.md](../awesome-rices-picks/flow.md)), which reuses desktop-redesign's; this run adds only what that doesn't cover.
- Palette today: `theme.source = "builtin"`, `builtin = "Catppuccin"`, `mode = "dark"` (modules/home-manager/windowManager/hyprland/noctalia.nix:167-171); templates for hyprland, gtk3/4, qt, ghostty, btop, luciole, zed, tmux, fzf, bat, discord, starship (noctalia.nix:173-200). `colors_changed` hook runs `_G.noctalia_apply()` (noctalia.nix:203-206), which recolours Hyprland's active border, glow and background from `noctalia.colors` (modules/home-manager/windowManager/hyprland/config.nix:416-442): a palette switch reaches Hyprland with no new code [inferred from reading].
- Wallpaper today: `wallpaper.directory = ~/.config/wallpapers`, `transition = ["fade"]`, no rotation, `default.path = misty-boat.jpg` (noctalia.nix:585-596); `wallpapers/` is linked whole to `~/.config/wallpapers` (noctalia.nix:25-28): 27 images and two tracked videos (`video/anime-girl-near-car.mp4` 11 MB, `video/kaneki-abyss.mp4` 13 MB; `.gitattributes`). The mpvpaper plugin's video folder is `~/.config/wallpapers/video` (noctalia.nix:628-631); one video's still is seeded at the plugin's cache path (`mangleCacheName`, noctalia.nix:11-16, 621-626) from `modules/home-manager/assets/mpvpaper-anime-girl-near-car.jpg`; the assignment is seeded once (noctalia.nix:600-611).
- `noctaliaThemeOverride` strips `[theme]` tables from `~/.local/state/noctalia/settings.toml` on every switch (noctalia.nix:613-619); it does not touch `[[wallpaper.favorite]]`.
- Pinned Noctalia 5.7.0 (verified by reading the store source): the HM module's `customPalettes.<name>` writes `~/.config/noctalia/palettes/<name>.json` and adds it to the service's restart triggers (`nix/home-module.nix:111-125,136-141,169-174`). Favorites are read from the *merged* config (config.toml + settings.toml), not only from settings.toml (`src/config/config_service.cpp:1765` → `extractWallpaperFromTable(merged)`; `wallpaper.favorite` is an allowed unknown path, `src/config/schema/config_sections.cpp:46-49`); each favorite takes `custom_palette` (`src/config/config_overrides.cpp:2378`; not in the docs table, `docs/user/desktop/wallpaper.mdx:150-156`). At load, the active theme is recomputed from the wallpaper (`themeForWallpaper(getPaletteWallpaperPath())`, config_service.cpp:1766). Palette JSON: format `version: 2`, roles `primary … hover/on_hover` plus `terminal` (`docs/user/theming/palette.mdx:57-120`). "The most recently applied wallpaper determines the theme across all monitors" (wallpaper.mdx:167).
- Constraints from docs/decisions.md: `#desktop` says the palette is built-in Catppuccin "chosen live on 2026-12-13 … it no longer follows the wallpaper" and Stylix `base16Scheme` is static Catppuccin Mocha for apps Noctalia cannot template; folder icons are `catppuccin-papirus-folders` (Mocha, **blue**), fixed at build time. `#noctalia-plugins`: "Transitions: `["fade"]` only — random honeycomb/stripes fight the monitor zoom-out" (this contradicts the report's "widen the transition list"); the mpvpaper still is runtime state seeded when absent, never `home.file`.
- Hosts: deadPc and deadConvertible import `windowManager.hyprland` (hosts/deadPc/home.nix:8, hosts/deadConvertible/home.nix:8); deadPc has several monitors (hosts/deadPc/home.nix:36).
- desktop-redesign is at `phase: execute` with Task 4 (live switch and check, verification only) open; its Step 3 checks `color-scheme-get` = `builtin Catppuccin`, which this run would change (research P1: follow-up).
- GLOSSARY.md holds installer terms only; no docs/adr/.

## Prior art

- The approved research report is the prior art: [research.md](../awesome-rices-picks/research.md). Approaches: hand-picked palette per look (knightfallxz), wallpaper-generated scheme (m3-monochrome, wallust, matugen), palette picked in the shell with roles remapped. Picked there: hand-picked custom palettes per wallpaper, switched by Noctalia favorites; ruled out: theme-switcher plugins (fight `noctaliaThemeOverride`), other shells, glue tools, specialisations.
- Source check (in that run): prior-art.md 36 confirmed, 8 inferences follow, 1 not supported, 3 do not follow, 6 cite nothing; literature.md 37 confirmed, 13 follow, 6 not supported, 9 do not follow, 4 cite nothing; two claim-vote rounds, one row (E38) didn't survive. Rows E43–E51 (pinned sources) had one verifier each, not voted.

## Findings

- 2026-12-14, during the fixes: new uncommitted owner edits appeared in the tree (`ishan0121/wallpaper-deck` plugin and a community-plugins bump in `noctalia.nix`, plus `config.nix`, `default.nix`, `pkgs/ai-usagebar`); with them `config validate` reports `plugin_settings.nilsonlinux/rss-notifier.feed_urls: unknown setting`, so desktop-redesign's "R1 Noctalia config has no unknown settings" FAILs on the working tree. Not this run's change: on HEAD plus the fixes (scratch worktree) it PASSes. This run stages only its own hunks.
- 2026-12-14, owner report after Task 5: "my programs dont really change (some do some dont), also the stylix doesnt change" (screenshot: the starship prompt). Diagnosed (measured unless marked): (a) the starship prompt's segments use only ANSI-hue tokens (`noctalia-palette.tmpl`: peach/green/teal/blue/mauve/lavender = terminal yellow/green/cyan/blue/magenta), which every palette keeps on their usual hue by design (R7), so the prompt looks the same in every pair; the template file is rewritten on each switch (19:09:37). (b) bat: the community hook `bat/apply.sh` fails on every switch, `touch: cannot touch '~/.config/bat/config': Permission denied` (HM `programs.bat.config` links it from the store, `modules/home-manager/terminal/zsh.nix:2-6`), so `bat cache --build` never runs and bat keeps a stale theme; breaks R6 for bat; pre-existing, not caused by this branch. (c) Stylix is static Catppuccin Mocha by design (spec non-goal; `#desktop`): its enabled targets include librewolf, firefox, vesktop, nixcord, lazygit, mpv, yazi, neovim and others, which never follow a pair. (d) Running GTK and Qt apps read their palette at start, so only newly opened ones follow [inferred].
- 2026-12-14, Task 1 Step 1 (start check) stopped before any code: desktop-redesign is still `phase: execute` with Task 4 open (D12), and 13 tracked files outside this run are modified (CLAUDE.md, docs/architecture.md, docs/decisions.md, desktop-redesign flow.md and plan.md, flake.lock, flake/modules/per-system.nix, hosts/deadConvertible/home.nix, aliases.nix, nixcord.nix, ai.nix, packages.nix, pkgs/default.nix), plus untracked desktop-redesign/spec.md and jetbrains-project-flake/ (D20). No worktree or branch made yet.
- 2026-12-14, Task 2 Step 8 (measured, border logger at 0.5 s): picking red/darkest-knight.jpg after Stop set the border to `e53a67 ee658f` (R2 holds for Hyprland), and misty-boat.jpg brought back Mocha `cba6f7 fab387` (R4 holds). Both recolours came 10 s after the wallpaper changed (18:53:32→18:53:42, 18:54:17→18:54:27; the template files were written at 18:54:27). Noctalia holds template application while any output's wallpaper `changeInProgress()`, capped at `kTemplateHoldLimit = 10 s` (`src/app/application_services.cpp:108-167`, `src/shell/wallpaper/wallpaper.cpp:385-389`); hitting the cap both times means one of deadPc's three outputs does not finish its transition in time [inferred]. The `[[wallpaper.favorite]]` count in settings.toml stayed 0.

## Options

### Wallpapers without a pair

Picked (2026-12-14, user "yes"): the 27 existing images and `kaneki-abyss.mp4` stay in the panels with no favorite, so they fall back to the global palette, built-in Catppuccin (Mocha), as today. Offered: fall back to one of the new palettes (e.g. red); trim the folder to the pairs only.

### Palette authoring

Picked (2026-12-14, user "A"): every palette written in full by hand, all 15 roles and the terminal colours, one per wallpaper. Offered: B, about five hand-picked colours per wallpaper with the rest copied by one shared Nix block and one fixed terminal set (recommended: ~5 values per wallpaper instead of ~35, and the terminal colours keep their meaning); C (lite), three full palettes, one per family. Ruled out earlier (research): Noctalia's wallpaper-generated schemes (accent not chosen).

### Wallpaper files

Picked (2026-12-14, user "1"): fetch each picked wallpaper at build time with `pkgs.fetchurl` from the commit-pinned or Wallhaven URLs and hashes in [wallpaper-files.md](wallpaper-files.md) (Garden from pixiv with a `Referer` header via `curlOptsList`); no third-party art enters git. Offered: commit into `wallpapers/` (republishes all-rights-reserved art, ~30 MB); nix-private (meant for private data). My calls, stated with the question and not objected to: XADE dropped (no bare file); Narmis-E and Decay-Green are palette inspiration only; 1amSimp1e and adilhyz use the rice's own file; gibranlp's cat uses the watermarked Wallhaven copy. Result: 8 pairs (red: Darkest Knight, The Ghost; green: Garden, gibranlp cat; dusk: current video, 1amSimp1e, sudoharun, adilhyz).

### Who picks the colours

Picked (2026-12-14, user: "you analyze the wallpapers and deliver the colours pls!"): the colours are sampled from each wallpaper and written as full palettes during this design (workflow `wallpaper-palettes`: one opus author per wallpaper downloads and hash-checks it, samples shadows and highlight, writes `palettes/<Name>.json` until the scratch checker `palette-check.mjs` passes; one fresh opus reviewer per palette recomputes contrast and judges the match); the user judges them live after the build. Offered: the user gives at least accent and background; copy the rices' own colours where they exist. Contrast floors (my call): body text 7:1, accent and secondary text 4.5:1, outlines and empty workspace dots 3:1, ANSI colours 4.5:1 and keep their hue.

## Plan review

### Round 1 (2026-12-14)

Workflow `wallpaper-plan-review`: correctness (fable), fit (opus), simpler (sonnet), naming (sonnet), all fresh. 0 blocking, 9 should-fix, 15 consider; merged 4 duplicates (fixture newline ×2, strip not rerun on an unchanged generation ×2, decisions.md hunks ×2, R10 label ×2), dropped none. Reviewers ran the check expressions against a scratch `extendModules` mutation (all PASS), fetched all nine pins (incl. pixiv), validated a config with favorites, and compiled toml++ 3.4.0 to confirm both favorite shapes. Open as D17–D21 in plan.md.

Decided 2026-12-14: D17 keep the strip as a G3 guard, D18 document and accept, D19 don't commit the still, D20 commit unrelated work first, D21 apply the rest. Fix check (fresh agent): 11/11 should-fix PASS; it raised four follow-ups, all applied: Task 5 Step 2 picks the car video before checking `e15c61`; Task 2 Step 8 uses `nixos-rebuild boot` if the D20 commits carry system changes; Task 4's heading names the generation qualifier; spec.md says "paired" for the feature's images.

## Tasks

- Task 1: base 67c088c998e501a4be4d5e33aa4eb1b97884cd37; untracked then: desktop-redesign/spec.md, jetbrains-project-flake/{flow,plan,prior-art,spec}.md, this run folder (flow.md, palette-check.mjs, palettes/*.json, plan.md, spec.md, wallpaper-files.md); files clean (size 578 of ~530); committed e2fd5eb; both checks no FAIL
- Task 2: base d3ef324761a3d162a6aee79763f93967dd01fa51; untracked then: the same minus the moved palettes, check.sh and palette-check.mjs (now tracked); files clean (size ~126 of ~90); committed 7003989; both checks no FAIL (49 PASS); both hosts build; Garden re-fetched with `nix-build --check` (Referer works, hash matches). Step 8 done after the owner switched deadPc: Darkest Knight → border `e53a67`, misty-boat → Mocha; bar recoloured almost at once (owner), border and apps after 10 s (Findings).
- Task 3: base 207aa42aeb1907512f449c185b16b89bca1b8a5a; untracked then: desktop-redesign/spec.md, jetbrains-project-flake/, this run's flow.md, plan.md, spec.md, wallpaper-files.md; files clean (size 29 of ~20); committed fe5f61d; both checks no FAIL (51 PASS); video favorite paths equal the live cache files (measured)
- Task 4: base 154b68a0fbdfaf3ebd4d91d2ea5b9e4a35ff80ea; untracked then: as Task 3; files clean (size 14 of ~35); committed 3f19e8c; both checks no FAIL (54 PASS: the three favorites fixtures failed first, then passed); the new strip leaves a copy of the live settings.toml byte-identical (measured)
- Task 5: verification only, live on deadPc (logger at 0.5 s, 18:59:58–19:05:28, measured): `nos` 19:01:04 (generation z7bf6v35, Noctalia restarted) kept late-night.jpg with its palette `e08e67` (R8 rebuild); kaneki-abyss video → `fa3e44` (R3); anime-girl-near-car video → `e15c61` within 1 s (R3); Stop → `__static.jpg` frame → Mocha (R4); garden.png → `afde6c` (R2); misty-boat.jpg → Mocha (R4); rocket-dusk.jpg then `systemctl --user restart noctalia` → came back with `de8e75` (R8). Owner: "I think it worked well" (bar, ghostty and pinned tiles not reported one by one). Step 1/2 star: `[[wallpaper.favorite]]` count in settings.toml was 0 throughout, so the strip was not exercised live (fixtures only).
- Task 6: base 9387081391cd7e17eeef37057e13dbb8110cff58; untracked then: as Task 3; files clean (size 22 of ~25); committed 8a37aac; both checks no FAIL (56 PASS: the R6 bat line and the template-ids line failed first); both hosts build
- Task 7: base 9eaf1cd7b739cf48d121bed9c9c3cd7c22a86d0b; untracked then: as Task 3; files clean (size 23 of ~12, within twice); committed 5ae9f49; both checks no FAIL (57 PASS: the prompt line failed first); deadPc builds (kbvlhh7n). Step 6 (live) open: needs the owner's `nos`
- Fix 1–7: base 107b5663fa22ec8f2af24ded0570549333a8e7cc; untracked then: as Task 3 plus docs/audits/2026-12-14-review-wallpaper-palette-switcher.md; Fix 1: new check line "R4 Noctalia resolves the palette per wallpaper" FAILs on HEAD's lock (e5c771ee) and PASSes with a lock where only `noctalia` and its `nixpkgs_10` are bumped (a7117a5f), both checks 64 PASS and both hosts build on that narrow lock in a scratch worktree of HEAD (measured); Fix 3 fixture catches the header-rule mutation the old fixtures miss; Fix 6 and 7 lines FAIL only under their own extendModules mutation; Fixes 2, 4, 5 doc wording (D11, D14 annotated in plan.md). Staged: narrow flake.lock and decisions.md as index blobs, the two check scripts. Fix check and the Tasks 6–7 review: workflow wf_75a66251-bbd
- Fix check (wf_75a66251-bbd): 1–6 PASS; 7 FAIL (a swap passed), so the line "R2 each image favorite carries its own palette" was added: FAILs under the Garden/ColourFlow swap, the duplicate also trips it (measured). Tasks 6–7 review, same workflow: A success arrow shared the red/dusk secondary with the error arrow (git segment moved to `blue`, `green` back to terminal green, new line "R6 the success arrow is the only green in the prompt"); B R6 bat line now also requires `programs.bat.config.theme == "noctalia"` (FAILs under a mutation to "ansi"); C bat post hook runs from `pkgs.emptyDirectory`; D decisions.md bat cache wording; E template header. Picks A–E (owner). Scratch tree of HEAD + fixes: 28 PASS, desktop-redesign 39 PASS, both hosts build (measured). Committed b1f2fcf.

## Rulings

- 2026-12-14, Review: scope is the committed range b9363df..3f19e8c (base = the branch this run was cut from, not main, which lacks desktop-redesign's commits); the unrelated uncommitted work stays out; the built-in code-review can't run (uncommitted tree), so correctness takes the neutral brief — costs: if wrong, findings in desktop-redesign's own commits go unseen here.
- 2026-12-14, Review: the three naming lenses run as one sonnet agent, and executing-plans' final whole-branch review (fable, code-reviewer.md + Review Focus) runs in the same workflow as /review-code's lenses instead of a separate pass — keeps the run at 9 agents — costs: naming kinds see each other's findings.
- 2026-12-14, Task 1: branch `wallpaper-palette-switcher` made in place from `desktop-redesign` (b9363df), no worktree — the user said to build on the redesign; a worktree from HEAD would leave out its uncommitted work, which Task 2 Step 8 and Task 5 rebuild live — costs: the run shares the main checkout with unrelated uncommitted work.
- 2026-12-14, Task 1: `docs/decisions.md` carries unrelated uncommitted hunks (Claude-science section removed, `WEB_MCP_CHROME` paragraph); saved to the scratchpad as decisions-unrelated.patch, and this run's commits stage decisions.md with those hunks reverse-applied (index blob via `git update-index --cacheinfo`) — they stay uncommitted in the tree — costs: if wrong, an unrelated hunk lands in a feature commit.

## Parking lot

- follow-up design: apps themed by Stylix (librewolf, firefox, vesktop/nixcord, lazygit, mpv, yazi, neovim, …) follow the active pair; Stylix bakes one base16 scheme at build time, so this reopens a spec non-goal (owner: "Follow-up design", 2026-12-14).
- live desktop: the border and themed apps lag a paired pick by 10 s (Noctalia's `kTemplateHoldLimit`; one of deadPc's outputs doesn't finish its transition); find which output stalls (user: the bar changes almost at once, accepted for now, 2026-12-14).
- icons: user asked "it would be nice to also adjust the icons" to the active pair (2026-12-14, Task 2 Step 8). Folder icons are a spec non-goal (fixed at build time, Catppuccin blue); bar glyphs stay untinted by `#desktop`. Which icons is open.
- `modules/home-manager/windowManager/hyprland/noctalia.nix`: the mpvpaper picker has no bar widget, control-center shortcut or keybind here; it opens only with `noctalia msg panel-toggle noctalia/mpvpaper:picker`, which D14's "press Stop in the mpvpaper panel" relies on (found 2026-12-14, Task 2 Step 8).

## Deviations

### Apps that don't follow the switch

Status: decided 2026-12-14: Tasks 6 and 7 added to plan.md and approved by the owner ("Approve both"); Stylix to a follow-up design

Owner report after Task 5 (Findings): the prompt and some apps don't change, Stylix doesn't change. Decided by the owner 2026-12-14: fix bat in this run; make the prompt follow the accent; Stylix-themed apps become a follow-up design (Parking lot). The plan didn't cover either change, so they are added as Task 6 (bat via a pinned user template with a `bat cache --build` post hook) and Task 7 (starship segment colours mapped to primary/secondary/tertiary), awaiting approval of the plan change.

### Start conditions D12 and D20 waived

Status: decided 2026-12-14: build now on top of desktop-redesign, with its Task 4 still open and the unrelated uncommitted work left in the tree (user: "you build upon the redesign, its okay to continue").

Task 1 Step 1 expected desktop-redesign past `execute` and only this run's files uncommitted; neither held. Offered: the user clears both first (recommended); build in a worktree from b9363df; abandon.

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| G1, R5, R7 palettes made for each wallpaper, readable, ANSI hues kept | 1 | `modules/home-manager/windowManager/hyprland/palettes/*.json`, `palette-check.mjs` | check.sh "R5 R7 R10 palettes readable…" (palette-check.mjs) |
| R10 palettes grouped by family | 1 | `noctalia.nix:50` (`customPalettes` from `palettes/`), `base` in each JSON | check.sh:14 "R10 eleven palettes registered"; palette-check `base` line |
| R1, G4 paired images in the panel, none tracked | 2 | `wallpaper-pairs.nix:2-58`, `noctalia.nix:27-42` (`fetchurl` per image) | check.sh:21 "R1 nine images…", "G4 no paired image is tracked"; host builds; Garden `nix-build --check` |
| R2 a pick applies its palette | 2 | `noctalia.nix:613-619` (image favorites) | check.sh:26, :30; live Task 2 Step 8 and Task 5 (`e53a67`, `afde6c`, bar instant) |
| R3 videos apply their palette | 3 | `wallpaper-pairs.nix:60-69`, `noctalia.nix:620-625` (thumbnail-path favorites) | check.sh:32 "R3 each video…"; live Task 5 (`fa3e44`, `e15c61`) |
| R4 other wallpapers keep Mocha | 2 | `noctalia.nix` `theme` unchanged (no favorite for them) | check.sh:18 "keep: global palette…"; live misty-boat and `__static.jpg` → `cba6f7` |
| R6 themed apps follow | 2 | templates unchanged (`noctalia.nix` theme.templates) | desktop-redesign check "keep: template ids unchanged"; live template files rewritten on each switch (Findings); ghostty by the owner ("worked well") |
| R8 survives restart and rebuild | 2, 4 | `noctalia.nix:645-646` keeps `[wallpaper.last]`, `[wallpaper.monitors.*]` | desktop-redesign fixtures "favorites …"; live `nos` and `systemctl --user restart noctalia` (Task 5) |
| R9 sources recorded | 2 | `docs/decisions.md:13-23` (sources table) | none (prose) |
| G3 declared, GUI stars can't shadow (D11, D17) | 4 | `noctalia.nix:645-646` (strip `[[wallpaper.favorite]]`, `favorite =`) | desktop-redesign/check.sh:93-101 fixtures; live star not exercised (Skipped) |

## Review

- /review-code branch (inline), workflow wf_15dd2294-8fc, scope b9363df..3f19e8c (Tasks 1–4): audit [2026-12-14-review-wallpaper-palette-switcher.md](../../audits/2026-12-14-review-wallpaper-palette-switcher.md). Verdict: 2 to fix before merge (1: the Noctalia bump the feature needs is only in the uncommitted flake.lock; 2: Late Night terms understated), 10 worth doing; 9 settled by recorded decisions, 1 dropped without a case. Tasks 6–7 not yet reviewed.

## Learned

## Run verdict
