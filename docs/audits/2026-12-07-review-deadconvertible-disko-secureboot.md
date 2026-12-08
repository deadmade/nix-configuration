# Review: deadconvertible-disko-secureboot

branch: deadconvertible-disko-secureboot ← main (9c914fc), 12 files, +401 −19, 4 commits + uncommitted (`docs/decisions.md`, `docs/install-from-iso.md`) + untracked run folder. Intent: `docs/features/deadconvertible-disko-secureboot/{spec,plan,flow}.md`. Execution ran natively.

Checks (latest run, HEAD 7302d07 + the uncommitted docs): `check.sh` 13 × PASS; `drvs.sh` vs 9c914fc — only deadConvertible's toplevel and the `nixosModules` registry changed; `nix flake check` passed; `nix fmt -- --check .` clean; deadConvertible toplevel built; `vmWithDisko` (16G override) reached login after the LUKS prompt.

Lenses: Focused 5 — correctness (sonnet, neutral ponytail brief; the tree has uncommitted work), lean (opus), docs + instruction files (sonnet), security (opus), risk (opus). Verified by one fresh agent (opus).

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1 | high | `docs/install-from-iso.md:17-48` | The ISO console is `us`, the installed initrd and console are `de`: a LUKS passphrase or password with `z`/`y` or a moved symbol, typed at steps 3–4, is rejected at boot 1. | confirmed: deadConvertible initrd `/etc/vconsole.conf` = `KEYMAP=de` (`localization.nix:18`); installer profile leaves `console.keyMap` at `us` | `sudo loadkeys de` at the start of step 2 (graphical ISO: set the desktop layout to `de`) | fix before merge |
| 2 | med | `modules/nixos/core/lanzaboote-bootloader.nix`, `docs/install-from-iso.md:9` | After the merge, `nos` on the laptop's old install switches to this config: lzbt installs, the key services start and `prepare-sb-auto-enroll` reboots mid-switch, the new mounts fail. Only prose guards it, and the runbook clones main, so the merge precedes the reinstall. | plausible (outcome) / confirmed (guard): `system.preSwitchChecks` runs on every switch-to-configuration action incl. nixos-install's `boot`, inside nixos-enter with the ISO's `/dev` bound | `system.preSwitchChecks.diskoLayout = "[ -e /dev/disk/by-partlabel/disk-main-luks ]";` in `hosts/deadConvertible/disko.nix` | fix before merge |
| 3 | med | `docs/decisions.md:192` | "the firmware password guards the boot order" reads as covering Microsoft-signed loaders; the firmware boots the ESP fallback `EFI/BOOT/BOOTX64.EFI`, so an attacker who writes the plaintext ESP runs a shim chain without touching the boot order and can show a fake passphrase prompt. | plausible: no NVRAM entry (lanzaboote writes no EFI variables), ESP unencrypted, Microsoft UEFI CA in db | say so: PCR 7 stops the TPM unlock, nothing stops a fake prompt; never type the passphrase when the PIN prompt is missing or looks different (runbook "Later" too) | fix before merge |
| 4 | low | `docs/decisions.md:193` | "The PIN covers the volume-swap attack" overstates: it stops the one-visit swap, not a two-visit one where an attacker-sealed token shows a fake PIN prompt and the PIN is then used on the real disk. | confirmed: PIN adds PolicyAuthValue (`tpm2-util.c:5842`), so the one-visit swap fails; offline sealing (`--tpm2-device-key`, public SRK in the token) enables the two-visit phish; PCR 15 binding doesn't help there | "The PIN stops the one-visit volume swap; a fake prompt on a tampered machine can still phish it." | fix before merge |
| 5 | low | `docs/install-from-iso.md:67-70` | "Check that your own keys are in the firmware" doesn't say what they look like; `sbctl list-enrolled-keys` lists issuer CNs mixed with vendor and Microsoft ones. | confirmed: sbctl 0.18 CNs "Platform Key", "Key Exchange Key", "Database Key" (keys.go:123-131) | name the three issuers | worth doing |
| 6 | low | `docs/decisions.md:187` | Regenerating `hardware-configuration.nix` with `nixos-generate-config` adds `boot.initrd.luks.devices.crypted.device` by-uuid, which conflicts with disko's by-partlabel value (eval error); the file isn't on the section's `Files:` line. | confirmed: extendModules repro "conflicting definition values"; nixos-generate-config.pl:555, `--no-filesystems` (:609) drops it | add the file to `Files:` and "regenerate it only with `--no-filesystems`" | worth doing |
| 7 | low | `docs/install-from-iso.md:114-118` | The "Later" re-enroll step trusts `enabled (user)`; `secure-boot-enroll force` stays in `loader.conf`, so replaced `.auth` files on the ESP are enrolled next time the firmware enters Setup Mode. | confirmed: lanzaboote.nix:156; loader.conf(5) `secure-boot-enroll` | check `sbctl list-enrolled-keys` shows your own keys before re-enrolling the TPM slot | worth doing |
| 8 | low | `docs/decisions.md:189`, `docs/install-from-iso.md:9` | "Install-only until the reinstall" has no removal note; after the reinstall it forbids `nos` on the laptop. | confirmed: text | "delete once the laptop runs the disko layout" in both | worth doing |
| 9 | low | `docs/install-from-iso.md:5` | "replace `.#deadConvertible`" misses step 3's `.#nixosConfigurations.deadConvertible…` and the `disk-main-luks` name in steps 7 and Later. | confirmed: lines 45, 92, 117 | "replace `deadConvertible` everywhere, and `disk-main-luks` (`disk-<disk>-<partition>`) if the disko names differ" | worth doing |
| 10 | low | `docs/decisions.md:191` | "(`canTouchEfiVariables` went with the GRUB module)" implies the option would create a boot entry; lanzaboote writes no EFI variables either way. | confirmed: no efivar/efibootmgr/bootctl call in lanzaboote v1.2.0 `nix/` or `rust/` | "lanzaboote never writes EFI boot entries" | worth doing |
| 11 | low | `docs/install-from-iso.md:7-13` | No backup step before step 3 wipes the disk, nor a note to keep the GitHub key off it (steps 2 and 8 need it). | confirmed: text | one "Before" bullet | worth doing |
| 12 | low | `docs/install-from-iso.md:48-53` | Expected prompts unmentioned: the flake's `nixConfig` substituters, root's first GitHub host key during `sudo nixos-install`; lzbt and the stub build from source on the RAM-backed ISO (lanzaboote follows this nixpkgs). | plausible: `flake.nix` nixConfig; `inputs.nixpkgs.follows` changes the build inputs | one note in step 3/4 (also covers parking-lot minor 5) | worth doing |
| 13 | low | `modules/nixos/core/lanzaboote-bootloader.nix:9` | `boot.loader.systemd-boot.enable = lib.mkForce false` is a no-op: nothing else sets it. | confirmed: only definition is this line | delete it and `lib` (or keep as upstream's defensive default) | worth doing |
| 14 | low | `CLAUDE.md:9-13` | Commands list `nos` for every host with no deadConvertible caveat until the reinstall. | plausible: text; moot after #2 | one clause, or skip if #2 lands | worth doing |

Dropped: 2 — the PCR 15 / `tpm2-measure-pcr` fix for #4 (does not stop the two-visit phish), and the CLAUDE.md "install" trigger and "Add a host" pointer proposals (the runbook's "Another host" bullet is reachable from the read-before-editing line).

- Gate 3, review-code: report: 2026-12-07

Picks: 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14

Fixed 2026-12-07: 1 (step 2 runs `sudo loadkeys de` before any passphrase or password is typed)
Fixed 2026-12-07: 2 (`system.preSwitchChecks.diskoLayout` in `disko.nix`; built toplevel's `pre-switch-checks` on a machine without the partition → `…/disk-main-luks missing: …`, rc 1; `check.sh` line "switch refused without the LUKS partition" PASS)
Fixed 2026-12-07: 3 (decisions.md Microsoft-keys bullet now says the firmware password doesn't cover the ESP fallback path; runbook "Later" has the missing/odd-prompt bullet)
Fixed 2026-12-07: 4 (decisions.md: the PIN stops the one-visit swap, not the two-visit phish; PCR 15 doesn't close it)
Fixed 2026-12-07: 5 (step 5 names `Platform Key` / `Key Exchange Key` / `Database Key`)
Fixed 2026-12-07: 6 (decisions.md `Files:` lists `hardware-configuration.nix`; bullet on `--no-filesystems`)
Fixed 2026-12-07: 7 (runbook "Later" checks `sbctl list-enrolled-keys` for `Platform Key` before re-enrolling)
Fixed 2026-12-07: 8 (the "install-only" notes now describe the switch guard, which stays true after the reinstall)
Fixed 2026-12-07: 9 (porting line: replace `deadConvertible` everywhere and `disk-main-luks` when disko names differ)
Fixed 2026-12-07: 10 ("lanzaboote never writes EFI variables")
Fixed 2026-12-07: 11 ("Before" has the backup and off-disk GitHub key bullet)
Fixed 2026-12-07: 12 (step 2 names the substituter and GitHub host-key prompts and the local lanzaboote build)
Fixed 2026-12-07: 13 (line and `lib` deleted, spec bullet updated; `check.sh` "GRUB and systemd-boot off" still PASS)
Fixed 2026-12-07: 14 (resolved by 2: the guard refuses the switch itself, so CLAUDE.md needs no caveat)

After the fixes: `check.sh` 14 × PASS; `drvs.sh` vs 9c914fc and vs the pre-fix branch — only deadConvertible's toplevel changed; `nix flake check` passed; `nix fmt -- --check .` clean; toplevel built.

## Skipped

- tests and naming lenses (user picked Focused 5).
- Nothing on hardware: ISO boot, disko on the NVMe, Setup Mode enrollment, TPM + PIN, firmware behaviour, the guard's pass case inside `nixos-install` (read from nixos-enter.sh, not run).
