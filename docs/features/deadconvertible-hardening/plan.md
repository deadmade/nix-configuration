# deadConvertible hardening Implementation Plan

<!-- glance -->
```
Plan: deadConvertible hardening · 5 tasks · ~350 lines · 15 files
 1  [1 Check script, feature r…]
 2  [2 Hand-picked network, tr… ←1]
 3  [3 Session settings ←2]  [4 nix-mineral on the lapt… ←2]
 4  [5 Decisions, instructions… ←1,2,3,4]

#  does                                                          files  adds                            size
1  Creates the check script and removes the features the owner…  5      `docs/features/deadconvertibl…  ~70
2  Creates the laptop's hardening file with the controls nix-m…  3      `hosts/deadConvertible/harden…  ~90
3  Shortens the laptop's idle timers, turns off Librewolf remo…  2      nothing new                     ~25
4  Adds nix-mineral to the laptop's hardening file with the st…  3      `"nix-mineral"` in deadConver…  ~110
5  Records why each laptop control and relaxation exists, corr…  2      `## DeadConvertible hardening…  ~55
```
<!-- /glance -->

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Harden deadConvertible for travel (no inbound network surface, per-network MAC, private DNS, reduced kernel surface through nix-mineral, short idle lock, least privilege), touching only that host's files and the docs and scripts that describe it.

**Architecture:** A new host-local `hosts/deadConvertible/hardening.nix` holds the hand-picked controls and, in the last code task, imports nix-mineral's upstream module with the laptop's settings. `config.nix` drops the features the owner gave up; `home.nix` takes the session settings. A PASS/FAIL eval script proves every control.

**Tech Stack:** NixOS 26.11 modules, nix-mineral (pinned rev `be0ae2b`), Home Manager, bash + `nix eval`.

**Spec:** [spec.md](spec.md)

## Global Constraints

- Laptop hardening policy: resolved in `hosts/deadConvertible/hardening.nix`; never seen by shared modules under `modules/`, by `modules/nixos/core/nix-mineral.nix`, or by any other host.
- nix-mineral on the laptop: resolved in `hosts/deadConvertible/hardening.nix`, which imports `inputs.nix-mineral.nixosModules.nix-mineral` itself; never seen by `modules/nixos/core/nix-mineral.nix` (stays deadPc's, unchanged).
- Removal of laptop features (Bluetooth, sshd, wayvnc, Miracast/mDNS ports, podman, VMs): resolved in `hosts/deadConvertible/config.nix` by dropping imports and lines; never seen by the shared modules themselves.
- Laptop session settings (idle times, Librewolf remote debugging): resolved in `hosts/deadConvertible/home.nix`; never seen by the shared Home Manager modules.
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- Every host other than deadConvertible keeps its toplevel and home drvPath (`docs/features/refactor-nix-configuration/drvs.sh`); deadConvertible's own drvPaths change.
- Eval and build only on this machine: never `switch`, `boot`, reboot or ssh to a host.
- CLAUDE.md private-data rule: no home IPs, domains, hostnames or topology. Public resolver addresses (Quad9) and the username `deadmade` are fine.
- CLAUDE.md comment rule: no restating comments; durable why goes in `docs/decisions.md`.
- Commits: one Conventional-Commit sentence, scope `deadconvertible` (lowercase, as in this repo's log), no co-author lines, `git add -- <paths>` of the task's own files.
- Merge placement (the disko run edits the same files): `./hardening.nix` last in `config.nix`'s imports; `"nix-mineral"` right after `"noctalia"` in `hosts.nix`.
- Every mount added by hand is `nofail` (root is locked, so there is no emergency shell).
- Check labels use product casing (Nix, Tailscale, Podman, T3 Code, Librewolf) and a `G<n>` prefix for the spec goal they prove.
- Stack pack: none matches (Nix).

## Test seams

- `docs/features/deadconvertible-hardening/check.sh [repo]`: PASS/FAIL lines from `nix eval --raw … --apply` on `nixosConfigurations.deadConvertible.config` and `homeConfigurations."deadmade@deadConvertible".config`; exits 1 on any FAIL. Catches a control missing or undone in the evaluated config. Misses runtime behaviour on the laptop (mount flags as the kernel applies them, resolved on a real network, shields-up applied by tailscaled, noctalia locking, the root lock on the installed system).
- `docs/features/refactor-nix-configuration/drvs.sh [repo]`: one drvPath per host and home. Catches a shared-module change leaking into another host. Misses the laptop's own behaviour.
- The existing scripts `docs/features/deadconvertible-laptop/check.sh`, `docs/features/session-environment/findings.sh`, `docs/features/low-severity-cleanup/check.sh`: catch regressions of earlier runs' fixes. Miss this run's controls.
- `nix build` of deadConvertible's toplevel and home activation package: catches assertions (including the bind-mount one), build failures and option-type errors. Misses runtime.

A check line counts only once it is proven to bite: the same expression applied to `(nixosConfigurations.deadConvertible.extendModules { modules = [<mutation>]; }).config` prints FAIL (CLAUDE.md). Home Manager lines bite the same way through `homeConfigurations."deadmade@deadConvertible".extendModules` (measured to exist).

## Review Focus

1. A fresh `/home` (the disko reinstall) has no `~/projects`, `~/.t3`, `~/.claude`, `~/.local/share/zed`: systemd creates the mount points root-owned; the tmpfiles rules hand them to deadmade — check line in Task 4.
2. The disko run gives `/home` its own btrfs subvolume: nix-mineral's `/home` bind would mount over it — the assertion fails the build, and a check line proves it bites (Task 4).
3. `nos` on the laptop as an untrusted user: the flake's binary caches still apply — check line in Task 2.
4. DHCP DNS servers on a venue network: no plaintext query leaves because DNS-over-TLS is global and strict, and LLMNR/mDNS are off — check lines in Task 2 (runtime unverified).
5. A kernel warning or oops from amdgpu: no panic, no auto-reboot — "no panic parameters" line in Task 4.

---

### Task 1: Check script, feature removals and the earlier runs' scripts

**Does:** Creates the check script and removes the features the owner gave up, keeping the three earlier check scripts true.
**Depends on:** none
**Adds:** `docs/features/deadconvertible-hardening/check.sh`
**Size:** ~70

**Files:**
- Create: `docs/features/deadconvertible-hardening/check.sh`
- Modify: `hosts/deadConvertible/config.nix`
- Modify: `docs/features/deadconvertible-laptop/check.sh`
- Modify: `docs/features/session-environment/findings.sh`
- Modify: `docs/features/low-severity-cleanup/check.sh`

**Interfaces:**
- Produces: `check.sh`, shaped like `docs/features/deadpi-hardening/check.sh`, with two heredoc expressions `nixos` (`c: …`) and `home` (`h: …`), each a `concatStringsSep "\n" [ (ok "<label>" <cond>) … ]` list. Later tasks append lines. Every lookup of an attribute that only a control creates reads with `or` and a default that fails (`(sysctl."kernel.sysrq" or null) == "4"`, `(c.fileSystems."/home".options or [])`), so a missing control prints FAIL instead of aborting the eval. `lib` is not in scope inside `--apply`; use `builtins`.

- [ ] **Step 1: Baseline.** `bash docs/features/refactor-nix-configuration/drvs.sh . > <scratchpad>/drvs-before.txt`; also run the three existing scripts and record their output (expected all PASS).
- [ ] **Step 2: Write `check.sh` with failing lines** (NixOS list): `G1 sshd off` (`!c.services.openssh.enable`), `G4 Bluetooth off` (`!c.hardware.bluetooth.enable && !c.services.blueman.enable`), `G5 Podman off` (`!c.virtualisation.podman.enable`), `G5 no 32-bit graphics` (`!c.hardware.graphics.enable32Bit`). The `home` list may be empty but must evaluate.
- [ ] **Step 3: Run `check.sh`.** Expected: four FAIL.
- [ ] **Step 4: Edit `config.nix`.** Remove the imports `desktop.bluetooth`, `desktop.wayvnc`, `virtualization.podman`, `virtualization.vm`; the two `networking.firewall.allowed*Ports` lines; the `services.openssh` block; the `authorizedKeys` line and `vars` from the argument list. Change `graphics.enable32Bit = true` to `false` (nixos-hardware's `common-gpu-amd` sets it `mkDefault true`, so removing it leaves it on).
- [ ] **Step 5: Keep the earlier scripts true.** `deadconvertible-laptop/check.sh`: drop lines "1 ssh key-only" and "6 wayvnc only on tailscale0" (now false by design; `G1 sshd off` covers it), the now-unused `ssh` and `fw` bindings, and change the header's "(1-6)" to "(2-5)". `session-environment/findings.sh`: keep `deadConvertible` in the F2 loop but skip only its `DOCKER_HOST` test (its `pam/environment` test still applies). `low-severity-cleanup/check.sh` F4e: `!((c.hardware.bluetooth.settings.General or {}) ? Enable)`.
- [ ] **Step 6: Run `check.sh` and the three scripts.** Expected: all PASS.
- [ ] **Step 7: Prove the four lines bite** (`services.openssh.enable = true`, `hardware.bluetooth.enable = true`, `virtualisation.podman.enable = true`, `hardware.graphics.enable32Bit = lib.mkForce true`): each FAIL.
- [ ] **Step 8: Commit** `git add -- hosts/deadConvertible/config.nix docs/features/deadconvertible-hardening/check.sh docs/features/deadconvertible-laptop/check.sh docs/features/session-environment/findings.sh docs/features/low-severity-cleanup/check.sh`, message `feat(deadconvertible): drop Bluetooth, sshd, wayvnc, Podman, VMs, 32-bit graphics and the Miracast and mDNS ports.`

### Task 2: Hand-picked network, trust, firmware and lid controls

**Does:** Creates the laptop's hardening file with the controls nix-mineral has no option for: closed firewall, Tailscale shields-up, strict DNS-over-TLS, per-network Wi-Fi MAC, Nix trust with system-level caches, fwupd and docked lid suspend.
**Depends on:** Task 1
**Adds:** `hosts/deadConvertible/hardening.nix`
**Size:** ~90

**Files:**
- Create: `hosts/deadConvertible/hardening.nix`
- Modify: `hosts/deadConvertible/config.nix`
- Modify: `docs/features/deadconvertible-hardening/check.sh`

**Interfaces:**
- Produces: `hosts/deadConvertible/hardening.nix`, a NixOS module (`{lib, ...}: { … }`), imported last in `config.nix` as `./hardening.nix`. Task 4 extends it.

- [ ] **Step 1: Add failing lines** (NixOS list; every read of an attribute a control creates uses `or` with a failing default, per Task 1's interface):
  - `G1 firewall on, only lo trusted, no inbound ports`: `fw.enable && fw.trustedInterfaces == ["lo"]`, and `allowedTCPPorts`, `allowedUDPPorts`, `allowedTCPPortRanges`, `allowedUDPPortRanges` empty globally and in every `fw.interfaces.<name>`.
  - `G1 firewall allowPing off`: `!fw.allowPing` (ping replies themselves are proven by Task 4's `G1 kernel ignores ping`).
  - `G1 Tailscale shields-up`: `elem "--shields-up" c.services.tailscale.extraSetFlags`.
  - `G2 Wi-Fi MAC per network`: `networkmanager.wifi.macAddress == "stable-ssid"`.
  - `G3 resolved: strict DNS over TLS to Quad9 for all lookups`: `services.resolved.enable`, `Resolve.DNSOverTLS == "true"`, `Resolve.DNS` non-empty with every entry containing `#dns.quad9.net`, `Resolve.Domains` contains `"~."`, `networkmanager.dns == "systemd-resolved"`.
  - `G3 no LLMNR or multicast DNS`: `Resolve.LLMNR == "false"` and `Resolve.MulticastDNS == "false"`.
  - `G7 only root is a trusted Nix user`: `nix.settings.trusted-users == ["root"]`.
  - `G7 flake caches are system settings`: every entry of `flake.nix` `nixConfig.extra-substituters` is in `nix.settings.substituters`, every `extra-trusted-public-keys` entry in `nix.settings.trusted-public-keys`. The script reads the lists with `nix eval --json --file flake.nix nixConfig` and passes them into the expression (`builtins.fromJSON`).
  - `G8 fwupd on`: `services.fwupd.enable`.
  - `G6 lid close suspends when docked`: `services.logind.settings.Login.HandleLidSwitchDocked == "suspend"`.
- [ ] **Step 2: Run `check.sh`.** Expected: these lines FAIL (the firewall line on 51820/udp from `desktop.vpn`).
- [ ] **Step 3: Create `hardening.nix`, `git add -N` it (untracked files are invisible to flake evaluation, CLAUDE.md), and import it last in `config.nix`:**
  - `networking.firewall`: `allowPing = false`; `allowedTCPPorts = lib.mkForce []`; `allowedUDPPorts = lib.mkForce []` (`enable` and `trustedInterfaces` are already the defaults; the check guards them).
  - `services.tailscale.extraSetFlags = ["--shields-up"]`.
  - `services.resolved = { enable = true; settings.Resolve = { DNS = ["9.9.9.9#dns.quad9.net" "149.112.112.112#dns.quad9.net" "2620:fe::fe#dns.quad9.net" "2620:fe::9#dns.quad9.net"]; DNSOverTLS = "true"; Domains = ["~."]; LLMNR = "false"; MulticastDNS = "false"; }; }` (NetworkManager switches to `systemd-resolved` on its own, measured).
  - `networking.networkmanager.wifi.macAddress = "stable-ssid"`.
  - `nix.settings.trusted-users = lib.mkForce ["root"]`; `nix.settings.substituters` and `trusted-public-keys` from `(import ../../flake.nix).nixConfig` (`extra-substituters`, `extra-trusted-public-keys`).
  - `services.fwupd.enable = lib.mkForce true`.
  - `services.logind.settings.Login.HandleLidSwitchDocked = "suspend"`.
- [ ] **Step 4: Run `check.sh`.** Expected: all PASS.
- [ ] **Step 5: Prove each line bites:** `networking.firewall.enable = lib.mkForce false`; `networking.firewall.trustedInterfaces = ["wlan0"]`; `networking.firewall.allowedUDPPorts = lib.mkOverride 10 [51820]`; `networking.firewall.interfaces.wlan0.allowedTCPPorts = [22]`; `networking.firewall.allowPing = lib.mkOverride 10 true`; `services.tailscale.extraSetFlags = lib.mkForce []`; `networking.networkmanager.wifi.macAddress = lib.mkForce "preserve"`; `services.resolved.settings.Resolve.DNSOverTLS = lib.mkForce "opportunistic"`; `services.resolved.settings.Resolve.LLMNR = lib.mkForce "true"`; `nix.settings.trusted-users = lib.mkOverride 10 ["root" "deadmade"]`; `nix.settings.substituters = lib.mkForce ["https://cache.nixos.org"]`; `services.fwupd.enable = lib.mkOverride 10 false`; `services.logind.settings.Login.HandleLidSwitchDocked = lib.mkForce "ignore"`. Each FAIL.
- [ ] **Step 6: Commit** `git add -- hosts/deadConvertible/hardening.nix hosts/deadConvertible/config.nix docs/features/deadconvertible-hardening/check.sh`, message `feat(deadconvertible): close every inbound port, add Tailscale shields-up, strict DNS over TLS and a per-network MAC, and drop deadmade from Nix's trusted users.`

### Task 3: Session settings

**Does:** Shortens the laptop's idle timers, turns off Librewolf remote debugging and pins the lock screen to the built-in display.
**Depends on:** Task 2
**Adds:** nothing new
**Size:** ~25

**Files:**
- Modify: `hosts/deadConvertible/home.nix`
- Modify: `docs/features/deadconvertible-hardening/check.sh`

- [ ] **Step 1: Add failing lines** (home list):
  - `G6 idle lock 120 s, screen off 150 s, lock-and-suspend 600 s`: the three timeouts, screen-off and lock-and-suspend enabled.
  - `G6 lock screen on eDP-1`: `programs.noctalia.settings.lockscreen.monitors == ["eDP-1"]`.
  - `G5 Librewolf remote debugging off`: `home.file.".librewolf/librewolf.overrides.cfg".text` contains `pref("devtools.debugger.remote-enabled", false);` and not `, true);`.
- [ ] **Step 2: Run `check.sh`.** Expected: the three lines FAIL.
- [ ] **Step 3: Edit `home.nix`:** lock `lib.mkForce 120.0`, screen-off `lib.mkForce 150.0`, lock-and-suspend `600.0` (plain, as today's `900.0`); `programs.noctalia.settings.lockscreen.monitors = lib.mkForce ["eDP-1"]`; `home.file.".librewolf/librewolf.overrides.cfg".text = lib.mkForce` with `pref("devtools.debugger.remote-enabled", false);` and a trailing newline (`docs/decisions.md` `#librewolf`: the `pref()` override file, not `settings`).
- [ ] **Step 4: Run `check.sh`.** Expected: all PASS.
- [ ] **Step 5: Prove the three lines bite** with `homeConfigurations."deadmade@deadConvertible".extendModules` mutations (`programs.noctalia.settings.idle.behavior.lock.timeout = lib.mkOverride 10 300.0`, the same for `screen-off.timeout` (`360.0`) and `lock-and-suspend.timeout` (`900.0`), `screen-off.enabled = lib.mkOverride 10 false`, `programs.noctalia.settings.lockscreen.monitors = lib.mkOverride 10 ["DP-3"]`, `home.file.".librewolf/librewolf.overrides.cfg".text = lib.mkOverride 10 "pref(\"devtools.debugger.remote-enabled\", true);\n"`): each FAIL.
- [ ] **Step 6: Commit** `git add -- hosts/deadConvertible/home.nix docs/features/deadconvertible-hardening/check.sh`, message `feat(deadconvertible): shorten idle locking, pin the lock screen to eDP-1 and turn off Librewolf remote debugging.`

### Task 4: nix-mineral on the laptop

**Does:** Adds nix-mineral to the laptop's hardening file with the strict defaults, maximum's chosen items, two real relaxations, four executable home folders and a guard against the disk layout colliding with its bind mounts.
**Depends on:** Task 2
**Adds:** `"nix-mineral"` in deadConvertible's `inputs`; an `assertions` entry; `systemd.tmpfiles.rules` entries; an activation script `lockRoot`
**Size:** ~110

**Files:**
- Modify: `hosts/hosts.nix`
- Modify: `hosts/deadConvertible/hardening.nix`
- Modify: `docs/features/deadconvertible-hardening/check.sh`

**Interfaces:**
- Consumes: `hardening.nix` from Task 2 (its argument list gains `inputs`, `config`, `pkgs`).

- [ ] **Step 1: Add failing lines** (NixOS list; every read of an attribute a control creates uses `or` with a failing default, per Task 1's interface):
  - `G2 Ethernet MAC random`: `networkmanager.ethernet.macAddress == "random"`.
  - `G3 DNSSEC on`: `services.resolved.settings.Resolve.DNSSEC == "true"`.
  - `G5 ptrace off`: `boot.kernel.sysctl."kernel.yama.ptrace_scope" == "3"` (measured string).
  - `G5 SysRq SAK only`: `boot.kernel.sysctl."kernel.sysrq" == "4"` (measured).
  - `G5 /proc/<pid>/mem forced writes never`: `boot.kernelParams` contains `proc_mem.force_override=never`.
  - `G4 Bluetooth kernel modules disabled`: `environment.etc."modprobe.d/nix-mineral_disable-kmodules.conf".text` contains `install btusb ` and `install bluetooth `.
  - `G5 Intel ME kernel modules disabled`: same file contains `install mei `.
  - `G4 Thunderbolt and FireWire modules disabled`: same file contains `install thunderbolt ` and `install firewire_core `.
  - `G4 IOMMU strict`: `boot.kernelParams` contains `iommu.strict=1` and `amd_iommu=force_isolation`.
  - `G5 SMT off`: `boot.kernelParams` contains `mitigations=auto,nosmt`.
  - `G5 no panic parameters`: no `boot.kernelParams` entry is `panic_on_warn=1`, `oops=panic` or `panic=-1`.
  - `G5 git keeps symlinks`: `environment.etc.gitconfig` absent, or its text has no `symlinks = false`.
  - `G5 home, tmp, var noexec`: `fileSystems."/home"`, `"/tmp"`, `"/var"` options contain `noexec`.
  - `G5 four exec folders, nofail`: for each of `/home/deadmade/projects`, `/home/deadmade/.t3`, `/home/deadmade/.claude`, `/home/deadmade/.local/share/zed`, `fileSystems.<p>.options` contains `bind`, `exec`, `nosuid`, `nodev`, `nofail` and not `noexec`.
  - `G5 exec folders owned by deadmade`: `systemd.tmpfiles.rules` has a `d <p> … deadmade …` rule with mode `:0755` for each of the four folders and for `/home/deadmade/.local` and `/home/deadmade/.local/share`.
  - `G5 bind mounts only bind their own path`: every `fileSystems` entry whose options contain `bind` has `device == mountPoint`.
  - `G7 root locked`: `users.users.root.hashedPassword == "!"` and `system.activationScripts.lockRoot` has `deps` containing `"users"` and its text contains `usermod -p '!' root`.
  - `G1 kernel ignores ping (IPv4 and IPv6)`: `boot.kernel.sysctl."net.ipv4.icmp_echo_ignore_all"` and `"net.ipv6.icmp.echo_ignore_all"` are `"1"` (the NixOS firewall accepts ICMPv6 echo regardless of `allowPing`, `firewall-iptables.nix:224-229`, and `ts-input` accepts `tailscale0`).
  - `G7 Nix limited to wheel`: `nix.settings.allowed-users == ["@wheel"]`.
- [ ] **Step 2: Run `check.sh`.** Expected: the new lines FAIL, except those already true without nix-mineral (`no panic parameters`, `git keeps symlinks`, `bind mounts only bind their own path`); record which.
- [ ] **Step 3: Add `"nix-mineral"` after `"noctalia"`** in deadConvertible's `inputs` in `hosts/hosts.nix`.
- [ ] **Step 4: Extend `hardening.nix`:**
  - `imports = [inputs.nix-mineral.nixosModules.nix-mineral];`
  - `nix-mineral`: `enable = true; preset = "default";` `settings.system.proc-mem-force = "never"`, `settings.kernel.sysrq = "sak"`, `settings.kernel.oops-panic = false`, `settings.debug.panic-reboot = false`, `settings.etc.harden-gitconfig = false`, `kernel-modules.disable.bluetooth-related = true`, `kernel-modules.disable.intelme-related = true`, `extras.system.lock-root = true`, `extras.system.minimize-swapping = true`, and for each of the four folders `filesystems.normal.<p> = { enable = true; options = { noexec = false; exec = true; nofail = true; }; }`. Not set: `yama`, `warn-panic`, `/proc` hidepid (already the strict default or unset at this preset) and `tcp-window-scaling` (owner, round 2: stays on).
  - `systemd.tmpfiles.rules`: `d <path> :0755 deadmade <users.users.deadmade.group> -` for the four folders and `/home/deadmade/.local`, `/home/deadmade/.local/share` (`d` fixes the owner of a mount point systemd created as root; `:` applies the mode only on creation, so existing modes such as a 0700 `~/.claude` stay).
  - `system.activationScripts.lockRoot = { deps = ["users"]; text = "${pkgs.shadow}/bin/usermod -p '!' root"; }` (with `users.mutableUsers = true`, NixOS keeps an existing root password, `update-users-groups.pl:299-300`).
  - `assertions`: one entry, true when every `config.fileSystems` entry with `bind` in its options has `device == mountPoint`; the message names nix-mineral's bind mounts and `nix-mineral.filesystems.normal."<path>".options.bind = false` as the fix.
- [ ] **Step 5: Run `check.sh`.** Expected: all PASS; `config.warnings` is `[]`.
- [ ] **Step 6: Prove each Task 4 line bites**, one `extendModules` mutation per line: `nix-mineral.settings.network.random-mac = false`; `nix-mineral.settings.misc.dnssec = false`; `nix-mineral.settings.system.yama = lib.mkForce "relaxed"`; `nix-mineral.settings.kernel.sysrq = lib.mkForce "off"`; `nix-mineral.settings.system.proc-mem-force = lib.mkForce "ptrace"`; `nix-mineral.kernel-modules.disable.bluetooth-related = lib.mkForce false`; `….intelme-related = lib.mkForce false`; `….thunderbolt-related = false`; `nix-mineral.settings.kernel.strict-iommu = false`; `nix-mineral.settings.kernel.cpu-mitigations = lib.mkForce "smt-on"`; `nix-mineral.settings.kernel.oops-panic = lib.mkForce true`; `nix-mineral.settings.debug.panic-reboot = lib.mkForce true`; `nix-mineral.extras.kernel.warn-panic = true`; `nix-mineral.settings.network.icmp.ignore-all = lib.mkForce false`; `system.activationScripts.lockRoot.text = lib.mkForce ""`; `nix-mineral.settings.etc.harden-gitconfig = lib.mkForce true`; `nix-mineral.filesystems.normal."/home".options.noexec = lib.mkForce false`; `nix-mineral.filesystems.normal.<p>.options.nofail = lib.mkForce false` and `.options.exec = lib.mkForce false` for each of the four folders; `systemd.tmpfiles.rules = lib.mkForce []`; `nix-mineral.extras.system.lock-root = lib.mkForce false`; `nix-mineral.settings.misc.nix-wheel = lib.mkForce false`. For `bind mounts only bind their own path`, the mutation `fileSystems."/home".device = lib.mkForce "/dev/disk/by-label/home"` must make the check line FAIL **and** the assertion fire (`nix eval …config.system.build.toplevel.drvPath` errors with the assertion message). Each prints FAIL.
- [ ] **Step 7: Commit** `git add -- hosts/hosts.nix hosts/deadConvertible/hardening.nix docs/features/deadconvertible-hardening/check.sh`, message `feat(deadconvertible): harden the kernel and userland with nix-mineral.`

### Task 5: Decisions, instructions and whole-host verification

**Does:** Records why each laptop control and relaxation exists, corrects what the change made untrue in the docs, and verifies the whole host builds while every other host is unchanged.
**Depends on:** Task 1, Task 2, Task 3, Task 4
**Adds:** `## DeadConvertible hardening` section in `docs/decisions.md`; a CLAUDE.md "Read before editing" line
**Size:** ~55

**Files:**
- Modify: `docs/decisions.md`
- Modify: `CLAUDE.md`

- [ ] **Step 1: `docs/decisions.md`**, new `## DeadConvertible hardening` (file `hosts/deadConvertible/hardening.nix`):
  - the threat model in one line;
  - nix-mineral imported host-locally, not through `core/nix-mineral.nix`, which stays deadPc's;
  - the two relaxations (`oops-panic`, `panic-reboot`) and `harden-gitconfig = false`, each with its reason;
  - the strict defaults kept on purpose, including `efi=disable_early_pci_dma` (`busmaster-bit`) with GRUB's previous generation as recovery;
  - the four exec folders, `nofail`, and the tmpfiles rules (systemd creates missing mount points root-owned);
  - Tailscale precondition: the tailnet has no "override local DNS" nameserver (owner confirmed off); with one, tailscaled gives `tailscale0` a catch-all route with DoT and DNSSEC off;
  - `tcp-window-scaling` left on: nix-mineral warns it harms high-latency links;
  - accepted consequences: `noexec` `/tmp` and `/var` (including `/var/lib`), EXDEV across the exec binds;
  - the root lock: `mkDefault "!"` does not reach a mutable-users system, hence the `lockRoot` activation script; reinstall with `nixos-install --no-root-passwd`;
  - the bind-mount assertion and its fix for whichever of this run and the disko run merges second;
  - shields-up because tailscaled's `ts-input` accepts `tailscale0` ahead of the firewall;
  - ping: `icmp.ignore-all` sysctls are what stop echo replies (ICMPv6 and `tailscale0` bypass `allowPing`);
  - strict DoT, DNSSEC, LLMNR/mDNS off, and the escape `sudo resolvectl dnsovertls <iface> no; sudo resolvectl dnssec <iface> no; sudo resolvectl domain <iface> '~.'` (the last part adds the link as a catch-all next to Quad9, so its plaintext server is asked in parallel and the first answer wins; unverified, test at the first portal) for captive portals, port-853 blocks and a reset clock (reverts on reconnect);
  - `stable-ssid` Wi-Fi MAC: a `random` MAC means a new portal login on every reconnect;
  - caches read from `flake.nix`, because an untrusted user's flake `extra-substituters` are ignored;
  - the deferred USB follow-up (USBGuard, module-load lock, Thunderbolt) and the dependencies on the disko/Secure Boot run.
  Update `## Hosts` → deadConvertible: drop "wayvnc's port 5900 is open on `tailscale0` only", point to the new section. `## Nix-mineral`: "Host: `deadPc`" names deadConvertible's separate import. `## Private repo` (line ~217): `vars.ownerSshKey` is no longer authorized on deadConvertible; re-run `rg ownerSshKey` to confirm no other doc says so.
- [ ] **Step 2: `CLAUDE.md`:** "Read before editing" gains `deadConvertible hardening / nix-mineral on the laptop → #deadconvertible-hardening`; `On nix-mineral hosts (\`deadPc\`)` becomes `(\`deadPc\`, \`deadConvertible\`)`.
- [ ] **Step 3: Full checks**, recorded under **Tasks** in flow.md (the run record, not a task file):
  - `bash docs/features/deadconvertible-hardening/check.sh .` → all PASS, exit 0.
  - the three earlier scripts → all PASS.
  - `bash docs/features/refactor-nix-configuration/drvs.sh . > <scratchpad>/drvs-after.txt; diff <scratchpad>/drvs-before.txt <scratchpad>/drvs-after.txt` → only `deadConvertible` and `home@deadConvertible` differ.
  - `nix build --no-link .#nixosConfigurations.deadConvertible.config.system.build.toplevel '.#homeConfigurations."deadmade@deadConvertible".activationPackage'` → succeeds.
  - `nix flake check` → no new errors (informational warnings expected).
  - `nix fmt` → no changes.
- [ ] **Step 4: Commit** `git add -- docs/decisions.md CLAUDE.md`, message `docs(deadconvertible): record the travel hardening decisions.`
