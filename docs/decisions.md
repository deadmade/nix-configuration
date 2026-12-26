# Decisions

Durable why for settings that look optional, wrong, or tempting to "fix". File paths are where the setting lives.

## Desktop

Files: `flake/lib/theme.nix`, `modules/nixos/desktop/stylix.nix`, `modules/home-manager/core/stylix.nix`, `modules/home-manager/desktop/{gtk,qt}.nix`, `modules/nixos/desktop/base.nix`, `modules/home-manager/windowManager/hyprland/noctalia.nix`, `modules/home-manager/windowManager/hyprland/{wallpaper-pairs.nix,palettes/}`

Noctalia owns the desktop background and the runtime palette. The global palette is its built-in Catppuccin (Mocha; `theme.source = "builtin"`, `builtin = "Catppuccin"`), chosen live on 2026-12-13 over the wallpaper-generated palette, a neon draft, a darker crust variant and purple accent tints. Mode is `dark`, not `auto` — auto would rewrite templated app configs twice a day. Paired wallpapers switch to their own hand-made palette: each pair in `hyprland/wallpaper-pairs.nix` becomes a `wallpaper.favorite` with `custom_palette`, which Noctalia applies when that wallpaper is picked; the palettes are the JSON files in `hyprland/palettes/`, one family (`base` = `Rice Red`, `Rice Green`, `Rice Dusk`) each, registered by file name. `primary` is the wallpaper's accent; `secondary` and `tertiary` are two other colours from the same picture (The Ghost: red, steel, bone), because the first version's shades of one accent made the borders, prompt and btop meters all one colour (changed 2026-12-19). `palette-check.mjs` enforces the distance between the three. Every other wallpaper falls back to Catppuccin. This needs Noctalia with `themeForWallpaper` (rev a7117a5f or later): on e5c771ee a favorite's palette was written into `settings.toml` and stayed after picking any other wallpaper. Generated schemes were ruled out because they don't let the accent be chosen.

The paired images are third-party art with no redistribution licence, so they are never committed: each is a `pkgs.fetchurl` pinned by commit or file and SRI hash, linked into `~/.config/wallpapers/{red,green,dusk}/` (Garden needs pixiv's `Referer` header). If a source disappears, a fresh install or a rebuild after garbage collection fails until that pair is removed or re-pointed; accepted.

| Wallpaper | Source | Artist | Stated terms |
| --- | --- | --- | --- |
| Darkest Knight | knightfallxz/Hyprland-Custom-Configuration `assets/batman.jpg`; Wallhaven o31qk7 | not stated | none |
| The Ghost | knightfallxz/Hyprland-Custom-Configuration `assets/ghost.png`; Wallhaven 3lzjev | not stated (fan art of a Call of Duty character) | none |
| Mardu | Narmis-E/hyprland-dots `mardu/wallpaper/pcb.png` | not stated | none |
| Garden | pixiv 104516580 | Uomi (`@OshinoUomi`) | "personal wallpaper use is free"; no reposting without permission |
| Colour Flow | Wallhaven 0j8lwp (watermarked); original DeviantArt apofiss "colour flow" | Apofiss | © Apofiss, all rights reserved |
| Decay Green | HyDE-Project/hyde-themes `Decay Green/wallpapers/moments_before_desk.png` | signed "…Fahrner", 2017 (unverified) | none |
| Late Night | 1amSimp1e/dots `configs/hypr/wallpapers/night.jpg`; original pixiv 53773742 "ADO16" | DANGERDROP | image caption "(C) 2015 ASTG"; artist's pixiv profile: no use, reprint or upload without permission, all rights reserved |
| Rocket Dusk | sudoharun/dotfiles `config/hypr/wallpaper.jpg`; Wallhaven o561j7 | Gracile | "Personal use: Free of charge. No permission is required." |
| Diner Dusk | adilhyz/dotfiles-v1 `aing/walls/wall-01.webp` (regraded); Wallhaven 6d6kgl | Tamaki, by the uploader's source link only | none |

Noctalia's GUI overrides, `~/.local/state/noctalia/settings.toml` (written by the settings window and by IPC such as `color-scheme-set`), override its config files, and a saved `[theme]` there silently pinned the old palette. `home.activation.noctaliaThemeOverride` deletes every `[theme]`, `[theme.*]` and `[[theme.*]]` table from that file on each switch, so change the palette in the module, not in the settings window. A star in the wallpaper panel saves a copy of the whole favorites list there, which shadows the Nix list once the pairs change, so the same step also deletes `[[wallpaper.favorite]]` tables and a `favorite = …` line under `[wallpaper]` on every Home Manager activation (each rebuild that changes the generation, and each boot), and keeps `[wallpaper.last]`, `[wallpaper.monitors.*]` and `[wallpaper.default]`. Declare favorites in `wallpaper-pairs.nix`; don't star in the panel. The rewrite turns a symlinked `settings.toml` into a regular file. On deadPc the GUI overrides keep `[lockscreen] enabled = false` on purpose, so the lock screen and the 900 s idle lock are off there.

Stylix `image` is **not** the wallpaper. mpvpaper draws a video. The image is still set because `stylix/palette.nix` throws if both `image` and `base16Scheme` are null. Do not enable Stylix hyprland/hyprpaper/grub wallpaper targets; hyprpaper was painting a second layer under Noctalia.

`base16Scheme` is Catppuccin Mocha, for the handful of apps Noctalia cannot template; it has the same Catppuccin Mocha colours as the shell's global palette and does not follow a paired wallpaper's palette. Wallpaper-derived base16 was tried: Stylix assigns dominant colours without regard to slot meaning, so git diff +/- and error/success text collapse. Fonts and cursor stay Stylix's job. The theme is set once, in the NixOS stylix module from `flake/lib/theme.nix`; Home Manager inherits it (`#home-manager`). Do not wrap the NixOS stylix attrset in a blanket `lib.mkDefault` — a host setting `stylix.<anything>` would then replace the whole set.

Stylix gtk/qt/bat/tmux/zed/fzf/starship/noctalia targets are off. The noctalia target forces its own opacities and colours onto a shell that already themes itself. Those files are either rewritten by Noctalia `apply.sh` (EACCES on a store symlink) or already themed elsewhere. GTK theme name, icons, and fonts live in `desktop/gtk.nix` (`adw-gtk3-dark`, `gtk4.theme = null` so HM does not write `gtk.css`). The icon package is `catppuccin-papirus-folders` (Mocha, blue), which recolours Papirus's folders in place, it recolours 22 px and up only, so 16 px folders stay a monochrome glyph (accepted 2026-12-13). The active theme is `Papirus-Dark-Brands`, built in `desktop/gtk.nix`. It inherits `Papirus-Dark` and replaces app icons with single-colour SVGs drawn as `ColorScheme-Highlight` with `fill="currentColor"`. Its `index.theme` must keep `FollowsColorScheme=true`: Noctalia and Luciole read that key from the active theme only, and then restyle every SVG containing `current-color-scheme` in the theme chain (Highlight → the palette's primary, Text → on_surface; `lib/render/codecs/icon_color_scheme.cpp`), so without it Papirus's own monochrome glyphs stop following the palette too. GTK and Qt ignore the key and draw the stylesheet's default, Stylix `base05`. `brandIcons` come from Simple Icons (CC0, pinned tag). `silhouettes` are traced at build time (ImageMagick mask, potrace) from the app's installed icon, found under the system path, Papirus, Noctalia or Luciole; an app a host lacks is skipped. The mask style per app (`dark`, `bright`, `outline`, `shape`) was picked from rendered previews. btop's icon gives no usable silhouette, and nvim's desktop entry names an absolute path, so both keep their own icons. Qt (`qt.nix`) and GSettings take the name from `gtk.iconTheme.name`. `GTK_THEME` in `modules/nixos/desktop/base.nix` repeats the name for the whole session (`#session-environment`) and overrides `settings.ini`, so change both together. Qt: Noctalia's qt template writes only a palette file; `desktop/qt.nix` points qt5ct/qt6ct at it. Builtin starship id is not used — its `apply.sh` cats onto a store symlink. A user template renders the palette into a path we choose; layout stays in `terminal/starship/starship.toml`. Tmux: `source-file -q "$HOME/.config/tmux/themes/noctalia.conf"` must be byte-exact and the last line of `extraConfig`, or Noctalia's apply.sh dies EACCES rewriting the store symlink.

Enabled Noctalia builtin templates: hyprland, gtk3, gtk4, qt, ghostty, btop. Community: zed, tmux, fzf, discord. Bat is a user template from a pinned noctalia-dev/community-templates with `bat cache --build` as its post hook: the community template's `apply.sh` dies on `touch` of the read-only `~/.config/bat/config` Home Manager links (it sets `theme = noctalia`), so bat's theme cache rebuilt only on `nos` (Home Manager's batCache activation), never on a palette switch. The hook runs from an empty directory, as Home Manager's does, because `bat cache --build` prints a file named `cache` when one exists in the working directory (Noctalia's is `$HOME`). Not neovim (external nvim flake never loads the generated file), not vscode (extension not installed). Discord needs the "noctalia" theme ticked once in Vesktop.

The bar is a 26 px edge strip without an outline. `shell.screen_corners` is off: its overlay clipped the full-width bar's top corners (measured 2026-12-13). The four `capsule_group`s stay at `opacity = 0.0` instead of being dissolved, so the media accordion keeps working. Workspaces are `minimal` with only the focused one in `primary`: Noctalia's default `secondary` for occupied ones made the focused one hard to find. Bar glyphs and tray icons stay untinted; tints were tried live and dropped. Leave `colorize_icons` off: it desaturates and multiplies by the tint, flipping light ink on a dark tint, so single-colour icons come out at roughly 30–70 % of the accent (`lib/render/core/image_effects.cpp:81`). App icons follow the palette through the icon theme instead (`Papirus-Dark-Brands`, below).

deadPc's LEDs (OpenRGB) follow the palette through the Noctalia user template `openrgb` in `hosts/deadPc/home.nix`: GPU and pump ring show primary, secondary and tertiary, the mainboard and pump logo primary. It is a template and not a `colors_changed` hook because only template hooks get the colours as variables. It writes no file, since a template with an output skips its hook at shell start when the palette is unchanged, and the LEDs come up in their factory effects on every boot. `input_path = "/dev/null"` is never read, but Noctalia silently drops an entry without an input path. The hook only starts the user unit `openrgb-palette` (`journalctl --user -u openrgb-palette`): Noctalia waits for every hook before it fires `colors_changed`, so waiting inline would hold up Hyprland's borders. The unit waits for the Kraken, which the OpenRGB server detects last (17 s after boot, later than Noctalia starts), and gives up after 60 s. `--nodetect` keeps the client from scanning the hardware itself. Don't set lighting in CoolerControl too; it drives the same Kraken LEDs.

Cursor size is 24 — Bibata does not ship 25. Sans is Adwaita Sans, not Montserrat.

## Noctalia plugins

File: `modules/home-manager/windowManager/hyprland/noctalia.nix`, packages in `modules/home-manager/windowManager/hyprland/default.nix`

Plugins are pinned `path` sources (`auto_update = "none"`). Built-in `community` / `official` git sources are disabled so nothing is fetched at startup.

Enabled: `kenn/keybind-cheatsheet`, `dunarand/tmux-provider`, `noctalia/mpvpaper`, `jamesfeeder/special-workspaces`, `cleboost/zed-provider`, `nilsonlinux/rss-notifier`, `felipeartur/ai-usagebar`, `ishan0121/wallpaper-deck`.

Rejected:

- `jrohland/claudecode` — collector is ~15s on this account; `noctalia.runAsync` defaults to 5s, so it always times out and auto-disables after 3 failures. Use ai-usagebar instead.
- `k4n4t4/hypr-submap` — callback type mismatch (`trim` got a table).
- `cleboost/ssh-launcher` — no `~/.ssh/config`; Pi/server go through deploy-rs.
- `noctalia/bongocat` — tried 2026-12-19, dropped: not as funny as hoped.

mpvpaper needs `mpvpaper`, `mpv`, `socat`, and **`ffmpeg-headless`** (undeclared in the plugin; without it the picker thumbnail still is never written). Assignments and the picker thumbnail are runtime state: seed writable files when absent (`home.activation.noctaliaMpvpaper*`). Do not `home.file` them — the plugin rewrites them. The still at `~/.cache/noctalia/mpvpaper/<mangled-video-path>.jpg` is the picker thumbnail and the wallpaper path the plugin hands Noctalia while the video plays, so each video's palette is a `wallpaper.favorite` on that path (`#desktop`). The anime-girl still is committed under `modules/home-manager/assets/` and seeded so the login look has its palette; the panel writes the others when it opens, so a pick within about a second of first opening it plays, but its palette does not switch. With a video playing, press Stop in the mpvpaper panel (`noctalia msg panel-toggle noctalia/mpvpaper:picker`) before picking an image; disabling the plugin instead leaves the output marked `managed by external source`, so the desktop is black with Hyprland's splash text and picks are saved but not drawn until `systemctl --user restart noctalia` (deadConvertible, 2026-12-26); on a fresh install, and until Stop is first pressed, the seeded `"*"` assignment makes the login look the video in its Car at Dusk palette; Stop empties the assignments and the seed only runs when that file is absent, so afterwards a rebuild or login restores the last still and its palette. Every favorite is pinned at the wallpaper panel's root, the two video thumbnails included: those tiles are the videos' palette hooks, not wallpapers to pick (picking one while the other video plays applies the wrong palette; accepted). Pause/resume mpvpaper on lock via hooks (`plugin … all pause` with empty payload). `ai-usagebar` must be on PATH by name. zed-provider needs the sqlite3 CLI. Pin the usage widget to `vendor = "anthropic"` — `auto` surfaces error tiles for unconfigured providers.

wallpaper-deck (SUPER+SHIFT+W; the built-in grid moved to SUPER+CTRL+W) is a keyboard carousel: Left/Right or h/l rotate, Enter applies and closes. In its default `backend_mode = "native"` it applies through `noctalia.setWallpaper`, so the paired favorites' palettes follow. Its palette chips, profiles and theme creator run `color-scheme-set`, which writes `[theme]` to `settings.toml`; the `noctaliaThemeOverride` activation drops that on the next rebuild. It lists images only, so the videos stay in the mpvpaper panel. It needs `ffmpeg` (thumbnails) and `matugen` (colour search). Its `wallpaper_dir` defaults to `~/Pictures/Wallpapers`, so it is set to the Noctalia wallpaper directory. Its scan drops every path containing `/.` as hidden, which is every file under `~/.config/wallpapers`, so the community source is patched (`applyPatches`, `--replace-fail` so a plugin update that changes the line fails the build). Don't move the wallpapers to a non-dot path instead: favorites match the wallpaper path lexically. rss-notifier's `feed_urls` became `feeds` at community `724de61`. The same patch gives keybind-cheatsheet 0.3.5's `luaCommentStart` a fast path for lines without `--`: its per-character scan of `hyprland.lua` overran Noctalia's 25 ms callback budget, the data service died mid-refresh and the panel kept a stale cache.

Do not import Noctalia's NixOS module for `recommendedServices`. It would define a second systemd user service for the shell. Enable `upower` and `power-profiles-daemon` on the host instead.

Lockscreen widgets must be a fixed point of Noctalia's `normalizeSnapshot` or `~/.local/state/noctalia/settings.toml` shadows this config on every start: a `login_box` for every output, explicit `placement_width`/`height`, `login_box.box_height = 70` (compact). Never open the lockscreen widgets editor. Do not put `button` widgets on the lock screen — they receive pointer events while locked. `idle.behavior.<name>` tables replace the builtin entry; always set `action` explicitly. Do not set `behavior_order` in the module (lists concatenate with the host). A module cannot read `config.programs.noctalia.settings.*` while it also defines into it (infinite recursion), so deadConvertible repeats the DP-3 lock widgets for eDP-1 as literals in its `home.nix`.

Idle `screen-off` is disabled in the shared module (deadConvertible turns it back on). Noctalia runs `hl.dsp.dpms({action="off"})`; on deadPc (NVIDIA proprietary, three monitors, session locked) Hyprland 0.57 died 1–3s later on 2026-10-31, 11-01 and 11-06, taking the portal, pipewire, mpvpaper and librewolf with it. On deadPc the 900 s lock is configured but off, because the GUI overrides keep `[lockscreen] enabled = false` (`#desktop`); monitors handle their own power-save.

RSS feeds: use `https://tldr.tech/api/rss/dev`, not `/webdev` (308, and noctalia.http does not follow redirects).

Wallpaper `default.path` is required when automation is off, or there is no wallpaper at startup. Picker choice in state still wins. Transitions: `["fade"]` only — random honeycomb/stripes fight the monitor zoom-out.

`colors_changed` must use `hyprctl eval '_G.noctalia_apply()'`, not `hyprctl dispatch` (dispatch wraps in `return hl.dispatch(...)`) and not `hyprctl reload` (re-runs hyprsplit and every bind).

## Hyprland

Files: `modules/home-manager/windowManager/hyprland/{default,config}.nix`, `modules/home-manager/windowManager/hyprland/shaders/grade.frag`, `flake.nix` (`hyprsplit`, `hyprexpo` inputs)

hyprsplit is a Lua library (`flake = false`). The C++ plugin is deprecated and does not build against Hyprland ≥0.55. `~/.config/hypr/hyprsplit/init.lua` is copied from the input; Hyprland adds that dir to Lua `package.path`.

`extraConfig` **must** contain the literal substring `require("noctalia")` so Noctalia's hyprland `apply.sh` greps it and no-ops (it cannot append to a store symlink). Do not rewrite as `pcall(require, "noctalia")`. Numbered `-- N. Title` comments in `extraConfig` are parsed by the keybind cheatsheet; keep that exact form. A host's binds go under their own numbered heading (otherwise they fall under the shared block's last one) and need descriptions distinct from the shared ones, since the cheatsheet maps a description to one category. Hyprland keysyms are case-insensitive and fire every match — do not bind `SUPER+L` alongside `SUPER+l`.

The only desktop file manager is Luciole (SUPER+E, themed by Noctalia's builtin `luciole` template, needs `services.gvfs` for Trash and remote folders); yazi, superfile and Nautilus were removed. `dim_inactive` stays off on a three-monitor desktop. The active border is a static gradient (`border_size = 1`, glow range 5): the `borderangle` loop is off because Hyprland's animation docs say `*angle` loops render at refresh rate constantly (240 Hz on DP-3). It stays as an explicit leaf with `enabled = false` to state that intent; a reload resets the animation tree, so deleting the leaf would work too. Glass blur variants and `wobble` were tried live and dropped. Spring `speed` on animation leaves is dead config — retime by changing mass/stiffness/damping. Layer rules are required for bar/panel blur; do not blur `noctalia-wallpaper`.

`screen_shader` (`grade.frag`) is a deliberately gentle grade: if it reads as an effect, it is too strong. It must start with `#version 300 es`: Hyprland links it with a 3.00 vertex shader, and Mesa (deadConvertible) refuses to mix versions while NVIDIA (deadPc) accepts it, so a shader without that line works on deadPc and shows "Screen shader parser: Error linking program" on the laptop. It must not use `time` or the `pointer_*` uniforms: Hyprland shows an error for `time` and most of them unless `debug:damage_tracking = 0`, a full repaint of every output every frame. Screen shaders were reported to do nothing on a 10-bit, wide-colour output (Hyprland #14679: 0.55, NVIDIA; auto-closed by the issue template, never triaged); keep monitors at 8-bit sRGB or the grade may disappear without an error. No vignette: the shader runs per monitor, so it would darken the inner edges too and draw seams between monitors.

The browser autostart (wait for `noctalia-bar-default`, 15 s fallback) lives inside `hl.on("hyprland.start", …)`: a reload clears timers and events and reruns the whole file, and `hyprland.start` fires once per process. Other autostart apps are commands in the `settings.autostart._var` list (empty in the shared module, merged by concatenation), launched at the same moment; a host adds its own in its `home.nix`, so deadPc alone starts `element-desktop --hidden` (to the tray, Noctalia's `tray` widget; `minimizeToTray` defaults on) and `protonvpn-app --start-minimized`; deadConvertible does not install Element and has Proton VPN without the autostart. Connecting on start is the Proton app's own "Auto connect" setting (off by default), not declared here because the app rewrites its `app-config.json`. A string second argument to `hl.define_submap` is a reset target copied onto every bind in it, so a modal submap like resize takes only the name and the function. `misc:enable_swallow` does nothing without `misc:swallow_regex`.

`focus_on_activate` is off so an app cannot pull focus (and the workspace) away; its request only marks the window urgent. This also covers activations the user caused, such as a link opening in a browser that is already running. Taskbar clicks still focus (they go through foreign-toplevel, which ignores the option), and newly opened windows still take focus. A `focus_on_activate = true` window rule exempts one app.

hypr-dynamic-cursors builds against this Hyprland and still throws in `PLUGIN_INIT`. hyprtrails/hyprwinwrap were deleted upstream; hyprspace 404s from the cache. `Hyprland --verify-config` segfaulted (exit 139) on deadPc for deadConvertible's config with and without a change (2026-12-04), so it proved nothing; eval the generated `hypr/hyprland.lua` instead.

The workspace overview (SUPER+G) is the sandwichfarm fork of hyprexpo; hyprwm deleted the original. A plugin binary only loads into the exact Hyprland it was built against, so it is a `flake = false` input built with `pkgs.unstable.callPackage`, next to `pkgs.unstable.hyprland`; its own flake would pin a second Hyprland. Its `master` supports only the newest releases, so a `nix flake update` can fail the build either way: if Hyprland is ahead, hold `nixpkgs-unstable` back until the fork catches up; if the fork is ahead, pin its tag for the installed Hyprland. After a switch that rebuilds Hyprland, even the same version against newer libraries, the overview is gone until the next login.

- Every use of it sits behind `if hl.plugin.hyprexpo`: Hyprland runs the config once before it loads plugins, and unknown `plugin.hyprexpo` keys are config errors.
- `toggleOverview` sets `workspace_method` from hyprsplit's ranges on each press, because the ranges follow runtime monitor ids; the default (`center current`) starts the grid at the lowest existing workspace. 5x2 matches hyprsplit's `num_workspaces = 10`.
- Digits and Escape are submap binds, with the plugin's own handling off (`number_key_mode = "passthrough"`, `cancel_key = "none"`): its raw key hook keeps swallowing them, SUPER+digit included, until the close animation ends, and by default it reads a digit as a global workspace ID, which is another monitor's workspace on every monitor but the first.
- `fullscreen_opacity` drops to 0.999 while the overview is open. Over an opaque fullscreen window Hyprland draws only that window, so the overview would be invisible but still take keys and clicks.
- The plugin switches to the submap named `hyprexpo` while open, where global binds do not fire, so SUPER+G is bound there again.
- It ignores a toggle for about 1 s after closing, until its animation (the `windowsMove` leaf) settles.

nm-applet is off (Noctalia's network widget). blueman and solaar stay — they provide pairing UIs Noctalia does not.

Two workarounds for `nixpkgs-unstable` builds (2026-12-25):

- solaar comes from stable `pkgs`: unstable's `hid-parser` needs `flit_core` < 4 and unstable ships 4.2.0 (NixOS/nixpkgs#607147, fix in #607160). Stable has the same solaar version.
- `overlays/default.nix` sets `dontCheckPythonMetadata` on unstable's `proton-vpn`: the derivation is named `proton-vpn`, its Python metadata `proton_vpn_gtk_app`, and nixpkgs' name check fails on that. Stable is not an alternative while it is older than the installed version. Drop it once unstable's `proton-vpn` builds without it.

## Nix-mineral

File: `modules/nixos/core/nix-mineral.nix`. Host: `deadPc`. deadConvertible imports nix-mineral separately with stricter settings; see `#deadconvertible-hardening`.

`preset = "compatibility"` undoes desktop-hostile defaults (noexec on `/home`, hidepid, binfmt off, ptrace_scope=3, multilib off). Those broke the 2026-08-01 attempt. Overrides on top:

- `debugfs = true` — bcc/perf need it
- `panic-reboot = false` — default panic=-1 plus quiet boot is a silent reboot loop
- `coredump = true` — default PAM hard `core 0` makes `ulimit -c` useless
- `harden-gitconfig = false` (formerly `kicksecure-gitconfig`) — would flatten symlinks on `git clone`
- `binfmt-misc = true` — `boot.binfmt.emulatedSystems` is dead without it
- `cpu-mitigations = "smt-on"` — smt-off halves this box to 12 threads
- `slab-debug = false` — allocator tax on every build
- `perf-subsystem.restrict-* = false`
- `random-mac = false` — desktop on a fixed LAN; breaks DHCP reservation and WoL
- `multilib = true` — PipeWire 32-bit + Wine

Prefer `nixos-rebuild boot` + reboot on this host so the prior generation stays bootable.

## Home Manager

Files: `modules/nixos/core/home-manager.nix`, `modules/nixos/core/defaults.nix`, `modules/home-manager/core/stylix.nix`, `hosts/{deadPc,deadConvertible}/config.nix`

Home Manager runs as a NixOS module, one output and one switch per host. The standalone `homeConfigurations` had to be switched separately and drifted from the system; it bought nothing on single-user hosts.

The `pkgs/` package `lumo` is installed by NixOS (`environment.systemPackages`), not `home.packages`.

- `useGlobalPkgs`: Home Manager uses the system `pkgs`. A Home Manager module that sets `nixpkgs.config` or `nixpkgs.overlays` fails evaluation (home-manager 26.11), so overlays go in `core/defaults.nix`, which applies all four.
- Stylix: the NixOS stylix module adds the Home Manager stylix module to every user (`homeManagerIntegration.autoImport`) and copies the theme as defaults (`followSystem`). Never import `inputs.stylix.homeModules.stylix` in a Home Manager module as well; the second copy clashes. `followSystem` copies no `targets.*` (only `qt.platform`), so Home Manager targets stay in `core/stylix.nix`.
- `useUserPackages`: Home Manager's profile is `/etc/profiles/per-user/deadmade`, not `~/.nix-profile`. Home Manager follows NixOS for `fonts.fontconfig.enable` (so it writes its own fontconfig files) and for `i18n.glibcLocales` (the trimmed NixOS locale archive).
- A dotfile-only change may use `nos`; system changes on nix-mineral hosts stay `nixos-rebuild boot` + reboot.
- Migration from standalone, once per machine: the first switch moves files in the way to `*.hm-backup` (`backupFileExtension`; a second collision on the same path fails the `home-manager-deadmade` unit). It also removes the standalone `home-manager-path` from the user profile, and Hyprland and noctalia come from there, so booting a pre-change generation starts no desktop. Recover from a TTY with `nix profile rollback` on the user profile, or `nh home switch` from a checkout of the pre-change commit; the profile rollback exists only while `programs.nh.clean`'s timer (`--keep-since 4d --keep 3`) keeps that generation. Old standalone generations under `~/.local/state/nix/profiles/home-manager*` are removed by hand.
- deadConvertible gets Home Manager inside NixOS with its disko reinstall: its pre-switch check refuses `nos` on the old disk layout, so until then its standalone Home Manager stays as it was.

## Nvidia

File: `hosts/deadPc/config.nix`

Uses the nixpkgs default driver (620.73.04 on 26.11). A 595.99.02 `mkDriver` pin existed while nixpkgs 26.05 shipped 595.71.05, whose `strncpy()` call broke on Linux 7.2; it was dropped once 26.11 overtook it. If a kernel bump breaks the default driver again, pin with `nvidiaPackages.mkDriver` and record why here. `graphics.enable32Bit` is for Wine, not Steam.

## DeadPi

Files: `hosts/deadPi/default.nix`, `hosts/deadPi/deploy.nix`

Mainline `linuxPackages_6_12` instead of nixos-hardware's raspberrypi fork. The fork was uncached (`linux-rpi-…` 404) and building it under qemu-aarch64 was abandoned. Tradeoff: no camera/unicam/codec patches — unused on this headless host. nixos-hardware uses `mkDefault`, so a plain assignment overrides it.

`activationTimeout = 1200` — an SD-card release upgrade can exceed deploy-rs defaults and trigger a spurious rollback.

`useSdImage` (`hosts/hosts.nix`) imports nixpkgs' `sd-card/sd-image-aarch64.nix`, never the `-installer` variant: deploy-rs activates the same `nixosConfigurations.deadPi` the SD image is built from, so the installer profile (`installation-device.nix`: getty autologin as `nixos`, empty initial root password, passwordless wheel sudo, sshd with root and password login, NetworkManager, docs) would run on the host. deadPi therefore declares its own deploy access: key-only sshd with `AllowUsers = ["admin"]` and `PermitRootLogin = "no"`; an `admin` NOPASSWD sudo rule, since deploy-rs logs in as `admin` and runs `sudo -u root` non-interactively; and `admin` as the only trusted Nix user besides root, for `nix copy`. Without sshd, the sudo rule or `admin`'s trust, deploy is locked out. Networking is dhcpcd (the `networking.useDHCP` default); NetworkManager came only with the installer.

`security.pam.services.login.allowNullPassword = mkForce false`: with `users.mutableUsers = true`, a password an earlier generation set (the installer's empty `initialHashedPassword`) stays in `/etc/shadow`, and NixOS's `login` PAM default accepts an empty one. `mutableUsers = false` would lock root instead, but `emergency.service`'s sulogin then refuses the locked root, leaving no emergency shell.

Data disks: `nofail` on the three XFS disks and on `/storage`, so a missing disk no longer stops boot. `/storage` keeps `x-systemd.requires-mounts-for` on all three (its `depends`), so it never pools empty mountpoints, and `restic-rest-server` has `RequiresMountsFor=/storage`: a `nofail` mount isn't ordered before `local-fs.target`, so rest-server would otherwise start with `/storage` unmounted and write to the SD card. Changing `/storage`'s options on a running host makes `switch` remount it, and mergerfs treats the remount as a new mount stacked on the old one; reboot after such a deploy.

rest-server uses Basic auth from the sops secret `restic-htpasswd` (owner `restic`, restarts rest-server), over plain HTTP. `--prometheus-no-auth` keeps `/metrics` open so Alloy scrapes without credentials; accepted cost: its blob metrics carry `user` and `repo` labels, readable by anyone who reaches the port. A new sops key builds only once nix-private has it: `sops.validateSopsFiles` runs `sops-install-secrets -check-mode=sopsfile`, which fails on a key missing from the file.

`nix.gc` runs weekly with `--delete-older-than 14d`, as on deadMon; the extlinux `configurationLimit` only trims boot entries.

## DeadConvertible hardening

File: `hosts/deadConvertible/hardening.nix`. Check: `docs/features/deadconvertible-hardening/check.sh`.

The laptop travels to conventions and hotels: theft, tampering while unattended and hostile networks. Light use (writing, browser, T3 Code); only Tailscale must keep working. One configuration, no relaxed boot entry (except the temporary `safe-display`, see `#disk-encryption-and-secure-boot`).

nix-mineral is imported in `hardening.nix`, not through `core/nix-mineral.nix`, which stays deadPc's compatibility setup. `preset = "default"`, not `maximum` (it sets the deprecated `secure-chrony`, which warns on every eval, and `warn-panic`); maximum's useful items are set one by one (`proc-mem-force = "never"`, `sysrq = "sak"`, Bluetooth and Intel ME module disables, `lock-root`, `minimize-swapping`). Relaxed:

- `oops-panic = false`, `panic-reboot = false` — a panic or reboot loses the owner's writing
- `harden-gitconfig = false` — `core.symlinks = false` flattens symlinks on `git clone`
- `quiet-boot = false` — with `quiet` and `loglevel=0` the screen stayed black after the boot menu, with no sign of whether boot hung or waited at the LUKS prompt
- `strict-iommu` and `amd-iommu-force-isolation` off, `busmaster-bit = true` (inverted: true drops `efi=disable_early_pci_dma`) — with them the first install left the display black from the kernel on while the system booted (the blind LUKS passphrase worked). Which one blanks it is untested: re-enable one at a time with `nixos-rebuild boot`, the previous generation as fallback. A dark LUKS prompt has a separate inferred cause, amdgpu in the initrd (`#disk-encryption-and-secure-boot`)
- `tcp-window-scaling` left on — nix-mineral warns that turning it off harms high-latency links (hotel Wi-Fi, VPNs)

Strict defaults kept on purpose: ptrace off (`yama` restricted), SMT off, `nix-wheel`, DNSSEC, random Ethernet MAC, no multilib, Thunderbolt/FireWire module disables, `icmp.ignore-all`. Ping: the NixOS firewall accepts ICMPv6 echo regardless of `allowPing`, and `ts-input` accepts `tailscale0`, so the `icmp_echo_ignore_all` sysctls are what stop echo replies.

Filesystems: nix-mineral's `noexec` binds on `/home`, `/tmp` and `/var` stay. Four folders get `exec` binds (`nosuid`, `nodev`, `nofail`): `~/projects`, `~/.t3`, `~/.claude`, `~/.local/share/zed`. systemd creates a missing mount point root-owned, so `systemd.tmpfiles.rules` `d` entries hand these folders and `~/.local`, `~/.local/share` to deadmade; mode `:0755` applies only on creation, so an existing 0700 `~/.claude` stays. Accepted: no `./script` elsewhere in `/home`; `noexec` `/tmp` and `/var` (including `/var/lib`), so tools that run binaries from `/tmp` fail; moves and hard links across the exec binds hit EXDEV. An assertion fails the build when a `bind` entry in `fileSystems` has a device other than its own mount point: a separate `/home`, `/tmp` or `/var` collides with nix-mineral's bind, and the fix is `nix-mineral.filesystems.normal."<path>".options.bind = false`. disko's btrfs `/home` subvolume is one: its bind is off, so `/home` gets `nodev,noexec,nosuid` on the subvolume mount itself. A second assertion rejects `boot.tmp.useTmpfs`: its tmpfs `tmp.mount` has no `noexec` and outranks the fstab unit of nix-mineral's `/tmp` bind.

Root: `lock-root` sets `hashedPassword` with `mkDefault "!"`, but with `users.mutableUsers = true` NixOS keeps an existing root password (`update-users-groups.pl`), so the `lockRoot` activation script runs `usermod -p '!' root` after `users` on every switch. No emergency root shell; recovery is the previous generation. On a reinstall, `hosts/install.sh` sets deadmade's password (the config declares none, and with root locked and sshd gone nobody could log in otherwise); the root password `nixos-install` asks for is locked by `lockRoot` at the first activation.

Network:

- Firewall on, only `lo` trusted, every inbound port forced empty (drops `desktop.vpn`'s 51820/udp; the WireGuard client tunnel is outbound). sshd, wayvnc, Bluetooth, Podman and VMs are not imported.
- `--shields-up` (set by `desktop.tailscale`): tailscaled's `ts-input` chain accepts all of `tailscale0` ahead of the NixOS firewall, so only shields-up refuses inbound tailnet connections (Taildrop to the laptop too).
- systemd-resolved with strict DNS over TLS to Quad9 for `~.`, DNSSEC on, LLMNR and mDNS off. NetworkManager has `dns = "none"` and `systemd-resolved = false` (the latter defaults to true and keeps pushing per-link DNS under `dns = "none"`), so no venue DNS servers or search domains reach resolved. Otherwise a DHCP- or RA-supplied search domain such as `com`, a routing domain with more labels than `~.`, would make resolved send every `*.com` lookup to the venue's server (its DoT certificate is checked only against its IP). Tailscale programs resolved directly, so MagicDNS is unaffected. Proton VPN's DNS (and NetShield) is bypassed too: with the tunnel up, lookups still go to Quad9 over DoT, through the tunnel (inferred from proton-vpn's NetworkManager profile, not run). Precondition: the tailnet's "Override local DNS" stays off (owner confirmed); with it on, tailscaled gives `tailscale0` a catch-all route with DoT and DNSSEC off. Captive portals, port-853 blocks and a reset clock need the escape `sudo resolvectl dns <iface> <venue DNS>; sudo resolvectl dnsovertls <iface> no; sudo resolvectl dnssec <iface> no; sudo resolvectl domain <iface> '~.'` (the venue DNS address is in `nmcli device show <iface> | grep DNS`; the link gets that server and becomes a catch-all next to Quad9, so that server is asked in plaintext in parallel; unverified, test at the first portal). Undo with `sudo resolvectl revert <iface>`. NetworkManager never takes back per-link DNS it pushed before this change, so activate it with `nixos-rebuild boot` and a reboot.
- Wi-Fi MAC `stable-ssid`: `random` means a new portal login on every reconnect. DHCP sends no hostname, and the DHCPv6 DUID is `stable-uuid` (per connection) instead of NetworkManager's machine-wide default `lease`; otherwise every network sees the same name and DUID behind each MAC. The IPv4 client ID already follows the MAC (`mac` by default).

Nix: only root is a trusted user; the binary caches are system settings read from `flake.nix` `nixConfig`, because an untrusted user's flake `extra-substituters` are ignored. fwupd is forced on (the shared `desktop/packages.nix` turns it off). Lid close also suspends when docked. Home: idle lock 120 s, screen off 150 s, lock-and-suspend 600 s; noctalia's lock screen pinned to `eDP-1`; Brave remote debugging off (`RemoteDebuggingAllowed = false` in `hardening.nix`). LibreWolf's remote-debugging override in `home.nix` stays for re-enabling it.

Deferred to a USB run: USBGuard rules from an inventory taken on the laptop, `kernel-modules.load = false`, and keeping or re-enabling Thunderbolt (nix-mineral warns suspend may draw abnormal power without its modules). Not done yet, now that Secure Boot is in (`#disk-encryption-and-secure-boot`): kernel lockdown and signed modules (no-ops without a lockdown kernel) and nix-mineral's systemd-boot editor lock. `algif-related = false` keeps `af_alg` and `algif_*` loadable: `enroll-tpm` runs `systemd-cryptenroll` in the booted system, and cryptsetup writes LUKS keyslots through `algif_skcipher` (inferred from cryptsetup's kernel crypto backend, not run).

## Helium

Files: `pkgs/helium/default.nix`, `pkgs/helium/{update,check}.sh`, `flake/modules/per-system.nix`

Not in nixpkgs. Prebuilt AppImage via `appimageTools.wrapType2` (FHS sandbox, not patchelf). Bump `version` + hashes from imputnet/helium-linux releases (`helium-update`, which must run against the git worktree). `check.sh` is cached, 2s-timeout, always exits 0 — nix-direnv re-evals the hook on every `cd`. extraPkgs: libva, pipewire, vulkan-loader. Desktop `Exec=` is rewritten to the wrapper.

No longer installed on deadPc (2026-12-08): it reads `/etc/chromium/policies`, where `#brave-origin`'s policies also land. Package and tooling stay; reinstalling is `pkgs.helium` in `hosts/deadPc/home.nix`.

## Lumo

Files: `pkgs/lumo/default.nix`, `pkgs/lumo/{update,check}.sh`, `flake/modules/per-system.nix`

Proton's Lumo Desktop (Tauri). Not in nixpkgs, and Proton has no GitHub releases. Repackages Proton's official `.deb` with `autoPatchelfHook` + `wrapGAppsHook3` against nixpkgs' `webkitgtk_4_1`; preferred over the third-party DigitalArchon AppImage. x86_64 only — Proton ships no arm64 build. Version comes from the Tauri updater manifest `lumo.protondownload.com/desktop/linux/latest.json` (`lumo-update`, against the git worktree; `check.sh` as for Helium). The tray icon library is `dlopen`ed, so `libayatana-appindicator` goes on `LD_LIBRARY_PATH` rather than `buildInputs`. Desktop `Exec=` is rewritten to the wrapper so the `proton-lumo://` sign-in callback resolves without PATH.

## Proton Bridge

Files: `hosts/deadPc/home.nix`

nixpkgs `protonmail-bridge` via Home Manager's `services.protonmail-bridge`: a headless `--noninteractive` user service on `graphical-session.target` (Hyprland's HM `systemd.enable` provides it), not the GUI package — the GUI starts its own bridge and would fight the service for the lock. Credentials go to gnome-keyring over Secret Service (`core.security`), so no `extraPackages`. Login is a one-time manual step: stop the service, `protonmail-bridge --cli` → `login`, `info` for the IMAP/SMTP password, then start the service again.

## Rider

Files: `modules/home-manager/coding/rider.nix`, `overlays/default.nix` (`unstable-packages`), input `nix-jetbrains-plugins`

Rider is one long-lived process with one environment, and a second `rider <path>` hands off to the running instance, so a per-project devshell cannot give it an SDK. The module wraps Rider (`symlinkJoin` + `wrapProgram`) with `DOTNET_ROOT` and `PATH` pointing at one combined SDK set (8, 9, 10); `global.json` picks the SDK per project. Launching from the app menu, a terminal or a devshell therefore behaves the same. Devshells stay for other tooling. The wrapper wraps the plugin-built Rider, not the other way round (`addPlugins` builds a new derivation).

Packages come from `pkgs.unstable`. nixpkgs marks Rider 2026.2.x `knownVulnerabilities` (fixed in 2026.3.0.1 and .2), so `permittedInsecurePackages` for `rider-<version>` and `rider-with-plugins-<version>` lives in the `unstable` import in `overlays/default.nix` (a module's `nixpkgs.config` does not reach it). Drop both entries once nixpkgs ships a fixed Rider.

Plugins come from `nix-jetbrains-plugins`, indexed by the exact Rider version (`.rider.${version}`), so a Rider bump to a version the index lacks fails evaluation. The theme plugin only installs the theme; selecting it is stored in Rider's own config, which Rider rewrites, so pick it once in the UI. Stylix has no JetBrains target. Native NuGet binaries (Grpc.Tools protoc, SkiaSharp, SQLite) need `programs.nix-ld` on the host, which is not part of the module.

## Nixcord

Files: `modules/home-manager/desktop/nixcord.nix`, input `nixcord`

The Electron Discord comes from nixcord (`discord.electron.enable`, no `clientMod`), not from `desktop/packages.nix`. nixcord's `nixpkgs.config.allowUnfreePackages` from its README is left out: the system sets `allowUnfree`, and Home Manager must not set `nixpkgs.*` (see Home Manager).

Discord Phoenix (Discord's native Rust/GPUI client) with Sunbird is off for now (`discord.phoenix.enable = false`, 2026-12-14): Discord logged the account out of Phoenix. It is meant to come back; the notes below apply when it does. Sunbird is an `LD_PRELOAD` library that hooks Phoenix and runs plugins.

Almost every Sunbird plugin is Rust compiled to `.wasm`; only `show-me-your-name` is JS. nixcord's `sunbird.plugins` always writes `<name>.js`, so the WASM plugins go in through `home.file` at nixcord's `sunbird.pluginsDir`. Sunbird starts any plugin file it finds unless the plugin defaults to off or was toggled off in its settings. Plugins come from the Sunbird GitHub release's `site.tar.gz` for nixcord's Sunbird version, so they match the runtime. `postFetch` keeps only `plugins/*.{wasm,js}` (3.7 MB of a 121 MB tarball), and the fetch name carries the version, so a nixcord bump that changes Sunbird refetches and fails on the old hash instead of silently reusing old plugins; update the hash then. The plugin files are read-only store symlinks: update them by bumping nixcord, not from Sunbird's settings. Plugin settings are not declarative; set them in Phoenix under Settings → Sunbird.

## Librewolf

Files: `modules/home-manager/browser/librewolf.nix`

Disabled since 2026-12-08 (`#brave-origin`): no host imports the module. The module, the `firefox-addons` input and the Stylix profile name stay; re-enabling is one import line per host's `home.nix`.

LibreWolf's `mozilla.cfg` sets some prefs with `pref()` (e.g. `devtools.debugger.remote-enabled`), which beats profile `user.js` and HM's `programs.librewolf.settings` (emits `defaultPref`). Those go in `librewolf.overrides.cfg` via `home.file` with `pref()`. deadConvertible `mkForce`s the whole file (remote debugging off), so a pref added to the shared file must also go into `hosts/deadConvertible/home.nix`.

Tabs stay horizontal; vertical tabs and Sidebery were tried and dropped. uBlock filter lists are set via `policies."3rdparty"` `toOverwrite.filterLists` (IDs from uBO `assets/assets.json`); it replaces the whole list, so toggling lists in the uBO UI does not survive — add them in Nix. Cookie-notice lists replace Consent-O-Matic, `adguard-spyware-url` replaces Skip Redirect. Heavy overlapping lists (AdGuard Ads, Dan Pollock, uBO Experimental, AdGuard annoyances) are left out on purpose. Admin `userSettings` are `[name, "string"]` pairs and only accept keys in uBO's `userSettingsDefault`. `userChrome`/`userContent` colours come from `config.lib.stylix.colors` (Stylix's librewolf target only sets font prefs). Websites are forced to the Stylix monospace font (`browser.display.use_document_fonts = 0`); `layout.css.font-visibility.resistFingerprinting = 3` is needed or RFP hides the user-installed font from pages. Icon fonts on some sites break as a result. Generic `sans-serif`/`serif` are `mkForce`d to the monospace too, overriding Stylix, since most sites fall back to those. Letterboxing is off.

Policies are checked against Firefox's `modules/policies/policies-schema.json` (inside `browser/omni.ja`); one with the wrong type (`Bookmarks = false`, `InstallAddonsPermission = "Allow"`) is dropped with only an `about:policies` error, so check the type there before adding one.

`privacy.clearOnShutdown_v2.cookiesAndStorage = true` (LibreWolf's default). With it off, ~100 persisted service-worker registrations accumulated and librewolf 159 segfaulted repeatedly in `ServiceWorkerManager::StartControllingClient`. Logins do not survive a restart; add cookie exceptions for sites that must stay signed in.

## Brave Origin

Files: `modules/nixos/desktop/brave-origin.nix`, `hosts/deadConvertible/hardening.nix`

nixpkgs `brave-origin` (Brave without Rewards, Wallet, Leo, VPN, News; free on Linux). It reads `/etc/brave/policies/managed`, the same folder as regular Brave. Policies go through `programs.chromium` (`extensions`, `extraOpts`), not `programs.brave`: Stylix's chromium target already writes `BrowserThemeColor` into `extraOpts`, the module system merges both into one `extra.json`, and a second writer of that file (`programs.brave.policies`) concatenates two JSON documents in it. `programs.chromium` writes the same files to `/etc/chromium` and `/etc/opt/chrome`, so any Chromium-family browser on the host inherits the policies and the force-installed extensions; Helium was dropped for that reason. The `DefaultSearchProvider*` group lives in `extraOpts` rather than the typed `defaultSearchProvider*` options, which write `default.json` and would split the atomic group across files. `SiteSearchSettings` shortcuts can't start with `@`, but typing `@np` still works. A shortcut followed by Space switches the address bar to that engine, so no shortcut may be a word that starts ordinary queries (`amz`, not `a`).

Ad blocking is Shields only. Force-installing Brave's hosted MV2 uBlock Origin (`jcokkipkhhgiakinbnnplhkdbjbgcgpe`) by `ExtensionInstallForcelist` fails on 1.100.59: go-updater returns a manifest Chromium can't parse (`manifest_invalid_error`); Brave's own MV2 installer sends a services key the generic updater doesn't (inferred, not run). Web Store extensions force-install fine. There is no policy for toolbar CSS or forcing site fonts, so LibreWolf's `userChrome` and monospace site fonts have no counterpart.

A fresh profile opens `chrome://brave-origin-startup/` once ("Proceed with Origin for free on Linux"). `ClearBrowsingDataOnExitList` clears cookies on a clean exit (not after a crash; not verified at runtime on Origin), so logins don't survive a restart. The default browser for links is set by hand, `xdg-settings set default-web-browser brave-origin.desktop`: Home Manager's `xdg.mimeApps` would take over `~/.config/mimeapps.list` and drop the handlers apps register there. `brave://policy` shows what applied.

## Ai-usagebar

File: `pkgs/ai-usagebar/default.nix`

Not in nixpkgs. Two plain ELFs; `autoPatchelfHook` + `libgcc` (libgcc_s is not in stdenv). Exists because the Noctalia plugin execs `ai-usagebar usage --json` by name. Tarball unpacks into CWD (`sourceRoot = "."`).

## Claude-code

Files: `modules/nixos/desktop/ai.nix` (the wrapper, T3 Code and `/etc/claude-code/managed-settings.json`, imported by deadPc, deadConvertible, deadT3)

The `llm-agents` `claude` is wrapped with `nodejs` suffixed onto its PATH. Plugin hooks run `node …` as children of `claude`, so they work without putting node on the global PATH. Suffix, not prefix, so a project's own node wins. Shells Claude spawns see this node too.

The wrapper also sets `WEB_MCP_CHROME` to nixpkgs' `chromium` (`--set-default`, so an exported value wins). Without it, web-mcp's search, `rows` and `browser` pick the Chrome for Testing that `agent-browser install` downloads, which cannot start on NixOS (no libglib, libnss3, libnspr4). Fetch, lookup and paper search need no browser.

`home.sessionPath` puts `~/.local/bin` first, where the native installer (`claude install`) keeps a self-updating `claude` with no node, so a native binary shadows the wrapper for shells, scripts and T3 Code alike. Do not keep one; there is no alias to step around it, so `which claude` shows a stray copy instead of hiding it. Dropping `~/.local/bin` from `sessionPath` would also drop whatever else is installed there.

T3 Code runs that same wrapper: `claude-code` is removed from `t3code`'s `providerPackages`, so T3 Code finds `claude` on the login-shell PATH it captures (`/run/current-system/sw/bin/claude`). One `claude`, one version, node included, as long as no native install shadows it.

Managed `SessionStart` and `CwdChanged` hooks append `direnv export bash` to `CLAUDE_ENV_FILE`, which Claude Code runs before every Bash command, so sessions (T3 Code included) get the project's dev shell without `nix develop`. T3 Code itself has no direnv support (0.1.17; upstream discussion pingdotgg/t3code#6715), so if it gains some, drop the hooks. Limits:

- An `.envrc` that is not allowed is not loaded: the hook fails with direnv's `is blocked` error and the session continues without the dev shell. Each new worktree needs its own `direnv allow`, except this repo's T3 worktrees on deadPc and deadConvertible: `whitelist.prefix` in `modules/home-manager/coding/direnv.nix` trusts them. So a branch opened there runs its `.envrc` and flake shell hook unreviewed. Keep the prefix absolute with its trailing slash: direnv drops the slash from a `~` path and would then also trust `nix-configuration-<anything>`.
- Only Bash commands get the environment, not `claude` itself, its hooks or its MCP servers.
- A changed `.envrc` or flake is picked up at the next session or `cd`.
- The start project's variables stay set after a `cd` to a directory without an `.envrc`.

## Session environment

Files: `modules/nixos/desktop/base.nix`, `modules/nixos/virtualization/podman.nix`, `modules/home-manager/core/homeConfig.nix`

greetd starts Hyprland from `sh -c` after sourcing `/etc/profile` (there is no `~/.profile`). The systemd user manager (Noctalia, portals, T3 Code, every app Noctalia launches) takes its environment from pam_env and `environment.d`. Neither reads Home Manager's `hm-session-vars.sh`, which only zsh sources. So:

- `environment.sessionVariables` → `/etc/pam/environment` and `/etc/set-environment`: the whole session and the user manager. Literal values only: NixOS rewrites just `$HOME`/`$USER` for pam_env, which passes any other `$VAR` through unexpanded. `NIXOS_OZONE_WL` and `GTK_THEME` live here.
- `environment.variables` → `/etc/set-environment` only: shells and Hyprland, not the user manager.
- `environment.etc."environment.d/<n>.conf"` → the user manager; `${VAR}` expands from the manager's own environment.
- Home Manager `home.sessionVariables` / `home.sessionPath` → zsh only; fine for shell-only values such as `FJ_FALLBACK_HOST`.

`DOCKER_HOST` needs `$XDG_RUNTIME_DIR`, so it is `environment.variables` plus `environment.d/50-podman.conf`, never `sessionVariables`. Braces do not rescue the pam route: pam_env runs before pam_systemd sets `XDG_RUNTIME_DIR`, so it would expand to empty. `docs/features/session-environment/findings.sh` checks all three by eval.

A changed session variable reaches a running session only after the next login: Hyprland carries `__NIXOS_SET_ENVIRONMENT_DONE=1`, so new terminals skip `set-environment`.

## Jujutsu

File: `modules/home-manager/core/jujutsu.nix` (deadPc, deadConvertible)

jj runs colocated with git (`jj git init` in an existing clone colocates by default in 0.47), so `.git` stays the source of truth and `rm -rf .jj` reverts to plain git. jj stages new files in git's index, so flake evaluation sees them without `git add`.

jj never runs git hooks, so alejandra, deadnix, convco and trufflehog would silently stop. The `jj push` alias puts them back. In a repo with `.pre-commit-config.yaml` or an installed `pre-commit` git hook, it:

- fails closed unless both the config and `pre-commit` (prek) are present. Both come from the dev shell, so a fresh clone or a new jj workspace needs `direnv allow` first.
- refuses a non-empty `@`. The hooks read the working copy, so a fixer's edit lands in `@` and would let an unformatted `@-` pass on the next push. Fold such edits in with `jj squash`, or run `jj fix` (alejandra) first.
- reads the bookmarks `jj git push --dry-run` with the same arguments would move, and refuses any that are not in `::@`. Otherwise `-b`, `--change` or `--all` would push a line the hooks never saw.
- runs the file hooks on the files that differ between `trunk()` and `@` (prek diffs two-dot, tree to tree), and the commit-msg hooks on every commit in `trunk()..<pushed>`, empty messages included. Then it runs `jj git push` with the same arguments.

The file hooks see only the final tree, not each commit, so an intermediate commit that a later one fixes still reaches the remote. If `trunk()` resolves to the root commit (no `main`/`master`/`trunk` on the remote), prek fails on the zero ref and nothing is pushed.

In a colocated checkout HEAD is detached at `@-`, so `git commit` there does not move `main`. Commit and push with jj there. `jj workspace add` makes a git worktree that is also detached and has its own `.jj/`; only `git worktree add` worktrees keep a branch and run git hooks on commit.

## NixSecAuditor

File: `modules/nixos/core/nixsecauditor.nix`, imported by deadPc and deadConvertible. Eval-time audit: findings print as warnings and never block a build. One trap: a port listed in `networking.firewall.allowedTCPPorts`/`allowedUDPPorts` that a service's `openFirewall` already opens fails evaluation with `matches must have unique id … "allowedTCPPorts_22"`. Do not list ports that `openFirewall` already opens.

## Disk encryption and Secure Boot

Files: `hosts/deadConvertible/disko.nix`, `modules/nixos/core/lanzaboote-bootloader.nix`, `hosts/install.sh`, `hosts/deadConvertible/config.nix`, `hosts/deadConvertible/hardware-configuration.nix`. Runbook: [`install-from-iso.md`](install-from-iso.md). Host: `deadConvertible`, a travel laptop whose threat model includes theft and tampering while it is unattended.

- **Switch guard.** The config describes the disko disk (root `/dev/mapper/crypted`, btrfs). `system.preSwitchChecks.diskoLayout` (in `disko.nix`) refuses any switch, `boot` included, when the LUKS partition's `by-partlabel` path is missing, so `nos` on a pre-disko install stops before the bootloader or the key services run; reinstall with the runbook instead. `nixos-install` passes it, since `nixos-enter` binds the ISO's `/dev`.
- **`hardware-configuration.nix` keeps only the kernel modules.** disko owns `fileSystems`, `swapDevices` and the LUKS device; regenerate it only with `nixos-generate-config --no-filesystems`, otherwise its by-uuid `boot.initrd.luks.devices.crypted.device` conflicts with disko's and evaluation fails.
- **disko** owns the layout: 2 GiB ESP (lanzaboote keeps a kernel and initrd per generation there, hence `configurationLimit = 10`), one LUKS2 partition with btrfs subvolumes `/root`, `/home`, `/nix` and an 8 GiB swapfile in `/swap`. No hibernation. `allowDiscards` is on for SSD wear; it leaks which blocks are in use. The disk path is `/dev/nvme0n1`, not `/dev/disk/by-id`, which carries the serial. The runbook runs the locked `system.build.destroyFormatMount`, not `disko/latest`, so the wipe uses the same disko that generated the layout.
- **lanzaboote** (pinned `v1.2.0`) replaces `core.grub2-bootloader`; a host imports one or the other. Keys are auto-provisioned (`autoGenerateKeys`, `autoEnrollKeys` with `autoReboot`, keys in `/var/lib/sbctl`): generated on the first boot, enrolled by systemd-boot on the second, three boots in all. Enrollment only happens if the firmware is in Setup Mode; the services do not rerun once the `.auth` files are on the ESP, so a missed Setup Mode is recovered by resetting to Setup Mode and rebooting. A missed Setup Mode is invisible to `sbctl status` (`Setup Mode: Disabled` with the factory keys too); `sbctl list-enrolled-keys` shows whether the own keys are in. lanzaboote never writes EFI variables, so it creates no firmware boot entry; the firmware boots `EFI/BOOT/BOOTX64.EFI`.
- **Microsoft keys stay enrolled** (lanzaboote's default): without them firmware option ROMs may not load and the module asserts unless `allowBrickingMyMachine` is set. The cost is that Microsoft-signed bootloaders boot. Booting one changes PCR 7, so the TPM slot stops unlocking, but nothing stops it from running: the ESP is unencrypted and the firmware boots its fallback path, so someone who rewrites the ESP needs no boot-order change and the firmware password does not help. Such a chain can show a fake PIN or passphrase prompt; the runbook's "Later" says what to do when the prompt is missing or looks different.
- **TPM2 + PIN on PCR 7**, enrolled by `enroll-tpm` (in `core.lanzaboote-bootloader`) after Secure Boot is `enabled (user)`. Not bare `--tpm2-device=auto`: without `--tpm2-pcrs` systemd-cryptenroll binds no PCRs, so the Secure Boot state would not gate unlock. The PIN stops the one-visit volume swap that breaks TPM-only unlock; it does not stop a two-visit attack where a swapped-in volume shows a fake prompt, collects the PIN, and the attacker uses it on the real disk later. Binding PCR 15 (`tpm2-measure-pcr`) does not close that either. Not measured boot / pcrlock: systemd calls it experimental and lanzaboote then caps generations at 4. The passphrase stays as recovery; `crypttabExtraOpts = ["tpm2-device=auto"]` falls back to it when there is no TPM slot or the PCR does not match.
- **Install scripts.** `hosts/install.sh <host>` runs the ISO part of the runbook (Setup Mode check, locked `destroyFormatMount`, `nixos-install --flake`, user passwords, clone copied to `programs.nh.flake`). It keeps `nixos-install --flake` rather than building the system as the user and passing `--system`: the ISO's store is RAM, and `--flake` builds straight into `/mnt`. `enroll-tpm` refuses unless the firmware PK equals `/var/lib/sbctl/keys/PK/PK.pem` (compared as DER against `sbctl list-enrolled-keys --json`'s base64 `Raw`; the plain-text listing iterates a Go map, so its order is random) and Secure Boot is `enabled (user)`. It always passes `--wipe-slot=tpm2`, which systemd-cryptenroll applies after enrolling and which is a no-op with no TPM2 slot, so first enrollment and re-enrollment are one command.
- **amdgpu stays out of the initrd** (`hardware.amdgpu.initrd.enable = false`; nixos-hardware `common-gpu-amd` turns it on). With it the LUKS prompt was invisible: the driver takes over the display before `systemd-ask-password` draws, and the panel stays dark until stage 2. Inferred, not confirmed on the laptop; the initrd now draws through the firmware framebuffer. The IOMMU options in `#deadconvertible-hardening` were an earlier suspect for a black screen after the kernel starts.
- **`safe-display` is temporary.** The specialisation adds `nomodeset` and turns greetd off, so tty1 is a plain text login from which `journalctl` shows why a boot was black. greetd is off because it owns tty1 and starts Hyprland, the part that may be failing; without it getty serves tty1. It writes `/etc/specialisation`, so `nos` run from it stays in it instead of switching to the main config and starting greetd. Remove it once boots are fine, together with its G5 lines in `docs/features/reliable-install/check.sh`: each `nos` evaluates the system twice with it (inferred).
- **Installer stick.** `nixosConfigurations.installer` (`flake/modules/installer.nix`, `installer/config.nix`, `installer/make-stick.sh`) is the official minimal ISO (`installation-cd-minimal.nix`, NixOS's default kernel) plus `install-host`, written to USB by `make-stick`. It is not a host: no `hosts.nix` entry and no `specialArgs`, so it gets no `vars`, `outputs` or `inputs.nix-private`, and private data cannot reach the image or the Nix store. It sets `accept-flake-config` and pins GitHub's ed25519 host key in `programs.ssh.knownHosts`, so `install.sh` asks neither the substituter nor the host-key question. Checks: `docs/features/reliable-install/{check.sh,vm-test.nix,make-stick-test.sh}`.
- **Stick secrets stay off the Nix store.** The GitHub key and the Wi-Fi profile sit in plain text on the `STICK-SECRETS` partition (ext4, MBR partition 3, 64 MiB, after the image), the user's choice with the risk stated: a lost stick exposes both, so the runbook says to rotate them. The image holds no secret; the installer mounts the partition at `/stick-secrets`.
- **`make-iso` puts the secrets through the Nix store**, the user's choice for Ventoy, which boots ISO files and has no room for a secrets partition. It stages the key and Wi-Fi profile in `/dev/shm` and builds `installer/with-secrets.nix` with `--impure`, which extends `nixosConfigurations.installer` with `installer/iso-secrets.nix`; that module copies them to `/stick-secrets` (root, 600) at boot, so `install-host` and the Wi-Fi unit work unchanged. The cost: the secrets sit world-readable in deadPc's Nix store until `nix store gc`, and in the ISO file. The repo still holds no secret. It runs `sync` on the copied ISO: the first Ventoy stick had its last ~228 MiB as zeros (the exFAT file had its size, the data was still in the page cache when the stick was pulled), and the initrd then failed on `/sysroot/nix/.ro-store` with "unable to read id index table".
- **Partition 3 goes in with `sfdisk --append`**, not gdisk or sgdisk: gdisk sees the ISO's partition table as MBR-only. `make-stick` zeroes the partition before `mkfs.ext4 -d` (fed from a `/dev/shm` stage), so a re-made stick keeps no old secrets inside the new partition 3 (a smaller ISO moves it earlier, and old blocks past its end are not zeroed).
- **The mount is a `systemd.mounts` entry with `JobTimeoutSec = 15s`.** It is not `fileSystems` because the ISO module sets `fileSystems` whole with `mkImageMediaOverride`, which drops an entry added at normal priority. `x-systemd.device-timeout` is ignored in a unit file, so without the job timeout a stick with no partition stalls NetworkManager for minutes.
- **`make-stick` refuses** anything but a whole disk (`TYPE=disk`) that is removable (`RM=1`) or on USB (`TRAN=usb`), with nothing mounted and no holders, and only after you type `yes`. The key must be a private key with no passphrase (`ssh-keygen -y -P ''` succeeds), the Wi-Fi password 8 to 63 characters. It holds a `flock` on the device while it writes. The rules are there because it runs `dd` as root on a path you typed.
- No `security.tpm2.enable`: the initrd's TPM2 support (`boot.initrd.systemd.tpm2.enable`) is on by default, and `systemd-cryptenroll` reaches `/dev/tpmrm0` as root without it.
- nixos-26.11 removed the scripted initrd, so `boot.initrd.systemd.enable` is a removed option and setting it fails evaluation. lanzaboote's docs at the `v1.2.0` tag still set it (and still pin `v1.1.0`); read the docs on `master`.
- disko's `vmWithDisko` uses a 2 GiB image by default, which cannot hold the 2 GiB ESP; rehearse with `extendModules` setting `disko.devices.disk.main.imageSize`. Its LUKS test passphrase is `disko`. It boots the kernel directly, so it does not exercise lanzaboote or the TPM.

## Hosts

- **deadPc** — nix-mineral (boot + reboot). `upower` + `power-profiles-daemon` enabled directly (see Desktop). greetd + tuigreet, not SDDM/Plasma. 32-bit graphics for Wine. The `gitluxe` input is a private GitHub repo, so it is fetched as `git+ssh` (works wherever the GitHub SSH key is loaded); `github:` would need an access token.
- **deadConvertible** — overrides idle `lock-and-suspend` and `screen-off` on; do not set `behavior_order` in the shared module. Disk via disko (LUKS2 + btrfs), boot via lanzaboote; see Disk encryption and Secure Boot. Travel hardening: `#deadconvertible-hardening`.
- **deadPi** — see DeadPi. `useSdImage` (SD image build without the installer profile).
- **deadT3** — T3 Code agent server (user `t3`), Proxmox image. T3's headless browser (`~/.t3/tools/chrome-headless-shell`) is an FHS binary run through nix-ld; `programs.nix-ld.libraries` extends the default list with what `ldd` reports missing for it, plus `liberation_ttf` (Chrome's `fonts-liberation`). `t3 browser setup`, which T3's error message suggests, only knows `apt-get`, so it changes nothing here. After a T3 update, rerun `ldd` on the new `chrome-headless-shell` and add any newly missing library. Tailscale joins with an OAuth client secret from sops (see Private repo), because auth keys expire after 90 days at most. `ephemeral = false` is required: nodes joined with an OAuth secret are ephemeral by default and vanish when offline. `t3-tailscale-serve` calls `tailscale serve` itself because `services.tailscale.serve` only configures Tailscale Services (`svc:`). Its start timeout makes a deploy fail and roll back instead of hanging while HTTPS certificates are off in the tailnet. Do not make `t3` the Tailscale operator: every agent runs as that user and could then turn on Funnel.
- **Tailscale on deadPc and deadConvertible** (`desktop.tailscale`): same automatic join, tag `tag:pc`. `--reset` is needed because `tailscale up` refuses to run when the stored settings differ from its flags. A machine still logged in as a user never runs `up`, so it stays untagged until `tailscale logout` and a restart of `tailscaled-autoconnect`.
- **deadMon** — observability host built as a Proxmox image: Alloy, Prometheus, Loki, Grafana and Alertmanager. Deployed with deploy-rs as root (`hosts/deadMon/deploy.nix`, magic and auto rollback). Its alert rules and dashboards come from nix-private (see Private repo).

Each host lists the flake inputs it may see (`inputs` in `hosts/hosts.nix`, applied by `flake/lib/host-args.nix`). Nix already fetches inputs lazily, so this is about scope, not download size: a shared module reaching for an input its host did not opt into fails loudly instead of silently pulling it in. The per-host overlay rebuild exists so `pkgs.inputs.*` cannot bypass the filter. The exported `overlays` flake output stays unfiltered. Builders in `flake/modules/` (sd-image path, deploy-rs) read the unfiltered top-level `inputs` on purpose.

Pre-commit `check-added-large-files` is `--maxkb=20000` so wallpapers (including the 13MB video loop) can be committed without `--no-verify`.

The git hooks in `.git/hooks/` exec prek by absolute store path. Without a GC root that path disappears at the next `nix-collect-garbage`, and every commit then fails with `prek: not found` (that happened before 2026-12). `.envrc` (`use flake`) gives the dev shell a nix-direnv GC root, which keeps prek and the hook config alive, and reinstalls the hooks whenever the shell changes. `nh clean` deletes direnv GC roots older than its `--keep-since` unless given `--keep-one`, so `desktop/packages.nix` passes it. statix is not a hook: its `repeated_keys` rule flags most host files for style alone.

## Private repo

Files: `flake/modules/constants.nix`, `flake/modules/deploy.nix`, `flake.nix` (`nix-private`, `sops-nix` inputs), `modules/nixos/core/sops.nix`, `hosts/deadPi/default.nix`, `hosts/deadPi/monitoring.nix`, `hosts/deadMon/config.nix`, `hosts/deadMon/backend.nix`, `hosts/deadMon/alerting.nix`, nix-private's `settings.nix` and `deadMon/`. Runbook: nix-private's `README.md`. Grafana users besides `admin` are kept by the `grafana-users` oneshot through the admin API (Grafana has no user provisioning): the Viewer `harald`, password sops `grafana-harald-password`, reset only when it no longer logs in.

Private data lives in the private GitHub repo `deadmade/nix-private` (clone at `~/projects/nix-private`), read here as the `git+ssh` flake input `nix-private`, so it stays out of this public repo. Three kinds:

- **Private setting**: not secret, only not public (deploy IPs, email, Forgejo host, weather city, deadT3's `net0`, homelab IPs, instance names, the Matrix identity). Plain Nix in nix-private's `settings.nix`; it ends up readable in the Nix store.
- **Secret**: must never be readable outside its host. sops/age-encrypted in nix-private's `secrets/`; only ciphertext reaches the store.
- **Homelab file**: deadMon's alert rules, rule tests and dashboards. Files in nix-private's `deadMon/`, exposed as paths in `settings.nix` (`deadMon.ruleFile`, `deadMon.dashboardsDir`) so `constants.nix` stays the only reader; they land in the world-readable store on deadMon, as before. A file moved between this repo and nix-private keeps its store path when its name and content stay the same (path coercion hashes only those), so such a move changes no drvPath.

`flake/modules/constants.nix` is the only reader: it merges `settings` and `sopsFiles` flat into `vars`, so modules and hosts read `vars.<name>` and never the input. This bypasses the per-host input allowlist on purpose (see Hosts): every host receives every private setting through `vars`. The repo is required: no public stub, so this repo alone no longer evaluates any host.

The boundary is CLAUDE.md's "Private data" rule: private values, secrets and homelab topology go to nix-private, and the public repo stays a working config the owner can show to others, without home-network specifics. Ports, the Matrix receiver's room-mapping key (a local label) and account names this repo's own config defines stay public: they describe the config, not the network. The rule is text in CLAUDE.md, not a pre-commit hook, flake check or CI, because the owner did not want a flaky script. The commit author email stays the owner's normal one (owner's choice); the rule exempts the commit author identity.

- Every machine that evaluates (including deadConvertible) needs the GitHub SSH key loaded. `nh` evaluates as the user and keeps the agent; plain `sudo nixos-rebuild` may drop `SSH_AUTH_SOCK` and fail to fetch.
- After a nix-private commit: push, then `nix flake update nix-private` here. Before pushing, test the local commit with `--override-input nix-private git+file:///home/deadmade/projects/nix-private` on `nix eval` or `nix build`, which leave `flake.lock` alone; `nix flake lock --override-input` would write that `file://` URL into the lock and break every other machine once committed.
- deadMon's rules and dashboards follow the same loop: edit in nix-private's `deadMon/`, commit, push, then `nix flake update nix-private` here; while iterating, build deadMon with `--override-input` as above.
- A deploy host needs `<host>.ip` in nix-private: `flake/modules/deploy.nix` sets each node's `hostname` from it, and `hosts/<host>/deploy.nix` holds only the non-private fields.
- deadMon needs `homelab.clusterNodeIps` in nix-private: Talos' log stream (Alloy tcplog, port 6050) can't authenticate, so the firewall accepts that port only from these addresses (`hosts/deadMon/config.nix`). An eval-time assert allows only IPv4 addresses or CIDRs: an entry `iptables -s` rejects (IPv6, a hostname) aborts the NixOS firewall script before it hooks `nixos-fw` into INPUT, which leaves the host unfiltered.
- The owner's SSH public key is one nix-private setting, `vars.ownerSshKey` (no comment), authorized on deadPi, deadT3 and deadMon. A public key is not a secret, so it sits in `settings.nix`, not sops; it moved out because it is a stable identifier and the host list maps which key reaches which home host.

Secrets use sops-nix with age (`modules/nixos/core/sops.nix`, imported by every host). Recipients per file are in nix-private's `.sops.yaml`: the operator key (also the recovery key, backed up offline) plus one key per host.

- deadPi decrypts with a dedicated age key at `/var/lib/sops-nix/key.txt`, placed by hand (nix-private README), not its SSH host key: on a fresh flash the host key is created after activation, and a reflash would change it. A missing key file makes `sops-install-secrets` report `cannot read keyfile`, a key that is not a recipient `failed to decrypt`; either way `switch-to-configuration` exits 2 and deploy-rs rolls back, and `--dry-activate` shows it only on stderr, so grep that for `sops-install-secrets: ` (the error prefix; `nix copy` also prints the package name).
- deadPi's `admin` and `nixos` read `hashedPasswordFile` from the `neededForUsers` secret `login-password-hash`. With `users.mutableUsers = true` that applies only to users not yet in `/etc/shadow`; to change a password on an existing install, use `mutableUsers = false` (handle root first) or `passwd`.
- sops-nix is pinned by rev in its URL, so `nosf` (`--update`) cannot move it. A bump means editing the URL and re-running the deadPi build (`nix build .#nixosConfigurations.deadPi.config.system.build.toplevel`), since upstream CI does not cover this NixOS release.

The public git history was squashed into one commit on 2026-12-03 (`main` force-pushed, every other remote branch deleted), so commit SHAs in older run notes no longer resolve. The merged PRs' commits stay readable under GitHub's `refs/pull/*` until GitHub Support removes them; that request is tracked in nix-private's README (`## History inventory`), not here. Open follow-ups are tracked in nix-private's README (`## Open follow-ups`).
