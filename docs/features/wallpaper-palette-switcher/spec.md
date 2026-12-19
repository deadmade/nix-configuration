# Wallpaper palette switcher: spec

## Summary

Eleven wallpapers from the awesome-rices picks and the repo's own two videos, each with its own hand-made palette. Picking one of them in Noctalia's wallpaper panel, or one of the two videos in the mpvpaper panel, recolours the bar, the shell, the themed apps and Hyprland's borders to match; every other wallpaper keeps today's Catppuccin Mocha.

## Problem

The desktop has one fixed palette, Catppuccin Mocha, whatever wallpaper is showing. The rices the user liked (knightfallxz's Darkest Knight, The Ghost and Garden, and the dusk scenes found in awesome-rices) get their edge from one saturated accent taken from the wallpaper on near-black surfaces. Switching that look by hand means editing the palette and rebuilding. The art is other people's work, so it can't simply be committed to this public repo.

## Goals

- G1 Each of the eleven paired wallpapers shows with a palette made for it: near-black surfaces tinted like its shadows, one main accent taken from its highlight and two supporting colours from elsewhere in the picture (one accent only until 2026-12-19).
- G2 Changing the look is one pick in a panel the desktop already has; no rebuild, no extra tool.
- G3 Everything is declared in this repo and survives a rebuild; nothing is set by clicking in a settings window.
- G4 No third-party artwork is committed to this public repo.

## Non-goals

- Changing the bar's shape, size, font or layout.
- Recolouring things fixed at build time: folder icons (Catppuccin blue), Stylix colours for apps Noctalia doesn't theme, the GRUB and login screens.
- Palettes for the 27 existing images.
- Generating palettes from the wallpaper at runtime.
- A theme carousel, keybind or rotation for switching.
- New wallpaper transitions; `fade` stays.
- A different palette per monitor.
- The XADE wallpaper (no original file was found).

## Requirements

### P0

- **R1** The nine paired images are in the wallpaper panel after a rebuild, without their files being in this repository.
  - Given a rebuilt deadPc or deadConvertible, when the user opens Noctalia's wallpaper panel, then Darkest Knight, The Ghost, Mardu, Garden, Colour Flow, Decay Green, Late Night, Rocket Dusk and Diner Dusk are listed, and both videos are listed in the mpvpaper panel.
  - Given the repository, when its tracked files are listed, then none of those nine image files is among them.
- **R2** Picking a paired wallpaper switches the desktop to that wallpaper's palette.
  - Given no video is playing (the user stops one with Stop in the mpvpaper panel first), when the user picks one of the nine images in the wallpaper panel, then the bar, panels and launcher show that wallpaper's palette within a second or two.
  - Given the switch, when the user looks at a focused window, then its border and glow use the new accent.
- **R3** Picking either video switches to that video's palette.
  - Given an image is showing, when the user picks the anime-girl-near-car or the kaneki-abyss video in the mpvpaper panel, then the desktop switches to that video's palette.
  - Given the rebuilt system with the video assigned to every monitor as today, when the user logs in, then the desktop shows the video in its palette.
- **R4** Every other wallpaper keeps Catppuccin Mocha.
  - Given a paired wallpaper's palette is active, when the user picks one of the existing 27 images, then the desktop returns to Catppuccin Mocha.
- **R5** Every palette is readable.
  - Given any of the eleven palettes, then body text on the background is at least 7:1, accent text and secondary text at least 4.5:1, separators and empty workspace dots at least 3:1, and every terminal colour except black at least 4.5:1 on the terminal background.

### P1

- **R6** Themed apps follow the switch: terminal, btop, tmux, fzf, bat, Zed, Discord, Luciole, GTK and Qt apps get the new palette's colours.
  - Given a switch to a paired wallpaper, when the user opens a new terminal or app, then it uses the new palette.
- **R7** Terminal colours keep their meaning in every palette: red is red, green is green.
  - Given any palette, when the user runs `git diff` in the terminal, then removed lines are red and added lines are green.
- **R8** The choice survives a restart and a rebuild.
  - Given a paired wallpaper is showing, when the user logs out and in, or rebuilds, then the same wallpaper and its palette come back.
- **R9** Where each wallpaper comes from is recorded: its source, artist and stated terms.
  - Given the repository, when a reader looks up a paired wallpaper, then they find its download source, artist (or "not stated") and stated terms.

### P2

- **R10** The palettes are grouped by family (red, green, dusk) in Noctalia's palette picker.
  - Given the settings window's palette list, when the user opens it, then the eleven palettes sit under three family groups.
