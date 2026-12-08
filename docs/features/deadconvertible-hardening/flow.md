---
flow: feature
phase: done
now: Done: merged into main.
---

# deadConvertible hardening: flow

## Request

Drastically harden deadConvertible (AMD convertible laptop) because the owner takes it to conventions and travels with it. Threat model, in the owner's words when asked what worries them (theft, tampering while away, hostile venue/hotel networks): "essentially all of the things".

Scope boundary: a parallel run (`docs/features/deadconvertible-disko-secureboot/`, on main's checkout, not yet committed) owns the disk layout (disko), LUKS encryption, the TPM/passphrase unlock, lanzaboote Secure Boot and an autonomous per-host installer image. Do not design those here; hardening that depends on them (e.g. kernel lockdown under Secure Boot, hibernation vs encrypted swap) is named as a dependency, not built. Both runs will touch `hosts/deadConvertible/config.nix`, so keep edits there small and expect a merge.

Starting facts (from reading the repo on 2026-12-07; verify before relying on them):
- `hosts/deadConvertible/config.nix` opens TCP 7236/7250 and UDP 7236/5353 (Miracast, mDNS) on every interface; imports `desktop.bluetooth` (always on), `desktop.wayvnc` (5900 only on tailscale0, per docs/decisions.md `#hosts`), `desktop.tailscale`, `desktop.vpn`, podman, vm; sshd key-only.
- nix-mineral (`modules/nixos/core/nix-mineral.nix`) is used only by deadPc, preset "compatibility", with `random-mac = false` and other relaxations recorded in docs/decisions.md `#nix-mineral`; deadConvertible does not import it and its input is not in deadConvertible's `inputs` list in `hosts/hosts.nix`.
- `modules/nixos/core/security.nix`: apparmor, polkit, gnome-keyring only.
- Shared modules are also used by deadPc: any change to a shared module must leave deadPc's drvPath unchanged unless the owner agrees (`docs/features/refactor-nix-configuration/drvs.sh`).
- This machine is deadPc, not the laptop: eval and build only, never switch, reboot or ssh to a host.

## Artifacts

- Prior art: [prior-art.md](prior-art.md)

- Spec: [spec.md](spec.md)
- Plan: [plan.md](plan.md)
- ADRs: none (no decision met all three ADR conditions; durable why goes to docs/decisions.md)
- Glossary: none (no domain term needed resolving)

## Gates

- Gate 1, spec approved: 2026-12-07. Reopened 2026-12-07: plan review round 1 changed the spec (Wi-Fi MAC stable-ssid, four exec folders with tmpfiles, root-lock activation, harden-gitconfig off, relaxations corrected, bind-mount assertion, docked lid, LLMNR/mDNS off, enable32Bit dropped); the owner decided each item ("All recommendations"), approval rides on Gate 2.
- Gate 2, plan approved: 2026-12-07, execution: native (also approves the spec changes from plan review rounds 1-2; closes Gate 1's reopening)
- Gate 3, review-code: report: 2026-12-08

## Skipped

- Domain docs (glossary, ADRs): the repo has none (`docs/adr/`, `GLOSSARY.md` absent); durable why lives in `docs/decisions.md`.
- interrogate: offered (native execution); the owner skipped it. Accepted at Decide 2026-12-08.
- Lenses ran as six grouped agents, not one per lens. Accepted at Decide 2026-12-08.
- Built-in `/code-review` not used (untracked run folder); neutral correctness brief ran. Accepted at Decide 2026-12-08.
- Runtime on the laptop (exec binds, resolved on a real network, portal escape, shields-up, idle lock): eval/build only here; owner checks at first boot. Accepted at Decide 2026-12-08.

## Grounding

`pstack-picks:how` (Explore agent, sonnet), 2026-12-07. [M] measured by `nix eval`, [V] file:line, [I] inferred.

- Wiring: `hosts/hosts.nix:2-20` allowlists inputs; `flake/lib/host-args.nix:6-11` filters them. Host-only settings go inline in `hosts/<h>/config.nix` or in a module only that host imports; shared-module edits move deadPc's drvPath.
- Shared with deadPc: `core.{claude-code,defaults,grub2-bootloader,localization,network,nixsecauditor,optimize,packages,security,user}`, `desktop.{base,bluetooth,packages,stylix,vpn,ai}`, `virtualization.podman`. Only deadConvertible: `desktop.tailscale`, `desktop.wayvnc`, `virtualization.vm`, inline sshd/ports/greetd.
- Firewall [M]: iptables, `allowPing = true`, `checkReversePath = "loose"` (tailscale `mkForce` over vpn's `false`). All interfaces: TCP 22 (sshd `openFirewall` default), 7236, 7250; UDP 5353, 7236, 51820 (`vpn.nix:3`). `tailscale0`: TCP 5900. `podman+`: 53. Nothing in the repo listens on 7236/7250/5353 [I, grep].
- Services [M]: NetworkManager, bluetooth (`powerOnBoot`, `Experimental`, blueman), sshd (key-only, `AllowUsers = null`), tailscaled, greetd (no autologin), apparmor, timesyncd. Off: avahi, cups, libvirtd (`virtualization.vm` starts none), fwupd, resolved, usbguard.
- Privilege [M]: deadmade in `wheel networkmanager dialout`; sudo defaults (password); `nix.settings.trusted-users = [root deadmade]` (`core/user.nix:15`, root-equivalent); polkit only the nixpkgs NM rule.
- Kernel [M]: 7.3.7, params only `lsm=…` and `apparmor=1`; 13 sysctls, none hardening; `lockKernelModules`/`protectKernelImage` false; GRUB with os-prober, no password; swap a plain partition.
- Network [M]: NM `wifi.macAddress`/`ethernet.macAddress` = `preserve` (only scan MAC is random); resolved off, DNS plaintext from DHCP/VPN.
- Idle [M]: lock 300 s, screen-off 360 s, lock-and-suspend 900 s (`home.nix:65-78`); logind lid default (suspend) [I]; noctalia locks before suspend [V upstream]. `lockscreen.monitors = ["DP-3"]` inherited from deadPc (`noctalia.nix:370`) [M].
- Home [M]: no ssh/gpg agent config except gnome-keyring's `gcr-ssh-agent`; Librewolf hardened prefs but `devtools.debugger.remote-enabled = true` (`browser/librewolf.nix:14`).
- nix-mineral: importing it on deadConvertible fails until `"nix-mineral"` is in its `inputs` [M]; the module hard-codes deadPc's relaxations, so a laptop would need a split or `mkForce` [I]. Laptop-relevant relaxations: compatibility preset, `panic-reboot`, `multilib` (laptop has `enable32Bit`), dev-tool ones; not `random-mac`.
- Reusable check pattern: `docs/features/deadconvertible-laptop/check.sh` (NixOS + Home Manager PASS/FAIL eval).

## Prior art

Report: [prior-art.md](prior-art.md) (sonnet). Approaches: A nix-mineral at a stricter preset; B hand-picked upstream NixOS options per threat; C port Kicksecure security-misc's physical/USB/Bluetooth policy. nixpkgs `profiles/hardened` and `linux_hardened` are removed in 26.05 (not viable). Key constraints: USBGuard with no rules blocks the keyboard and `btusb`; class-only rules are bypassable; `protectKernelImage` adds `nohibernate`; `random` MAC forces captive-portal re-login (`stable` keeps it); DoT `true` fails without DoT servers, nix-mineral defaults DNSSEC on; lockdown/`only-signed-modules` are no-ops on the NixOS kernel; nix-mineral `filesystems.normal` bind mounts need overrides on a custom disko layout.
Source check (opus): 0 couldn't open; 52 sourced claims: 46 confirmed, 5 partly, 1 not supported; inferred: 4 follow, 3 partly, 2 do not. All corrected in the report.

## Findings

## Options

### Hardening approach
Picked: nix-mineral for everything it has an option for; the rest by hand in the host config (A+B). Owner, 2026-12-07: "I would like to use nix-mineral for most of the hardening where it has the options, rest we do it".
Offered: Lite (hand-picked minimum, S); B (all hand-picked NixOS options, M); A+B (nix-mineral kernel layer + hand-picked rest, M, recommended). Not offered: Kicksecure port (idea borrowed into USBGuard), nixpkgs hardened profile (removed in 26.05).

### What must keep working
Picked: only Tailscale. Bluetooth, USB (gated by command), Miracast, remote-in (sshd, wayvnc), podman and VMs off. My reading "Tailscale outbound only, nothing inbound" was stated and not corrected.

### Home mode
Picked: same hardening everywhere, no relaxed boot entry (recommended).

## Plan review

### Round 1 (2026-12-07)

Reviewers (fresh agents): correctness (opus), fit (sonnet), simpler (fable), naming (sonnet). No blocking findings, so no ruling was needed; none dropped. Merged: 13 should-fix, 12 consider.

Should-fix (recommendation in brackets):
- S1 Exec bind mounts: systemd creates missing `~/projects`, `~/.t3`, `~/.t3/worktrees` root-owned 0755 instead of failing, so `nofail` never fires (correctness 1, fit 3; systemd.mount(5), mount.c) [tmpfiles `d` rules owned by deadmade + check line].
- S2 `lock-root` sets `hashedPassword = mkDefault "!"`, but `mutableUsers = true` keeps an existing root password (update-users-groups.pl:299-300) (correctness 2) [idempotent activation script locking root after `users`; disko run installs with `--no-root-passwd`].
- S3 No-op settings: hidepid is unset at `preset = "default"` and lives in `boot.specialFileSystems`, so its check is vacuous; `warn-panic` and `yama` are already the default (correctness 3, fit 4, naming 1) [drop the three settings and the hidepid line; keep a yama check as a guard; decisions name only `oops-panic` and `panic-reboot` as relaxations].
- S4 G1 lines pass with the firewall disabled (correctness 4) [add `firewall.enable` and `trustedInterfaces == ["lo"]`].
- S5 Portal escape covers DoT only; DNSSEC strict also breaks portals; port-853 blocks and clock resets have no recovery (correctness 5) [document `resolvectl dnsovertls <if> no; resolvectl dnssec <if> no` for all three].
- S6 `harden-gitconfig` (`core.symlinks = false`) inherited without a decision; deadPc turned it off (correctness 6) [set false, as deadPc].
- S7 Three committed scripts break: deadconvertible-laptop/check.sh lines 1 and 6, session-environment/findings.sh F2 (DOCKER_HOST on deadConvertible), low-severity-cleanup/check.sh F4e errors after Task 1 (fit 1) [edit them in Task 1; run all four in Task 5].
- S8 The disko run's btrfs `/home` subvolume collides with nix-mineral's `/home` bind (fit 2, simulated) [eval-time assertion in hardening.nix plus the check line; decisions name the fix for whichever run merges second].
- S9 decisions.md:217 lists deadConvertible as authorizing `vars.ownerSshKey` (fit 5) [edit in Task 5].
- S10 `random` Wi-Fi MAC forces portal re-login on every reconnect (simpler 2; prior-art NM blog) [Wi-Fi `stable-ssid`, Ethernet `random`].
- S11 Cache list copied by hand from flake.nix (simpler 3) [read `(import ../../flake.nix).nixConfig`].
- S12 nix-mineral (the boot risk) lands before the safe controls; Tasks 1-2 end red (simpler 1, fit 9) [reorder: hand-picked task creates hardening.nix, nix-mineral last; G1 port/ping lines move with it].
- S13 `noexec` `/home` also breaks Claude Code plugin MCP servers in `~/.claude/plugins` and Zed language servers in `~/.local/share/zed` (correctness 7, fit 8) [exec binds for both].

Consider: C1 lid line restates the default; set `HandleLidSwitchDocked = "suspend"` instead (simpler 4, correctness 9). C2 keep `mkForce []` on TCP and UDP lists, drop the range ones (simpler 5). C3 drop the unproven libvirt half; plain `600.0` (simpler 6). C4 resolved `LLMNR = false`, `MulticastDNS = false` (correctness 10). C5 reword "every new mount is nofail" to "every mount added by hand" (correctness 11). C6 drop Task 3 Step 5's conditional (correctness 12). C7 keep `efi=disable_early_pci_dma`, document it (correctness 8). C8 drop `enable32Bit` (fit 7). C9 pin placements to avoid merge conflicts: `./hardening.nix` last in imports, `"nix-mineral"` after `"noctalia"` (fit 6). C10 decisions section `## DeadConvertible hardening` / `#deadconvertible-hardening` (naming 2). C11 labels: product casing, split G3, Intel ME under G5, `lock-and-suspend`, `/proc/<pid>/mem` (naming 3-5). C12 commit scopes lowercase `deadconvertible`, "Miracast and mDNS ports", Task 3 heading adds lid (naming 6-7).

Fix check (sonnet, fresh): S1-S9, S11-S13 PASS; S10 FAIL (spec line 152 still said "random MAC"); C1-C7, C9-C12 PASS; C8 FAIL (nixos-hardware `common-gpu-amd` sets `enable32Bit = mkDefault true`, so removing the line leaves it on). Both fixed by the author: spec line reworded; `enable32Bit = false` set explicitly, bitten with `lib.mkForce true`. New notes N2-N6 folded into round 2.

### Round 2, fresh eyes (2026-12-07)

Reviewers (fresh, no history): A (opus), B (fable). No blocking findings. Merged:

Should-fix:
- R1 "Expected FAIL" steps abort the eval: many lines read attributes that exist only after the control (A2, B3, fix-check N2/N3) [every line reads with `or <failing default>`; sysrq bite value `"off"`].
- R2 `hardening.nix` is evaluated before it is tracked (B2; CLAUDE.md "Untracked files are invisible") [`git add -N` when a task creates a file].
- R3 The DNS escape only relaxes the link, but global `~.` routes lookups to Quad9 (B1, fix-check N6; A6 reads NetworkManager as adding `~.` to the default-route link, B reads it as not; unverified either way) [escape adds `resolvectl domain <iface> '~.'`, marked "test at first portal"; Goal 3 wording no longer says "one resolver"].
- R4 A tailnet "override local DNS" nameserver gives `tailscale0` a catch-all route with DoT and DNSSEC off, so lookups leak in plaintext (A4; tailscale `net/dns/resolved.go:322-328, 373-377`) [owner confirms override is off; recorded as a precondition in decisions].
- R5 `G1 no ping reply` checks only IPv4 `allowPing`; ICMPv6 echo and `tailscale0` pass the firewall; nix-mineral's `icmp_echo_ignore_all` sysctls are what stop replies (A5; firewall-iptables.nix:224-229) [add both sysctls to the line, bite `icmp.ignore-all = false`].
- R6 Exec folders miss `~/.t3/tools` (T3 Code's headless Chrome), `~/.t3/projects`, `~/.claude/bin` (web-mcp `binPath`) (A3, measured on deadPc) [exec `~/.t3` and `~/.claude` whole, plus `~/projects`, `~/.local/share/zed`].

Consider:
- R7 tmpfiles `d … 0755` loosens existing `~/.claude`/`~/.t3` modes every boot (A6, B7) [mode `:0755` (creation only), owner plain so root-created mount points are fixed].
- R8 Renames and hardlinks across the exec binds fail with EXDEV (A, B5) [list under accepted consequences; R6's wider binds shrink it].
- R9 Spec says the default binds are what deadPc boots with; deadPc runs the compatibility preset. `/var/lib` becomes `noexec`; ~900 module disables are new; `af_alg` disable may matter to the disko run's cryptsetup (B4) [correct the sentence; list `/var/lib` noexec under consequences; name `af_alg` as a dependency on the other run].
- R10 `G7 root locked` passes with an empty `lockRoot` script; panic line has one mutation; Home Manager has `extendModules` (B6) [match `usermod -p '!' root` in the text and mutate it; add `panic-reboot` and `warn-panic` mutations; Home Manager bites via `extendModules`].
- R11 Dropping deadConvertible from the F2 loop also drops its `XDG_RUNTIME_DIR` pam check (B7) [keep the host, skip only the `DOCKER_HOST` line for it].
- R12 `tcp-window-scaling = false` "may harm network performance at high latencies" (nix-mineral comment), which is hotel Wi-Fi and VPN (B7) [leave it at the default (scaling on)].

Owner's decisions on round 2 (2026-12-07): R4 "Override is off" (precondition recorded); everything else "All recommendations". Plan and spec edited.

Fix check 2 (sonnet, fresh): S10, C8, R1-R4, R6-R9, R12 PASS; R5 FAIL (spec still credited the firewall for "no ping reply"; ICMP sysctls not in kept defaults); R10 FAIL (Task 3's `lock.timeout = lib.mkForce 300.0` mutation conflicts with the base `mkForce 120.0`); R11 FAIL (spec file map still said F2 drops the host). All three fixed by the author (diagram label, kept-defaults entry, decisions bullet; `mkOverride 10`; file-map line), plus the reviewer's notes (R3 wording, EXDEV between exec folders, `or` clause in Task 2/4 Step 1).

Fix check 3 (sonnet, fresh) on R5, R10, R11: R10 and R11 PASS. R5 FAIL a second time: the plan's Task 2 line was still labelled `G1 no ping reply` while checking only `allowPing`. Attempt 1: spec diagram, kept-defaults list and decisions bullet named the sysctls. Attempt 2: the author relabelled the line `G1 firewall allowPing off`, leaving Task 4's `G1 kernel ignores ping` as the only ping claim. Shown to the owner at Gate 2, as a finding that failed twice. Nits folded in: bite every idle timeout and every exec folder; drop dead bindings in deadconvertible-laptop/check.sh and fix its header.

## Tasks

- Task 1: base 9c914fc, untracked at start: `docs/features/deadconvertible-hardening/` (flow, spec, plan, prior-art). Files check: files clean (size 72 of ~70). Done 6895ad1; 4 lines PASS, each bites; other hosts' drvPaths unchanged. `session-environment/findings.sh` F1 FAILs before and after (resolves `claude` through this machine's live shell; unrelated).
- Task 2: base 6895ad1, nothing new untracked, files clean (size 70 of ~90). Done 65db1c7; 10 lines PASS, 13 mutations each FAIL; only deadConvertible drvPath changed. The nixos expression now takes `caches: c:` so the flake.nix cache lists can be passed in.
- Task 3: base 65db1c7, nothing new untracked, files clean (size 24 of ~25). Done 1234191; 3 home lines PASS, 6 mutations each FAIL; only the two deadConvertible drvPaths changed.
- Task 4: base 1234191, nothing new untracked, files clean (size 96 of ~110). Done 91a93b7; 19 lines PASS (3 were already true before nix-mineral: no panic parameters, git keeps symlinks, bind mounts only bind their own path), 29 mutations each FAIL, the bind collision also fires the assertion; warnings []; toplevel builds; only the deadConvertible drvPaths changed. The git line also reads `programs.git.config`, since nix-mineral sets `core.symlinks` there.
- Task 5: base 91a93b7, nothing new untracked, files clean (size 38 of ~55). Done 14030a0. Full checks: check.sh 36 PASS exit 0; deadconvertible-laptop 5 PASS; low-severity-cleanup 10 PASS; session-environment F2 F3 PASS, F1 FAIL as at baseline (live-shell check, unrelated); drvs diff: only deadConvertible and home@deadConvertible; toplevel and home activationPackage build; nix flake check exit 0; nix fmt no changes.
- Final review (fresh opus): Critical none; Important 2 fixed in 77d5eb7 (DHCP hostname/DUID: new G2 line RED→GREEN, 3 mutations bite; deadmade's password on reinstall: decisions.md and spec.md); suite green after (check.sh 37 PASS, earlier scripts as baseline, only deadConvertible drvPaths changed, flake check clean). Minor 4 → Parking lot.

- Fix 1-6: base 77d5eb7, untracked at start: the run folder and `docs/audits/2026-12-07-review-deadconvertible-hardening.md`. Files clean. Done cb5e116; check.sh 39 PASS; finding 1 passed its second fix check; earlier scripts as baseline; only deadConvertible drvPaths changed; flake check clean.

## Rulings

- 2026-12-07, Final review: the declined-to-judge items (GRUB editor bypass, old generations keep sshd until GC, noexec breakage, thunderbolt/af_alg, strict IOMMU/SMT, orphaned wayvnc/vm modules, runtime-only behaviour) stand — each is owned by the disko run, deferred to the USB run, or accepted in the spec — if wrong, one of them needs its own follow-up. confirmed

## Parking lot

- `check.sh` "G5 no panic parameters": rejects only three exact strings, not `panic=N` or the `kernel.panic*` sysctls (final review Minor 1). → follow-up
- `check.sh`: noctalia `lockscreen.enabled` / `lock_before_suspend` unguarded (final review Minor 2). → follow-up
- `hosts/deadConvertible/hardening.nix` `lockRoot`: rewrites `/etc/shadow` on every activation; guard with `grep -q '^root:!:' /etc/shadow ||` (final review Minor 3). → follow-up
- `hosts/deadConvertible/hardening.nix`: `cache.nixos.org` and its key listed twice in the system substituters, harmless (final review Minor 4). → drop

## Deviations

### DHCP hostname and DUID keys added by the final review's fix

Status: decided 2026-12-08: keep. confirmed at Decide

The final review's Important 1 (the laptop sends its hostname and a machine-wide DHCPv6 DUID to every network, undoing G2's per-network MAC) was fixed in 77d5eb7 with three NetworkManager keys (`ipv4.dhcp-send-hostname = false`, `ipv6.dhcp-send-hostname = false`, `ipv6.dhcp-duid = "stable-uuid"`) and a G2 check line. No plan task's `Adds:` names them (deviation class 5), so the fix should have gone to the owner before it was made. Options: keep (recommended: it is what G2 asks for, three lines, rendered conf verified) or revert 77d5eb7's NetworkManager half.

### Integration with main's disko and Secure Boot run

Status: decided 2026-12-08: integrate all three

Close found main already carrying the disko/Secure Boot run, so this branch merged second. A trial merge showed the `## Hosts` conflict, the bind assertion firing on disko's btrfs `/home`, and `enroll-tpm` needing `algif_skcipher` in the booted system. The owner picked: merge main in (5287b3b), `/home` bind off, `algif-related = false` with a new G7 check line, boot-menu wording (5a0200c); merged into main as a3cac3b after the owner committed main's own work.

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| G1 nothing listens | T1, T2, T4 | `hosts/deadConvertible/config.nix` (imports, sshd removed), `hosts/deadConvertible/hardening.nix:65` firewall, `:70` shields-up | check.sh `G1 sshd off`, `G1 firewall on…`, `G1 firewall allowPing off`, `G1 Tailscale shields-up`, `G1 kernel ignores ping` |
| G2 not trackable | T2, T4, final-review fix | `hardening.nix:91` stable-ssid, DHCP keys below it; nix-mineral random Ethernet MAC | `G2 Wi-Fi MAC per network`, `G2 DHCP sends no hostname…`, `G2 Ethernet MAC random` |
| G3 lookups private | T2, T4, review fix 1 | `hardening.nix:74-84` resolved, NetworkManager `dns`/`systemd-resolved` | `G3 resolved: strict DNS over TLS…`, `G3 no LLMNR or multicast DNS`, `G3 DNSSEC on` |
| G4 radios and buses | T1, T4 | `config.nix` (bluetooth import removed), `hardening.nix:26` module disables | `G4 Bluetooth off`, `G4 Bluetooth kernel modules disabled`, `G4 Thunderbolt and FireWire…`, `G4 IOMMU strict` |
| G5 attack surface | T1, T3, T4, review fixes 2,3,5 | `hardening.nix:14` nix-mineral, `:10` exec folders, `:53` assertions; `config.nix:76` enable32Bit; `home.nix:167` Librewolf | the 16 `G5 …` lines |
| G6 unattended means locked | T2, T3, review fix 4 | `home.nix:68` idle timers, `:80` lock screen; `hardening.nix:107` docked lid | `G6 lid close suspends when docked`, `G6 idle lock…`, `G6 lock screen on eDP-1` |
| G7 least privilege | T2, T4 | `hardening.nix:100` trusted-users, caches; `:31` lock-root and `lockRoot` | `G7 only root is a trusted Nix user`, `G7 flake caches…`, `G7 root locked`, `G7 Nix limited to wheel` |
| G8 firmware fixes | T2 | `hardening.nix:105` | `G8 fwupd on` |
| G9 checkable | T1–T4 | `docs/features/deadconvertible-hardening/check.sh` | 39 PASS; every line bitten by an `extendModules` mutation (Tasks and audit file) |

## Review

- review-code (inline): [docs/audits/2026-12-07-review-deadconvertible-hardening.md](../../audits/2026-12-07-review-deadconvertible-hardening.md); 1 fix before merge, 15 worth doing, 11 dropped (3 settled).
- Verdict: 1 to fix before merge. Picks 1-6 fixed in cb5e116 (finding 1 on its second attempt); 7-16 left by the owner (doc wording and names, low).

## Learned

- `docs/solutions/networkmanager-dns-none-still-pushes-to-resolved.md`: `dns = "none"` alone leaves NetworkManager pushing per-link DNS to resolved (`[main] systemd-resolved` defaults to true); cost a failed fix check.

## Run verdict

- Worked as a whole: yes; clean: yes (owner, 2026-12-08).
- Merged into main (a3cac3b). Merged result: check.sh 40 PASS, disko check 17 PASS, earlier scripts as on main, only deadConvertible drvPaths changed against 7e51519, builds and `nix flake check` green.
