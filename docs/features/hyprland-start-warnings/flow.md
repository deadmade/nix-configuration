---
flow: fix
phase: finish
now: Waiting for you: review, commit, relogin to confirm.
---

# Hyprland start warnings: flow

## Request

Could we fix this: [screenshot: "You are using 1 deprecated config option" and "Hyprland was started without start-hyprland"]

## Artifacts

## Gates

- Gate 1, cause approved: 2026-12-03

## Skipped

## Grounding

- greetd `--cmd Hyprland`: hosts/deadPc/config.nix:89, hosts/deadConvertible/config.nix:87. Same package ships `start-hyprland` (verified, store path).
- modules/home-manager/windowManager/hyprland/config.nix:45 `misc.layers_hog_keyboard_focus`. deadT3 has no Hyprland.

## Findings

- Measured: `hyprctl deprecated-config` -> `misc.layers_hog_keyboard_focus: Moved to layers category. Use layers:layers_hog_keyboard_focus instead.`
- Verified: tuigreet launches bare `Hyprland`, so the "without start-hyprland" warning fires.

## Options

### Fix

Picked: A

A. greetd `--cmd start-hyprland` on both hosts; move option to `layers = { layers_hog_keyboard_focus = true; }`. Check: `nix eval` of greetd command, `hyprctl deprecated-config` after relogin, drvPath diff only for deadPc/deadConvertible. Recommended.

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |

## Skipped

- fresh proof, before-fix half: dcg blocked the checkout in the scratch worktree; before state measured by the author in Phase 4 only (not independently checked).
- /review-code and /learn not run.
