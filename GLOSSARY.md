# Glossary

- **Installer stick:** a USB stick written by `make-stick` on deadPc: this flake's installer image (`installer-iso`) plus the secrets partition. Boots on the target, runs `install-host`.
- **Secrets partition:** the `STICK-SECRETS` partition (ext4, MBR partition 3, 64 MiB) `make-stick` appends after the image, mounted read-only at `/stick-secrets`. Holds `github-key` (the passphrase-free GitHub key) and `wifi.nmconnection` (a NetworkManager Wi-Fi profile); never in the Nix store.
- **Device:** the block device `make-stick` writes (the USB stick, e.g. `/dev/sdX`).
- **Target:** the machine being installed (deadConvertible), where the stick is booted and `install-host` runs. Not the device.
- **Safe-display entry:** deadConvertible's `safe-display` specialisation, a boot-menu entry with `nomodeset`, for getting to a text login when the normal entry is black.
- **Wallpaper pair:** one wallpaper (an image, or a video through its thumbnail path) bound to its own custom Noctalia palette by a Nix-declared wallpaper favorite; picking the wallpaper applies the palette. Declared in `modules/home-manager/windowManager/hyprland/wallpaper-pairs.nix`.
- **Palette family:** red, green or dusk. A pair's palette has `base` = `Rice Red`, `Rice Green` or `Rice Dusk`; its image sits in `~/.config/wallpapers/red/`, `green/` or `dusk/`; videos stay in `video/`.
