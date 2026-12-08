# Review: deadconvertible-hardening

branch: deadconvertible-hardening ← main (`9c914fc`), 10 files, +259 −38, 6 commits (5 plan tasks + the final review's fix `77d5eb7`), run folder untracked. Called inline by /build-feature; execution ran natively.

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1   | med | `hosts/deadConvertible/hardening.nix:78`, NetworkManager → resolved | A venue's DHCP server (option 119/15) or any on-link host sending IPv6 RAs (DNSSL) can hand out search domains such as `com` plus its own DNS server; NetworkManager gives them to resolved as routing domains on the Wi-Fi link, and resolved routes each name to the longest matching routing domain, so `*.com` goes only to the venue server, not Quad9. Strict DoT checks that server's certificate only against its IP: with a public IP certificate it reads those lookups and forges unsigned answers; without one they stop resolving. | confirmed (source and docs; no network test): NM 1.58.1 `nm-dns-manager.c:1620-1660`, `nm-dns-systemd-resolved.c:466-469` (no public-suffix filter); systemd-resolved(8) "the matching one with the most labels"; resolved.conf(5) cert checked against IP without `#name`. Spec G3 says nobody on the venue network reads or forges lookups | `networking.networkmanager.dns = "none"` (`ignore-auto-dns` is not a global NetworkManager.conf default, checked in NetworkManager.conf(5)); Tailscale programs resolved directly (`net/dns/manager_linux.go:202-209`); prepend `sudo resolvectl dns <iface> <venue DNS from nmcli -g IP4.DNS device show <iface>>` to the escape; adjust the G3 check line | fix before merge |
| 2   | low | `hosts/deadConvertible/hardening.nix:55`, `check.sh:64`, `docs/decisions.md:124` | `boot.tmp.useTmpfs = true` adds a tmpfs `tmp.mount` in `/etc/systemd/system` (no `noexec`), which outranks the fstab-generated unit of nix-mineral's `/tmp` bind, so `/tmp` turns exec while the check line and the assertion stay green; decisions.md claims a separate `/tmp` is caught. | confirmed (eval; unit precedence from systemd.unit(5)): mutation gives 0 FAIL and no assertion; `systemd.units."tmp.mount"` tmpfs without noexec. Nothing sets it today | `&& !config.boot.tmp.useTmpfs` in the assertion and `&& !c.boot.tmp.useTmpfs` in the G5 noexec line | worth doing |
| 3   | low | `check.sh:69`, `hardening.nix:53-58` | No line proves the bind-mount assertion exists; the G5 bind line re-implements its predicate. | confirmed: `assertions = lib.mkForce []` → 0 FAIL | `(ok "G5 bind-mount assertion present" (any (a: has "nix-mineral\\.filesystems\\.normal" a.message) c.assertions))` | worth doing |
| 4   | low | `check.sh:91-93` | The G6 idle line checks timeouts, not that the idle step locks: `lock.enabled`, `lock.action`, `lock-and-suspend.action` come from the shared noctalia.nix and can change unseen. | confirmed: each of the three mutations → 0 FAIL | add `idle.lock.enabled && idle.lock.action == "lock" && idle.lock-and-suspend.action == "lock_and_suspend"` | worth doing |
| 5   | low | `hardening.nix:32` | `minimize-swapping` has no check line. | confirmed: `minimize-swapping = lib.mkForce false` → 0 FAIL | `(ok "G5 swappiness minimal" ((sysctl."vm.swappiness" or null) == "1"))` | worth doing |
| 6   | low | `docs/decisions.md` `#librewolf` | The laptop `mkForce`s the whole `librewolf.overrides.cfg`, so a pref added to the shared file never reaches it; `#librewolf` says to put overrides in the shared file. | confirmed: `home.nix` vs `librewolf.nix:13-15`, decisions.md `#librewolf` | one sentence under `#librewolf` | worth doing |
| 7   | low | `docs/decisions.md:124`, `:137` | "the disko run", "whichever run merges second", "a USB run" name runs with no referent in the repo. | confirmed: no such folder or branch | describe the condition (own `/home`/`/tmp`/`/var` filesystems; after Secure Boot and disk encryption) | worth doing |
| 8   | low | `docs/decisions.md:135` | The `eDP-1` lock-screen pin has no reason (shared default `DP-3` would put the login box on a docked monitor). | confirmed: reason only in spec.md:122 | append the reason | worth doing |
| 9   | low | `CLAUDE.md:54` | The read-before-editing trigger may not fire for someone re-adding sshd, a port or `desktop.bluetooth` to the laptop. | plausible | "deadConvertible: imports, ports, sshd, DNS, nix-mineral → `#deadconvertible-hardening`" | worth doing |
| 10  | low | `check.sh:103-105` | `out` is reused (NixOS-only, then combined) and `hout` abbreviates; the sibling script uses `nixos_out`/`home_out`. | confirmed (naming.md Pattern) | `nixos_out`, `home_out` | worth doing |
| 11  | low | `check.sh:2` | Header says G1-G9; labels run G1-G8. | confirmed (naming.md Meaning) | `G1-G8` | worth doing |
| 12  | low | `check.sh:22` | `nm` is NetworkManager; the spec's diagram uses `nm` for nix-mineral. | confirmed (naming.md Domain) | `netman` | worth doing |
| 13  | low | `check.sh:24` | `dns` (server list) next to `nm.dns` (handler mode) in one expression. | confirmed (naming.md Meaning) | `dnsServers` | worth doing |
| 14  | low | `hardening.nix:9` | `home` holds a path next to `home.nix` and Home Manager's `home`. | confirmed (naming.md Pattern) | `homeDir` | worth doing |
| 15  | low | `check.sh:65` | Label "G5 four exec folders, nofail" also checks bind, exec, nosuid, nodev. | confirmed (naming.md Meaning) | "G5 four exec folders: exec, nosuid, nodev, nofail binds" | worth doing |
| 16  | low | `check.sh:67`, `:17` | Label "exec folders owned by deadmade" also covers `~/.local`, `~/.local/share`. | confirmed (naming.md Meaning) | "G5 exec folders and their parents owned by deadmade" | worth doing |

Dropped: 11 (8 without a concrete case: gitText half redundant, `gitText` name, screen-off checked twice, `kmods`/`params`/`lwOverrides`/`has` names, label order; 3 settled).

Settled: DHCP keys not in the spec — `.superpowers/sdd/plan/progress.md:8` (final review's Important fix, recorded) and `docs/decisions.md` `#deadconvertible-hardening`
Settled: `allowedTCPPorts = lib.mkForce []` has no effect today — `docs/features/deadconvertible-hardening/spec.md:114`, flow.md Plan review C2
Settled: Intel ME disable on an AMD laptop — `docs/features/deadconvertible-hardening/spec.md:107`

- Gate 3, review-code: report: 2026-12-08

Picks: 1, 2, 3, 4, 5, 6

Fix check (fresh sonnet, 2026-12-08): 2-6 PASS. 1 FAIL on attempt 1: `dns = "none"` alone left NetworkManager's `[main] systemd-resolved` (default true) pushing per-link DNS; the escape's `nmcli -g` substitution broke with several servers. Attempt 2 added `settings.main.systemd-resolved = false`, the G3 line requires both, the escape takes the address by hand, and Proton VPN's bypassed DNS is documented. Second fix check (fresh sonnet): PASS (NetworkManager 1.58.1 creates the resolved plugin at neither call site; G3 fails when either setting is undone).

Fixed 2026-12-08: 1, 2, 3, 4, 5, 6 (cb5e116)

## Tasks

- Fix 1-6: base 77d5eb7, untracked at start: the run folder and this file. Files: `hosts/deadConvertible/hardening.nix`, `docs/features/deadconvertible-hardening/check.sh`, `docs/decisions.md` (plus untracked `spec.md`); files clean. Done cb5e116.
## Rulings

## Parking lot

From the final whole-branch review's Minor list (`.superpowers/sdd/plan/progress.md`), not fixed:

- `check.sh` "G5 no panic parameters": rejects only three exact strings, not `panic=N` or the `kernel.panic*` sysctls.
- `check.sh`: noctalia `lockscreen.enabled` / `lock_before_suspend` unguarded.
- `hardening.nix` `lockRoot`: rewrites `/etc/shadow` on every activation; guard with `grep -q '^root:!:' /etc/shadow ||`.
- `hardening.nix`: `cache.nixos.org` and its key listed twice in the system substituters (harmless).

## Deviations

## Skipped

- interrogate: offered (native execution, no per-task reviews); the user chose skip.
- Lenses ran grouped in six agents (correctness+risk, lean, tests, docs, security, naming domain/pattern/meaning) rather than one per lens.
- The built-in `code-review` did not run for correctness: the run folder is untracked; the neutral brief ran.

## Run verdict
