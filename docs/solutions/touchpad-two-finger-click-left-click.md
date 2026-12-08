# Two-finger touchpad click is a left click on Hyprland

- **Seen:** 2026-12-04, deadConvertible: `services.libinput.touchpad.clickMethod = "clickfinger"` set, yet the evaluated Hyprland config had only `input.touchpad.natural_scroll`.
- **Cause:** the NixOS `services.libinput.touchpad.*` options only feed X11 (`nixos/modules/services/hardware/libinput.nix:439`, under `config.services.xserver.enable`, which is off). Hyprland configures libinput itself and picks software button areas while `input:touchpad:clickfinger_behavior` is false, its default (Hyprland 0.57.2 `src/managers/input/InputManager.cpp:1393`).
- **Fix:** `wayland.windowManager.hyprland.settings.config.input.touchpad.clickfinger_behavior = true` in `hosts/deadConvertible/home.nix`; the dead libinput lines were dropped. Tap-to-click is already Hyprland's default. Branch `fix/deadconvertible-laptop`, Task 3.
- **Spot it next time:** a libinput setting for a Wayland session belongs in the compositor's input config; `nix eval '.#nixosConfigurations.<host>.config.home-manager.users.deadmade.wayland.windowManager.hyprland.settings.config.input'` shows what Hyprland gets.
