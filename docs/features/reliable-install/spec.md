# Reliable install: spec

## Problem

Reinstalling deadConvertible from `docs/install-from-iso.md` fails in two ways:

1. **Too many manual steps on the stock ISO.** By hand you:
   - set the keyboard layout;
   - connect to Wi-Fi;
   - start an ssh-agent and add the GitHub key from a second stick;
   - clone the repo;
   - run the script.

   All of it is typed under the ISO's `us` layout, and GitHub's host-key prompt and the substituter prompt add more chances for a mistake.
2. **The screen is black on first boot.** The disk passphrase prompt is invisible. Typed blind it works, and the laptop reboots, which is expected (lanzaboote generates the keys, then reboots). The next boot is black again, and the user stopped there. This was installed from main with `hardening.nix` already disabled. An earlier install worked: GRUB, no LUKS, and the same `linuxPackages_latest` with amdgpu in the initrd.

Cause of 2 (inferred, not run on the laptop): `amdgpu` loads in the systemd initrd (`boot.initrd.kernelModules = [amdgpu btrfs dm_mod]`, measured). nixos-hardware `common-gpu-amd` turns on `hardware.amdgpu.initrd.enable` by default. The driver takes over the display before `systemd-ask-password` draws the prompt, and the panel stays dark until stage 2. The old install never waited in the initrd, so it never showed this.

## Goals

- **G1 One stick, one command.** On deadPc, `nix run .#make-stick -- <device> <GitHub key file>`:
  1. builds the installer image;
  2. writes it to the USB stick;
  3. adds a **secrets partition** holding the key and a Wi-Fi profile (SSID and password are asked for).

  On the target laptop, the stick joins Wi-Fi by itself. One command installs a host: `install-host <host>`. It shows the commit of GitHub's `main` it will install and waits for Enter. It also copies the Wi-Fi profile onto the installed (encrypted) disk, so the laptop is online after its first login (plan review round 2).
- **G2 The stick fits the hardware.** It runs `linuxPackages_latest`, the kernel the installed laptop runs, with ZFS off so that kernel builds. Console keymap is `de`. GitHub's ed25519 host key is pinned. Flakes are enabled and `accept-flake-config` is on, so neither the GitHub trust prompt nor the substituter prompt appears, for the user or for root during `nixos-install`. No sshd runs.
- **G3 Secrets stay out of the Nix store.** The image is built without `vars`, `nix-private`, the key or the Wi-Fi password. Those exist only on the secrets partition (copied there from deadPc's files and prompts), in the running stick's `/etc`, and on the laptop's encrypted disk (the Wi-Fi profile by `install-host`, the key by a guide step); never in the Nix store or the repo. The key is the user's existing passphrase-free GitHub key (user's choice, 2026-12-09). A lost stick leaks it and the Wi-Fi password until both are rotated, and the guide says so. The disk passphrase and the user passwords are still typed at install.
- **G4 The passphrase prompt is visible.** deadConvertible loads amdgpu after unlock (`hardware.amdgpu.initrd.enable = false`), so the initrd draws through the firmware framebuffer (simpledrm).
- **G5 A safe way in, during the install period.**
  - deadConvertible's boot menu gets a second entry: specialisation `safe-display`, which adds `nomodeset` and turns greetd off, so tty1 is a plain text login.
  - When the normal entry is black, that entry reaches the login, where `journalctl --list-boots` and `journalctl -b <boot>` show what went wrong. Use it from boot 3 on: boots 1 and 2 reboot by themselves for the Secure Boot key setup.
  - TPM+PIN unlock still works there, because PCR 7 measures the Secure Boot state, not the kernel command line (inferred).
  - The entry doubles each `nos` evaluation (inferred), so it is removed once the laptop boots fine. That is a follow-up, not part of this run (user, 2026-12-09).
- **G6 The guide says what each boot looks like.** `docs/install-from-iso.md` uses the stick. For each of the three Secure Boot boots it says what appears and what to do when the screen is black.

## Non-goals

- deadPc: no disko, lanzaboote or install changes now. It follows later with the same stick (user, 2026-12-09).
- deadT3 and deadMon (Proxmox VMs), deadPi (SD image).
- nixos-anywhere, or SSH on the stick (user's choice).
- An unattended install: the disk passphrase and the passwords stay prompts.
- Re-enabling `hardening.nix`.

## Design

- **Installer image:** `flake/modules/installer.nix`, a flake module (revised in plan review round 1). It defines:
  - `nixosConfigurations.installer`, which is `lib.nixosSystem` with nixpkgs' `installer/cd-dvd/installation-cd-minimal-new-kernel-no-zfs.nix` and `installer/config.nix`, with no `vars`;
  - the x86_64-only packages `installer-iso` (its `system.build.image`) and `make-stick`.

  The installer is not a host: it has no `hosts/hosts.nix` entry. `installer/config.nix` sets:
  - keymap `de`;
  - GitHub's ed25519 known host;
  - `accept-flake-config`;
  - sshd off;
  - the secrets-partition mount;
  - `stick-wifi-profile`;
  - `install-host`.
- **Secrets partition:** label `STICK-SECRETS`, ext4, MBR partition 3. `make-stick` appends it with `sfdisk --append` after the image; the ISO's hybrid table is MBR-only for gdisk.
  - The image mounts it at `/stick-secrets` through `systemd.mounts`: read-only, by label, `nofail`, with a 15 s job timeout (`x-systemd.device-timeout` is ignored in unit files). `fileSystems` is overridden whole by the ISO module.
  - The oneshot `stick-wifi-profile` runs before `NetworkManager.service` and copies `wifi.nmconnection` to `/etc/NetworkManager/system-connections/` with mode 600.
  - Without the partition, the stick boots normally: `nmtui`, and a key path for `install-host`.
- **`make-stick <device> <key>`:** a package, run with `nix run .#make-stick -- …` on deadPc. Before writing anything it refuses unless:
  - the key is a passphrase-free private key (`ssh-keygen -y`), and a given Wi-Fi password is 8–63 characters;
  - the device is a whole disk with `RM=1` or `TRAN=usb`;
  - nothing on it is mounted;
  - no other device holds it (`holders` is empty);
  - the user types `yes` after `lsblk` shows it.

  It then holds `flock` on the device through the whole write and:
  1. writes the image with `dd`;
  2. appends partition 3;
  3. builds the filesystem with `mkfs.ext4 -d` from a staging folder in `/dev/shm`, holding the key and a keyfile written by `nmcli --offline` from the prompted SSID and password. An empty SSID means no keyfile.

  Nothing is written under the repo.
- **`install-host <host> [key]`:** a `writeShellApplication` on the stick. It:
  1. waits up to 60 s for the network, or says to run `nmtui`;
  2. starts an ssh-agent;
  3. adds the key (from the secrets partition, or the given path) through the system `sudo`;
  4. clones `git@github.com:deadmade/nix-configuration.git` into the home directory, or pulls when the clone exists;
  5. shows the commit and waits for Enter;
  6. runs `hosts/install.sh <host>` from that clone;
  7. copies the Wi-Fi profile to the installed system.

  Every check, wipe and install step stays in `install.sh`, unchanged. A clone of current main means a config change never needs a new stick.
- **Display:** `hosts/deadConvertible/config.nix` sets `hardware.amdgpu.initrd.enable = false`. Its `safe-display` specialisation sets `boot.kernelParams = ["nomodeset"]` and `services.greetd.enable = false`. lanzaboote signs specialisations as their own boot entries (verified: `nix/tests/lanzaboote/specialisation.nix` in the locked input).

## Seams

- Target host: resolved in `install-host`'s argument, then `hosts/install.sh`; never seen by the installer's config, `make-stick` or any host config.
- Stick secrets (GitHub key, Wi-Fi profile): resolved in `make-stick` (written), the image's partition mount and `install-host` (read; `install-host` also copies the Wi-Fi profile to the target's encrypted disk); never seen by the Nix store, the repo, `install.sh` or host configs.
- Disk passphrase and user passwords: resolved at the install prompts (disko, `passwd` in `install.sh`); never seen by the stick or the repo.
- Display fallback: resolved in `hosts/deadConvertible/config.nix`; never seen by the stick, `install.sh` or shared modules.

## Checks

- `docs/features/reliable-install/check.sh` prints one PASS/FAIL line per eval check, each prefixed with its goal:
  - G4: deadConvertible's initrd has no `amdgpu`;
  - G5: the `safe-display` entry has `nomodeset` and greetd off;
  - G2 and G3, for the installer:
    - kernel equal to deadConvertible's;
    - keymap `de`, sshd off, flakes on, `accept-flake-config`;
    - GitHub ed25519 key pinned;
    - `install-host` on PATH;
    - the `/stick-secrets` mount `ro`, `nofail`, 15 s job timeout;
    - the ISO's own mounts intact;
    - no `vars` among the installer's special args.
- `nix build .#installer-iso` succeeds. Its runtime closure contains no `nix-private` path.
- `make-stick` runs against `scsi_debug` disks (needs sudo):
  - it refuses a non-removable disk, a partition, a mounted disk, a disk held by device-mapper, a missing `yes`, a bad key and a short password;
  - on a removable disk, partition 3 is `STICK-SECRETS` holding the key and the keyfile, and the image bytes are unchanged outside the MBR table;
  - an empty SSID writes no keyfile.
- A VM test (`runNixOSTest`) of `installer/config.nix`:
  - with a `STICK-SECRETS` disk: the mount works, the profile is copied with mode 600, and `install-host` loads a real key through `sudo`;
  - without the disk: NetworkManager is up within 60 s, and the profile unit is skipped for an unmet condition.
- The drvPath of every other host is unchanged (`docs/features/refactor-nix-configuration/drvs.sh`).
- On the laptop (the user, after merge):
  - the stick joins Wi-Fi, `install-host deadConvertible` shows the commit and runs, and the installed laptop is online after its first login;
  - the passphrase prompt shows on boot 1;
  - the `safe-display` entry reaches a text login.

  This is the only proof of G4, and until it runs G4 stays a hypothesis.

## Pictures

Where it sits (file map; a prediction from the grounding):

```files
+ flake/modules/installer.nix  nixosConfigurations.installer and the installer-iso and make-stick packages
~ flake.nix  imports the new flake module
+ installer/config.nix  the installer image's module: keymap, known host, secrets mount, install-host
+ installer/make-stick.sh  writes the image and the secrets partition to a stick
~ hosts/deadConvertible/config.nix  amdgpu after unlock, safe-display specialisation
~ docs/install-from-iso.md  the stick path and what each boot looks like
~ docs/decisions.md  why the secrets partition and the initrd change
~ docs/architecture.md  the installer is not a host
~ CLAUDE.md  make-stick, the VM test, the installer is not a host
+ docs/features/reliable-install/check.sh  eval checks
+ docs/features/reliable-install/vm-test.nix  VM test of the installer config
+ docs/features/reliable-install/make-stick-test.sh  make-stick against scsi_debug disks
~ GLOSSARY.md  written in the grill: installer stick, secrets partition, safe-display entry
flake/modules/installer.nix uses installer/config.nix
flake/modules/installer.nix uses installer/make-stick.sh
```

The main flow, from deadPc to a booted laptop:

```mermaid
sequenceDiagram
  participant U as User
  participant P as deadPc
  participant S as Stick
  participant L as Laptop
  U->>P: nix run .#make-stick -- /dev/sdX key (SSID, password)
  P->>S: image + STICK-SECRETS partition 3
  U->>L: boot the stick
  L->>L: Wi-Fi profile from the partition, install-host deadConvertible
  L->>L: clone, install.sh: disko, nixos-install, passwd
  L->>U: boot 1 shows the passphrase prompt (amdgpu after unlock)
```

The failure case, the screen still black on a boot (inferred fallback):

```mermaid
flowchart TD
  A[Boot menu] --> B{Normal entry shows prompt?}
  B -->|yes| C[Type passphrase, continue the 3 boots]
  B -->|no, black| D[Reboot, pick safe-display entry]
  D --> E[Text login from boot 3 on, journalctl --list-boots]
  E --> F[Report the log; fix in config]
```
