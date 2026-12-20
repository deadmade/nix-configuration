# Install from ISO (disko + LUKS2 + lanzaboote)

Runbook for a host whose disk is a disko config and whose bootloader is `core.lanzaboote-bootloader`: today only deadConvertible. It takes a USB installer stick (or a stock NixOS ISO) to an encrypted btrfs disk, Secure Boot with the host's own keys, and a TPM2 + PIN unlock. Why it is built this way: [`decisions.md#disk-encryption-and-secure-boot`](decisions.md#disk-encryption-and-secure-boot).

The steps below use deadConvertible; for another host pass its name to `install-host` (or `install.sh`) instead.

## 1. Before

- Do not `nos` the old install onto this config: its root is `/dev/mapper/crypted`, which the old disk does not have. The switch refuses with `disk-main-luks missing` before it changes anything.
- Copy off anything you still need: step 2 wipes the whole disk. The stick gets the GitHub key from deadPc, so the laptop needs no copy (a stock ISO needs the key on a separate USB stick).
- Firmware:
  - set an admin password;
  - put Secure Boot in Setup Mode ("Reset to Setup Mode" or clear the platform key; not "Clear All Keys", which also drops the revocation list);
  - turn Secure Boot off so the installer boots.

## 2. Installer

The stick installs GitHub's `main`, not your working tree: merge and push first. `install-host` shows the commit it will install and waits for Enter.

On deadPc, write the stick (`/dev/sdX` is the USB stick; `make-stick` refuses anything that is not a removable or USB whole disk, and asks for `sudo` itself):

```sh
nix run .#make-stick -- /dev/sdX ~/.ssh/<key>
```

It asks you to type `yes` to erase the device, then for the Wi-Fi SSID (empty: no Wi-Fi profile) and password. The key must have no passphrase.

**The stick holds the GitHub key and the Wi-Fi password in plain text. If it is lost, rotate both:** remove the key from GitHub and change the Wi-Fi password.

Boot the stick on the laptop (Secure Boot off, Setup Mode as in step 1). If the stick's own screen is black, pick "Options" → "No modesetting" in its boot menu. Wi-Fi comes up from the stick. Then:

```sh
install-host deadConvertible
```

Type the LUKS passphrase and the passwords under the `de` layout: under the `us` layout a `z`, `y` or most symbols end up as different characters, and boot 1 rejects the passphrase. The stick's console is already `de`.

### Ventoy: an ISO with the secrets inside

`make-iso` builds the same installer with the key and the Wi-Fi profile inside, as an `.iso` to copy onto a Ventoy stick:

```sh
nix run .#make-iso -- ~/.ssh/<key> /run/media/$USER/Ventoy/nixos-installer.iso
```

It asks for the Wi-Fi SSID and password like `make-stick`, and returns only once the file is flushed to the stick; still eject before unplugging. A boot that ends in emergency mode with `Failed to mount /sysroot/nix/.ro-store` means the copy on the stick is incomplete: run `make-iso` again. Boot the ISO from Ventoy's menu and run `install-host deadConvertible` as above; Wi-Fi, the key and the profile copied to the new disk work the same. **The ISO file holds the key and the Wi-Fi password in plain text, and so does the Nix store on deadPc until the next `nix store gc`.** If the stick is lost, rotate both. For the key copy after install, mount the Ventoy stick's ISO (`sudo mount --mkdir -o ro,loop <iso> /mnt/iso`) and read the key from the `*-stick-secrets` folder inside its `nix-store.squashfs`, or bring the key on another stick.

### Without the secrets partition

The same stick without its `STICK-SECRETS` partition still boots and installs: get online with `nmtui` and pass the path of a key you brought on another USB stick, `install-host <host> <key path>`.

### On a stock ISO

Boot the stock NixOS ISO and get online (`nmtui` for Wi-Fi). Then:

```sh
sudo loadkeys de   # the installed initrd and console use de; on a graphical ISO set the desktop layout to de
eval "$(ssh-agent)"
ssh-add <path to the GitHub key>
git clone git@github.com:deadmade/nix-configuration.git
nix-configuration/hosts/install.sh deadConvertible
```

The `de` layout matters here too: under the ISO's default `us` layout the passphrase is typed wrong.

## 3. What `install-host` and `install.sh` do

`install-host` loads the stick's key into an agent, clones or updates `~/nix-configuration`, shows the commit and waits for Enter, then runs `hosts/install.sh <host>`. When that finishes it copies the stick's Wi-Fi profile (if it has one) to the new disk.

`install.sh` stops before touching the disk unless the agent holds a key and `bootctl status` shows `Secure Boot: disabled (setup)` (enrollment in step 4 only happens in Setup Mode). Then:

1. Prints `lsblk`: check that the internal NVMe is `/dev/nvme0n1` (the disko config names that path).
2. Runs the locked disko's `destroyFormatMount`. It lists the disks it will wipe and asks you to type `yes`, then twice for the LUKS passphrase. That passphrase is the recovery key: keep it.
3. Runs `nixos-install --flake`, which asks for a root password.
4. Asks for a password for each normal user (`deadmade`; the config sets none).
5. Copies the clone to `programs.nh.flake` (`~/projects/nix-configuration`) on the new disk.

The system it installs includes Home Manager; `home-manager-deadmade.service` activates it on first boot.

On the stick neither of two prompts appears: it accepts the flake's `nixConfig` and pins GitHub's host key. On a stock ISO, nix asks whether to accept the flake's `nixConfig` substituters (yes), and root's first SSH connection asks to trust GitHub's host key during `nixos-install` (compare it with GitHub's published fingerprints). lanzaboote's tools follow this flake's nixpkgs, so they are not in any cache and build on the ISO, which takes a few minutes. Evaluating the flake fetches `nix-private` over SSH, so the script keeps the agent for root with `--preserve-env=SSH_AUTH_SOCK`.

If it stops halfway, run it again: disko wipes and starts over.

Then `reboot`, and remove the USB stick when the laptop powers off.

## 4. Secure Boot keys (three boots)

1. **Boot 1:** the passphrase prompt, then an automatic reboot. After the passphrase, lanzaboote generates the keys under `/var/lib/sbctl`, prepares their enrollment on the ESP and re-signs the boot files.
2. **Boot 2:** systemd-boot's enrollment warning (about 15 s), then a reboot. It enrolls your keys and Microsoft's into the firmware. No warning means nothing was enrolled: the firmware was not in Setup Mode.
3. **Boot 3:** the passphrase prompt, then the login. A normal boot: turn Secure Boot on in the firmware if it is not on, and boot.

### GitHub key for `nos`

After the first login on the installed laptop (Wi-Fi is already set up if you gave `make-stick` an SSID), plug the stick back in (you removed it when the laptop powered off) and copy the key, so `nos` can fetch `nix-private`:

```sh
mkdir -p -m 700 ~/.ssh && sudo mount --mkdir -o ro LABEL=STICK-SECRETS /mnt/stick && sudo install -m600 -o "$USER" /mnt/stick/github-key ~/.ssh/id_ed25519 && sudo umount /mnt/stick
```

The key file is root-owned, and there is no pipe, so a failed read leaves no empty key.

### sops key for Tailscale

A new install has no `/var/lib/sops-nix/key.txt`, so it does not join the tailnet until its age key is placed there (nix-private README, "Keys") and `nos` ran.

### Screen black

- The passphrase prompt comes before `nomodeset` matters, so if it is dark on either entry, type the passphrase blind.
- Use `safe-display` only from boot 3 on: on boot 1 lanzaboote's key setup reboots any entry mid-login.
- Reboot, hold Space for the boot menu, pick `safe-display` and log in on the text console.
- Run `journalctl --list-boots`, then `journalctl -b <the failing boot> -p warning`.

Remove `specialisation.safe-display` from `hosts/deadConvertible/config.nix` once boots are fine, and the G5 lines from `docs/features/reliable-install/check.sh`.

## 5. TPM2 + PIN

```sh
enroll-tpm
reboot
```

`enroll-tpm` (from `core.lanzaboote-bootloader`) refuses unless the firmware's PK is this host's own `/var/lib/sbctl` key and `bootctl status` shows `Secure Boot: enabled (user)`. PCR 7 records the Secure Boot state, so a slot enrolled before that never matches later. It then asks for the passphrase and a PIN, and enrolls a TPM2 + PIN slot on PCR 7, replacing any older TPM2 slot. The next boot asks for the PIN instead of the passphrase.

- **"PK is not this host's key":** your keys were not enrolled (the factory keys never left). Do not turn Secure Boot on: put the firmware into Setup Mode and reboot. The prepared key files are still on the ESP, so systemd-boot enrolls them on that boot. `sbctl status` alone cannot tell, since it shows `Setup Mode: Disabled` both after a good enrollment and when the factory keys never left.

## 6. Boot order

lanzaboote creates no firmware boot entry: the laptop boots the ESP's fallback `EFI/BOOT/BOOTX64.EFI`. Remove the stale GRUB entry from the old install, then make the internal NVMe the only boot target in the firmware and lock the boot order:

```sh
nix shell nixpkgs#efibootmgr   # not installed on the system
efibootmgr                     # list entries
sudo efibootmgr -b <n> -B      # delete the old GRUB entry
```

## Later

- **No PIN prompt, or one that looks different,** after the laptop was out of your sight: treat it as tampered with and type neither PIN nor passphrase. A rewritten ESP can boot a Microsoft-signed loader that shows a fake prompt ([decisions](decisions.md#disk-encryption-and-secure-boot)). Check it from another boot medium first.
- **The TPM refuses** after a firmware update, new keys, or Secure Boot turned off: the initrd falls back to the passphrase. Once Secure Boot is back on, run `enroll-tpm` again; it checks that your own PK is still enrolled (the firmware enrolls whatever key files are on the ESP whenever it is in Setup Mode) and replaces the old TPM2 slot.
- **Another host:** give it a `hosts/<host>/disko.nix`, import `inputs.disko.nixosModules.disko` and `outputs.nixosModules.core.lanzaboote-bootloader` (instead of `core.grub2-bootloader`), drop `fileSystems` and `swapDevices` from its `hardware-configuration.nix`, and add `disko` and `lanzaboote` to its `inputs` in `hosts/hosts.nix`.
