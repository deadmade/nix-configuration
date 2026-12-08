# deadConvertible hardening: spec

## Intent

The owner carries deadConvertible (AMD convertible laptop, Hyprland) to conventions and hotels. Threat model, in the owner's words: "essentially all of the things": theft, tampering while it is left alone, and hostile venue or hotel networks, including attackers within radio range. Use there is light: writing, a browser, and coding sessions through t3code. **Only Tailscale has to keep working** (outbound). One configuration everywhere, with no relaxed boot entry.

## Goals

1. **Nothing listens on any network.** No inbound port on Wi-Fi, Ethernet or `tailscale0`; no ping reply.
2. **Not trackable across networks.** A different Wi-Fi MAC per network (`stable-ssid`), a random Ethernet MAC; no hostname and no machine-wide DHCPv6 DUID sent (final review).
3. **Lookups private.** DNS goes only over TLS, with DNSSEC, to Quad9; venue DNS servers are not used except through the documented escape (review 2026-12-08); nobody on the venue network reads or forges it. Precondition: the tailnet has no "override local DNS" nameserver (owner, 2026-12-07: off), since that would give `tailscale0` a plaintext catch-all route.
4. **Radios and buses reduced.** Bluetooth off (service and kernel modules); Thunderbolt/FireWire modules disabled; IOMMU strict.
5. **Kernel and userland attack surface reduced** through nix-mineral wherever it has an option.
6. **Unattended means locked.** Short idle lock; lid close and idle suspend lock first.
7. **Least privilege for the owner account.** No Nix trust that skips sudo's password; root account locked.
8. **Firmware fixes arrive** (fwupd).
9. **Checkable.** A PASS/FAIL eval script proves each goal on the built config; each line is proven to bite.

## Non-goals

- Disk layout, LUKS, TPM/passphrase unlock, Secure Boot (lanzaboote), installer image: the parallel run `deadconvertible-disko-secureboot` owns them.
- **USB, deferred to a follow-up run** (owner, 2026-12-07: "lets do the usb things later"): USBGuard, the kernel-module load lock (`nix-mineral.kernel-modules.load = false`) and the final Thunderbolt decision. They need a hardware inventory from the laptop (`lsusb`, `lsusb -t`, `lsmod`, `lspci -nnk`, removable flags, Thunderbolt devices).
- deadPc, deadPi, deadMon, deadT3: unchanged; every other host's toplevel and home drvPath stays identical.
- Anything run on the laptop itself: this machine evaluates and builds only.

## Anti-goals

- A config that leaves the owner without keyboard, touchscreen, pen or Wi-Fi on first boot.
- A change to a shared module that moves deadPc's build.
- A relaxed path anyone can pick at the boot menu.
- A boot that stops in emergency mode: with root locked there is no emergency shell, so every mount added by hand is `nofail` (nix-mineral's default binds at `preset = "default"` are new to this repo: deadPc runs the compatibility preset, whose `/var/lib` exec bind is the in-repo precedent for a nested exec bind).
- Silent dependence on the other run.

## Approaches

- **Lite (hand-picked minimum):** close ports, sshd/Bluetooth/podman/VMs off, random MAC, drop trust, lock on lid. Not picked: the owner asked for drastic.
- **B (all hand-picked NixOS options):** Lite plus USBGuard, DNS-over-TLS, ~40 hand-kept sysctls and boot parameters. Not picked: the kernel layer is maintained upstream by nix-mineral.
- **A+B, picked by the owner (2026-12-07):** "use nix-mineral for most of the hardening where it has the options, rest we do it."
- Not viable: nixpkgs `profiles/hardened` and `linux_hardened` (removed in 26.05).

Sources: [prior-art.md](prior-art.md).

## Design

### Seams

- Laptop hardening policy: resolved in `hosts/deadConvertible/hardening.nix`; never seen by shared modules under `modules/`, by `modules/nixos/core/nix-mineral.nix`, or by any other host.
- nix-mineral on the laptop: resolved in `hosts/deadConvertible/hardening.nix`, which imports `inputs.nix-mineral.nixosModules.nix-mineral` itself; never seen by `modules/nixos/core/nix-mineral.nix` (stays deadPc's, unchanged).
- Removal of laptop features (Bluetooth, sshd, wayvnc, Miracast/mDNS ports, podman, VMs): resolved in `hosts/deadConvertible/config.nix` by dropping imports and lines; never seen by the shared modules themselves.
- Laptop session settings (idle times, Librewolf remote debugging): resolved in `hosts/deadConvertible/home.nix`; never seen by the shared Home Manager modules.

### Pictures

Where the policy sits: only deadConvertible's host files change; the shared modules and deadPc stay as they are.

```mermaid
flowchart LR
  hosts["hosts/hosts.nix (input allowlist)"] --> cfg["deadConvertible/config.nix"]
  cfg --> hard["deadConvertible/hardening.nix (new)"]
  hard --> nm["nix-mineral upstream module"]
  cfg --> shared["shared modules (unchanged)"]
  pc["deadPc/config.nix (unchanged)"] --> shared
  pc --> nmpc["core/nix-mineral.nix (unchanged)"]
  nmpc --> nm
```

Inbound traffic after the change. tailscaled's own chain is hooked first in INPUT, so the firewall cannot close `tailscale0`; shields-up does it inside tailscaled.

```mermaid
flowchart TD
  pkt["inbound packet"] --> ts{"ts-input: from tailscale0?"}
  ts -->|yes| shields["tailscaled shields-up: refuse"]
  ts -->|no| fw{"NixOS firewall: port allowed?"}
  fw -->|"none allowed"| drop["drop; ping ignored by kernel sysctls"]
```

```files
~ hosts/hosts.nix  nix-mineral added to deadConvertible's inputs
~ hosts/deadConvertible/config.nix  imports hardening.nix; drops bluetooth, wayvnc, podman, vm, Miracast ports, sshd; enable32Bit false
~ hosts/deadConvertible/home.nix  shorter idle times; lock screen on eDP-1; Librewolf remote debugging off
+ hosts/deadConvertible/hardening.nix  nix-mineral settings plus the hand-picked controls
~ docs/decisions.md  why each nix-mineral relaxation and laptop-only control
+ docs/features/deadconvertible-hardening/check.sh  PASS/FAIL eval per goal
~ docs/features/deadconvertible-laptop/check.sh  drops the sshd and wayvnc lines the removals make false
~ docs/features/session-environment/findings.sh  F2 skips only deadConvertible's DOCKER_HOST test (podman gone)
~ docs/features/low-severity-cleanup/check.sh  F4e tolerates a missing Bluetooth General section
~ CLAUDE.md  read-before-editing pointer and nix-mineral host note
hosts/deadConvertible/config.nix uses hosts/deadConvertible/hardening.nix
```

### Files

`hosts/hosts.nix`: add `"nix-mineral"` to deadConvertible's `inputs`, after `"noctalia"` as in deadPc.

`hosts/deadConvertible/config.nix` (small edits; the other run also edits this file):
- import `./hardening.nix`, last in the import list (merges cleanly with the other run's `./disko.nix`);
- drop imports `desktop.bluetooth`, `desktop.wayvnc`, `virtualization.podman`, `virtualization.vm`;
- drop the Miracast/mDNS port lines, the `services.openssh` block and its `authorizedKeys` line;
- set `hardware.graphics.enable32Bit = false` (no 32-bit userland under `ia32_emulation=0`; nixos-hardware's `common-gpu-amd` sets it `mkDefault true`, so removing the line is not enough).

`hosts/deadConvertible/home.nix`: idle lock 120 s, screen-off 150 s, lock-and-suspend 600 s; Librewolf `devtools.debugger.remote-enabled = false`.

`hosts/deadConvertible/hardening.nix` (new):

**nix-mineral half.**
- `enable = true`, `preset = "default"` (not `maximum`: it sets the deprecated `secure-chrony`, which warns on every eval, and `warn-panic`).
- From `maximum`, set one by one: `settings.system.proc-mem-force = "never"`, `settings.kernel.sysrq = "sak"`, `kernel-modules.disable.bluetooth-related = true`, `kernel-modules.disable.intelme-related = true`, `extras.system.lock-root = true` (plus an activation step that locks root on every switch: with `users.mutableUsers = true` NixOS keeps an existing root password, `update-users-groups.pl`), `extras.system.minimize-swapping = true`. Not `extras.network.tcp-window-scaling = false`: nix-mineral says it "may also harm network performance when at high latencies", which is hotel Wi-Fi and VPNs (owner, plan review round 2).
- Defaults kept on purpose (strict): `system.yama` (`restricted`), `extras.kernel.warn-panic` (off), `network.random-mac` (Ethernet; Wi-Fi is set to `stable-ssid` by hand, below), `kernel.busmaster-bit` (`efi=disable_early_pci_dma`; recovery is the previous generation in GRUB's menu), `network.icmp.ignore-all` (the kernel ignores IPv4 and IPv6 echo requests; the NixOS firewall accepts ICMPv6 echo regardless of `allowPing`, and `ts-input` accepts `tailscale0`), `misc.nix-wheel`, `misc.dnssec`, `kernel.strict-iommu`, `kernel.amd-iommu-force-isolation`, `kernel.cpu-mitigations` (SMT off), `kernel.slab-debug`, `system.multilib = false`, `kernel-modules.disable.thunderbolt-related` and the other default-on combos, `etc.harden-bluetooth`.
- Relaxed, each with its reason in `docs/decisions.md`: `settings.kernel.oops-panic = false` and `settings.debug.panic-reboot = false` (a panic or reboot loses the owner's writing; nix-mineral's compatibility preset also turns `oops-panic` off); `settings.etc.harden-gitconfig = false` (`core.symlinks = false` flattens symlinks on `git clone`, as on deadPc). `/proc` hidepid is not set at `preset = "default"`, so nothing to relax.
- Filesystems: default `noexec` bind mounts on `/home`, `/tmp`, `/var` and the rest stay. Four executable bind mounts are added (owner, 2026-12-07), each `exec`, `nosuid`, `nodev`, `nofail`: `/home/deadmade/projects`, `/home/deadmade/.t3` (T3 Code's worktrees, projects and downloaded tools), `/home/deadmade/.claude` (Claude Code plugin servers and plugin binaries) and `/home/deadmade/.local/share/zed` (Zed language servers). systemd creates a missing mount point root-owned (systemd.mount(5) `Where=`, `DirectoryMode=`), so `systemd.tmpfiles.rules` `d` entries give these folders and their parents to deadmade on every boot, with mode `:0755` (applied only on creation, so existing modes stay). Measured: nix-mineral's `filesystems.normal` accepts these and renders `["bind","exec","nodev","nofail","nosuid"]`. That the kernel honours `exec` on a bind nested under a `noexec` bind is inferred; the first boot on the laptop shows it.
- An eval-time assertion fails the build when any `bind` entry in `fileSystems` has a device other than its own mount point: the other run's btrfs `/home` subvolume collides with nix-mineral's `/home` bind (simulated), and the assertion makes that fail at `nos`, not at boot.

**Hand-picked half** (no nix-mineral option exists):
- Firewall: enabled, `trustedInterfaces = ["lo"]`, `allowPing = false`; `allowedTCPPorts` and `allowedUDPPorts` forced empty with `lib.mkForce []` (this drops `desktop.vpn`'s 51820/udp, which the WireGuard client does not need for its outbound tunnel [inferred]).
- Tailscale: `services.tailscale.extraSetFlags = ["--shields-up"]`. tailscaled's `ts-input` chain accepts everything on `tailscale0` before the NixOS firewall (verified: tailscale v1.104.7 `util/linuxfw/iptables_runner.go`, `addBase4`), so only shields-up closes it.
- DNS: `services.resolved` on, DNS-over-TLS strict to Quad9 (with its TLS name), DNSSEC on (nix-mineral default), LLMNR and multicast DNS off, NetworkManager `dns = "none"` and `systemd-resolved = false` so no venue DNS servers or search domains reach resolved (review 2026-12-08: a DHCP/RA search domain such as `com` would out-route `~.`), Tailscale's MagicDNS still answered (tailscaled sets DoT and DNSSEC off on its own link, `net/dns/resolved.go`). The documented escape `sudo resolvectl dns <iface> <venue DNS from nmcli device show <iface>>; sudo resolvectl dnsovertls <iface> no; sudo resolvectl dnssec <iface> no; sudo resolvectl domain <iface> '~.'` (the last part adds the link as a catch-all next to Quad9, so its plaintext server is asked in parallel and the first answer wins; unverified, test at the first portal) covers captive portals, networks that block port 853 and a reset clock; `sudo resolvectl revert <iface>` undoes it.
- Bluetooth: `hardware.bluetooth.enable = lib.mkForce false` only if something still enables it after the import is dropped.
- Wi-Fi MAC: `networking.networkmanager.wifi.macAddress = "stable-ssid"` (owner, plan review: a `random` MAC means a new portal login on every reconnect).
- Nix: `nix.settings.trusted-users = lib.mkForce ["root"]`; `nix.settings.substituters` and `trusted-public-keys` are read from `flake.nix` `nixConfig` (`import` of the file), since an untrusted user's flake `extra-substituters` are ignored.
- fwupd: `services.fwupd.enable = lib.mkForce true` (the shared `desktop/packages.nix` sets it false).
- Lock: lid close suspends by systemd default; `services.logind.settings.Login.HandleLidSwitchDocked = "suspend"` so it also suspends with a second display or dock (default `ignore`); noctalia locks before suspend (verified in its source during grounding).
- Lock screen: the laptop sets noctalia `lockscreen.monitors = ["eDP-1"]`, so a docked monitor named `DP-3` cannot make the built-in screen non-interactive.

Not done: hardened malloc (nix-mineral: "testing purposes only"), Xwayland off (little gain, unknown breakage).

### Consequences the owner accepted

- No `./script` from `/home` outside the four executable folders; `bash script` works. `/tmp` and `/var` (including `/var/lib`) stay `noexec` (`go test` and tools that run binaries from `/tmp` fail). Moves and hard links into, out of or between the exec folders cross a mount (EXDEV): tools fall back to copying or fail.
- No ptrace (debuggers, `strace`) until reboot into another generation.
- No emergency root shell; recovery is the previous generation at the boot menu.
- Captive portals, port-853 blocks and a reset clock need the escape command; `resolvectl revert` undoes it.
- Taildrop to the laptop and any inbound tailnet connection are refused.

### Dependencies on the other run (named, not built)

- Kernel lockdown and signed modules: need Secure Boot plus a lockdown-enabled kernel; nix-mineral's `lockdown`/`only-signed-modules` are no-ops on the NixOS kernel.
- Hibernation vs `nohibernate` (`security.protectKernelImage`): needs the swap decision.
- nix-mineral `filesystems.normal` bind mounts: separate partitions or btrfs subvolumes for `/home`, `/tmp` or `/var` require disabling the matching bind mount (`nix-mineral.filesystems.normal."/home".options.bind = false` or `.enable = false`); the assertion fails the build until whichever run merges second does it.
- `af_alg`/`algif_*` are among nix-mineral's default module disables; whether the disko run's cryptsetup needs them in the booted system is unchecked.
- Root password: the reinstall should use `nixos-install --no-root-passwd`; the activation step locks root either way. deadmade's password must be set before the first reboot (`nixos-enter --root /mnt -c 'passwd deadmade'`), or no one can log in (final review).
- GRUB editor/password: adds little once the disk is encrypted; nix-mineral's bootloader-editor lock covers systemd-boot only.
- S3 suspend keeps keys in RAM (cold-boot risk): only meaningful with disk encryption.

### Follow-up (USB run)

Inventory from the laptop, then USBGuard rules pinned to device IDs and ports for the built-in devices, `kernel-modules.load = false` with the preload list, and keep-or-enable Thunderbolt (nix-mineral warns that without its modules, suspend may draw abnormal power on laptops that have it).

### Verification

- `docs/features/deadconvertible-hardening/check.sh`: PASS/FAIL lines from `nix eval` on `nixosConfigurations.deadConvertible.config` and `homeConfigurations."deadmade@deadConvertible".config`, one or more per goal, plus the bind-mount layout line. Each line is proven to bite with `extendModules` and a mutation that undoes its control.
- `docs/features/refactor-nix-configuration/drvs.sh` before and after: every host except deadConvertible unchanged.
- `nix build` of deadConvertible's toplevel and home activation package succeeds.
- Runtime behaviour on the laptop (Wi-Fi with a per-network MAC, DNS-over-TLS and the portal escape, suspend locking, executable project folders) is untested here; the owner's first boot shows it, with the previous generation selectable.

## Left to the builder

The layout inside `hardening.nix`; the check script's structure (copy `docs/features/deadconvertible-laptop/check.sh`); the wording of `docs/decisions.md` entries.
