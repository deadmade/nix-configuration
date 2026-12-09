---
flow: feature
phase: finish
now: Waiting for you: pick how the branch ends.
---

# Reliable install: flow

## Request

Hey, could we build a standard way of installing anything that works reliable (i was still unable to install my stuff on deadConv :( because the scrren gets black and i have no idea how to fix it)

## Artifacts

- Prior art: [prior-art.md](prior-art.md)

- Spec: [spec.md](spec.md)
- Plan: [plan.md](plan.md)
- ADRs:
- Glossary: [GLOSSARY.md](../../../GLOSSARY.md)

## Gates

- Gate 1, spec approved: 2026-12-09. Reopened 2026-12-09: plan review rounds 1–2 changed Design, Checks, G1–G5 (installer module location, mount, install-host steps); approved again 2026-12-09
- Gate 2, plan approved: 2026-12-09, execution: subagent-driven
- Gate 3, review-code: report: 2026-12-09
- Gate 4, decide: decisions confirmed 2026-12-09

## Skipped

- /review-code correctness lens: the built-in `code-review` did not run (the tree had the untracked run notes); the neutral brief ran instead. Accepted by the user at Decide, 2026-12-09.
- /review-code lens independence: security+risk and the three naming lenses ran combined in two agents (user's pick, 2026-12-09). Accepted by the user at Decide, 2026-12-09.

## Grounding

Read inline (no Explore agent: the subsystem is four files).

- Today's path (`docs/install-from-iso.md`): stock NixOS ISO → `nmtui` → `loadkeys de` → ssh-agent with the GitHub key (needed for `nix-private`) → `git clone` → `hosts/install.sh <host>` → reboot → 3 boots for Secure Boot enrollment → `enroll-tpm`.
- `hosts/install.sh`: refuses without an agent key or Setup Mode; evals users/flake path; `disko-destroy-format-mount`; `nixos-install --flake`; `passwd` per normal user; copies the clone to `programs.nh.flake`. Host-generic, but the Setup-Mode check makes it lanzaboote-only.
- Only deadConvertible uses disko + `core.lanzaboote-bootloader` (`modules/nixos/core/lanzaboote-bootloader.nix`: autoGenerateKeys, autoEnrollKeys with autoReboot, `enroll-tpm`). No custom installer ISO in the flake; the only image build is deadPi's SD image (`flake/modules/hosts.nix:16`).
- deadConvertible boot (measured, `nix eval`): kernel 7.3.7 (`linuxPackages_latest`), initrd kernelModules `amdgpu btrfs dm_mod` (early KMS from nixos-hardware `common-gpu-amd`), plymouth off, `loglevel=4`, `vt.default_*` colours from Stylix; scripted initrd is removed in this nixpkgs, so systemd initrd is the only one. greetd + tuigreet → `start-hyprland`; `hardening.nix` is commented out.
- No GLOSSARY.md or docs/adr/ in the repo.

## Prior art

[prior-art.md](prior-art.md), source check by a fresh opus agent: [source] claims 9 → confirmed 8, not supported 1 (removed), couldn't open 0; one [inferred] implication rewritten. Approaches: A stock ISO + on-machine script (today); B custom ISO from the flake; C nixos-anywhere from a second machine (works against the stock installer after `passwd`); D two-stage install (stated reason doesn't apply here). Black-screen evidence: systemd-initrd LUKS prompt sometimes invisible (nixpkgs #26722, with Plymouth); a commenter argues GPU drivers in initrd are unwise, simpledrm suffices; nixos-hardware `common-gpu-amd` sets `hardware.amdgpu.initrd.enable` by default; kernel 6.17 `linuxPackages_latest` regression gave no output after systemd-boot/lanzaboote (fixed later, cause unknown).

## Findings

Brainstorm answers (2026-12-09):

- Black screen on boot 1 after install; the passphrase typed blind works and the laptop reboots (expected: lanzaboote key generation, autoReboot). Black again on the next boot; the user stopped there. Installed from latest main (quiet boot off, strict IOMMU dropped, `hardening.nix` disabled).
- An earlier install (commit 6194e83 era: GRUB, no LUKS, same `linuxPackages_latest` and amdgpu in initrd) booted fine. New since: systemd-boot via lanzaboote, LUKS prompt in the systemd initrd, Secure Boot enrollment boots. Hypothesis (inferred, untested on hardware): the display is dark during the initrd only, so the LUKS prompt is invisible; the system may be fine past it.
- Scope: deadConvertible now; deadPc follows later with the same path (no deadPc changes in this run). deadT3 and deadMon are Proxmox VMs, out of scope; deadPi keeps its SD image.
- Goals: "something reliable and stuff that works" — no preference among driving from deadPc, safe boot entry, staged install, own USB image.

## Options

### Install way

Picked: a USB stick built from this flake (newest kernel, `de` layout, the install command on it), run on the laptop: options A + C combined, the user's proposal. No SSH on the stick (user's choice).

- A: stock ISO + `hosts/install.sh` on the laptop (today). Rejected alone: keeps the manual setup steps.
- B (recommended): stock ISO, deadPc drives the install with nixos-anywhere over SSH. Rejected by the user.
- C: own installer ISO from the flake. Taken, combined with A.

### Display during the passphrase prompt

Picked: lite + safe entry: load amdgpu after unlock (`hardware.amdgpu.initrd.enable = false`) and add a `nomodeset` boot-menu entry for getting in to read logs.

- Lite only: the driver change plus a guide. Rejected: no way in if the guess is wrong.

### Grill (2026-12-09)

- Key source: the user's existing passphrase-free GitHub key plus a Wi-Fi profile, on a secrets partition of the stick (user's proposal); kept out of the Nix store per CLAUDE.md. Risk of a lost stick stated and accepted.
- Safe-display entry: only during the install period; removing it is a follow-up once the laptop boots fine.
- `accept-flake-config` on the stick: yes.
- My calls: `make-stick` is a flake app; Wi-Fi SSID and password are prompted by `make-stick` (deadPc may have no Wi-Fi profile); GitHub host keys pinned on the stick. Glossary: [GLOSSARY.md](../../../GLOSSARY.md). No ADR: decisions go to `docs/decisions.md`, the repo's convention.

## Plan review

### Round 1 (2026-12-09)

Reviewers: correctness (opus), fit (fable), simpler (sonnet), naming (sonnet). 3 blocking, 5 should-fix, ~12 consider; none dropped; duplicates merged (sudo raised by three, I8 by three, isoName by three).

- B1 `sgdisk` fails on the ISO (MBR-only to gdisk; reproduced with the same xorriso flags) → `sfdisk --append`, partition 3. User: take.
- B2 `sudo` in `runtimeInputs` shadows the setuid wrapper (ran the store binary) → dropped; VM test runs `install-host` far enough to load a key. User: take.
- B3 `fileSystems."/stick"` dropped by `mkImageMediaOverride` / `mkVMOverride` (`nix eval`) → `systemd.mounts`, plus a check that `/iso` and `/nix/.ro-store` remain. User: take.
- S1 I8 can't fail → `_module.specialArgs ? vars`, proven to bite on deadConvertible. User: take.
- S2 safe-display still ran greetd → Hyprland → `greetd.enable = mkForce false` in the specialisation, check line. User: take.
- S3 installer outside the host registry, docs disagree, `packages` collision → `flake/modules/installer.nix`, files in `installer/`, architecture.md and CLAUDE.md say it's not a host. Changes the spec's Design and file map. User: take.
- S4 non-removable refusal untested → `scsi_debug` disks (available, measured); loop exception dropped. User: take.
- S5 `iso.nix` name → `installer/config.nix` (folded into S3).
- Consider, all taken by the user: `flock` + holders + `RM=1 or TRAN=usb`; `nmcli --offline` keyfile; `mkfs.ext4 -d` staging; `image.filePath`; ed25519 key only; guide §4 black-screen section moved into Task 1; `/stick-secrets`, `wifi.nmconnection` on both sides, `stick-wifi-profile`; "device" vs "target"; goal-prefixed check lines; `make-stick` is a package run with `nix run`; `git add -N`; drvs base is the dirty working tree; keep the VM test and list it in CLAUDE.md; fix the guide's fallback line.

Spec edited for S3 and the consider items (Design, Checks, file map, G1, G2, G5): Gate 1 reopened for those items.

Fix check round 1 (fresh sonnet agent): B1, B2, B3, S1, S2, S3, S4 all PASS, with evals and a reproduced xorriso image. New issues it raised fed round 2.

Fresh eyes (opus, sonnet; the shape had changed): no blocking.

### Round 2 (2026-12-09)

Should-fix, all taken by the user:
1. `x-systemd.device-timeout` is ignored in a unit file, so a stick without the partition stalled NetworkManager (5 min in a VM, reproduced) → `JobTimeoutSec = "15s"` plus a 60 s NetworkManager assertion.
2. `accept-flake-config` without flakes fails the nix.conf build (reproduced) → flakes on.
3. `udevadm settle` under `flock` times out after 120 s (reproduced) → no settle; partition 3 found via sysfs.
4. The test's hash rule covered the empty-SSID write → it now applies to refusal cases only.
5. install-host installed `main` blindly → it prints the commit and waits for Enter; the guide says to push first.
6. The installed laptop had no network or key → install-host copies the Wi-Fi profile to `/mnt`, and a guide step copies the key.
7. Guide gaps → the "No modesetting" entry for a black stick, typing the passphrase blind in safe-display, safe-display from boot 3 on, and `journalctl --list-boots`.

Small items, all taken:
- `lib` from `inputs.nixpkgs`;
- `has`/`or` guards in check.sh;
- the `.content` hint deleted;
- proof that the unit was skipped;
- PSK 8–63;
- `ssh-keygen -y` key check;
- `nm-online`;
- a held-disk test;
- the test runs as root;
- `git add -N` for the VM test;
- options split on commas;
- `pkgs` in `perSystem`.

Fix check round 2 (fresh sonnet agent): 1–5 and 7 PASS (1 and 2 re-measured in a VM and by a build). 6 FAILED on the guide's key-copy command: the key is root-owned and there is no `/media`. Fixed with `mount --mkdir` and `sudo install -o "$USER"`, and also:
- the refusal count;
- the MBR offsets;
- the seam line, to name `install-host`'s read and copy;
- spec G3, G5, Checks and the file map;
- the decisions entry for the job-timeout trap;
- a well-formed VM keyfile.

Re-check (fresh sonnet agent): all 5 PASS. Its nits are also fixed:
- re-insert the stick before the key copy;
- no pipe in the key copy;
- G5 wording "from boot 3 on";
- test files added to the spec's file map.

## Tasks

Task 1: base a545174, untracked at start: GLOSSARY.md, docs/features/reliable-install/{flow,plan,prior-art,spec}.md — files clean (4 files, 45+/3− of ~75; adds: check.sh, safe-display); review clean (commit 7b0447b). Bite-proof: greetd forced on in the specialisation via `extendModules` + `mkOverride 40 true` → `PASS G4 …`, `PASS G5 safe-display adds nomodeset`, `FAIL G5 safe-display has no greetd`. drvs: only deadConvertible differs.
Task 2: base 7b0447b, untracked at start: same five run files — files clean (5 files, 164+/2− of ~190; adds as listed; `perSystem` without `pkgs` until Task 3, since deadnix rejects an unused arg); review clean (commit 4490242). G3 bite-proof: the same line on deadConvertible prints `FAIL G3 installer gets no vars`. ISO builds (1.5 GB); closure grep for nix-private: 0. VM test green in 58 s: key loaded via system sudo (`Identity added`), bare node NetworkManager active at 21.6 s, profile unit skipped. drvs: only deadConvertible differs.
Task 3: base 4490242, untracked at start: same five run files — files clean (3 files, 214+/1− of ~185, under 2×; adds as listed); review: 1 Important (a re-made stick kept old secrets and prompted in mkfs) fixed in round 1 (dcba1ff: zero partition 3 before mkfs, new test case, nine PASS); re-review ADDRESSED. Tests ran as root against scsi_debug disks only.
Task 4: base dcba1ff, untracked at start: same five run files — files clean (5 files, 61+/8− of ~70; GLOSSARY.md now committed); review: 1 Important (the carried-over "two prompts" paragraph contradicted `accept-flake-config` and the pinned GitHub host key) plus 4 Minor; the controller fixed the Important and 3 Minor inline (334f257). Every other doc claim matched the code from Tasks 1–3; no private data.
Final review (opus, a545174..334f257): no Critical; 2 Important (install.sh told the user to pull the stick before install-host's last read; README still said "stock ISO") and 6 Minor. Fixed in 8c164bd with the user's yes for the two files outside the plan: findings 1–6, `IFS=` on the Wi-Fi prompts, softer re-made-stick wording. After the fix: check.sh 10/10 PASS, G3 and G4 bite (measured), make-stick-test nine PASS, only deadConvertible's drv differs. Fresh re-review (sonnet): all 8 ADDRESSED, no new breakage.

## Rulings

- 2026-12-09, Task 1: the controller ran Step 0 (drvs base) before dispatch — the base must predate any change — costs nothing if wrong. — confirmed 2026-12-09
- 2026-12-09, Task 1: implementers write bite-proofs into their report; the controller copies them into flow.md — flow.md is in no task's Files — costs a missing proof line if forgotten. — confirmed 2026-12-09
- 2026-12-09, Task 2: `perSystem` takes `{system, ...}` without `pkgs` until Task 3 uses it — deadnix fails the commit on an unused argument — costs nothing. — confirmed 2026-12-09
- 2026-12-09, Task 3: the review fix added a ninth make-stick test case (re-made stick keeps no old secrets) through the same seam; the plan's "eight PASS" is now nine — a review-fix test, not a new seam — costs nothing. — confirmed 2026-12-09
- 2026-12-09, all tasks: implementers commit on branch reliable-install (approved subagent-driven method; branch-local), one Conventional-Commit sentence, no co-author lines — costs a history rewrite if the user objects. — confirmed 2026-12-09
- 2026-12-09, Task 4 and final review: the controller fixed the review findings itself (a few one-line doc and script edits) instead of dispatching a fix subagent, then had a fresh reviewer re-check the fix wave — costs an author checking their own fix, mitigated by the re-review. — confirmed 2026-12-09
- 2026-12-09, final review: took the parked `IFS=` item and the "keeps no old secrets" wording into the fix wave (both inside the plan's Files) — costs nothing. — confirmed 2026-12-09

## Parking lot

- `installer/make-stick.sh`: PSK is briefly in nmcli argv (plan-mandated); unclear error if partition 3 is missing; lock taken after the prompts (an earlier lock would not help: `dd` reopens by path); `count=64` duplicates the partition size (Task 3 review, Minor; final review: park). — follow-up
- `docs/features/reliable-install/make-stick-test.sh`: no case for a by-id symlink to a partition or a holder on a partition; the mounted-disk case could flake on ext4 lazyinit; no case for spaces in the SSID/password (Task 3 review and fix re-review, Minor; final review: park). — follow-up
- `docs/install-from-iso.md`: "the prompt comes before `nomodeset` matters" is imprecise; the reason is that no KMS driver is in the initrd any more (Task 1 review, Minor; final review: advice correct, park). — drop
- On-laptop check: record which of the three boots is black. A black boot 2 is systemd-boot's enrollment screen, before Linux, which amdgpu cannot explain (final review). — follow-up
- No automated check covers install-host's step 7 (Wi-Fi profile copied to the new disk); only the on-laptop run does (final review, Minor). — follow-up
- `make-stick`'s sudo re-exec is untested; the test runs as root by design (final review, Minor). — drop
- /review-code findings not picked: 4 (re-check the device after `flock`), 5 (VM step running install-host to the end), 11–19 (test gaps, `64` twice, PSK in argv, names); see the audit file. — follow-up
- `docs/features/deadconvertible-hardening/check.sh` fails to evaluate (`fileSystems` topological-sort cycle); the branch touches none of its files, so pre-existing (inferred; review fix check). — follow-up
- flows (skill fix, /learn): build-feature's Finish always has the untracked run notes (flow.md, spec, plan, prior-art), so /review-code's correctness lens can never use the built-in `code-review`. The conductor should exclude the run folder from that condition, or commit the notes before the review. — follow-up

## Deviations

- Final review: `hosts/install.sh` (last message now "reboot, and remove the USB stick when the laptop powers off") and `docs/README.md:7` (guide covers the stick) were outside the plan's Files. User approved both, 2026-12-09. Confirmed at Decide, 2026-12-09.

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| G1 one stick, one command | 2, 3 | `installer/make-stick.sh:38`, `:53`; `installer/config.nix:6`, `:54`, `:74` | `make-stick-test.sh` nine PASS (root, scsi_debug); `vm-test.nix:42` key loaded; check.sh G1 ×3. Step 7 (Wi-Fi copy): on-laptop only |
| G2 stick fits the hardware | 2 | `installer/config.nix:40`, `:45`, `:48` | check.sh G2 ×3 |
| G3 secrets off the store | 2, 3 | `flake/modules/installer.nix:3` (no specialArgs); `installer/make-stick.sh:53` (`/dev/shm` stage) | check.sh G3 (bites on deadConvertible); closure grep for nix-private: 0 (measured, Task 2) |
| G4 passphrase prompt visible | 1 | `hosts/deadConvertible/config.nix:86` | check.sh G4 (bites with amdgpu in availableKernelModules); on-laptop boot not yet run |
| G5 safe way in | 1 | `hosts/deadConvertible/config.nix:89` | check.sh G5 ×2 (greetd line bites) |
| G6 guide per boot | 4 | `docs/install-from-iso.md` §2–§4 | Task 4 review: every doc claim checked against the code |

## Review

Verdict: ready (0 fix before merge, 19 worth doing; 4 dropped, 7 settled by recorded decisions). Audit: [docs/audits/2026-12-09-review-reliable-install.md](../../audits/2026-12-09-review-reliable-install.md). Fixed (picks 1, 2, 3, 6, 7, 8, 9, 10): `nos` from safe-display stays in it (`/etc/specialisation`), make-stick builds the Wi-Fi keyfile before writing and shows ssh-keygen's reason, the VM test asserts NetworkManager loaded the profile, and four doc fixes. Fix check: all PASS. Not picked: 4, 5, 11–19 (Parking lot).

## Learned

- `docs/solutions/sudo-in-runtimeinputs-not-setuid.md` (solutions note): `sudo` in `writeShellApplication` `runtimeInputs` shadows the setuid wrapper.
- Parking lot: the flows build-feature/review-code conductors (skill fix).
- Not kept (already recorded): ISO `fileSystems` override and `JobTimeoutSec`, `sfdisk --append` on the hybrid ISO, nh's `/etc/specialisation` (all in `docs/decisions.md`); the worktree session's command guard (memory `dcg-blocks-branch-delete`).

## Run verdict

Worked as a whole: yes; clean: yes (user, 2026-12-09).
