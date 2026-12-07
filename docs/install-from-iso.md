# Install from ISO (disko + LUKS2 + lanzaboote)

Runbook for a host whose disk is a disko config and whose bootloader is `core.lanzaboote-bootloader`: today only deadConvertible. It takes a stock NixOS ISO to an encrypted btrfs disk, Secure Boot with the host's own keys, and a TPM2 + PIN unlock. Why it is built this way: [`decisions.md#disk-encryption-and-secure-boot`](decisions.md#disk-encryption-and-secure-boot).

The steps below use deadConvertible; for another host replace `deadConvertible` everywhere, and `disk-main-luks` (disko names it `disk-<disk>-<partition>`) if that host's `disko.nix` uses other names.

## 1. Before

- Do not `nos` the old install onto this config: its root is `/dev/mapper/crypted`, which the old disk does not have. The switch refuses with `disk-main-luks missing` before it changes anything.
- Copy off anything you still need: step 3 wipes the whole disk. Keep the GitHub SSH key off it too (a USB stick), since steps 2 and 8 need it.
- Firmware:
  - set an admin password;
  - put Secure Boot in Setup Mode ("Reset to Setup Mode" or clear the platform key; not "Clear All Keys", which also drops the revocation list);
  - turn Secure Boot off so the stock ISO boots.

## 2. Installer

Boot the stock NixOS ISO and get online (`nmtui` for Wi-Fi). Then:

```sh
sudo loadkeys de   # the installed initrd and console use de; on a graphical ISO set the desktop layout to de
eval "$(ssh-agent)"
ssh-add <path to the GitHub key>
git clone git@github.com:deadmade/nix-configuration.git
cd nix-configuration
```

Check that the firmware really is in Setup Mode; enrollment in step 5 only happens then:

```sh
bootctl status   # Secure Boot: disabled (setup)
```

Type the LUKS passphrase and the passwords below under the `de` layout: under the ISO's default `us` layout a `z`, `y` or most symbols end up as different characters, and boot 1 rejects the passphrase.

Evaluating the flake fetches the private `nix-private` input over SSH. Every `sudo` below that evaluates the flake keeps the agent with `--preserve-env=SSH_AUTH_SOCK`; plain `sudo` drops it and the fetch fails.

Expect two prompts the commands below do not show: nix asks whether to accept the flake's `nixConfig` substituters (yes), and root's first SSH connection asks to trust GitHub's host key during `nixos-install` (compare it with GitHub's published fingerprints). lanzaboote's tools follow this flake's nixpkgs, so they are not in any cache and build on the ISO, which takes a few minutes.

## 3. Disk

Check that the internal NVMe is `/dev/nvme0n1` (the disko config names that path):

```sh
lsblk
```

Partition, encrypt, format and mount with the disko version the flake locks:

```sh
sudo "$(nix --extra-experimental-features 'nix-command flakes' build --no-link --print-out-paths .#nixosConfigurations.deadConvertible.config.system.build.destroyFormatMount)/bin/disko-destroy-format-mount"
```

The stock ISO does not enable flakes, hence the flag (`nixos-install` adds it by itself). The build runs as you, so the agent is there. The script lists the disks it will wipe and asks you to type `yes`, then asks twice for the LUKS passphrase. That passphrase is the recovery key: keep it.

## 4. Install

```sh
sudo --preserve-env=SSH_AUTH_SOCK nixos-install --flake .#deadConvertible
sudo nixos-enter --root /mnt -c "passwd deadmade"
reboot
```

`nixos-install` asks for a root password. The config sets no password for `deadmade`, so `passwd` sets one. Remove the USB stick when the laptop powers off.

## 5. Secure Boot keys (three boots)

1. **Boot 1:** enter the passphrase. lanzaboote generates the keys under `/var/lib/sbctl`, prepares their enrollment on the ESP, re-signs the boot files and reboots by itself.
2. **Boot 2:** systemd-boot shows an enrollment warning (about 15 s), enrolls your keys and Microsoft's into the firmware, and reboots. No warning means nothing was enrolled: the firmware was not in Setup Mode.
3. **Boot 3:** a normal boot. Log in and check that your own keys are in the firmware:

```sh
sudo sbctl list-enrolled-keys
```

sbctl names your keys `Platform Key` (under PK), `Key Exchange Key` (KEK) and `Database Key` (db), listed next to Microsoft's.

- No `Platform Key` under PK (only the vendor's and Microsoft's keys, or none) means your keys were **not** enrolled; `sbctl status` alone cannot tell, since it shows `Setup Mode: Disabled` both after a good enrollment and when the factory keys never left. Do not turn Secure Boot on: put the firmware into Setup Mode and reboot. The prepared key files are still on the ESP, so systemd-boot enrolls them on that boot.
- Once your keys are listed, turn Secure Boot on in the firmware if it is not on, boot, and confirm:

```sh
bootctl status   # Secure Boot: enabled (user)
```

## 6. Boot order

lanzaboote creates no firmware boot entry: the laptop boots the ESP's fallback `EFI/BOOT/BOOTX64.EFI`. Remove the stale GRUB entry from the old install, then make the internal NVMe the only boot target in the firmware and lock the boot order:

```sh
nix shell nixpkgs#efibootmgr   # not installed on the system
efibootmgr                     # list entries
sudo efibootmgr -b <n> -B      # delete the old GRUB entry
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

- **No PIN prompt, or one that looks different,** after the laptop was out of your sight: treat it as tampered with and type neither PIN nor passphrase. A rewritten ESP can boot a Microsoft-signed loader that shows a fake prompt ([decisions](decisions.md#disk-encryption-and-secure-boot)). Check it from another boot medium first.
- **The TPM refuses** after a firmware update, new keys, or Secure Boot turned off: the initrd falls back to the passphrase. Once Secure Boot is back to `enabled (user)` and `sudo sbctl list-enrolled-keys` still shows your `Platform Key` (the firmware enrolls whatever key files are on the ESP whenever it is in Setup Mode), re-enroll:

  ```sh
  sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes /dev/disk/by-partlabel/disk-main-luks
  ```

- **Another host:** give it a `hosts/<host>/disko.nix`, import `inputs.disko.nixosModules.disko` and `outputs.nixosModules.core.lanzaboote-bootloader` (instead of `core.grub2-bootloader`), drop `fileSystems` and `swapDevices` from its `hardware-configuration.nix`, and add `disko` and `lanzaboote` to its `inputs` in `hosts/hosts.nix`.
