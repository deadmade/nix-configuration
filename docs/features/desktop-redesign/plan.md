# Desktop redesign: plan

## Design

### Wiring map

| kind | where | what | req |
| --- | --- | --- | --- |
| entry point | `modules/home-manager/windowManager/hyprland/noctalia.nix:214` | `programs.noctalia.settings.bar.default`: bar size, capsules, groups, widget order | |
| module touched | `modules/home-manager/windowManager/hyprland/noctalia.nix:91` | `shell` settings: font family, corner radius, panel transparency | |
| module touched | `modules/home-manager/windowManager/hyprland/noctalia.nix:23` | `programs.luciole`: file manager, no `settings` yet | |
| module touched | `modules/home-manager/windowManager/hyprland/noctalia.nix:175` | `theme.templates`: which apps Noctalia themes | |
| entry point | `modules/home-manager/windowManager/hyprland/config.nix:48` | `decoration`: rounding, blur, shadow, glow, motion blur, screen shader | |
| module touched | `modules/home-manager/windowManager/hyprland/config.nix:205` | `animation` leaves and curves | |
| module touched | `modules/home-manager/windowManager/hyprland/config.nix:352` | layer rules blurring Noctalia surfaces | |
| module touched | `modules/home-manager/windowManager/hyprland/shaders/grade.frag:1` | screen shader colour grade | |
| module touched | `modules/home-manager/desktop/gtk.nix:14` | GTK icon theme (Papirus-Dark), read by Luciole and qt.nix | |
| must not change | `modules/home-manager/windowManager/hyprland/config.nix:421` | `require("noctalia")` literal and `_G.noctalia_apply` runtime colours | |
| must not change | `modules/home-manager/windowManager/hyprland/config.nix:474` | `-- N. Title` keybind headings parsed by the cheatsheet | |
| must not change | `modules/home-manager/windowManager/hyprland/noctalia.nix:373` | lockscreen and lockscreen widgets (normalizeSnapshot fixed point) | |
| must not change | `modules/home-manager/windowManager/hyprland/noctalia.nix:528` | idle behaviour (screen-off stays off on deadPc) | |
| must not change | `modules/nixos/desktop/base.nix:6` | `GTK_THEME` matches `gtk.theme.name` | |

### Flow

```flow
you      @1,1  You                         {stage 1}
nos      @2,1  nos | HM switch             {stage 1}
noct     @3,1  Noctalia | bar + palette    {key, stage 2}
hypr     @3,2  Hyprland | decoration       {key, stage 3}
apps     @4,1  Templates | GTK Qt Luciole  {stage 2}
you -> nos: rebuilds              {stage 1}
nos -> noct: config.toml          {hot, stage 2}
noct -> apps: palette             {stage 2}
nos -> hypr: hyprland.lua         {hot, stage 3}
stage 1: The user rebuilds; Home Manager writes the configs.
stage 2: Noctalia draws the bar and themes the apps from the wallpaper.
stage 3: Hyprland draws windows with blur, shadows, borders and the screen shader.
```

### Files

```files
~ modules/home-manager/windowManager/hyprland/noctalia.nix  bar size and capsules, Luciole settings
~ modules/home-manager/windowManager/hyprland/config.nix  decoration and animations
~ modules/home-manager/windowManager/hyprland/shaders/grade.frag  screen shader
~ docs/decisions.md  durable why for the new look
```

### Seams

### Decisions
