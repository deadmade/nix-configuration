# deadConvertible disko + LUKS2 + TPM2/PIN + Secure Boot Implementation Plan

<!-- glance -->
```
Plan: deadConvertible disko + LUKS2 + TPM2/PIN + Secure Boot · 4 tasks · ~305 lines · 16 files
 1  [1 Eval check and drvPath …]
 2  [2 Encrypted btrfs layout … ←1]
 3  [3 Lanzaboote bootloader ←2]
 4  [4 Install runbook and dec… ←3]

#  does                                                          files  adds                            size
1  Adds a script that prints one PASS/FAIL line per required f…  1      `docs/features/deadconvertibl…  ~45
2  Adds the disko input for deadConvertible and declares its d…  6      flake input `disko`; `hosts/d…  ~75
3  Adds lanzaboote for deadConvertible through a new `core.lan…  5      flake input `lanzaboote`; `mo…  ~35
4  Writes the step-by-step runbook from a stock ISO to an enfo…  4      `docs/install-from-iso.md`      ~150
```
<!-- /glance -->

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** deadConvertible's config describes an encrypted btrfs disk (disko), boots through lanzaboote with self-provisioned Secure Boot keys, tries TPM2 unlock in the initrd, and a runbook takes a stock NixOS ISO to that state.

**Architecture:** Two new flake inputs (disko, lanzaboote) allowed only for deadConvertible. The disk layout lives in the host folder; the lanzaboote bootloader is a registry module that replaces `core.grub2-bootloader` on hosts that import it. Nothing changes for other hosts. Verification is eval-based (a PASS/FAIL script), builds of the toplevel, the disko script and the disko VM, and the drvPath comparison for the other hosts; the real boot is the owner's install.

**Tech Stack:** NixOS 26.11 flake (flake-parts), disko (master, `inputs.nixpkgs.follows`), lanzaboote `v1.2.0` (`inputs.nixpkgs.follows`), systemd initrd (always on in 26.11), systemd-cryptenroll.

**Spec:** [spec.md](spec.md)

## Global Constraints

- Disk layout: resolved in `hosts/deadConvertible/disko.nix`; never seen by `modules/nixos/*` or other hosts.
- Secure Boot: resolved in `modules/nixos/core/lanzaboote-bootloader.nix`, imported per host; never seen by `core.grub2-bootloader`, deadPc, deadPi, deadMon or deadT3.
- TPM2 unlock: resolved in the disko LUKS settings (`crypttabExtraOpts`) plus the runbook's enrollment; never seen by the lanzaboote bootloader module.
- Secrets (LUKS passphrase, TPM PIN, Secure Boot keys): resolved on the laptop at install and first boot; never in this repo, the Nix store or nix-private.
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- No stack pack applies (Nix; `references/stack-packs.md` has none).
- Values from the spec: ESP `2G`, type `EF00`, vfat on `/boot`; LUKS2 partition `100%`, mapper name `crypted`; btrfs subvolumes `/root`→`/`, `/home`→`/home`, `/nix`→`/nix`, `/swap`→`/.swapvol` with an `8G` swapfile; mount options `compress=zstd`, `noatime`; LUKS `settings.allowDiscards = true`, `settings.crypttabExtraOpts = ["tpm2-device=auto"]`; device `/dev/nvme0n1`; lanzaboote `pkiBundle = "/var/lib/sbctl"`, `configurationLimit = 10`, `autoGenerateKeys.enable`, `autoEnrollKeys.enable`, `autoEnrollKeys.autoReboot`, Microsoft keys left at their default (`includeMicrosoftKeys = true`); `security.tpm2.enable` not set; `system.stateVersion` stays `"24.11"`.
- CLAUDE.md private-data rule: no disk serials, IPs, hostnames under the owner's domains or homelab topology in code, docs or commits. `/dev/nvme0n1` and disko's `by-partlabel` names are fine.
- A file a task creates is visible to flake evaluation only once git tracks it: run `git add -N -- <file>` right after creating it.
- The build runs in its own worktree cut from HEAD (main has unrelated uncommitted work, including `flake.lock`, `CLAUDE.md`, `docs/decisions.md`). Run `direnv allow` (or `nix develop`) there once before the first commit, or the pre-commit hook fails on the missing `.pre-commit-config.yaml`. The drvPath baseline is the base commit's: Task 1 writes its SHA on its line under **Tasks** in flow.md (the run folder moves into the worktree), so it can be regenerated.
- Other hosts' toplevel and home drvPaths stay unchanged (`docs/features/refactor-nix-configuration/drvs.sh`). Expected changes: deadConvertible's toplevel, and the `nixosModules` line (gains `core.lanzaboote-bootloader`).
- Formatting: `alejandra`; no restating comments (CLAUDE.md **Comments**).
- Never switch, reboot or ssh to a host; eval and build only. This machine is deadPc.
- Commits: one Conventional-Commit sentence, no co-author lines; stage with `git add -- <paths>`.

## Review Focus

1. **Switching the current laptop install to this config.** The running laptop still has the old ext4 disk; a `nos` there before the reinstall would boot into `/dev/mapper/crypted` that doesn't exist. Expected: the runbook and `docs/decisions.md` say this config is install-only until the reinstall. Pinned in Task 4.
2. **Setup Mode did not take, or the TPM refuses later.** Expected: the runbook checks enrollment before Secure Boot is enabled and gives the recovery; a refused TPM falls back to the passphrase and the runbook gives the re-enroll commands. Pinned in Task 4; runtime behaviour is not testable on deadPc.
3. **Wrong disk.** Expected: the runbook makes the owner confirm `/dev/nvme0n1` with `lsblk` before the destroy-format-mount script. Pinned in Task 4.
4. **ESP filling up or not recognised.** Expected: a 2 GiB `EF00` ESP with generations capped at 10. Pinned by Task 1's check lines.
5. **Old hardware-configuration mounts left behind.** Expected: no `fileSystems` or `swapDevices` entry points at a `/dev/disk/by-uuid/` device. Pinned by Task 1's check line.

## Test seams

- `docs/features/deadconvertible-disko-secureboot/check.sh` (PASS/FAIL over `nix eval` of deadConvertible's config): catches a wrong layout value, a missing crypttab option, GRUB or systemd-boot still on, lanzaboote settings drifting, leftover UUID mounts. Misses anything at runtime (initrd prompts, firmware enrollment, TPM).
- `nix build .#nixosConfigurations.deadConvertible.config.system.build.toplevel`: catches module conflicts, lanzaboote/lzbt or disko failing to build against nixos-26.11. Misses the boot itself.
- `docs/features/refactor-nix-configuration/drvs.sh`: catches any change leaking into other hosts. Misses nothing relevant to deadConvertible.
- `nix build .#nixosConfigurations.deadConvertible.config.system.build.destroyFormatMount`: catches a disko layout that doesn't generate the script the runbook runs. Misses whether it runs on real hardware.
- `.#nixosConfigurations.deadConvertible.config.system.build.vmWithDisko` (built, then booted headless where it can be scripted): catches a layout, LUKS or initrd mount that doesn't come up. Misses Secure Boot, the TPM and the real firmware.

---

### Task 1: Eval check and drvPath baseline

**Does:** Adds a script that prints one PASS/FAIL line per required fact of deadConvertible's evaluated config, and records today's drvPaths to compare against later.
**Depends on:** none
**Adds:** `docs/features/deadconvertible-disko-secureboot/check.sh`
**Size:** ~45

**Files:**
- Create: `docs/features/deadconvertible-disko-secureboot/check.sh`

**Interfaces:**
- Produces: `bash docs/features/deadconvertible-disko-secureboot/check.sh .` — prints `PASS <name>` / `FAIL <name>` lines, exits 1 on any FAIL. Shape copied from `docs/features/deadpi-hardening/check.sh` (one `nix eval --raw .#nixosConfigurations.deadConvertible.config --apply '<expr>'`).

- [ ] **Step 1: Record the baseline.** `git rev-parse HEAD`, then `bash docs/features/refactor-nix-configuration/drvs.sh . > <scratchpad>/drvs-before.txt`; write the SHA on the task's line under **Tasks** in flow.md. Expected: every line has a value, none starts with `FAIL`.
- [ ] **Step 2: Write `check.sh`** and run `git add -N -- docs/features/deadconvertible-disko-secureboot/check.sh`. Every lookup on an attribute that does not exist yet uses `or` so the script prints FAIL instead of an eval error. Line names start with a word, never a number. Lines (`c` is the config):
  - `disk is /dev/nvme0n1`: `c.disko.devices.disk.main.device == "/dev/nvme0n1"`
  - `ESP is a 2G EF00 vfat partition on /boot`: partition `ESP` has `size == "2G"`, `type == "EF00"`, content `format == "vfat"`, `mountpoint == "/boot"`
  - `root is btrfs subvol /root on /dev/mapper/crypted`: `c.fileSystems."/".device == "/dev/mapper/crypted"`, `fsType == "btrfs"`, options contain `subvol=/root`, `compress=zstd`, `noatime`
  - `home and nix are btrfs subvolumes`: same shape for `/home` (`subvol=/home`) and `/nix` (`subvol=/nix`)
  - `swapfile of 8G inside the LUKS volume`: `c.disko.devices.disk.main.content.partitions.luks.content.content.subvolumes."/swap".swap.swapfile.size == "8G"` and `c.swapDevices` has an entry under `/.swapvol/`
  - `LUKS allows discards and tries the TPM`: `c.boot.initrd.luks.devices.crypted.allowDiscards` and `elem "tpm2-device=auto" c.boot.initrd.luks.devices.crypted.crypttabExtraOpts`
  - `initrd TPM2 support on`: `c.boot.initrd.systemd.tpm2.enable`
  - `lanzaboote on with own keys auto-provisioned`: `c.boot.lanzaboote.enable`, `pkiBundle == "/var/lib/sbctl"`, `autoGenerateKeys.enable`, `autoEnrollKeys.enable`, `autoEnrollKeys.autoReboot`, `autoEnrollKeys.includeMicrosoftKeys`
  - `ESP keeps 10 generations`: `c.boot.lanzaboote.configurationLimit == 10`
  - `GRUB and systemd-boot off`: `!c.boot.loader.grub.enable && !c.boot.loader.systemd-boot.enable`
  - `sbctl installed`: some `c.environment.systemPackages` entry has `pname == "sbctl"`
  - `no by-uuid mounts left from hardware-configuration`: no `c.fileSystems` device and no `c.swapDevices` device starts with `/dev/disk/by-uuid/`
  - `stateVersion is 24.11`: `c.system.stateVersion == "24.11"`
- [ ] **Step 3: Run it red.** `bash docs/features/deadconvertible-disko-secureboot/check.sh .` Expected: exit 1; `stateVersion is 24.11` and `initrd TPM2 support on` PASS; every disko, lanzaboote, GRUB and by-uuid line FAILs; no eval error.
- [ ] **Step 4: Commit.** `git add -- docs/features/deadconvertible-disko-secureboot/check.sh` and commit `test(deadConvertible): add an eval check for the disko and Secure Boot config.`

### Task 2: Encrypted btrfs layout with disko

**Does:** Adds the disko input for deadConvertible and declares its disk: a 2 GiB ESP and a LUKS2 volume holding btrfs subvolumes and an 8 GiB swapfile, with the TPM tried at unlock; the old UUID mounts go away.
**Depends on:** Task 1
**Adds:** flake input `disko`; `hosts/deadConvertible/disko.nix`
**Size:** ~75

**Files:**
- Modify: `flake.nix`
- Modify: `flake.lock`
- Modify: `hosts/hosts.nix`
- Create: `hosts/deadConvertible/disko.nix`
- Modify: `hosts/deadConvertible/config.nix`
- Modify: `hosts/deadConvertible/hardware-configuration.nix`

```files
~ flake.nix  disko input following nixpkgs
~ hosts/hosts.nix  "disko" in deadConvertible's inputs
+ hosts/deadConvertible/disko.nix  disko.devices.disk.main
~ hosts/deadConvertible/config.nix  imports inputs.disko.nixosModules.disko and ./disko.nix
~ hosts/deadConvertible/hardware-configuration.nix  drops fileSystems and swapDevices
hosts/deadConvertible/config.nix uses hosts/deadConvertible/disko.nix
```

**Interfaces:**
- Consumes: Task 1's `check.sh`.
- Produces: `config.disko.devices.disk.main`, LUKS mapper `crypted`, LUKS device `/dev/disk/by-partlabel/disk-main-luks`, `config.system.build.destroyFormatMount` (Task 4's runbook names all four).

- [ ] **Step 1: Add the input.** In `flake.nix`, `disko = { url = "github:nix-community/disko"; inputs.nixpkgs.follows = "nixpkgs"; };`, next to the other `nix-community` inputs. Add `"disko"` to deadConvertible's `inputs` list in `hosts/hosts.nix`. Run `nix flake lock`. Expected: `jq '[.nodes[].locked.rev] | unique'` over the old and new `flake.lock` shows the set of locked revs only grows (by disko's).
- [ ] **Step 2: Write `hosts/deadConvertible/disko.nix`** after disko's `example/luks-btrfs-subvolumes.nix`, with the Global Constraints values: no `keyFile`, `passwordFile` or `additionalKeyFiles` (disko then asks for the passphrase interactively at format time); `settings = { allowDiscards = true; crypttabExtraOpts = ["tpm2-device=auto"]; };`; ESP `type = "EF00"`, `mountOptions = ["umask=0077"]`; btrfs `extraArgs = ["-f"]`. Then `git add -N -- hosts/deadConvertible/disko.nix`.
- [ ] **Step 3: Wire it.** In `hosts/deadConvertible/config.nix` import `inputs.disko.nixosModules.disko` and `./disko.nix`. In `hardware-configuration.nix` delete the `fileSystems."/"`, `fileSystems."/boot"` and `swapDevices` blocks; keep the rest.
- [ ] **Step 4: Run the check.** `bash docs/features/deadconvertible-disko-secureboot/check.sh .` Expected: the disk, ESP, root, home/nix, swapfile, LUKS, initrd TPM2, by-uuid and stateVersion lines PASS; lanzaboote, ESP generations, GRUB/systemd-boot and sbctl lines still FAIL.
- [ ] **Step 5: Build the runbook's script.** `test -x "$(nix build --no-link --print-out-paths .#nixosConfigurations.deadConvertible.config.system.build.destroyFormatMount)/bin/disko-destroy-format-mount"`. Expected: exit 0.
- [ ] **Step 6: Commit.** `git add -- flake.nix flake.lock hosts/hosts.nix hosts/deadConvertible/disko.nix hosts/deadConvertible/config.nix hosts/deadConvertible/hardware-configuration.nix`, commit `feat(deadConvertible): declare an encrypted btrfs disk layout with disko.`

### Task 3: Lanzaboote bootloader

**Does:** Adds lanzaboote for deadConvertible through a new `core.lanzaboote-bootloader` module that generates and enrolls its own keys on first boot, replaces GRUB on this host, and rehearses the disk layout in disko's VM.
**Depends on:** Task 2
**Adds:** flake input `lanzaboote`; `modules/nixos/core/lanzaboote-bootloader.nix` (registry name `outputs.nixosModules.core.lanzaboote-bootloader`)
**Size:** ~35

**Files:**
- Modify: `flake.nix`
- Modify: `flake.lock`
- Modify: `hosts/hosts.nix`
- Create: `modules/nixos/core/lanzaboote-bootloader.nix`
- Modify: `hosts/deadConvertible/config.nix`

```files
~ flake.nix  lanzaboote input pinned to v1.2.0, following nixpkgs
~ hosts/hosts.nix  "lanzaboote" in deadConvertible's inputs
+ modules/nixos/core/lanzaboote-bootloader.nix  lanzaboote with auto key generation and enrollment
~ hosts/deadConvertible/config.nix  imports core.lanzaboote-bootloader instead of core.grub2-bootloader
hosts/deadConvertible/config.nix uses modules/nixos/core/lanzaboote-bootloader.nix
```

**Interfaces:**
- Consumes: Task 2's host wiring.
- Produces: `outputs.nixosModules.core.lanzaboote-bootloader` (reads `inputs.lanzaboote`; a host importing it must allow that input).

- [ ] **Step 1: Add the input.** `lanzaboote = { url = "github:nix-community/lanzaboote/v1.2.0"; inputs.nixpkgs.follows = "nixpkgs"; };` in `flake.nix`; `"lanzaboote"` in deadConvertible's `inputs` in `hosts/hosts.nix`; `nix flake lock`. Expected: the set of locked revs only grows (lanzaboote and its crane, rust-overlay, pre-commit and flake-compat); existing node names may be renumbered, which is fine.
- [ ] **Step 2: Write `modules/nixos/core/lanzaboote-bootloader.nix`.** Imports `inputs.lanzaboote.nixosModules.lanzaboote`; sets `boot.loader.systemd-boot.enable = lib.mkForce false;`, `boot.lanzaboote` with the Global Constraints values (leave `includeMicrosoftKeys` at its default), and `environment.systemPackages = [pkgs.sbctl];`. No new options. Then `git add -N -- modules/nixos/core/lanzaboote-bootloader.nix`.
- [ ] **Step 3: Wire it.** In `hosts/deadConvertible/config.nix` replace `outputs.nixosModules.core.grub2-bootloader` with `outputs.nixosModules.core.lanzaboote-bootloader`.
- [ ] **Step 4: Run the check.** Expected: every line PASS, exit 0.
- [ ] **Step 5: Build and compare.** `nix build --no-link .#nixosConfigurations.deadConvertible.config.system.build.toplevel`. Expected: builds (lzbt and the stub compile locally). Then `bash docs/features/refactor-nix-configuration/drvs.sh . > <scratchpad>/drvs-after.txt; diff <scratchpad>/drvs-before.txt <scratchpad>/drvs-after.txt`. Expected: only the `deadConvertible` and `nixosModules` lines differ.
- [ ] **Step 6: Rehearse the layout in disko's VM.** `nix build --no-link --print-out-paths .#nixosConfigurations.deadConvertible.config.system.build.vmWithDisko`. Expected: builds. Then boot it headless with a timeout, driving the serial console (e.g. `expect`) to type disko's test-mode passphrase at the LUKS prompt and wait for a login prompt. Expected: the initrd opens `crypted`, mounts the btrfs subvolumes and reaches login. If the boot cannot be scripted (no passphrase prompt on the serial console, no KVM), stop the attempt, record `vmWithDisko boot: not checked (<reason>)` under **Skipped** in flow.md, and go on; the build result still stands.
- [ ] **Step 7: Commit.** `git add -- flake.nix flake.lock hosts/hosts.nix modules/nixos/core/lanzaboote-bootloader.nix hosts/deadConvertible/config.nix`, commit `feat(deadConvertible): boot through lanzaboote with self-provisioned Secure Boot keys.`

### Task 4: Install runbook and decision record

**Does:** Writes the step-by-step runbook from a stock ISO to an enforced Secure Boot laptop with TPM2+PIN, and records why and the traps in the repo's docs.
**Depends on:** Task 3
**Adds:** `docs/install-from-iso.md`
**Size:** ~150

**Files:**
- Create: `docs/install-from-iso.md`
- Modify: `docs/README.md`
- Modify: `docs/decisions.md`
- Modify: `CLAUDE.md`

**Interfaces:**
- Consumes: mapper `crypted`, LUKS device `/dev/disk/by-partlabel/disk-main-luks`, `system.build.destroyFormatMount` (Task 2), `core.lanzaboote-bootloader` (Task 3).

- [ ] **Step 1: Write `docs/install-from-iso.md`** and `git add -N` it. Sections, in order, each with the exact commands:
  1. *Before:* this config is install-only until the reinstall (never `nos` the old install onto it). Firmware: set an admin password; "Reset to Setup Mode" / clear the platform key (not "Clear All Keys"); Secure Boot off for the ISO.
  2. *Installer:* boot the stock NixOS ISO; network; start an agent and `ssh-add` the GitHub key; clone this repo and `cd` into it. Every `sudo` that evaluates the flake below uses `sudo --preserve-env=SSH_AUTH_SOCK` (plain `sudo` drops the agent and nix-private fails to fetch).
  3. *Disk:* `lsblk` — confirm the internal NVMe is `/dev/nvme0n1`; then `sudo "$(nix build --no-link --print-out-paths .#nixosConfigurations.deadConvertible.config.system.build.destroyFormatMount)/bin/disko-destroy-format-mount"` (the locked disko; the build evaluates as the user, so the agent is there). It asks to type `yes` before wiping (a second wrong-disk guard) and then for the LUKS passphrase.
  4. *Install:* `sudo --preserve-env=SSH_AUTH_SOCK nixos-install --flake .#deadConvertible` (asks for a root password); then `sudo nixos-enter --root /mnt -c "passwd deadmade"` (the config sets no user password); reboot.
  5. *Key provisioning, three boots:* boot 1 asks the passphrase, generates keys under `/var/lib/sbctl`, prepares enrollment and reboots by itself; boot 2 shows systemd-boot's enrollment warning (about 15 s), enrolls own + Microsoft keys and reboots; boot 3 is normal. Then `sbctl status`: if it still shows `Setup Mode: Enabled` (own keys not enrolled), do not enable Secure Boot — reset the firmware to Setup Mode again and reboot (the prepared key files are still on the ESP). Once enrolled, enable Secure Boot in the firmware if it is not on, and confirm `bootctl status` shows `Secure Boot: enabled (user)`.
  6. *Boot order:* lanzaboote creates no firmware boot entry, so the laptop boots the ESP's fallback `EFI/BOOT/BOOTX64.EFI`. Delete the stale GRUB entry (`efibootmgr` to list, `sudo efibootmgr -b <n> -B`), set the internal NVMe as the only boot target and lock the boot order.
  7. *TPM2 + PIN, only after step 5 shows Secure Boot enabled:* `sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes /dev/disk/by-partlabel/disk-main-luks`; reboot; expect a PIN prompt.
  8. *Home Manager:* `eval "$(ssh-agent)"` and `ssh-add` the key, clone the repo to `~/projects/nix-configuration` (where `programs.nh.flake` points), `cd` into it, `nh home switch .` (the `nhs` alias exists only after the first Home Manager run).
  9. *Later:* after a firmware update, new keys or Secure Boot off, the passphrase opens the disk; re-enroll with `sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes /dev/disk/by-partlabel/disk-main-luks`. Another host: give it a `disko.nix`, import `core.lanzaboote-bootloader` instead of `core.grub2-bootloader`, allow `disko` and `lanzaboote` in `hosts/hosts.nix`.
- [ ] **Step 2: Link and record.**
  - `docs/README.md`: one line linking `install-from-iso.md`.
  - `docs/decisions.md`: a `## Disk encryption and Secure Boot` section — lanzaboote with auto-provisioning (three boots); `core.lanzaboote-bootloader` replaces `core.grub2-bootloader` and creates no firmware boot entry; PCR 7 + PIN and why not bare `--tpm2-device=auto` (binds no PCRs) or pcrlock (experimental, max 4 generations); Microsoft keys kept for option ROMs; no `security.tpm2.enable` (initrd TPM2 is on by default); the v1.2.0-tag docs lag master; scripted initrd removed in 26.11 so no `boot.initrd.systemd.enable`; install-only until the reinstall. In `## Hosts`, the deadConvertible line names disko + lanzaboote.
  - `CLAUDE.md` "Read before editing": append at the end of the list `- disko / lanzaboote / secure boot / TPM unlock / install → \`#disk-encryption-and-secure-boot\`, \`docs/install-from-iso.md\``.
- [ ] **Step 3: Verify.** `rg -n 'by-uuid|by-id' docs/install-from-iso.md` prints nothing (no device serials); `bash docs/features/deadconvertible-disko-secureboot/check.sh .` still exits 0; `nix fmt` leaves no diff.
- [ ] **Step 4: Commit.** `git add -- docs/install-from-iso.md docs/README.md docs/decisions.md CLAUDE.md`, commit `docs: add the deadConvertible install runbook and the disk encryption and Secure Boot decisions.`

## Merging back

Main has unrelated uncommitted changes (among them `flake.lock`, `CLAUDE.md`, `docs/decisions.md`); git refuses a merge into those dirty files, so commit or stash main's work first. Before merging, run `drvs.sh` on main's tip; on a `flake.lock` conflict take main's version and rerun `nix flake lock`; keep both sides' lines in `CLAUDE.md` and `docs/decisions.md`; then rerun `check.sh` and `drvs.sh` on the merged result: against main's tip only the `deadConvertible` and `nixosModules` lines may differ.
