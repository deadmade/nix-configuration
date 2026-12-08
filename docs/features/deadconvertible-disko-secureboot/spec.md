# deadConvertible: disko, LUKS2, TPM2+PIN and Secure Boot — spec

## Why

The owner reinstalls deadConvertible and wants to use the reinstall to try a declarative, encrypted disk and Secure Boot, then reuse the same steps for other hosts. The laptop goes to conventions; the threat model is "essentially all of the things" (theft, tampering while away, hostile networks). Network and OS hardening is a separate run (thread "deadConvertible hardening", branch `deadconvertible-hardening`); this run covers the disk, boot chain and install.

## Goals

1. **Declarative disk.** deadConvertible's disk layout is a disko config in the flake: a 2 GiB ESP (vfat, `/boot`) and one LUKS2 partition over the rest, holding btrfs with subvolumes for `/`, `/home`, `/nix` and `/swap` (an 8 GiB swapfile). No hibernation.
2. **Encryption with TPM2 + PIN.** The LUKS2 volume has a passphrase (set at install, kept as recovery) and, after Secure Boot is on, a TPM2 key slot bound to PCR 7 with a PIN. At boot the initrd asks for the PIN; the passphrase works when the TPM refuses.
3. **Secure Boot with own keys.** deadConvertible boots through lanzaboote instead of GRUB. Keys are generated on the laptop on first boot and enrolled in the firmware by lanzaboote's automatic provisioning; the owner's firmware steps are an admin password and Setup Mode before install, then enabling Secure Boot once the keys are enrolled, deleting the stale GRUB entry and locking the boot order.
4. **Runbook install.** A runbook in `docs/` takes a stock NixOS ISO to a provisioned laptop: load the GitHub SSH key, clone, run disko from the flake (destroy, format, mount), `nixos-install --flake .#deadConvertible`, three boots for key provisioning, enroll TPM2+PIN, run Home Manager. The same steps work for any host that gets a `disko.nix` and imports the Secure Boot module.
5. **No regression elsewhere.** deadPc, deadPi, deadMon and deadT3 build to the same drvPaths as before (`docs/features/refactor-nix-configuration/drvs.sh`).

## Non-goals

- An autonomous or custom installer ISO (rejected: I1, see flow.md **Options**).
- Hibernation, impermanence (wiped root), measured boot / pcrlock.
- Network, kernel and service hardening (the hardening run).
- Changing deadPc's GRUB setup.

## Design

- **Inputs.** `disko` and `lanzaboote` become flake inputs that follow `nixpkgs`; lanzaboote pinned to the `v1.2.0` tag. Both go only into deadConvertible's `inputs` list in `hosts/hosts.nix`.
- **Disk config.** `hosts/deadConvertible/disko.nix`, imported from the host config together with `inputs.disko.nixosModules.disko`. Device `/dev/nvme0n1`. btrfs mount options `compress=zstd` and `noatime`; swapfile on `/swap` (`nodatacow` via disko's swap subvolume). LUKS settings: `allowDiscards = true` (trade-off: leaks which blocks are used; accepted for SSD lifetime) and `crypttabExtraOpts = ["tpm2-device=auto"]` so the initrd tries the TPM slot.
- **hardware-configuration.nix** loses its `fileSystems` and `swapDevices` (disko generates them) and keeps the kernel module lists.
- **Secure Boot module.** `modules/nixos/core/lanzaboote-bootloader.nix`: lanzaboote enabled with `pkiBundle = "/var/lib/sbctl"`, `autoGenerateKeys` and `autoEnrollKeys` (with `autoReboot`) on, Microsoft keys enrolled alongside the own keys (so firmware option ROMs keep loading; PCR 7 keeps a Microsoft-signed boot path from unlocking the disk, though it can still show a fake prompt), `configurationLimit = 10`, `sbctl` installed. deadConvertible imports it and drops `core.grub2-bootloader`.
- **TPM2.** The initrd and systemd TPM2 support is on by default on 26.11 (`boot.initrd.systemd.tpm2.enable`), so nothing is enabled for it; `security.tpm2.enable` stays off (plan review S5); the TPM enrollment itself is a runbook command after Secure Boot is enforced (PCR 7 is only meaningful then).
- **Runbook.** `docs/install-from-iso.md`, linked from `docs/README.md`: the steps above, plus setting a firmware admin password, locking the boot order after provisioning (lanzaboote creates no firmware boot entry; the stale GRUB entry is deleted), confirming the disk is `/dev/nvme0n1` with `lsblk` before wiping, and the TPM re-enrollment commands for after a firmware update or new keys. CLAUDE.md's "Read before editing" gets a line for secure boot / disko / lanzaboote → `#disk-encryption-and-secure-boot`.
- **Decisions.** `docs/decisions.md` gets a `## Disk encryption and Secure Boot` section (anchor `#disk-encryption-and-secure-boot`): why lanzaboote and auto-provisioning, PCR 7 + PIN, Microsoft keys choice, and the trap that lanzaboote's v1.2.0-tag docs lag master.

## Seams

- Disk layout: resolved in `hosts/deadConvertible/disko.nix`; never seen by `modules/nixos/*` or other hosts.
- Secure Boot: resolved in `modules/nixos/core/lanzaboote-bootloader.nix`, imported per host; never seen by `core.grub2-bootloader`, deadPc, deadPi, deadMon or deadT3.
- TPM2 unlock: resolved in the disko LUKS settings (`crypttabExtraOpts`) plus the runbook's enrollment; never seen by the Secure Boot module.
- Secrets (LUKS passphrase, TPM PIN, Secure Boot keys): resolved on the laptop at install and first boot; never in this repo, the Nix store or nix-private.

## Checks

- `nix build .#nixosConfigurations.deadConvertible.config.system.build.toplevel` succeeds.
- A PASS/FAIL eval script (like `docs/features/deadpi-hardening/check.sh`) for the config facts: lanzaboote on, systemd-boot and GRUB off, `/` on `/dev/mapper/<name>` btrfs, crypttab carries `tpm2-device=auto`, swapfile present, no `fileSystems` left from hardware-configuration.
- Other hosts' drvPaths unchanged (`drvs.sh`).
- Where it works on deadPc: disko's VM (`system.build.vmWithDisko`) boots the layout and asks for the passphrase. Secure Boot and TPM are not checked on deadPc; the first real check is the install on the laptop.

## Settled in the grill (2026-12-07)

- Microsoft keys enrolled: yes. ESP 2 GiB with `configurationLimit = 10`: yes. Swapfile 8 GiB: yes.
- `system.stateVersion` stays `24.11` (the owner declined moving it to 26.11); `home.stateVersion` is shared and stays too.
- Runbook in `docs/install-from-iso.md`: yes. Firmware admin password + boot-order lock and the `lsblk` disk check in the runbook: yes. Device `/dev/nvme0n1`, not by-id (by-id carries the serial).

## Pictures

File map (a prediction from the grounding):

```files
~ flake.nix  disko and lanzaboote inputs, following nixpkgs
~ flake.lock  locks the two new inputs
~ hosts/hosts.nix  allows disko and lanzaboote for deadConvertible only
+ hosts/deadConvertible/disko.nix  ESP + LUKS2 + btrfs subvolumes + swapfile, crypttab tpm2-device=auto
~ hosts/deadConvertible/config.nix  imports disko and core.lanzaboote-bootloader, drops core.grub2-bootloader
~ hosts/deadConvertible/hardware-configuration.nix  loses fileSystems and swapDevices
+ modules/nixos/core/lanzaboote-bootloader.nix  lanzaboote with auto key generation and enrollment
+ docs/install-from-iso.md  the install runbook
~ docs/README.md  links the runbook
~ docs/decisions.md  Disk encryption and Secure Boot section
~ CLAUDE.md  read-before-editing line for secure boot / disko / lanzaboote
hosts/deadConvertible/config.nix uses hosts/deadConvertible/disko.nix
hosts/deadConvertible/config.nix uses modules/nixos/core/lanzaboote-bootloader.nix
```

Where it sits: only deadConvertible changes; deadPc keeps GRUB.

```mermaid
flowchart LR
  hostsnix[hosts.nix allowlist] --> conv[deadConvertible config]
  conv --> disko[disko.nix layout]
  conv --> sb[core.lanzaboote-bootloader]
  sb --> lanza[lanzaboote input]
  disko --> diskoin[disko input]
  pc[deadPc config] --> grub[core.grub2-bootloader]
  conv -. drops .-> grub
```

Install and first boots (the owner's steps in the runbook):

```mermaid
sequenceDiagram
  participant O as Owner
  participant F as Firmware
  participant I as Stock ISO
  participant L as Laptop system
  O->>F: firmware password, Setup Mode
  O->>I: load SSH key, clone, run the locked destroyFormatMount (sets passphrase)
  O->>I: nixos-install --flake .#deadConvertible
  I->>L: first boot (unsigned): passphrase, keys generated, auto reboot
  L->>F: second boot: systemd-boot enrolls own + Microsoft keys, reboots, third boot normal
  O->>L: check keys enrolled and Secure Boot enforced, lock boot order, systemd-cryptenroll TPM2 PCR 7 + PIN
  O->>L: clone again, nh home switch . (Home Manager)
```

Unlock at every later boot, with its failure case:

```mermaid
flowchart LR
  boot[initrd starts] --> pin[ask TPM PIN]
  pin --> tpm{PCR 7 matches?}
  tpm -->|yes| open[LUKS opens]
  tpm -->|no: SB off, keys changed, firmware update| pass[ask passphrase]
  pass --> open
```

## Changed in plan review round 1 (2026-12-07, the owner accepted all)

- `security.tpm2.enable` dropped (the TPM2 bullet above); this reopened Gate 1 for that item.
- Names: module `core.lanzaboote-bootloader`, runbook `docs/install-from-iso.md`, decisions section `## Disk encryption and Secure Boot`.
- Runbook: boot order locked after provisioning; provisioning takes three boots; Setup-Mode check before enabling Secure Boot; TPM enrollment only once Secure Boot is enforced.
