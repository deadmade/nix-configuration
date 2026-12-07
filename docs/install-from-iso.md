# Install from ISO (disko + LUKS2 + lanzaboote)

Runbook for a host whose disk is a disko config and whose bootloader is `core.lanzaboote-bootloader`: today only deadConvertible. It takes a stock NixOS ISO to an encrypted btrfs disk, Secure Boot with the host's own keys, and a TPM2 + PIN unlock. Why it is built this way: [`decisions.md#disk-encryption-and-secure-boot`](decisions.md#disk-encryption-and-secure-boot).

The steps below use deadConvertible; for another host replace `.#deadConvertible` and the disk path.

## 1. Before

- This config is install-only until the reinstall: never `nos` the old install onto it. Its root is `/dev/mapper/crypted`, which the old disk does not have.
- Firmware:
  - set an admin password;
  - put Secure Boot in Setup Mode ("Reset to Setup Mode" or clear the platform key; not "Clear All Keys", which also drops the revocation list);
  - turn Secure Boot off so the stock ISO boots.

## 2. Installer

Boot the stock NixOS ISO and get online (`nmtui` for Wi-Fi). Then:

```sh
eval "$(ssh-agent)"
ssh-add <path to the GitHub key>
git clone git@github.com:deadmade/nix-configuration.git
cd nix-configuration
```

Evaluating the flake fetches the private `nix-private` input over SSH. Every `sudo` below that evaluates the flake keeps the agent with `--preserve-env=SSH_AUTH_SOCK`; plain `sudo` drops it and the fetch fails.

## 3. Disk

Check that the internal NVMe is `/dev/nvme0n1` (the disko config names that path):

```sh
lsblk
```

Partition, encrypt, format and mount with the disko version the flake locks:

```sh
sudo "$(nix build --no-link --print-out-paths .#nixosConfigurations.deadConvertible.config.system.build.destroyFormatMount)/bin/disko-destroy-format-mount"
```

The build runs as you, so the agent is there. The script lists the disks it will wipe and asks you to type `yes`, then asks twice for the LUKS passphrase. That passphrase is the recovery key: keep it.

## 4. Install

```sh
sudo --preserve-env=SSH_AUTH_SOCK nixos-install --flake .#deadConvertible
sudo nixos-enter --root /mnt -c "passwd deadmade"
reboot
```

`nixos-install` asks for a root password. The config sets no password for `deadmade`, so `passwd` sets one. Remove the USB stick when the laptop powers off.

## 5. Secure Boot keys (three boots)

1. **Boot 1:** enter the passphrase. lanzaboote generates the keys under `/var/lib/sbctl`, prepares their enrollment on the ESP, re-signs the boot files and reboots by itself.
2. **Boot 2:** systemd-boot shows an enrollment warning (about 15 s), enrolls your keys and Microsoft's into the firmware, and reboots.
3. **Boot 3:** a normal boot. Log in and check:

```sh
sbctl status
```

- `Setup Mode: Enabled` means the keys were **not** enrolled. Do not turn Secure Boot on: put the firmware back into Setup Mode and reboot. The prepared key files are still on the ESP, so systemd-boot enrolls them on that boot.
- Once the keys are enrolled, turn Secure Boot on in the firmware if it is not on, boot, and confirm:

```sh
bootctl status   # Secure Boot: enabled (user)
```

## 6. Boot order

lanzaboote creates no firmware boot entry: the laptop boots the ESP's fallback `EFI/BOOT/BOOTX64.EFI`. Remove the stale GRUB entry from the old install, then make the internal NVMe the only boot target in the firmware and lock the boot order:

```sh
efibootmgr                 # list entries
sudo efibootmgr -b <n> -B  # delete the old GRUB entry
```

## 7. TPM2 + PIN

Only once step 5 shows `Secure Boot: enabled (user)`: PCR 7 records the Secure Boot state, so a slot enrolled before that never matches later.

```sh
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes /dev/disk/by-partlabel/disk-main-luks
reboot
```

The next boot asks for the PIN instead of the passphrase.

## 8. Home Manager

The ISO's clone is gone and the `nhs` alias only exists after the first Home Manager run:

```sh
eval "$(ssh-agent)"
ssh-add <path to the GitHub key>
git clone git@github.com:deadmade/nix-configuration.git ~/projects/nix-configuration
cd ~/projects/nix-configuration
nh home switch .
```

`~/projects/nix-configuration` is where `programs.nh.flake` points.

## Later

- **The TPM refuses** after a firmware update, new keys, or Secure Boot turned off: the initrd falls back to the passphrase. Once Secure Boot is back to `enabled (user)`, re-enroll:

  ```sh
  sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes /dev/disk/by-partlabel/disk-main-luks
  ```

- **Another host:** give it a `hosts/<host>/disko.nix`, import `inputs.disko.nixosModules.disko` and `outputs.nixosModules.core.lanzaboote-bootloader` (instead of `core.grub2-bootloader`), drop `fileSystems` and `swapDevices` from its `hardware-configuration.nix`, and add `disko` and `lanzaboote` to its `inputs` in `hosts/hosts.nix`.
