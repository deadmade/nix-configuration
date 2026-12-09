# Prior art: reliable NixOS flake install

**Source check (2026-12-09, fresh agent):** [source] claims 9: confirmed 8 (two with qualifiers added below), not supported 1 (D "stage one has no private input", removed), couldn't open 0. Linked untagged claims: 25 checked, corrections folded in below. One [inferred] implication did not follow (C needs a custom ISO) and is rewritten.

**Gaps:** Web search was unavailable (no browser), so discovery used the GitHub API plus direct fetches; no blog survey. Issue threads were read through the GitHub API, not as HTML pages. clan's installer docs (redirected to an index) and EmergentMind's `nixos-installer/README.md` were not read, so neither is cited. I found no report of a stock-ISO black screen on a Ryzen convertible; the black-screen evidence is adjacent. Docs are current main/master (NixOS manual 27.05 unstable).

## Approaches

### A. Stock ISO, then a script on the machine (today)
`nixos-install --flake` after partitioning, per the [manual](https://nixos.org/manual/nixos/unstable/#sec-installation-manual-installing); [disko-install](https://github.com/nix-community/disko/blob/master/docs/disko-install.md) folds partition and install into one command.
- Good: no infrastructure [inferred].
- Costs: nixpkgs [builds only `iso_minimal` and `iso_graphical`](https://raw.githubusercontent.com/NixOS/nixpkgs/master/nixos/release.nix) (`new_kernel` appears only for SD images) [source], so the ISO kernel may predate the GPU [inferred].
- Bad fit: very new hardware; unattended runs [inferred].

### B. Custom ISO built from the flake
`config.system.build.images.iso`; [nixos-generators is retired into nixpkgs](https://github.com/nix-community/nixos-generators). [nixos-images installer](https://raw.githubusercontent.com/nix-community/nixos-images/main/nix/installer.nix) uses the newest ZFS-compatible kernel (`latest-zfs-kernel.nix`; may lag `linuxPackages_latest`), sets `boot.initrd.systemd.emergencyAccess`, and has a module that [puts serial and tty0 on the kernel command line](https://raw.githubusercontent.com/nix-community/nixos-images/main/nix/vga-primary-console.nix) (the cited `installer.nix` does not import it). [tcurdt's ISO](https://raw.githubusercontent.com/tcurdt/nixos-unattended-install-iso/main/iso.nix) bakes in the target toplevel and installs offline (`substituters ""`). EmergentMind's flake carries an `iso` host (read via API).
- Good: you pick kernel, console, SSH keys and tools [inferred].
- Costs: rebuild per nixpkgs bump [inferred]; Secure Boot [must be off](https://github.com/nix-community/nixos-images) for the nixos-images prebuilt ISO [source]; a self-built ISO is not covered by that page. The nixos-images ISO also runs sshd with a random root password and iwd for Wi-Fi [source].
- Bad fit: when the installed system, not the installer, fails to boot [inferred].

### C. nixos-anywhere from a second machine
Pushes the flake over SSH to any installer; [detects `VARIANT_ID=installer` and skips kexec](https://github.com/nix-community/nixos-anywhere/blob/main/docs/howtos/no-os.md). Used by nixos-images, EmergentMind.
- Good: [`--vm-test`, `--phases`, `--disko-mode mount`](https://github.com/nix-community/nixos-anywhere/blob/main/docs/reference.md) [source] (mount-to-repair is [disko-install's](https://github.com/nix-community/disko/blob/master/docs/disko-install.md)); `--build-on` defaults to auto (local when possible) [source], so the private input needs its key only on the driver [inferred].
- Costs: second machine [inferred]; kexec needs [1 GB RAM and Secure Boot off](https://github.com/nix-community/nixos-images) [source]; the manual warns [kexec "may not work correctly on some hardware"](https://nixos.org/manual/nixos/unstable/#sec-booting-via-kexec) [source], adding "In practice, this however is rarely the case".
- Bad fit: one laptop, no second machine [inferred].

### D. Two stages: minimal installer flake, then full flake
[EmergentMind](https://github.com/EmergentMind/nix-config/blob/dev/docs/installnotes.md) installs a lightweight flake with nixos-anywhere, then clones the full config on the host, because home-manager needs the source on the target.
- Good: a small flake to test tools without touching the full config ([source](https://github.com/EmergentMind/nix-config/blob/dev/docs/installnotes.md); a 2024 historical log).
- Costs: two builds and a host-key/sops bootstrap step [source].
- Bad fit: Home Manager is already a NixOS module here, so the stated reason does not apply [inferred].

## Constraints from the docs
- Hardware config: nixos-anywhere can run [`nixos-generate-config` or `nixos-facter`](https://github.com/nix-community/nixos-anywhere/blob/main/docs/quickstart.md); disko hosts need neither for filesystems.
- Secrets: [`--disk-encryption-keys`, `--extra-files`, `--copy-host-keys`](https://github.com/nix-community/nixos-anywhere/blob/main/docs/howtos/secrets.md); disko LUKS prompts unless a [key file is set](https://raw.githubusercontent.com/nix-community/disko/master/example/luks-btrfs-subvolumes.nix).
- Boot entries: disko-install [writes no NVRAM unless `--write-efi-boot-entries`](https://github.com/nix-community/disko/blob/master/docs/disko-install.md).
- Disk naming: disko's [examples use `/dev/disk/by-id`](https://raw.githubusercontent.com/nix-community/disko/master/docs/HowTo.md) and disko-install overrides the device with `--disk <name> <device>`. I found no source on NVMe renumbering.
- Secure Boot: lanzaboote keys are [generated at first boot, not by `nixos-install`](https://github.com/nix-community/lanzaboote/blob/master/docs/how-to-guides/automatically-generate-keys.md); [auto-provisioning enrolls on the next boot](https://github.com/nix-community/lanzaboote/blob/master/docs/explanation/automatic-provisioning.md) and needs [Setup Mode](https://github.com/nix-community/lanzaboote/blob/master/docs/getting-started/enable-secure-boot.md). [Remote deploys sign on the target](https://github.com/nix-community/lanzaboote/issues/488), one commenter ran lanzaboote on the first nixos-anywhere deploy only by generating keys in a custom installer between `--phases=disko` and `--phases=install,reboot`; the other disabled lanzaboote for the first install.

## Black screen: evidence
- Stock ISO menu already has [No modesetting, Disable display-manager, Rotate framebuffer (for convertibles) and a serial entry](https://raw.githubusercontent.com/NixOS/nixpkgs/master/nixos/modules/installer/cd-dvd/iso-image.nix). The manual: [serial is 115200n8, and SSH lets another machine continue](https://nixos.org/manual/nixos/unstable/#sec-installation-manual-installing).
- Graphical ISO reports: [Plasma6 ISO stuck on black for minutes](https://github.com/NixOS/nixpkgs/issues/363797). The minimal ISO has no X session [inferred].
- First boot, LUKS: [scripted initrd asks before Plymouth; systemd initrd routes it through Plymouth, yet intermittent no-prompt reports continue](https://github.com/NixOS/nixpkgs/issues/26722). A [Discourse thread](https://discourse.nixos.org/t/i-found-a-fix-for-plymouth-not-displaying-but-im-not-sure-who-to-tell/77247) proposes ordering Plymouth after module loading; a commenter (ElvishJerricco; no maintainer title shown) says simpledrm suffices and GPU drivers in initrd are unwise, and the `requires` variant broke module loading.
- Counter-view: [`hardware.amdgpu.initrd.enable`](https://raw.githubusercontent.com/NixOS/nixpkgs/master/nixos/modules/services/hardware/amdgpu.nix) exists, and [nixos-hardware enables it by default for AMD](https://raw.githubusercontent.com/NixOS/nixos-hardware/master/common/gpu/amd/default.nix).
- Kernel regression: [no output after selecting a generation with systemd-boot or lanzaboote and kernel 6.17](https://github.com/NixOS/nixpkgs/issues/449939) (some reporters had no LUKS or Secure Boot); older generations and a pinned 6.16 booted, and later nixpkgs bumps fixed it with no cause stated. Relevant to `linuxPackages_latest` [inferred].
- kexec and Secure Boot: [#143](https://github.com/nix-community/nixos-anywhere/issues/143) (`kexec_load` denied; `--kexec-syscall-auto` added, reporter still failed later) and [#264](https://github.com/nix-community/nixos-anywhere/issues/264) ("Key was rejected" on a machine without Secure Boot; fixed in the image).

## Implication [inferred]
The stock ISO already has nomodeset, serial and SSH, so a custom ISO (B) adds mainly a chosen kernel. C runs against the stock installer once `passwd` is set ([no-os.md](https://github.com/nix-community/nixos-anywhere/blob/main/docs/howtos/no-os.md)). Most black-screen evidence (LUKS prompt, 6.17 regression) concerns the installed system's boot, not the installer.
