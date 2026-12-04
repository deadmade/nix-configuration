---
flow: fix
phase: done
now: Done: PR handed over for fix/deadpi-hardening.
---

# deadPi hardening: flow

## Request

/flows:fix deadpi-hardening, on five findings from a full-repo /code-review (2026-12-04). The findings text is paraphrased here in config terms (CLAUDE.md private-data rule: no statements about the live host's state):

1. `hosts/hosts.nix:55` `useSdImageInstaller = true` puts the NixOS installer profile into the deployed deadPi config: getty autologin as wheel user `nixos`, passwordless wheel sudo, empty initial root password, sshd with `PermitRootLogin yes` and password login, NixOS docs and NetworkManager on. Suggested: import `sd-image-aarch64.nix` instead, after declaring openssh (key-only, no root login) and a NOPASSWD sudo rule for `admin`.
2. `hosts/deadPi/default.nix:102` restic rest-server runs `--no-auth` on a non-loopback listener with TCP 8000 open; `appendOnly`, `privateRepos` and an htpasswd file are unset. Suggested: `appendOnly` at minimum, better an htpasswd from sops + `privateRepos` + `--prometheus-no-auth`.
3. `hosts/deadPi/monitoring.nix:23` the `push-password` secret has no `restartUnits`, while Alloy reads it through `LoadCredential` (copied at unit start). Suggested: `restartUnits = ["alloy.service"]`.
4. `hosts/deadPi/default.nix:142` no `nix.gc`, nh clean or `min-free`. Suggested: deadMon's `nix.gc` block.
5. `hosts/deadPi/default.nix:51-75` the data-disk mounts lack `nofail`.

Run constraints from the request: this worktree and branch only; eval and build only (no deploy, switch, reboot, ssh or push); other hosts' toplevel drvPaths unchanged; private values and sops secrets go to a nix-private handoff, never into this repo; before dropping the installer profile, prove by eval that sshd, the deploy user's key and deploy-rs's sudo rule survive. Rollout and post-deploy steps on the host are given to the owner in the session, not recorded here.

## Artifacts

- Input: the five findings above (code-review, 2026-12-04).
- Review: [audit](../../audits/2026-12-04-review-deadpi-hardening.md).
- Prior art: [nixos-hardening prior-art](../nixos-hardening/prior-art.md) (rest-server auth, OpenSSH policy, the installer's `trusted-users`).
- Baseline drvPaths of every host: `docs/features/refactor-nix-configuration/drvs.sh`, run before any change (output kept in the session scratchpad; deploy-node hashes only).

## Gates

- Gate 1, cause approved: 2026-12-04
- Gate 2, review-code: report picks: 2026-12-04

## Skipped

- pstack `how` and `blast-radius`: run inline by the author, not through an Explore agent. The path is three repo files and three pinned nixpkgs modules, all read in full. blast-radius's safety fact for finding 1 is proven by eval and build (below). Accepted by the owner at Decide, 2026-12-04.
- Upstream issue search: not run. Every cause is local config; no error text or dependency bug involved. Accepted by the owner at Decide, 2026-12-04.
- /review-code: pstack `interrogate` (4 adversary agents) offered because execution ran natively without per-task reviews; the owner chose to skip it (2026-12-04). Accepted by the owner at Decide, 2026-12-04.
- /review-code: naming-domain lens not run (no glossary, no spec). Accepted by the owner at Decide, 2026-12-04.

## Grounding

The tree at `7ef156d`, before the fix; `file:line` citations point there.

**Installer profile (finding 1).** `hosts/hosts.nix:55` sets `useSdImageInstaller`; `flake/modules/hosts.nix:15-17` then prepends nixpkgs `installer/sd-card/sd-image-aarch64-installer.nix` to deadPi's modules. That file is `profiles/installation-device.nix` + `sd-card/sd-image-aarch64.nix` (verified, pinned nixpkgs source). `flake/modules/deploy.nix:14-20` activates the same `nixosConfigurations.deadPi`, so the installer profile is in the deployed system, not only in the SD image. Only deadPi sets the flag (`rg useSdImageInstaller`: `hosts/hosts.nix:55`, `flake/modules/hosts.nix:15`).

- `installation-device.nix` sets (verified): `services.getty.autologinUser = "nixos"`; `initialHashedPassword = ""` for root and `nixos`; `security.sudo.wheelNeedsPassword = mkImageMediaOverride false`; `services.openssh.enable = mkDefault true` and `PermitRootLogin = mkDefault "yes"`; `networking.networkmanager.enable = true`; `documentation.nixos.enable = mkImageMediaOverride true`, which outranks `modules/nixos/core/optimize.nix:9`'s plain `false`; polkit, swraid, `vm.overcommit_memory = 1`, `trusted-users = ["nixos"]`, the nixpkgs channel copy (`nix-channel-init`), `variant_id = "installer"`.
- `sd-image-aarch64.nix` alone keeps `profiles/base.nix`, `sd-image.nix`, extlinux and the kernel console params, so `config.system.build.sdImage` and `sdImage.compressImage` (`hosts/hosts.nix:58`) still work without the installer.
- deadPi declares no `services.openssh` and no sudo rule of its own: sshd and passwordless sudo exist only through the installer profile (measured, table under Findings).
- deploy-rs: `hosts/deadPi/deploy.nix` uses `sshUser = "admin"`, `user = "root"`, magic and auto rollback, `confirmTimeout = 120`. With `sshUser` ≠ `user` it runs non-interactive `sudo -u root` unless `interactiveSudo` is set (verified, pinned deploy-rs `src/cli.rs:647-662`), so `admin` needs NOPASSWD.
- Bootstrap: nix-private's README places the age key over ssh as `admin` with `sudo` ("Placing the deadPi key"); no step uses console autologin or the `nixos` user (verified).
- PAM: `security.pam.services.login.allowNullPassword = true` is the NixOS default (measured), so an empty password in `/etc/shadow` permits console login. With `users.mutableUsers = true`, removing `initialHashedPassword` from the config does not change an existing `/etc/shadow` entry (`docs/decisions.md` Private repo).

**rest-server (finding 2).** nixpkgs `services/backup/restic-rest-server.nix` (pinned): `appendOnly`, `privateRepos`, `htpasswd-file`, `prometheus` map to flags; `extraFlags` is appended; socket-activated; `htpasswd-file` is added to `ReadOnlyPaths`; `privateRepos` adds a tmpfiles rule for `${dataDir}/.htpasswd`. rest-server 0.15.0 has `--prometheus-no-auth` (measured, `--help`). No restic client is configured in this repo (`rg restic`), so every client lives outside it. Alloy scrapes `<listenAddress>/metrics` without credentials (`hosts/deadPi/monitoring.nix:37`), and the comment at `monitoring.nix:13-14` states that this relies on `--no-auth`.

- sops-nix (pinned): `sops.validateSopsFiles = true` on deadPi (measured), so the build runs `sops-install-secrets -check-mode=sopsfile`, which fails when a declared secret's key is missing from its sops file (`pkgs/sops-install-secrets/main.go:560-571`). A new secret evaluates but builds only once nix-private has its key.

**Alloy secret (finding 3).** `systemd.services.alloy.serviceConfig.LoadCredential` (`monitoring.nix:103`) copies `/run/secrets/push-password` into `$CREDENTIALS_DIRECTORY` at unit start; Alloy's `local.file` reads that copy (`monitoring.nix:26-29`). deadMon restarts every LoadCredential consumer on secret change (`hosts/deadMon/config.nix:62-77`).

**GC (finding 4).** deadMon's block, `hosts/deadMon/config.nix:80-84`. deadPi's only cap is the extlinux `configurationLimit = 20` (measured), which trims boot entries, not store paths or profile generations.

**Mounts (finding 5).** Generated fstab (measured, below) mounts the three XFS disks with `defaults`, and `/storage` (mergerfs over `/mnt/disks/*`) with `x-systemd.requires-mounts-for` on each disk. `restic-rest-server` has no mount dependency on `/storage` (measured `unitConfig`: only the socket and `network.target`); today it is ordered after `/storage` only because `/storage` is required by `local-fs.target`. A `nofail` mount is no longer ordered before `local-fs.target` (systemd.mount), so `nofail` alone would let rest-server start with `/storage` unmounted and write into the SD card's `/storage` directory (inferred).

**Blast radius.** Every change is in deadPi's files, except the flag read in `flake/modules/hosts.nix`, which no other host sets: other hosts' drvPaths are expected unchanged (to be measured with `drvs.sh`). History is one squashed commit (`git log`), so there is no recent change to suspect. aarch64 builds run locally through binfmt (measured: `nix build --dry-run` of deadPi's toplevel needs 25 small local derivations).

## Findings

All five reproduce (measured, `nix eval` on `main` at `7ef156d`, this worktree clean).

**1. Installer profile.** `nix eval --json .#nixosConfigurations.deadPi.config --apply 'c: {...}'`:

```
autologin=nixos  wheelNeedsPassword=false  root.initialHashedPassword=""
openssh: enable=true PermitRootLogin=yes PasswordAuthentication=true KbdInteractiveAuthentication=true
documentation.nixos.enable=true  networkmanager.enable=true
sudo: %wheel NOPASSWD,SETENV: ALL
```

Same config evaluated with `sd-image-aarch64.nix` in place of the installer (scratch expression via `builtins.getFlake` + `_module.specialArgs`, tree untouched):

```
openssh.enable=false  port 22 closed  wheelNeedsPassword=true  autologin=null  root.initialHashedPassword=null
documentation.nixos.enable=false  networkmanager.enable=false  polkit=false  variant_id=null
unchanged: admin key, admin groups, useDHCP=true, dhcpcd=true, firmware, kernelParams, extlinux, hostName
```

Cause: deadPi's flake wiring imports the installer profile for the SD image, and the deployed config is the same evaluation, so install-media defaults (autologin, empty passwords, open sshd, passwordless wheel sudo) are the running config's only source of sshd and of deploy-rs's sudo. Dropping the profile alone locks deploy-rs out (sshd off, sudo asks for a password).

Safety fact, proven: with the installer dropped and the Option 1A settings added (scratch module), eval gives `openssh.enable=true`, port 22 open, `PermitRootLogin=no`, `PasswordAuthentication=false`, `KbdInteractiveAuthentication=false`, admin's one key unchanged; the built `sshd_config` has `PermitRootLogin no`, `PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `Port 22`; the built sudoers ends with `admin ALL=(ALL:ALL) NOPASSWD: ALL` after `%wheel ALL=(ALL:ALL) SETENV: ALL` (sudoers uses the last match).

Not proven: whether the host's live network depends on NetworkManager (a Wi-Fi profile, say). dhcpcd runs on every interface with or without NM (measured), which covers a wired link; Wi-Fi would go with NM.

**2. rest-server.** `restic: appendOnly=false privateRepos=false htpasswd-file=null extraFlags=["--no-auth"] prometheus=true`, listener not loopback, port 8000, firewall TCP `[22 8000]`. Cause: `--no-auth` was set so clients and the Alloy scrape need no credentials; nothing else restricts the API.

**3. Alloy secret.** `sops.secrets.push-password.restartUnits = []`, `alloy LoadCredential = ["push-password:/run/secrets/push-password"]`. Cause: the secret was declared without the restart that deadMon's secrets carry.

**4. GC.** `nix.gc.automatic=false`, `nix.settings.min-free` unset, `programs.nh.enable=false`, extlinux `configurationLimit=20`. Cause: no GC configured on deadPi.

**5. Mounts.** fstab:

```
/dev/disk/by-uuid/05fd…066d /mnt/disks/sda1 xfs defaults 0 2
/dev/disk/by-uuid/0143…88a0 /mnt/disks/sdb1 xfs defaults 0 2
/dev/disk/by-uuid/846c…6f93 /mnt/disks/sdc1 xfs defaults 0 2
/mnt/disks/* /storage fuse.mergerfs x-systemd.requires-mounts-for=/mnt/disks/sda1,…sdb1,…sdc1,cache.files=partial,dropcacheonclose=true,category.create=mfs 0 2
```

Cause: no `nofail` on any data mount, so a missing disk fails `local-fs.target` (systemd default for fstab mounts). `/storage` requires all three disks, so it needs `nofail` too, and rest-server then needs its own `RequiresMountsFor=/storage`.

**Proof (Phase 5, 2026-12-04).** A fresh agent (sonnet), in a scratch worktree of the fixed snapshot `4bd1254` with `check.sh` copied in, ran the check on the fixed tree, then with the four fixed files restored to each task's base in turn. It removed the worktree afterwards (verified: `git worktree list`; this tree still equals `4bd1254`). Each run printed 14 PASS/FAIL lines and no Nix error:

| snapshot | exit | F1 (5 lines + 2 guards) | F2 (3) | F3 | F4 | F5 (2) |
| --- | --- | --- | --- | --- | --- | --- |
| base1 `7ef156d` | 1 | FAIL, guards PASS | FAIL | FAIL | FAIL | FAIL |
| base2 `3c8df34` | 1 | PASS | FAIL | FAIL | FAIL | FAIL |
| base3 `d4849cb` | 1 | PASS | PASS | FAIL | FAIL | FAIL |
| base4 `a9b4750` | 1 | PASS | PASS | PASS | FAIL | FAIL |
| base5 `7bddbfc` | 1 | PASS | PASS | PASS | PASS | FAIL |
| fixed `4bd1254` | 0 | PASS | PASS | PASS | PASS | PASS |

The agent's notes on the check: `2 metrics stay open for Alloy` tests that `--prometheus-no-auth` is present (before the fix, metrics were open through `--no-auth`); `1 installer profile gone` is a proxy (docs, NetworkManager, variant); the sudo guard is a real lockout guard. It discarded a first loop whose shell lost the SHAs (it had checked the fixed tree) and reran with explicit SHAs; only those reruns count.

## Options

### Fix 1: installer profile

Picked: 1A, wired: import sd-image-aarch64.nix, flag renamed useSdImage, explicit key-only sshd and admin NOPASSWD sudo; NetworkManager goes (owner: deadPi is wired).

- **1A (recommended).** `flake/modules/hosts.nix` imports `sd-image-aarch64.nix` instead of the installer, flag renamed `useSdImage` (`hosts/hosts.nix:55`). `hosts/deadPi/default.nix` declares `services.openssh` (enable, `PasswordAuthentication = false`, `KbdInteractiveAuthentication = false`, `PermitRootLogin = "no"`) and `security.sudo.extraRules` for `admin` with `NOPASSWD`. Also drops polkit, swraid, the channel copy, `vm.overcommit_memory = 1` and the extra `nixos` groups. Network sub-choice:
  - **1A-wired:** let NetworkManager go; dhcpcd stays. Only safe if the host is wired.
  - **1A-NM:** keep `networking.networkmanager.enable = true` in deadPi, so the network stack doesn't change.
- **1B.** Keep the installer import and `mkForce` each setting back in deadPi. Rejected: every future installer default lands on the host again.

Files: `flake/modules/hosts.nix`, `hosts/hosts.nix`, `hosts/deadPi/default.nix`, the check.

### Fix 2: rest-server

Picked: 2B: htpasswd from sops, --no-auth dropped, --prometheus-no-auth added; no privateRepos, no appendOnly.

- **2A.** `appendOnly = true` only. No nix-private change. Clients can't `forget`/`prune` through the server; retention then needs restic on deadPi with every repository's password. Unauthenticated reads and writes stay possible.
- **2B (recommended).** htpasswd from sops (`restic-htpasswd`, owner `restic`, `restartUnits` rest-server), drop `--no-auth`, add `--prometheus-no-auth` so Alloy keeps scraping. Blocks unauthenticated access; clients keep pruning. Needs the nix-private handoff and every client's URL updated with credentials **before** the deploy (rest-server ignores credentials while `--no-auth` is on, so clients can switch first). The deadPi build fails until nix-private has the key. Basic auth over plain HTTP stays sniffable on the LAN (TLS is out of scope).
- **2C.** 2B + `privateRepos = true`. Each client is confined to `/<user>/`; existing repositories must already sit under that path or be moved on disk.
- **2D.** 2B + `appendOnly = true`. A compromised client can't delete backups; pruning then needs the 2A arrangement.

Files: `hosts/deadPi/default.nix`, `hosts/deadPi/monitoring.nix` (the `--no-auth` comment at :13-14), the check.

### Fix 3: Alloy secret restart

Picked: 3A: push-password restarts alloy.service.

- **3A (recommended).** `sops.secrets.push-password.restartUnits = ["alloy.service"]`. Files: `hosts/deadPi/monitoring.nix`, the check.

### Fix 4: GC

Picked: 4A: deadMon's nix.gc block.

- **4A (recommended).** deadMon's block: `nix.gc = { automatic = true; dates = "weekly"; options = "--delete-older-than 14d"; }`. Keeps the current generation and two weeks of rollback targets. Files: `hosts/deadPi/default.nix`, the check.

### Fix 5: data mounts

Picked: 5A: nofail on the three disks and /storage, rest-server RequiresMountsFor=/storage.

- **5A (recommended).** `nofail` on the three disks and on `/storage`, and `systemd.services.restic-rest-server.unitConfig.RequiresMountsFor = "/storage"`: the host boots and stays reachable with a disk missing; rest-server doesn't start instead of writing to the SD card.
- **5B.** Leave as is: a missing disk stops boot in emergency mode (fail-closed, but no ssh).

Files: `hosts/deadPi/default.nix`, the check.

### Test

Picked: TA: check.sh replaces the regression test (owner's yes at Gate 1); suite = check, deadPi build, drvs.sh, nix flake check.

- **TA (recommended).** No NixOS test harness exists for host config, so a runnable check replaces the regression test: `docs/features/deadpi-hardening/check.sh` evaluates deadPi and prints one `PASS`/`FAIL` line per checked property (14 at the build, 17 after the review fixes), each prefixed with its finding, read from the evaluated config and the generated fstab, exiting 1 on any `FAIL`. Suite: the check, `nix build` of deadPi's toplevel (with 2B: only after the nix-private key exists, via `--override-input`), `drvs.sh` against the baseline (other hosts unchanged), `nix flake check`.

## Plan review

## Tasks

Check written first ([check.sh](check.sh)); before any fix it printed `FAIL` on every finding's lines and `PASS` on the two finding-1 lockout guards (admin key + trusted user, admin's last sudo rule NOPASSWD), exit 1 (measured).

- Task 1: base 7ef156da6846edf72a7bb10e4bb473a3d8f53828, untracked at start: `docs/features/deadpi-hardening/{check.sh,flow.md}`. After the import swap alone the check showed the lockout (`FAIL 1 sshd on port 22…`, `FAIL 1 admin's last matching sudo rule is NOPASSWD`); after the sshd and sudo settings, all finding-1 lines PASS. files clean (`flake/modules/hosts.nix`, `hosts/hosts.nix`, `hosts/deadPi/default.nix`; +24 −3).
- Task 2: base 3c8df3426f5325a14d97e27891b1f87c7262ee86, untracked at start: as Task 1. Finding-2 lines PASS; `ExecStart` has `--htpasswd-file /run/secrets/restic-htpasswd`, `--prometheus`, `--prometheus-no-auth`, no `--no-auth`; `ReadOnlyPaths = ["/run/secrets/restic-htpasswd"]`. files clean (`hosts/deadPi/default.nix`, `hosts/deadPi/monitoring.nix`; +13 −4).
- Task 3: base d4849cb94d65bf8c783ecb1e6e0ec9425f279bfd, untracked at start: as Task 1. Finding-3 line PASS. files clean (`hosts/deadPi/monitoring.nix`; +4 −1).
- Task 4: base a9b4750669dbc608262b508d512c8bdbf9f77a5c, untracked at start: as Task 1. Finding-4 line PASS. files clean (`hosts/deadPi/default.nix`; +6).
- Task 5: base 7bddbfcf258b956a1cc82d24843b7cc775e9ea25, untracked at start: as Task 1. Both finding-5 lines PASS; fstab lines carry `nofail`. files clean (`hosts/deadPi/default.nix`; +6 −1).
Review fixes below are labelled by their row in the audit file (`Fix <n>` = audit row n); the `### Fix N` headings under Options are the original five findings.

- Fix 11: base 24d53ca36d1c9f0203bf85d9551d35696c3638cb, untracked at start: `docs/features/deadpi-hardening/{check.sh,flow.md}`, `docs/audits/2026-12-04-review-deadpi-hardening.md`. Deleted `networking.useDHCP = lib.mkForce true`; deadPi's drvPath unchanged (`yin1c4az…`, measured), `useDHCP` and dhcpcd still true. files clean (`hosts/deadPi/default.nix`; +1 −4).
- Fix 2, Fix 8, Fix 9, Fix 10: base 5cc8adca6137d830ef3adc4b39aafb9f0539ee39, untracked at start: as Fix 11. `check.sh` only (untracked; compared with a scratch copy): `F1`–`F5` prefixes, labels that match their expressions, `rulesForAdmin` includes admin's primary group, `htSecrets`; GC line requires `--delete-older-than`; new line `/storage requires all three disks`; htpasswd line requires its `restartUnits`. Each tightened line FAILs under its mutation (`extendModules`: `nix.gc.options = ""`, `/storage` `depends = []`, `restic-htpasswd.restartUnits = []`, a later `%users` rule without NOPASSWD), measured. files clean.
- Fix 3, Fix 6: base 27f9ceb1bf6eea52fb8fd0777559e514744cd131, untracked at start: as Fix 11. New check lines `F1 console login refuses empty passwords` and `F1 only admin may log in over SSH and is the only trusted Nix user besides root` FAILed first, then PASS after `security.pam.services.login.allowNullPassword = lib.mkForce false`, `AllowUsers = ["admin"]`, `trusted-users = ["admin"]` (evaluated: `["root","admin"]`). files clean (`hosts/deadPi/default.nix` +4 −1, `check.sh`).
- Fix 12: base e48b90f75212ebdbf18df9f24efbee08b53cf8fc, untracked at start: as Fix 11. DeadPi bullets and the Hosts line in `docs/decisions.md` (+11 −1; finding 7's accepted cost recorded there), the `#deadpi` pointer in `CLAUDE.md`, one clause in `docs/architecture.md`, the handoff's README key-list step in flow.md. files clean.
- Fix 1, Fix 13, Fix 14: flow.md only: the PAM bullet's live-state sentence deleted, Grounding labelled as the tree at `7ef156d`, the check-line count corrected. files clean.

Full suite after Task 5 (tree snapshot 4bd1254259514344f076921740673fdf6ef734d3, HEAD 7ef156d, `git status --short`: the four files modified, the run folder untracked), all measured:

- `bash docs/features/deadpi-hardening/check.sh`: 14 × PASS, exit 0.
- `nix run nixpkgs#alejandra -- --check` on the four files: compliant.
- `drvs.sh` against the baseline: only `deadPi` differs; deadPc, deadConvertible, deadT3, deadMon, both home configs, the devShell, both module registries, the deploy-node hashes and both `net0` hashes unchanged.
- `nix flake check`: all checks passed.
- `nix build` of deadPi's toplevel against the locked nix-private: fails only at the sops manifest check, `secret restic-htpasswd in …-deadPi.yaml is not valid: the key 'restic-htpasswd' cannot be found` (expected until the handoff below).
- Same build with `--override-input nix-private path:<scratch copy of the locked nix-private with a placeholder restic-htpasswd key>`: builds. Built system: `sshd_config` has `PermitRootLogin no`, `PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `Port 22`; sudoers ends `admin ALL=(ALL:ALL) NOPASSWD: ALL`; `multi-user.target.wants` has sshd, dhcpcd, alloy, restic-rest-server, no NetworkManager; no getty unit mentions autologin; `restic-rest-server.service` has `RequiresMountsFor=/storage`; `nix-gc.timer` present. The scratch copy was deleted.

## Rulings

- 2026-12-04, Task 2: `restartUnits = ["restic-rest-server.service"]` on `restic-htpasswd` although rest-server reloads a changed htpasswd file itself (context7, rest-server docs) — the unit's `ReadOnlyPaths` entry is resolved at start inside its own mount namespace, so in-place reload after a sops generation switch is unverified, and a restart is certain — if wrong: one needless rest-server restart per rotation. — confirmed 2026-12-04.
- 2026-12-04, Task 2: `--prometheus-no-auth` sits in `monitoring.nix` next to `prometheus = true` (the Alloy scrape is why it exists), `htpasswd-file` in `default.nix` with the server — if wrong: the flag is one file away from the other server settings. — confirmed 2026-12-04.
- 2026-12-04, Task 1: `initialHashedPassword = lib.mkForce null` on `nixos` left in place although nothing sets it now — it belongs with the parked `nixos`-user removal — if wrong: one dead line. — confirmed 2026-12-04.
- 2026-12-04, suite: deadPi's build proven against a scratch copy of the locked nix-private with a placeholder `restic-htpasswd` key (sops-nix's build check only parses key names, `main.go:509-552`); the real build waits for the handoff — if wrong: a build failure that shows only once the real key exists, caught by the handoff's build step. — confirmed 2026-12-04.
- 2026-12-04, check: `check.sh` reads evaluated options and the generated fstab, not the built `sshd_config`/sudoers (those need an aarch64 build); the built files were inspected once in the suite instead — if wrong: a regression in how NixOS renders those options would pass the check. — confirmed 2026-12-04.
- 2026-12-04, Fix 2: `nopasswd` in check.sh now treats a plain-string sudo command (valid NixOS config) as not NOPASSWD instead of crashing the evaluation — found by the Fix 2 mutation — if wrong: none; a string command carries no tags. — confirmed 2026-12-04.
- 2026-12-04, fix check: three leftovers from the fix-check agent done without a new pick — `docs/decisions.md` "Dropping any of these locks deploy out" narrowed to sshd, the sudo rule and admin's trust; check.sh `F5 /storage requires all three disks` no longer passes when `/storage` has no fstab line; Walkthrough rows updated to the current labels and lines — each corrects text or a check line of a picked fix — if wrong: wording only. — confirmed 2026-12-04.

## Handoff (nix-private and rollout order)

The deadPi config now needs one secret that only the owner can add. No private values here.

1. In nix-private, add key `restic-htpasswd` to `secrets/deadPi.yaml` (`nix shell nixpkgs#sops -c sops secrets/deadPi.yaml`), as a YAML block scalar (`restic-htpasswd: |`) holding one bcrypt line per restic client user. Make each line with `nix shell nixpkgs#apacheHttpd -c htpasswd -nB <user>`. Add the key to the list of deadPi secret keys in nix-private's `README.md`.
2. Commit it locally, then from this repo: `nix build --override-input nix-private git+file:///home/deadmade/projects/nix-private .#nixosConfigurations.deadPi.config.system.build.toplevel` must succeed (this does not write `flake.lock`).
3. Push nix-private, then here `nix flake update nix-private`, and re-run `drvs.sh` to see which hosts the lock bump moves.
4. Before deploying deadPi: give every restic client its credentials in the repository URL (`rest:http://<user>:<password>@…:8000/<repo>`). While `--no-auth` is still on, the server ignores them, so clients can switch first.
5. Deploy and post-deploy steps on the host: given to the owner in the session.

## Parking lot

- `hosts/deadPi/default.nix`: the `nixos` user (wheel, `docker` group without docker, `initialHashedPassword = lib.mkForce null`) is an installer leftover; removing it would leave `admin` as the only login. (Its `trusted-users` entry went with review Fix 6.) — follow-up (Decide 2026-12-04).
- `hosts/deadPi/default.nix:23`: `boot.supportedFilesystems = mkForce ["vfat" "ext4"]` while the data disks are XFS. — follow-up (Decide 2026-12-04).

## Deviations

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| 1 installer profile in the deployed config (autologin, empty root password, passwordless wheel sudo, open sshd) | Task 1 | `flake/modules/hosts.nix:15-16`, `hosts/hosts.nix:55` | check.sh `F1 no getty autologin`, `F1 wheel sudo needs a password`, `F1 root has no initial password in the config`, `F1 installer defaults gone…` |
| 1 deploy access survives the profile removal (lockout guard) | Task 1, review Fix 6 | `hosts/deadPi/default.nix:101-109` (sshd, `AllowUsers`), `:162-172` (admin NOPASSWD), `:174` (trusted users) | check.sh `F1 sshd on port 22…`, `F1 admin has an authorized key…`, `F1 the last sudo rule that applies to admin is NOPASSWD`, `F1 only admin may log in over SSH…`; built sshd_config, sudoers, nix.conf (suite) |
| 1 console login with an empty password (review Fix 3) | review Fix 3 | `hosts/deadPi/default.nix:160` | check.sh `F1 console login refuses empty passwords`; built `pam.d/login` auth line without `nullok` |
| 2 rest-server without auth | Task 2, review Fix 10 | `hosts/deadPi/default.nix:115,137-141`, `hosts/deadPi/monitoring.nix:13-18` | check.sh `F2 rest-server requires auth`, `F2 htpasswd is a sops secret owned by restic that restarts rest-server`, `F2 /metrics stays open for Alloy` |
| 3 push-password rotation leaves Alloy on the old credential | Task 3 | `hosts/deadPi/monitoring.nix:26-29` | check.sh `F3 push-password restarts Alloy` |
| 4 no store GC on the SD card | Task 4, review Fix 8 | `hosts/deadPi/default.nix:176-180` | check.sh `F4 automatic Nix GC deletes old generations` |
| 5 a missing data disk blocks boot | Task 5, review Fix 9 | `hosts/deadPi/default.nix:54,60,66,72,119` | check.sh `F5 the three disks and /storage are nofail`, `F5 /storage requires all three disks`, `F5 rest-server requires /storage mounted` |

## Review

Verdict at the report: 2 to fix before merge; 16 findings kept, 4 dropped by the verifier. Audit: [2026-12-04-review-deadpi-hardening](../../audits/2026-12-04-review-deadpi-hardening.md). Picks 1, 2, 3, 6, 8, 9, 10, 11, 12, 13, 14 fixed; a fresh fix-check agent (sonnet) passed all eleven, with mutation runs for every check line it touched, and its three small leftovers were fixed (Rulings). Not picked: 7 (accepted, recorded in `docs/decisions.md`), 15, 16. Rows 4 and 5 are rollout steps (reboot once after the confirmed deploy), handed to the owner in the session.

Latest run (2026-12-04, HEAD `7ef156d`, `git status --short`: `CLAUDE.md`, `docs/architecture.md`, `docs/decisions.md`, `flake/modules/hosts.nix`, `hosts/deadPi/default.nix`, `hosts/deadPi/monitoring.nix`, `hosts/hosts.nix` modified; `docs/audits/2026-12-04-review-deadpi-hardening.md`, `docs/features/deadpi-hardening/`, `docs/solutions/sops-key-not-found-at-build.md` new): check.sh 17 × PASS, exit 0; deadnix and alejandra clean; `drvs.sh` against the baseline: only deadPi differs; `nix flake check` passed; deadPi build fails only on the missing `restic-htpasswd` key (expected until the handoff) and builds with a placeholder key (built sshd_config `AllowUsers admin`, nix.conf `trusted-users = root admin`, `pam.d/login` auth without `nullok`).

## Learned

- `docs/solutions/sops-key-not-found-at-build.md`: a declared sops key missing from nix-private fails only the build (sops-nix `validateSopsFiles`), and how to prove the rest of the build with a placeholder key in a scratch copy.
- `CLAUDE.md` (Checks and formatting): host-config regression checks as `nix eval --apply` PASS/FAIL scripts, proved line by line with `extendModules` mutations.
- Memory `shell-functions-not-in-bash-scripts`: the Bash tool's zsh doesn't word-split unquoted `$var`, which cost the proof agent one invalid run.
- Dropped: the private-data slip in flow.md (CLAUDE.md already has the rule; the owner chose prose over a check, `docs/decisions.md` Private repo), and the reboot-after-deploy steps (one-off rollout, handed over in the session; the durable mergerfs remount trap is in `docs/decisions.md`).

## Run verdict

- 2026-12-04: worked as a whole: yes; clean: yes.
