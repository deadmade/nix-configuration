# Script fails: `sudo: /nix/store/…-sudo-…/bin/sudo must be owned by uid 0 and have the setuid bit set`

- **Seen:** 2026-12-09, plan review of the installer stick (`installer/config.nix` `install-host`, `installer/make-stick.sh`): the draft put `sudo` in a `writeShellApplication`'s `runtimeInputs`. Caught before it ran; three reviewers flagged it.
- **Cause:** `runtimeInputs` puts the store's `sudo` first on `PATH`. Store files are never setuid; only the NixOS wrapper `/run/wrappers/bin/sudo` (`security.sudo`) is.
- **Fix:** leave `sudo` out of `runtimeInputs`; the script then finds the wrapper on the user's `PATH`. `make-stick` re-execs with `exec sudo "$0" "$@"`, `install-host` calls `sudo cat`.
- **Spot it next time:** grep `runtimeInputs` for `sudo` (also `su`, `ping`, `passwd` and other wrappers in `security.wrappers`).
