# Desktop redesign: spec

## Summary

A slimmer, pill-free top bar that keeps every widget, and stock Catppuccin Mocha across the shell, the compositor and the apps instead of colours taken from the wallpaper. Window borders are thinner with a static gradient, folders use Catppuccin's folder colours, and nothing animates constantly while the desktop is idle.

## Problem

The desktop looks fine but has no edge. The top bar is tall and crowded: every widget group sits in a rounded pill, the text is large, and the focused workspace is hard to pick out. The colours come from the video wallpaper and come out as soft periwinkle that matches nothing else. The file manager's folders are Papirus's own blue, unrelated to the palette. The rotating window-border gradient redraws at full refresh rate (240 Hz on the main monitor) even when nothing moves.

## Goals

- G1 A slimmer, calmer top bar that still shows everything it shows today and makes the current workspace obvious.
- G2 One palette, stock Catppuccin Mocha, across the bar, panels, lock screen, window borders and themed apps, independent of the wallpaper.
- G3 Eye candy that costs nothing at idle: no effect that forces constant redraws.
- G4 Folder icons that match the palette.

## Non-goals

- Animated full-screen shaders (CRT, scanlines, glitch): they force a full repaint of all three monitors every frame.
- A stronger colour grade: the current gentle screen grade stays as it is.
- Hyprland's glass blur variants and window wobble: tried live and dropped.
- A translucent file manager window: tried live and dropped.
- A custom or darker palette, and accent tints on bar glyphs, tray icons or the wallpaper: tried live and dropped for plain Mocha.
- An outline around the bar: tried live and dropped.
- Wallpaper-driven colours: the palette is fixed. The video wallpaper itself stays as it is.
- Recolouring tray app icons: the apps keep their own icon colours.
- Theming T3 Code or web pages in the browser.
- A different look per machine: deadPc and deadConvertible get the same look.
- Changing the colour scheme of the apps Noctalia cannot theme: they keep Stylix's Catppuccin Mocha, which now has the same Catppuccin Mocha colours.

## Requirements

### P0

- **R1** A slim edge-strip top bar.
  - Given a session on deadPc or deadConvertible, when the bar draws, then it spans the full width of each monitor at about 26 px tall (34 px today), with text and icons scaled to about 85%.
  - Given the bar, when it draws, then no widget or widget group has a pill background, its top corners sit square and flush with the screen edge, and it has no outline.
  - Given the bar over the wallpaper, when it draws, then its background is the palette's base colour at about 88% opacity, with the wallpaper blurred behind it.
- **R2** Every widget stays, just smaller, and the current workspace stands out.
  - Given the bar, when it draws, then it shows the same widgets in the same order as today: workspaces, scratchpads, system stats, network speeds, window title, audio visualizer and media, tray, privacy/caffeine/night light/network/volume, clock, notifications, RSS, AI usage, session and control center.
  - Given the system stats, when they draw, then each shows an icon and a value with no gauge bar beside it, and network speeds use short units (`12.2k`).
  - Given the workspaces, when they draw, then they are plain numbers with no pills: the focused one in mauve, occupied ones in the text colour, empty ones dimmed, and an urgent one in red.
- **R3** Stock Catppuccin Mocha everywhere.
  - Given a session, when Noctalia applies its theme, then the palette is Noctalia's built-in Catppuccin (Mocha: base `#1e1e2e`, mauve main, peach second, teal third, Mocha terminal colours).
  - Given the palette, when it applies, then the bar, panels, notifications, OSD, lock screen, Hyprland borders, GTK 3/4 and Qt apps, Luciole, Ghostty, btop, tmux, fzf, bat, Zed, Discord and the Starship prompt all use it.
  - Given a wallpaper change, when the new wallpaper shows, then the colours stay the same.
- **R4** The repo's look wins over leftovers.
  - Given a palette or theme choice saved earlier through Noctalia's settings window, when the system is rebuilt and the session starts, then Catppuccin is active anyway.
  - Given the live trial of this design, when the built configuration is switched to, then none of the trial's temporary overrides remain and the look comes only from the repo.

### P1

- **R5** Thin, calm window borders.
  - Given a focused window, when it draws, then its border is 1 px (2 px today) with a static mauve-to-peach gradient and a soft glow of about 5 px, and the gradient does not rotate.
  - Given an idle desktop, when nothing moves, then no border animation keeps redrawing the screen.
- **R6** Catppuccin folder icons.
  - Given Luciole, GTK and Qt apps, file pickers or Noctalia's launcher, when they show folders at 22 px or larger, then the folders use Catppuccin Mocha's blue folder colours; 16 px folders (sidebars, list views) stay a monochrome glyph, and all other icons stay Papirus Dark.
