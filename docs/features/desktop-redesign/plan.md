# Desktop redesign: plan

<!-- glance -->
```
Plan: Desktop redesign: plan · 4 tasks · ~200 lines · 10 files
 1  [1 Slim edge-strip bar]
 2  [2 Catppuccin palette the … ←1]
 3  [3 Thin static borders and… ←2]
 4  [4 Switch and check the li… ←3]

#  does                                                          files  adds                            size
1  Turns the Noctalia bar into a slim, pill-free edge strip th…  3      `docs/features/desktop-redesi…  ~90
2  Switches Noctalia from the wallpaper palette to its built-i…  3      `home.activation.noctaliaThem…  ~80
3  Makes window borders 1 px with a smaller glow and no rotati…  4      nothing new                     ~30
4  Removes the live trial's leftovers, applies the built confi…  0      nothing new                     ~0
```
<!-- /glance -->

## Design

### Wiring map

| kind | where | what | req |
| --- | --- | --- | --- |
| entry point | `modules/home-manager/windowManager/hyprland/noctalia.nix:214` | `programs.noctalia.settings.bar.default`: thickness, scale, capsules, opacity, corner radii, the four capsule groups | R1, R2 |
| module touched | `modules/home-manager/windowManager/hyprland/noctalia.nix:168` | `theme`: source `wallpaper` + `wallpaper_scheme` become source `builtin` + `builtin = "Catppuccin"` | R3 |
| module touched | `modules/home-manager/windowManager/hyprland/noctalia.nix:153` | `shell.screen_corners` turned off (its overlay clipped the bar corners) | R1 |
| module touched | `modules/home-manager/windowManager/hyprland/noctalia.nix:308` | widget tables: sysmon `visualization`, network compact, workspaces `style` and colours | R2 |
| module touched | `modules/home-manager/windowManager/hyprland/noctalia.nix:569` | new `home.activation` step removing saved theme tables from Noctalia's GUI overrides (`settings.toml`) before `reloadSystemd` | R4 |
| module touched | `modules/home-manager/windowManager/hyprland/config.nix:27` | `general.border_size` 2 → 1 | R5 |
| module touched | `modules/home-manager/windowManager/hyprland/config.nix:86` | `decoration.glow.range` 8 → 5 | R5 |
| module touched | `modules/home-manager/windowManager/hyprland/config.nix:248` | the `borderangle` animation leaf: `enabled = false` instead of a loop | R5 |
| module touched | `modules/home-manager/desktop/gtk.nix:14` | `gtk.iconTheme.package`: Papirus → Papirus with Catppuccin Mocha folders; the name stays `Papirus-Dark` | R6 |
| call site | `modules/home-manager/desktop/qt.nix:13` | qt5ct/qt6ct `icon_theme` reads `config.gtk.iconTheme.name`, unchanged | R6 |
| call site | `modules/home-manager/windowManager/hyprland/config.nix:419` | `_G.noctalia_apply` paints the border and glow from the palette's primary → secondary at angle 45 | R5 |
| module touched | `docs/decisions.md:5` | `#desktop`: bar, screen corners, palette source, Stylix scheme, GUI-overrides trap, lock screen off via GUI overrides, icon theme | R1, R3, R4, R6 |
| module touched | `docs/decisions.md:35` | `#noctalia-plugins`: the mpvpaper still no longer feeds the palette | R3 |
| module touched | `docs/decisions.md:49` | `#hyprland`: border animation | R5 |
| new file | `docs/features/desktop-redesign/check.sh` | PASS/FAIL regression check over both hosts' evaluated config, plus activation fixtures | R1–R6 |
| must not change | `modules/home-manager/windowManager/hyprland/config.nix:421` | `require("noctalia")` literal and the body of `_G.noctalia_apply` | |
| must not change | `modules/home-manager/windowManager/hyprland/config.nix:474` | `-- N. Title` keybind headings parsed by the cheatsheet | |
| must not change | `modules/home-manager/windowManager/hyprland/shaders/grade.frag` | the gentle screen grade | |
| must not change | `modules/home-manager/windowManager/hyprland/noctalia.nix:373` | lockscreen and lockscreen widgets (normalizeSnapshot fixed point) | |
| must not change | `modules/home-manager/windowManager/hyprland/noctalia.nix:528` | idle behaviour (screen-off stays off on deadPc) | |
| must not change | `modules/home-manager/windowManager/hyprland/noctalia.nix:175` | the enabled templates (built-in hyprland, gtk3, gtk4, qt, ghostty, btop, luciole; community zed, tmux, fzf, bat, discord; the starship user template) | |
| must not change | `hosts/deadConvertible/home.nix:64` | deadConvertible's idle and lockscreen overrides | |
| must not change | `modules/nixos/desktop/base.nix:6` | `GTK_THEME` matches `gtk.theme.name` (the GTK theme itself does not change) | |
| must not change | `flake/lib/theme.nix:4` | Stylix base16 stays Catppuccin Mocha; fonts and cursor unchanged | |

### Flow

```flow
you      @1,2  You                              {stage 1}
nos      @2,2  nos | Home Manager switch        {key, stage 1}
strip    @3,1  GUI overrides | theme removed    {new, stage 2}
noct     @4,1  Noctalia | built-in Catppuccin   {key, stage 2}
apps     @5,1  Templates | GTK Qt Luciole terms {stage 3}
icons    @3,2  Icon theme | Catppuccin folders  {stage 3}
hypr     @3,3  Hyprland | 1 px static border    {stage 4}
you -> nos: rebuilds                 {stage 1}
nos -> strip: activation             {new, stage 2}
strip -> noct: restart reads config  {hot, stage 2}
noct -> apps: palette                {hot, stage 3}
nos -> icons: settings.ini           {stage 3}
icons -> apps: folder colours        {stage 3}
nos -> hypr: hyprland.lua            {stage 4}
noct -> hypr: colors_changed         {stage 4}
stage 1: The user rebuilds; Home Manager writes the configs.
stage 2: Activation drops any theme saved through Noctalia's settings window; Noctalia restarts on the built-in Catppuccin palette.
stage 3: Noctalia's templates theme the apps; Papirus Dark ships Catppuccin Mocha folder colours.
stage 4: Hyprland draws 1 px static gradient borders; the palette hook sets the border colours.
```

### Files

```files
~ modules/home-manager/windowManager/hyprland/noctalia.nix  slim bar, built-in Catppuccin, screen corners off, GUI-overrides cleanup
~ modules/home-manager/windowManager/hyprland/config.nix  1 px border, smaller glow, border loop off
~ modules/home-manager/desktop/gtk.nix  Papirus with Catppuccin folders
~ docs/decisions.md  durable why for palette, GUI-overrides trap, lock screen, borders, screen corners, icons
+ docs/features/desktop-redesign/check.sh  PASS/FAIL regression check for both hosts
```

### Seams

- Palette: resolved in `modules/home-manager/windowManager/hyprland/noctalia.nix` (`theme.source = "builtin"`, `builtin = "Catppuccin"`); never seen by `config.nix`, `gtk.nix`, `qt.nix` or the hosts, which get colours at runtime from Noctalia's templates and the `colors_changed` hook.
- GUI overrides (`settings.toml`): resolved in `modules/home-manager/windowManager/hyprland/noctalia.nix` (one activation step); never seen by any other module.
- Icon theme: resolved in `modules/home-manager/desktop/gtk.nix` (package only); never seen by `qt.nix`, the GSettings readers (Luciole, Noctalia) or the hosts, which keep reading the unchanged name `Papirus-Dark`.
- Host scope: resolved by the shared modules both hosts already import; never seen by `hosts/*/home.nix`.

### Decisions

- **D1** Which palette, and how is it set? → Noctalia's built-in Catppuccin (Mocha): `theme.source = "builtin"`, `theme.builtin = "Catppuccin"` (verified Noctalia `example.toml:165-167`, `src/theme/builtin_palettes.cpp:128-143`); `wallpaper_scheme` goes; no custom palette file. Chosen live on 2026-12-13 after a neon draft, a darker crust variant and purple accent tints were tried and dropped.
- **D2** How is a theme saved in Noctalia's GUI overrides kept from shadowing the config? → a `home.activation` step ordered after `writeBoundary` and before `reloadSystemd` (verified Home Manager `modules/systemd.nix:490`) deletes `[theme]`, `[theme.*]` and `[[theme.*]]` tables from `settings.toml` when present; other tables stay. Noctalia restarts on the changed config and reads the cleaned file.
- **D3** How do widget groups lose their pills? → keep the four `capsule_group`s (the media group's accordion keeps working) at `opacity = 0.0`, `padding = 4.0`, as measured in the live trial, instead of dissolving them.
- **D4** Which widgets drop their gauge bars? → `visualization = "none"` on cpu, temp, ram, gpu, gpu_temp, network_rx and network_tx; `network_speed_compact = true` on network_rx and network_tx.
- **D5** How do the bar's top corners sit flush? → `radius_top_left = 0`, `radius_top_right = 0` and `shell.screen_corners.enabled = false`; measured in the live trial that the screen-corner overlay, not the bar radius, clipped them.
- **D6** What do borders look like? → `border_size = 1`, `glow.range = 5`; `_G.noctalia_apply` keeps painting primary → secondary at angle 45; the `borderangle` leaf stays with `enabled = false` (see D20), so the gradient is static.
- **D7** Does the screen grade change? → no; `grade.frag` stays as it is.
- **D8** Which icons? → `gtk.iconTheme.package = pkgs.catppuccin-papirus-folders` (defaults `flavor = "mocha"`, `accent = "blue"`, verified nixpkgs `pkgs/by-name/ca/catppuccin-papirus-folders/package.nix:9-10`), name stays `Papirus-Dark`.
- **D9** What happens to the live trial? → it stays in place through Tasks 1–3; Task 4 removes `zz-preview.toml` and the two `*Preview.json` palettes right before `nos` (see D17).
- **D10** Does Stylix's fallback scheme change? → no; it stays Catppuccin Mocha, now the same Catppuccin Mocha colours Noctalia uses (two derived Noctalia slots, `on_surface_variant` and `outline_variant`, are not Mocha hexes).
- **D11** What exact bar values? → `thickness = 26`, `scale = 0.85`, `capsule = false`, `background_opacity = 0.88`, `padding = 12`, `widget_spacing = 7`, `radius_top_left = 0`, `radius_top_right = 0`; no `border`, no `icon_color`; workspaces `style = "minimal"`, `focused_color = "primary"`, `occupied_color = "on_surface"`, `empty_color = "outline_variant"`; tray untouched.
- **D12** Does the icon change reach Noctalia's own icons? → only folder icons, everywhere Papirus Dark is used (Noctalia's launcher included); the theme name does not change, so app icons stay Papirus.
- **D13** The GUI overrides hold `[lockscreen] enabled = false`, which turns off deadPc's lock and 900 s idle lock: keep it, or remove that key? → keep it (the user's choice); the cleanup removes theme tables only, and decisions.md says the lock is off on deadPc through the GUI overrides.
- **D14** What is the palette called? → moot: the built-in `Catppuccin` is used, no custom palette.
- **D15** Is the palette shipped as a JSON file or a Nix attrset? → moot: no custom palette.
- **D16** In what order do the tasks run, given they share check.sh and decisions.md? → one chain, 1 → 2 → 3 → 4; the icon change is folded into the border task.
- **D17** When are the live trial's files removed? → in Task 4, right before `nos`, followed by an `ls` check, so Noctalia never points at a missing palette.
- **D18** Does check.sh keep lines that only restate values set in the same task? → no: it keeps structural and invariant guards and the fixtures; exact sizes and opacities are checked live in Task 4.
- **D19** How does Task 4 prove the palette is active? → the proof is that `settings.toml` holds no theme table after the switch (count 0), so the active theme comes from config.toml, whose `builtin = "Catppuccin"` cannot fall back (a built-in palette cannot be missing); `noctalia msg color-scheme-get` printing `builtin Catppuccin` and Mocha's base `1e1e2e` in `~/.config/luciole/colors.toml` are sanity checks only, since the live trial already makes both true.
- **D20** How is the `borderangle` loop turned off so a reload cannot keep it? → an explicit `borderangle` leaf with `enabled = false`, which states the intent in the config; check.sh asserts it and Task 4 reads `hyprctl animations`. (A removed leaf would also stop the spin: Hyprland 0.57 resets the animation tree on every reload, `src/config/ConfigManager.cpp:675`, and defaults `borderangle` to disabled, `AnimationTree.cpp:64`.)
- **D21** How robust is the cleanup step? → it matches `[[theme.*]]` too; it is non-fatal (`|| warnEcho`); it resolves the file as Noctalia does (`$NOCTALIA_STATE_HOME`, then `$XDG_STATE_HOME`, then `$HOME/.local/state`, Home Manager's own fallback, so a fixture run with only `HOME` set stays in its temp dir); fixtures include the real file's shape (blank lines, no trailing newline, toml++ indented sub-tables).
- **D24** Papirus's 16 px folder icons are a one-colour glyph the Catppuccin package does not recolour: accept? → yes; R6 covers 22 px and up, 16 px folders (file-picker sidebars, list views) stay monochrome; Task 4 adds a look at a file picker.
- **D25** Keep the explicit `borderangle` leaf although a reload resets the tree anyway? → yes, for intent; decisions.md records the real reason (D20).
- **D26** Guard against misspelled Noctalia keys, which `config validate` only warns about? → check.sh runs `noctalia config validate` on each host's built `config.toml` and fails on any `unknown setting`.
- **D27** Smaller review fixes? → applied: journal check for the activation warning, `${TMPDIR:-/tmp}` screenshot, Luciole closed before the look, theme-table count as the proof, a toml++-shaped fixture and a leading-space-tolerant count, `inherit (builtins)` in check.sh, text anchors in Tasks 2 and 3, wording.
- **D22** Which decisions.md reasons that say the palette comes from the wallpaper get rewritten? → `## Desktop`'s palette paragraph, decisions.md:15 (the Stylix noctalia target) and :35 (the mpvpaper still now only serves the picker thumbnail).
- **D23** Naming and wording? → activation step `noctaliaThemeOverride`; "GUI overrides (`settings.toml`)", not "GUI state"; "live trial" throughout; check lines `PASS|FAIL <host> <label>`, every attribute read with an `or` fallback; lambda parameter `id`, not `n`.

## Global Constraints

- Palette: resolved in `modules/home-manager/windowManager/hyprland/noctalia.nix` (`theme.source = "builtin"`, `builtin = "Catppuccin"`); never seen by `config.nix`, `gtk.nix`, `qt.nix` or the hosts, which get colours at runtime from Noctalia's templates and the `colors_changed` hook.
- GUI overrides (`settings.toml`): resolved in `modules/home-manager/windowManager/hyprland/noctalia.nix` (one activation step); never seen by any other module.
- Icon theme: resolved in `modules/home-manager/desktop/gtk.nix` (package only); never seen by `qt.nix`, the GSettings readers (Luciole, Noctalia) or the hosts, which keep reading the unchanged name `Papirus-Dark`.
- Host scope: resolved by the shared modules both hosts already import; never seen by `hosts/*/home.nix`.
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- Stack skill: none in `stack-packs.md` matches this repo (Nix); none is loaded.
- `extraConfig` keeps the literal `require("noctalia")`, the body of `_G.noctalia_apply` and every `-- N. Title` heading unchanged (`docs/decisions.md` `#hyprland`).
- No restating comments; durable why goes to `docs/decisions.md`. No private values (`CLAUDE.md` "Private data").
- Commits: one Conventional Commits sentence, no co-author lines; stage only the task's own paths with `git add -- <paths>`; never `git add -A`.
- Every task ends with `bash docs/features/desktop-redesign/check.sh .` printing no `FAIL` line for the checks that exist so far.

## Test seams

- `docs/features/desktop-redesign/check.sh` over `nix eval --raw .#nixosConfigurations.<host>.config --apply '<expr>'` for deadPc and deadConvertible: catches structural regressions (pills back, lanes or groups changed, wallpaper palette back, activation order, border loop back, icon package) runs Noctalia's `config validate` on each built `config.toml` to catch misspelled keys, and runs the real activation snippet against fixture `settings.toml` files; misses exact sizes and anything that only shows at runtime (rendering, Noctalia's merge of the GUI overrides).
- `bash docs/features/hyprland-reload-resize/check.sh .`: runs deadPc's built `hyprland.lua` in a nested Hyprland; catches Lua and option errors from the border, glow and animation changes and a broken reload; misses how it looks and the palette hook (no `noctalia.lua` there).
- Host builds (`nix build .#nixosConfigurations.<host>.config.system.build.toplevel --no-link`): catch evaluation and build failures (the icon package, Noctalia's `config validate` of `config.toml`); miss runtime behaviour.
- The live session after `nos` (`noctalia msg color-scheme-get`, `settings.toml`, `hyprctl`, a `grim` screenshot): catches GUI overrides shadowing the config, the real sizes and the look; needs the live system switched.

## Review Focus

- No `settings.toml` at all (deadConvertible, a fresh install): the activation step must do nothing and exit 0. Owned by Task 2 (fixture "absent").
- `[theme]` as the last table, followed by `[theme.templates]`, or an `[[theme.*]]` array table: every theme table goes, every other table stays byte-identical. Owned by Task 2 (fixtures).
- Activation while Noctalia is not running (switch from a TTY, first boot): the step must not need IPC. Owned by Task 2 (the snippet uses only `grep` and `gawk`).
- deadConvertible's single eDP-1 output: the shared bar and palette apply there too, and its lockscreen and idle overrides still evaluate. Owned by Task 1 (check.sh runs every line for both hosts).
- A Hyprland reload after the palette hook ran: the border stays a static gradient. Owned by Task 3 (check.sh `R5` line on the explicit leaf) and Task 4 Step 4 (live `hyprctl animations`).

---

### Task 1: Slim edge-strip bar

**Does:** Turns the Noctalia bar into a slim, pill-free edge strip that keeps every widget and shows the focused workspace in mauve.
**Delivers:** R1, R2
**Depends on:** none
**Adds:** `docs/features/desktop-redesign/check.sh`; Noctalia settings `bar.default.{thickness,scale,radius_top_left,radius_top_right}`, `shell.screen_corners.enabled = false`, widget keys `visualization`, `network_speed_compact`, `widget.workspaces.{style,focused_color,occupied_color,empty_color}`
**Size:** ~90

**Files:**
- Modify: `modules/home-manager/windowManager/hyprland/noctalia.nix`
- Create: `docs/features/desktop-redesign/check.sh`
- Modify: `docs/decisions.md`

```files
~ modules/home-manager/windowManager/hyprland/noctalia.nix  slim bar values, groups without pills, widget tweaks, screen corners off
+ docs/features/desktop-redesign/check.sh  PASS/FAIL lines for both hosts
~ docs/decisions.md  why screen corners are off and the groups stay at opacity 0
```

**Interfaces:**
- Produces: `check.sh` structure for later tasks: a Nix `expr` (`c: let inherit (builtins) all any elem match concatStringsSep replaceStrings; … in concatStringsSep "\n" [ … ]`, as `docs/features/brave-origin/check.sh:8`; without the `inherit`, `all` is undefined) with `ok = label: cond: (if cond then "PASS " else "FAIL ") + label;` and `hm = c.home-manager.users.deadmade;`, evaluated per host in a `for host in deadPc deadConvertible` loop that rewrites each line to `PASS|FAIL <host> <label>` (as `docs/features/brave-origin/check.sh:9`); later tasks append `(ok "<Rn> …" <cond>)` lines. Exit 1 when any line starts with `FAIL` (the guard of `docs/features/brave-origin/check.sh:58`).

- [ ] **Step 1: Write `check.sh` with the bar checks**

Model it on `docs/features/brave-origin/check.sh` (shebang, one-line header comment saying what it prints, `cd "${1:-.}"`). With `s = hm.programs.noctalia.settings; b = s.bar.default; w = s.widget;`, the lines, every attribute read with an `or` fallback so a missing key prints `FAIL` instead of aborting the eval (`builtins.tryEval` does not catch a missing attribute, `CLAUDE.md`):
- `R1 no pills: capsule off and every group at opacity 0`: `(b.capsule or true) == false && all (g: (g.opacity or 1.0) == 0.0) (b.capsule_group or [])`
- `R1 square top corners, screen corners off, no outline`: `(b.radius_top_left or null) == 0 && (b.radius_top_right or null) == 0 && (s.shell.screen_corners.enabled or true) == false && !(b ? border)`
- `R2 lanes unchanged`: `(b.start or null) == ["workspaces" "scratchpads" "group:sys"] && (b.center or null) == ["active_window"] && (b.end or null) == ["group:media" "tray" "group:status" "group:time" "session" "control-center"]`
- `R2 group members unchanged`: `map (g: g.members or null) (b.capsule_group or []) == [["cpu" "temp" "ram" "gpu" "gpu_temp" "network_rx" "network_tx"] ["audio_vis" "media"] ["privacy" "caffeine" "nightlight" "network" "volume"] ["clock" "notifications" "rss" "ai_usage"]]`
- `R2 stats without gauges, compact network`: `all (id: (w.${id}.visualization or null) == "none") ["cpu" "temp" "ram" "gpu" "gpu_temp" "network_rx" "network_tx"] && (w.network_rx.network_speed_compact or false) && (w.network_tx.network_speed_compact or false)`
- `R2 minimal workspaces, only the focused one in an accent`: `(w.workspaces.style or "") == "minimal" && (w.workspaces.focused_color or "") == "primary" && builtins.elem (w.workspaces.occupied_color or "secondary") ["on_surface" "on_surface_variant"]`
- `R2 glyphs and tray untinted`: `!(b ? icon_color) && (w.tray.colorize_icons or false) == false`
- `keep: template ids unchanged`: `(s.theme.templates.builtin_ids or null) == ["hyprland" "gtk3" "gtk4" "qt" "ghostty" "btop" "luciole"] && (s.theme.templates.community_ids or null) == ["zed" "tmux" "fzf" "bat" "discord"]`

Plus one shell-side line per host, outside the Nix `expr`: build `cfg=$(nix build --no-link --print-out-paths ".#nixosConfigurations.$host.config.home-manager.users.deadmade.xdg.configFile.\"noctalia/config.toml\".source")` and `noct=$(nix build --no-link --print-out-paths ".#nixosConfigurations.$host.config.home-manager.users.deadmade.programs.noctalia.package")`, run `"$noct/bin/noctalia" config validate "$cfg" 2>&1`, and print `FAIL <host> R1 Noctalia config has no unknown settings` when that output contains `unknown setting` (validate only warns on a misspelled key, so `thicknes = 26` would otherwise pass), else `PASS …` (measured 2026-12-13: the command works on today's built config and prints `✓ Config is valid`).

- [ ] **Step 2: Run it to see the bar checks fail**

Run: `bash docs/features/desktop-redesign/check.sh .`
Expected: for both hosts, `FAIL` on both R1 lines and on `R2 stats …` and `R2 minimal workspaces …`; `PASS` on `R2 lanes unchanged`, `R2 group members unchanged`, `R2 glyphs and tray untinted`, `keep: template ids unchanged` and `R1 Noctalia config has no unknown settings`; exit code 1.

- [ ] **Step 3: Set the bar, widgets and screen corners in `noctalia.nix`**

In `bar.default` (line 214; Task 1 runs first, so its line numbers hold): `thickness = 26; scale = 0.85; capsule = false; background_opacity = 0.88; radius_top_left = 0; radius_top_right = 0; padding = 12; widget_spacing = 7;` and drop `capsule_fill`, `capsule_opacity`, `capsule_padding`, `capsule_thickness`. Each of the four `capsule_group` entries keeps its `id`, `members` and (media) accordion keys, with `padding = 4.0; opacity = 0.0;`. In `shell.screen_corners` (line 153): `enabled = false;` and drop `size`. Add `visualization = "none";` to `widget.gpu` and `widget.gpu_temp`, new tables `widget.cpu`, `widget.temp`, `widget.ram`, `widget.network_rx`, `widget.network_tx` with `visualization = "none";` (the network two also `network_speed_compact = true;`), and `widget.workspaces = { style = "minimal"; focused_color = "primary"; occupied_color = "on_surface"; empty_color = "outline_variant"; };`.

- [ ] **Step 4: Run the check again**

Run: `bash docs/features/desktop-redesign/check.sh .`
Expected: every line `PASS` for both hosts; exit code 0.

- [ ] **Step 5: Record the why in `docs/decisions.md`**

In `## Desktop`, add: the bar is a 26 px edge strip without an outline; Noctalia's `shell.screen_corners` overlay is off because it clipped the full-width bar's top corners (measured 2026-12-13); the four capsule groups stay at `opacity = 0.0` instead of being dissolved so the media accordion keeps working; workspaces are minimal with only the focused one in `primary`, because Noctalia's default `secondary` for occupied ones made the focused one hard to find; bar glyphs and tray icons stay untinted (tints were tried live and dropped).

- [ ] **Step 6: Build both hosts**

Run: `nix build .#nixosConfigurations.deadPc.config.system.build.toplevel .#nixosConfigurations.deadConvertible.config.system.build.toplevel --no-link`
Expected: exit 0 (Noctalia's `config validate` accepts the new keys).

- [ ] **Step 7: Commit**

```bash
git add -- modules/home-manager/windowManager/hyprland/noctalia.nix docs/features/desktop-redesign/check.sh docs/decisions.md
git commit -m "feat(noctalia): slim the top bar into a pill-free edge strip"
```

### Task 2: Catppuccin palette the settings window cannot shadow

**Does:** Switches Noctalia from the wallpaper palette to its built-in Catppuccin, and makes every switch drop a theme saved through Noctalia's settings window so the config wins.
**Delivers:** R3, R4
**Depends on:** Task 1
**Adds:** `home.activation.noctaliaThemeOverride`; Noctalia setting `theme.builtin`
**Size:** ~80

**Files:**
- Modify: `modules/home-manager/windowManager/hyprland/noctalia.nix`
- Modify: `docs/features/desktop-redesign/check.sh`
- Modify: `docs/decisions.md`

```files
~ modules/home-manager/windowManager/hyprland/noctalia.nix  built-in Catppuccin, GUI-overrides cleanup step
~ docs/features/desktop-redesign/check.sh  palette and activation checks with fixtures
~ docs/decisions.md  palette source, the GUI-overrides trap, lock screen note, stale wallpaper reasons
```

**Interfaces:**
- Consumes: `check.sh`'s `expr`, `ok` and host loop (Task 1).
- Produces: activation entry `noctaliaThemeOverride`.

- [ ] **Step 1: Add the palette and activation checks to `check.sh`**

With `t = s.theme; act = hm.home.activation.noctaliaThemeOverride or null;`:
- `R3 built-in Catppuccin, no wallpaper palette`: `(t.source or "") == "builtin" && (t.builtin or "") == "Catppuccin" && !(t ? wallpaper_scheme)`
- `R4 theme-override cleanup runs after writeBoundary and before reloadSystemd`: `act != null && builtins.elem "writeBoundary" (act.after or []) && builtins.elem "reloadSystemd" (act.before or [])`

Then, after the host loop, a fixture section for deadPc: realise the snippet's tools with `nix build .#nixosConfigurations.deadPc.pkgs.gawk .#nixosConfigurations.deadPc.pkgs.gnugrep --no-link`; read `nix eval --raw .#nixosConfigurations.deadPc.config.home-manager.users.deadmade.home.activation.noctaliaThemeOverride.data` into a variable, and when that eval fails print `FAIL deadPc R4 fixture <name>` for every fixture. Otherwise, for each fixture make `HOME=$(mktemp -d)`, write `$HOME/.local/state/noctalia/settings.toml` with `printf` (so a missing trailing newline is exact), run `bash -c 'run() { "$@"; }; warnEcho() { echo "$@" >&2; }; '"$data"` with that `HOME` and `NOCTALIA_STATE_HOME` and `XDG_STATE_HOME` set to `$HOME/.local/state`, and compare with the expected bytes using `cmp`. Each prints `PASS|FAIL deadPc R4 fixture <name>`:
- `middle`: `config_version = 20` / `[lockscreen]` / `enabled = false` / `[theme]` / `source = "wallpaper"` / `[wallpaper.last]` / `path = "/x.jpg"` → the same without the `[theme]` and `source` lines.
- `last+subtable`: `[lockscreen]` / `enabled = false` / `[theme]` / `mode = "dark"` / `[theme.templates]` / `builtin_ids = []` → `[lockscreen]` / `enabled = false`.
- `array table`: `[lockscreen]` / `enabled = false` / `[[theme.templates.user]]` / `id = "x"` → `[lockscreen]` / `enabled = false`.
- `real shape`: `[lockscreen]` / `enabled = false` / blank / `[theme]` / `builtin = "Catppuccin"` / `custom_palette = "X"` / `source = "custom"` / blank / `[wallpaper.last]` / `path = "/x.jpg"` with no trailing newline → `[lockscreen]` / `enabled = false` / blank / `[wallpaper.last]` / `path = "/x.jpg"` plus a final newline (gawk adds it).
- `toml++ shape` (how Noctalia writes the file, `src/config/config_overrides.cpp:2759`): `[lockscreen]` / `enabled = false` / blank / `[theme]` / `source = "custom"` / blank / `    [theme.templates]` / `    builtin_ids = [ "a" ]` / blank / `        [theme.templates.user.starship]` / `        input_path = "/x"` / blank / `[wallpaper.last]` / `path = "/x.jpg"`, no trailing newline → `[lockscreen]` / `enabled = false` / blank / `[wallpaper.last]` / `path = "/x.jpg"` plus a final newline.
- `no theme`: `[lockscreen]` / `enabled = false` → byte-identical.
- `absent`: no `settings.toml` → the snippet exits 0 and creates no file.

- [ ] **Step 2: Run it to see them fail**

Run: `bash docs/features/desktop-redesign/check.sh .`
Expected: `FAIL` on the R3 and R4 config lines for both hosts and on every fixture line; Task 1's lines still `PASS`; exit code 1.

- [ ] **Step 3: Switch the theme and add the activation step in `noctalia.nix`**

In the `theme = {` block: `source = "builtin"; builtin = "Catppuccin";` and delete `wallpaper_scheme`. Next to `home.activation.noctaliaMpvpaperAssignment` (Task 1 moved the line numbers):

`home.activation.noctaliaThemeOverride = lib.hm.dag.entryBetween ["reloadSystemd"] ["writeBoundary"] ''…''` whose body sets `state="''${NOCTALIA_STATE_HOME:-''${XDG_STATE_HOME:-$HOME/.local/state}}/noctalia/settings.toml"`; when `[ -f "$state" ]` and `${pkgs.gnugrep}/bin/grep -Eq '^[[:space:]]*\[\[?theme[].]' "$state"`, runs `run ${lib.getExe pkgs.gawk} -i inplace '/^[[:space:]]*\[/ { skip = ($0 ~ /^[[:space:]]*\[\[?theme([.][^]]*)?\]\]?[[:space:]]*$/) } !skip' "$state" || warnEcho "noctaliaThemeOverride: could not rewrite $state"`.

- [ ] **Step 4: Run the check again**

Run: `bash docs/features/desktop-redesign/check.sh .`
Expected: every line `PASS`, fixtures included; exit code 0.

- [ ] **Step 5: Record the why in `docs/decisions.md`**

Rewrite `## Desktop`'s paragraph starting "Noctalia owns the desktop background": Noctalia's palette is its built-in Catppuccin (Mocha), chosen live on 2026-12-13 over the wallpaper palette, a neon draft, a darker crust variant and purple accent tints; it no longer follows the wallpaper. In the `base16Scheme` paragraph, say Stylix's Catppuccin Mocha now has the same Catppuccin Mocha colours as the shell. Replace "a shell that already themes itself from the wallpaper" with "a shell that already themes itself". In `## Noctalia plugins`' mpvpaper paragraph, rewrite both "the still that feeds the palette" and "Palette hangs off …": the still now only serves the picker thumbnail (keep `ffmpeg-headless` for it). Add the trap: `settings.toml` (written by the settings window and by IPC such as `color-scheme-set`) overrides config files, and a saved `[theme]` silently pinned the old palette; `noctaliaThemeOverride` deletes theme tables on every switch, so change the palette in the module, not in the settings window; a symlinked `settings.toml` becomes a regular file. Add: on deadPc the GUI overrides keep `[lockscreen] enabled = false` on purpose, so the lock screen and the 900 s idle lock are off there; fix the "On deadPc, lock still runs at 900s" sentence to match.

- [ ] **Step 6: Build both hosts**

Run: `nix build .#nixosConfigurations.deadPc.config.system.build.toplevel .#nixosConfigurations.deadConvertible.config.system.build.toplevel --no-link`
Expected: exit 0.

- [ ] **Step 7: Commit**

```bash
git add -- modules/home-manager/windowManager/hyprland/noctalia.nix docs/features/desktop-redesign/check.sh docs/decisions.md
git commit -m "feat(noctalia): theme the desktop with Catppuccin that the settings window cannot shadow"
```

### Task 3: Thin static borders and Catppuccin folders

**Does:** Makes window borders 1 px with a smaller glow and no rotating gradient, and gives Papirus Catppuccin Mocha folder colours.
**Delivers:** R5, R6
**Depends on:** Task 2
**Adds:** nothing new
**Size:** ~30

**Files:**
- Modify: `modules/home-manager/windowManager/hyprland/config.nix`
- Modify: `modules/home-manager/desktop/gtk.nix`
- Modify: `docs/features/desktop-redesign/check.sh`
- Modify: `docs/decisions.md`

```files
~ modules/home-manager/windowManager/hyprland/config.nix  border_size, glow range, borderangle leaf disabled
~ modules/home-manager/desktop/gtk.nix  catppuccin-papirus-folders package
~ docs/features/desktop-redesign/check.sh  border and icon checks
~ docs/decisions.md  border animation and icon theme
```

**Interfaces:**
- Consumes: `check.sh`'s `expr`, `ok` and host loop (Task 1).

- [ ] **Step 1: Add the border and icon checks to `check.sh`**

With `h = hm.wayland.windowManager.hyprland.settings; flat = x: builtins.replaceStrings ["\n"] [" "] x;`:
- `R5 border loop off`: `builtins.any (a: (a.leaf or "") == "borderangle") (h.animation or []) && builtins.all (a: (a.leaf or "") != "borderangle" || (a.enabled or true) == false) (h.animation or [])`
- `R6 Papirus Dark with Catppuccin folders`: `(hm.gtk.iconTheme.name or "") == "Papirus-Dark" && builtins.match "catppuccin-papirus-folders.*" (hm.gtk.iconTheme.package.name or "") != null`
- `keep: require("noctalia") literal and the static gradient hook`: `builtins.match ".*require\\(\"noctalia\"\\).*active_border = [{] colors = [{] c.primary, c.secondary [}], angle = 45 [}].*" (flat (hm.wayland.windowManager.hyprland.extraConfig or "")) != null`

- [ ] **Step 2: Run it to see them fail**

Run: `bash docs/features/desktop-redesign/check.sh .`
Expected: `FAIL` on the R5 and R6 lines for both hosts; `PASS` on the `keep:` line and every earlier line; exit code 1.

- [ ] **Step 3: Change `config.nix` and `gtk.nix`**

`config.nix`: `border_size = 2;` in `general` becomes `1`, `range = 8;` in `decoration.glow` becomes `5`, and the animation entry with `leaf = "borderangle";` becomes `{ leaf = "borderangle"; enabled = false; }`. `gtk.nix`: in `iconTheme`, `package = pkgs.papirus-icon-theme;` becomes `package = pkgs.catppuccin-papirus-folders;`, name unchanged.

- [ ] **Step 4: Run both checks and build both hosts**

Run: `bash docs/features/desktop-redesign/check.sh . && bash docs/features/hyprland-reload-resize/check.sh . && nix build .#nixosConfigurations.deadPc.config.system.build.toplevel .#nixosConfigurations.deadConvertible.config.system.build.toplevel --no-link`
Expected: every line of the first `PASS`; the second reports its resize, reload and swallow checks passing; the build exits 0.

- [ ] **Step 5: Record the why in `docs/decisions.md`**

In `## Hyprland`, add: the active border is a static gradient (`border_size = 1`, glow range 5); the `borderangle` loop is off because Hyprland's animation docs say `*angle` loops render at refresh rate constantly (240 Hz on DP-3); it stays as an explicit leaf with `enabled = false` to state that intent (a reload resets the animation tree, so deleting it would work too); glass blur variants and `wobble` were tried live and dropped. In `## Desktop`, where it names the icon theme in `desktop/gtk.nix`: the package is `catppuccin-papirus-folders` (Mocha, blue), which recolours Papirus's folders in place, so the name stays `Papirus-Dark` and Qt, GSettings and Luciole need no change; it recolours 22 px and up only, so 16 px folders stay a monochrome glyph (accepted 2026-12-13).

- [ ] **Step 6: Commit**

```bash
git add -- modules/home-manager/windowManager/hyprland/config.nix modules/home-manager/desktop/gtk.nix docs/features/desktop-redesign/check.sh docs/decisions.md
git commit -m "feat(desktop): use thin static window borders and Catppuccin folder icons"
```

### Task 4: Switch and check the live desktop

**Does:** Removes the live trial's leftovers, applies the built configuration to the running deadPc session and checks what only the live desktop can show.
**Delivers:** R1, R2, R3, R4, R5, R6
**Depends on:** Task 3
**Adds:** nothing new
**Size:** ~0

**Files:** none (verification only)

- [ ] **Step 1: Remove the live trial's overrides**

Run: `rm -f ~/.config/noctalia/zz-preview.toml ~/.config/noctalia/palettes/NeonDriftPreview.json ~/.config/noctalia/palettes/MochaDarkPreview.json && ls -A ~/.config/noctalia ~/.config/noctalia/palettes`
Expected: `config.toml` only (plus an empty `palettes`). The bar shows the old repo look until Step 2.

- [ ] **Step 2: Switch**

Run: `nos` (a Home Manager–only change; `CLAUDE.md` allows `nos` on nix-mineral hosts for dotfile changes).
Expected: the switch finishes. Then run `journalctl -u home-manager-deadmade.service -b --no-pager | grep -c noctaliaThemeOverride` (activation output goes to the journal, not to `nos`): `0`.

- [ ] **Step 3: Check the palette and the GUI overrides**

Run: `grep -Ec '^[[:space:]]*\[\[?theme' ~/.local/state/noctalia/settings.toml; grep -A1 '^\[lockscreen\]' ~/.local/state/noctalia/settings.toml; noctalia msg color-scheme-get; grep -c 1e1e2e ~/.config/luciole/colors.toml`
Expected: `0` (the proof for R3 and R4, D19); `enabled = false` (kept, D13); then, as sanity checks only, `builtin Catppuccin` and a count of at least 1.

- [ ] **Step 4: Check Hyprland's live values**

Run: `hyprctl getoption general:border_size; hyprctl getoption decoration:glow:range; hyprctl animations | grep -A5 'name: borderangle'`
Expected: `int: 1`; `int: 5`; the `borderangle` block shows `enabled: 0`. If it still shows `style: loop`, run `hyprctl reload` and check again.

- [ ] **Step 5: Look at it**

Run: `nix shell nixpkgs#grim -c grim -o DP-3 "${TMPDIR:-/tmp}/desk.png"` and open it; close any open Luciole window, then open Luciole (SUPER+E); open a GTK file dialog (Ctrl+O in a GTK app).
Expected: a 26 px edge strip with square top corners, no outline and no pills, the focused workspace in mauve; Catppuccin Mocha colours; blue Catppuccin folders in Luciole's grid and the dialog's icon view, 16 px folders in the dialog's sidebar monochrome (D24); a 1 px mauve→peach border on the focused window. The user confirms the look.
