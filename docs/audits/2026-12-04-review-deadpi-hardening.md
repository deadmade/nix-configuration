# Review: deadpi-hardening

branch: fix/deadpi-hardening ← main (`7ef156d`), 6 files (4 modified, 2 new), +53 −9 in Nix, uncommitted. Called inline by /fix deadpi-hardening ([flow](../features/deadpi-hardening/flow.md)); execution ran natively, no per-task reviews.

Checks (latest run, HEAD `7ef156d`, the four Nix files modified, run folder untracked): `check.sh` 14 × PASS; deadnix clean; alejandra compliant; `nix flake check` passed; `drvs.sh` shows only deadPi's drvPath changed; deadPi's build fails only on the missing nix-private key (expected) and builds with a placeholder key.

Lenses: correctness (neutral brief: the tree has uncommitted work), lean, tests, docs, security, risk, naming-pattern, naming-meaning, each a fresh agent; one fresh verifier (opus). Skipped: naming-domain (no glossary, no spec), interrogate (owner's choice).

Statements below describe the config's behaviour, not the live host's state (CLAUDE.md private-data rule).

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1   | med | `docs/features/deadpi-hardening/flow.md:47` | The sentence "A post-deploy lock step is therefore needed" is a statement about a specific home host's credential state, which CLAUDE.md's private-data rule and the file's own line 11 ban. | confirmed: the line; CLAUDE.md "Homelab topology … statements about whether a specific credential was rotated or is still live" | Delete the sentence; keep the generic `mutableUsers` mechanics. | fix before merge |
| 2   | med | `docs/features/deadpi-hardening/check.sh:22-37` | The leading 1–5 on each label reads as a count, not a finding number ("5 data mounts are nofail" checks four mounts), and some labels overstate their expression: "no empty initial root password" tests `== null` on config only; `adminRules` (`:13`) ignores admin's primary group `users`; `htSecret` holds a list; "alloy"/"Alloy" and "nix"/"Nix" casing. | confirmed: labels at `:24,33,34,35,36`; `nix eval … users.users.admin.group` = `"users"` | Prefix `F1`…`F5`; relabel to what each expression tests; include `admin.group` in the rule filter; `htSecrets`; product casing. | fix before merge |
| 3   | med | `hosts/deadPi/default.nix:145` | With `users.mutableUsers = true`, a shadow entry written by an earlier generation's `initialHashedPassword` (the installer profile set `""` for root) is never rewritten, and `security.pam.services.login.allowNullPassword = true` (NixOS default) accepts an empty password at the console; check line `1 no empty initial root password` reads config only. | confirmed: pinned `update-users-groups.pl:225-230,299-300`; eval `login.allowNullPassword = true`. `mutableUsers = false` evaluated: deploy access kept, but root becomes `!`, so `emergency.service`'s sulogin refuses ("root account is locked"), and undeclared accounts are removed | `security.pam.services.login.allowNullPassword = lib.mkForce false` (one line, console only; emergency shell unaffected); `mutableUsers = false` costs the emergency shell. Pre-existing. | worth doing |
| 4   | med | `flake/modules/hosts.nix:16` | Dropping the installer removes `--autologin nixos` from the getty units, but `getty@` and `serial-getty@` have `restartIfChanged = false`, so a session started by the old autologin survives `switch` until logout or reboot. | confirmed: eval `restartIfChanged = false` for both (nixpkgs `getty.nix`); consoles on tty0, ttyS0, ttyAMA0 | Reboot once after the deploy is confirmed (rollout step, handed over in the session). | worth doing |
| 5   | low | `hosts/deadPi/default.nix:54,60,66,72` | Adding `nofail` changes the live fstab options, so `switch-to-configuration` reloads the four mounts; for `/storage` that runs `mount … -o remount,…`, which mergerfs 2.42.0 ignores and mounts a second mergerfs on top. The switch succeeds, nothing rolls back, two stacked mounts stay until reboot. | confirmed: `switch-to-configuration-ng main.rs:1988-1991`; reproduction with the real binaries under `unshare -rm`: rc=0, mounts on `/storage` 1 → 2 | Same reboot after the confirmed deploy; a note under DeadPi in `docs/decisions.md`. | worth doing |
| 6   | low | `hosts/deadPi/default.nix:174` | `nixos` (wheel) and `deadmade` (no such user on deadPi) are trusted Nix users; a trusted user is root-equivalent, so `wheelNeedsPassword = true` doesn't bind `nixos`; sshd has no `AllowUsers`. | confirmed: eval `trusted-users = ["root","admin","deadmade","nixos"]`, `AllowUsers = null`; `nix.conf(5)` on trusted-users | `nix.settings.trusted-users = ["admin"]`, `services.openssh.settings.AllowUsers = ["admin"]` (both in the Parking lot). Pre-existing. | worth doing |
| 7   | low | `hosts/deadPi/monitoring.nix:16-18` | `--prometheus-no-auth` serves `/metrics` without auth, and rest-server's blob metrics carry `user` and `repo` labels, so anyone reaching the port reads valid login names and repository paths once clients authenticate. | confirmed: rest-server 0.15.0 `metrics.go:10`, `mux.go:113-114` | Accept and record (the option was picked for Alloy's scrape), or give Alloy `basic_auth` with its own sops secret and drop the flag. | worth doing |
| 8   | low | `docs/features/deadpi-hardening/check.sh:35` | The GC line checks only `nix.gc.automatic`; with `nix.gc.options = ""` it still passes, though then every generation stays a GC root. | confirmed: `extendModules` mutation, `PASS 4 automatic nix GC` | Also match `--delete-older-than` in `nix.gc.options`. | worth doing |
| 9   | low | `docs/features/deadpi-hardening/check.sh:36` | No line asserts that `/storage` requires the three disks; with `depends = []` all 14 lines pass, and with every mount `nofail` that dependency is what stops mergerfs pooling empty mountpoints on the SD card. | confirmed: mutation run, 14 × PASS, fstab line without `x-systemd.requires-mounts-for` | Assert the three `x-systemd.requires-mounts-for=` entries on the `/storage` fstab line. | worth doing |
| 10  | low | `docs/features/deadpi-hardening/check.sh:32` | `restartUnits` on `restic-htpasswd`, part of the picked fix, is unchecked; rest-server also reloads the file itself (SIGHUP, 30 s). | confirmed: mutation run still passes; `htpasswd.go:45,73` | Add the `restartUnits` conjunct to line 32. | worth doing |
| 11  | low | `hosts/deadPi/default.nix:125` | `networking.useDHCP = lib.mkForce true` now overrides nothing (it beat NetworkManager's `useDHCP = false`), and would silently win over a later conflicting import. | confirmed: nixpkgs `networkmanager.nix:683`; only deadPi defines the option, default `true` | Delete the `mkForce` line; drvPath must stay the same. | worth doing |
| 12  | low | `docs/decisions.md:88-94`, `CLAUDE.md:56`, `docs/architecture.md:24` | The durable whys of this change (deploy-rs activates the same config, so `useSdImage` imports only `sd-image-aarch64.nix`; deadPi owns its key-only sshd and admin NOPASSWD rule; `nofail` + `RequiresMountsFor=/storage`; htpasswd from sops + `--prometheus-no-auth`; the build needs the key in nix-private; GC) live only in flow.md; CLAUDE.md's Comments rule puts them in `docs/decisions.md`. | confirmed: DeadPi section has none of them; `useSdImage` documented nowhere | Add DeadPi bullets, extend CLAUDE.md's `#deadpi` pointer, one clause in architecture.md; the handoff also says to update nix-private's README key list. | worth doing |
| 13  | low | `docs/features/deadpi-hardening/flow.md:40-57` | Grounding describes the pre-fix tree in present tense, and four statements are false against the fixed tree (`useSdImageInstaller`, "declares no services.openssh", the `monitoring.nix:13-14` comment, "no mount dependency"). | confirmed: against `default.nix:101-108,118,162-172`, `monitoring.nix:13-14` | Label the section as the tree at `7ef156d`. | worth doing |
| 14  | low | `docs/features/deadpi-hardening/flow.md:167` | Says check.sh prints "one PASS/FAIL line per finding"; it prints 14 lines for 5 findings. | confirmed: rerun, 14 lines | "one line per checked property (14)". | worth doing |
| 15  | low | `docs/features/nixos-hardening/prior-art.md:9,35` | An older run's note links "the SD-image installer import" and says the installer adds `nixos` to trusted-users; both untrue after this change. | confirmed: link target now imports `sd-image-aarch64.nix` | Leave as the record of `94c3211`, or one dated note. Pre-existing record. | worth doing |
| 16  | low | `hosts/hosts.nix:55`, `flake/modules/hosts.nix:15` | `useSdImage` is the only `use*` host flag; the other boolean is `enableHome`. | confirmed: `hosts/hosts.nix:19,42,54,71,82` | `enableSdImage`, or keep. | worth doing |

Dropped: 4 (duplicated disk blocks: restructuring, no wrong result; a redundant `variant_id` conjunct: diagnostics only; the firewall/port/trusted-user conjuncts: they are the lockout guards; `SETENV` lost for admin: sudo implies SETENV for `ALL`).

Gate 2, review-code: report picks: 2026-12-04.

Picks: 1, 2, 3, 6, 8, 9, 10, 11, 12, 13, 14. Not picked: 7 (accepted; recorded in `docs/decisions.md` with Fix 12), 15, 16. 4 and 5 are rollout steps, handed to the owner in the session (reboot once after the confirmed deploy).

Fixed 2026-12-04: 1
Fixed 2026-12-04: 2
Fixed 2026-12-04: 3
Fixed 2026-12-04: 6
Fixed 2026-12-04: 8
Fixed 2026-12-04: 9
Fixed 2026-12-04: 10
Fixed 2026-12-04: 11
Fixed 2026-12-04: 12
Fixed 2026-12-04: 13
Fixed 2026-12-04: 14

## Tasks

The fix lines, rulings and parking lot are in the run's [flow.md](../features/deadpi-hardening/flow.md) (the outermost run).

## Rulings

## Parking lot

## Deviations

## Skipped

- naming-domain lens: no glossary, no spec.
- pstack `interrogate`: offered (native execution), the owner chose to skip it.

## Run verdict
