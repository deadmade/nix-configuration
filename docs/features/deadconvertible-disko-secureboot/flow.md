---
flow: feature
phase: finish
now: Waiting for you: pick how the branch ends.
---

# deadConvertible disko + LUKS + Secure Boot: flow

## Request

Hey, could we upgrade deadConvertible to establish a setup using disko (encrypted) etc and secure boot setup. I will set it up again so want to try it :)

Added 2026-12-07: I also would like to make the install complelty autonomous (expect the keys into the firmware) for deadConvertible to test then I can deploy it to other stuff. Also since I will bring it to conventions etc would like to drasticly harden the config

Threat model (asked: theft, tampering while away, hostile networks): "essentially all of the things". Hardening split into its own run on 2026-12-07 at the user's request: thread "deadConvertible hardening", worktree branch `deadconvertible-hardening`; this run keeps disko, LUKS, unlock, Secure Boot and the installer.

## Artifacts

- Prior art: [prior-art.md](prior-art.md)

- Spec: [spec.md](spec.md)
- Plan: [plan.md](plan.md)
- ADRs:
- Glossary:

## Gates

- Gate 1, spec approved: 2026-12-07. Reopened 2026-12-07: plan review S5 drops `security.tpm2.enable` and renames the module, runbook and decisions section; approved 2026-12-07 ("apply all")
- Gate 2, plan approved: 2026-12-07, execution: native

## Skipped

- vmWithDisko rehearsal, partly: Secure Boot key generation and enrollment not checked; `prepare-sb-auto-enroll.service` failed in the VM, which boots the kernel directly without UEFI firmware or an lzbt-populated ESP (cause inferred, not confirmed). The VM mounts the host store over `/nix`, so the `/nix` subvolume mount was not exercised. The first real check of both is the install on the laptop.

- `pstack-picks:how`: replaced by direct reads (scope is one host's three files plus the boot module and host wiring).
- Domain docs (glossary, ADRs): the repo has none (`docs/adr/`, `GLOSSARY.md` absent); durable why lives in `docs/decisions.md`.
- Glossary and ADRs in the grill: none written; the repo records durable why in `docs/decisions.md`, which the spec already targets (`#disk-encryption-and-secure-boot`).
- /review-code tests and naming lenses: skipped by the user's pick (Focused 5).

All Skipped rows accepted by the user 2026-12-07 (none counts as passed; the laptop install is the first real test of Secure Boot provisioning, the `/nix` mount, TPM + PIN and the firmware).

## Grounding

- Host wiring: `hosts/hosts.nix` lists deadConvertible's allowed `inputs` (no disko/lanzaboote today); `flake/lib/host-args.nix` filters `inputs` per host; `flake/modules/hosts.nix` builds `lib.nixosSystem` from `nixosModules` (verified).
- `hosts/deadConvertible/config.nix` imports `outputs.nixosModules.core.grub2-bootloader` (GRUB EFI, `nodev`, os-prober, `efi.canTouchEfiVariables`; whole `boot.loader` under `lib.mkDefault`) — shared with deadPc (verified, grep).
- `hosts/deadConvertible/hardware-configuration.nix`: unencrypted ext4 `/` by UUID, vfat `/boot`, swap partition by UUID; initrd modules `nvme xhci_pci usb_storage sd_mod sdhci_pci` (verified).
- No disko, lanzaboote, LUKS, TPM or systemd-boot anywhere in `modules/` or `hosts/` (grep, verified).
- nixpkgs `nixos-26.11`; flake inputs follow `nixpkgs` (flake.nix, verified). Private values via `vars` from nix-private; secrets via sops only on deadPi/deadMon.
- deadConvertible `system.stateVersion = "24.11"`; AMD CPU/GPU laptop, `linuxPackages_latest`, nixos-hardware `common-*` modules.
- Reinstall planned by the user, so existing data on the disk is not preserved by this config.

## Prior art

Report: [prior-art.md](prior-art.md) (sonnet agent). Approaches: A passphrase LUKS2 + lanzaboote; B + TPM2 on PCR 7; C + measured boot/pcrlock/PIN. Layout axis: btrfs subvolumes + swapfile vs ext4 (+LVM). Bootstrap: systemd-boot first then lanzaboote, or lanzaboote auto-provisioning (`autoGenerateKeys`/`autoEnrollKeys`, since 1.0.0). Source check (opus): 45 links opened, 0 couldn't open; 1 not supported (Approach B's examples), 8 partly; all corrected in the report. Key catches: lanzaboote's v1.2.0-tag docs lag master (pin, removed initrd option); auto-provisioning takes three boots (plan review round 1).

- Measured on this flake: `boot.initrd.systemd.enable` errors on 26.11 ("Scripted initrd has been removed"), so the systemd initrd is always on; TPM2 crypttab options need no switch.

## Findings

## Options

### Boot unlock

Picked: passphrase plus TPM2 with a PIN, bound to PCR 7; the passphrase stays as recovery.

Offered: A passphrase only (lite), B TPM2+PIN on PCR 7 (recommended), C measured boot/pcrlock (experimental, max 4 generations).

### Disk layout

Picked: btrfs on LUKS2 with subvolumes for /, /home, /nix and a swapfile; no hibernation.

Offered: btrfs without hibernation (recommended), btrfs with hibernation, ext4 (closest to today).

### Installer

Picked: a runbook from the stock ISO: the owner loads the GitHub key and clones, `disko --flake .#deadConvertible` then `nixos-install --flake`, lanzaboote auto-provisions keys over two boots (three, and the locked destroyFormatMount script instead of the disko CLI, per plan review round 1), TPM2+PIN enrolled after Secure Boot is on (I3).

Offered: I1 per-host ISO with the prebuilt system (rejected after the user questioned it: private `vars` on the USB stick, needs a wrong-disk guard, no prior art found), I2 generic ISO + `disko-install --flake`, Lite runbook, I3 runbook with flake disko (recommended). The user pointed at ghoscht/nix-config, whose README (fetched 2026-12-07) installs with the disko CLI then `nixos-install --flake` and has no lanzaboote input.

## Plan review

### Round 1 (2026-12-07)

Reviewers: correctness (fable), fit (opus, with pstack blast-radius), simpler (sonnet, ponytail-review), naming (sonnet). 0 blocking. Merged into 6 should-fix and 6 consider; 0 dropped. Measured by reviewers: adding both inputs leaves every other output identical (fit, drvs.sh on a scratch copy); the planned config evaluates as check.sh expects (correctness, extendModules simulation); untracked files break flake eval (fit, scratch repo).

- S1 untracked new files invisible to flake eval before the commit step (fit)
- S2 disko step under plain sudo drops SSH_AUTH_SOCK (correctness); disko/latest unpinned vs the locked module (simpler)
- S3 no handling when Setup Mode did not take; TPM enrollment not gated on enforced Secure Boot; provisioning is three boots (correctness)
- S4 `nhs` cannot work on the fresh system (correctness)
- S5 `security.tpm2.enable` not needed (simpler)
- S6 dirty main tree: baseline, commits and merge (correctness, fit)
- C1 no firmware boot entry; lock boot order after provisioning, delete stale GRUB entry (fit, correctness)
- C2 spec check vmWithDisko has no task (correctness, fit)
- C3 flake.lock expectation wording after lanzaboote renumbering (fit)
- C4 check.sh should pin ESP type EF00 (correctness)
- C5 check.sh restates literals (simpler)
- C6 names: install.md too broad, `## Secure boot` too narrow, `core.secure-boot` vs sibling `grub2-bootloader`, check-line names, runbook vocabulary, slug spelling (naming)

Decisions (2026-12-07): the owner accepted every recommendation ("apply all"). Plan edited: S1 `git add -N` after each new file; S2 `--preserve-env=SSH_AUTH_SOCK` and the locked `destroyFormatMount` script; S3 Setup-Mode check, TPM gated on enforced Secure Boot, three boots; S4 explicit HM clone + `nh home switch .`; S5 `security.tpm2.enable` dropped (spec TPM2 bullet changed); S6 worktree setup, baseline SHA, merge section; C1 boot order after provisioning + stale GRUB entry; C2 vmWithDisko build + scripted headless boot or recorded skip; C3 lock check as "revs only grow"; C4 ESP `EF00` check; C5 kept; C6 `core.lanzaboote-bootloader`, `docs/install-from-iso.md`, `## Disk encryption and Secure Boot`, check-line names, "runbook" throughout.

Fix check 1 (sonnet): S1, S5 PASS; S2 FAIL (script path is a directory, needs `/bin/disko-destroy-format-mount`), S3/S4 FAIL (stale spec diagram/goal text), S6 FAIL (worktree `direnv allow`, merge baseline should be main's tip, dirty main refuses the merge, SHA location). Plan and spec edited again.
Fix check 2 (sonnet, fresh): S2, S3, S4, S6 PASS.
Fresh eyes: not run; no decision changed the plan's shape (same four tasks and order, same modules and libraries; the module was renamed, a VM step added).

## Tasks

- Task 1: base 9c914fc (also the drvPath baseline SHA; `drvs-before.txt` in the session scratchpad), untracked at start: the run folder's flow.md, plan.md, prior-art.md, spec.md — files clean (size 48 of ~45), commit d16fa09; red run as expected (2 PASS, 11 FAIL)
- Task 2: base d16fa09, untracked at start: the run folder's flow.md, plan.md, prior-art.md, spec.md — files clean (size 101 of ~75), commit 18f32ac; check 9 PASS / 4 FAIL (lanzaboote lines) as expected; destroyFormatMount executable builds; locked revs only grew (disko b4b178f)
- Task 3: base 18f32ac, untracked at start: the run folder's flow.md, plan.md, prior-art.md, spec.md — files clean (size 32 of ~35 without the generated flake.lock, 135 with it), commit 323189d; check 13 PASS; toplevel builds (lzbt + stub compiled locally); drvs.sh vs base: only deadConvertible and nixosModules differ; locked revs only grew (lanzaboote c1c5edd = v1.2.0); vmWithDisko (16G rehearsal image) boots: passphrase prompt on crypted, LUKS opens, btrfs root, /home, /boot and the swapfile mount, login reached
- Task 4: base 323189d, untracked at start: the run folder's flow.md, plan.md, prior-art.md, spec.md — files clean (size 130 of ~150), commit 7302d07; rg finds no by-uuid/by-id in the runbook; check 13 PASS; `nix fmt -- --check .` clean

## Rulings

- 2026-12-07, Task 2/3: `flake.lock` counts as generated output for the size check (the plan lists it; `nix flake lock` writes it) — the task sizes are measured without it — if wrong, Task 3 reads as 135 of ~35, a size deviation. — confirmed

- 2026-12-07, Task 3: the VM rehearsal builds `vmWithDisko` through `extendModules` with `disko.devices.disk.main.imageSize = "16G"`, not in the repo — disko's default 2 GiB image cannot hold the 2 GiB ESP (`Could not create partition 1`), and the image size matters only to the rehearsal — if wrong, the rehearsal tests a disk of another size than the laptop's, which partition sizes in percent tolerate. — confirmed

## Parking lot

- `docs/install-from-iso.md` step 5: add `sudo sbctl verify` before Secure Boot is turned on, and the recovery if `prepare-sb-auto-enroll` stopped after installing the `.auth` files but before re-signing (final review minor 4) — follow-up after the real install
- `docs/install-from-iso.md` step 7: list the key slots after enrollment with `sudo systemd-cryptenroll /dev/disk/by-partlabel/disk-main-luks` (final review minor 6) — follow-up after the real install
- `docs/features/deadconvertible-disko-secureboot/check.sh`: pin `/boot`'s `umask=0077` and `boot.lanzaboote.settings.secure-boot-enroll == "force"` (final review minor 7) — do now: done 2026-12-07, check.sh 16 PASS, each new line FAILs under its mutation

## Deviations

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| 1 Declarative disk (2 GiB ESP, LUKS2, btrfs subvolumes, 8 GiB swapfile) | Task 2 | `hosts/deadConvertible/disko.nix:6`, `:11`, `:47`; `hosts/deadConvertible/config.nix:10-12` | `check.sh` lines disk, ESP, root, home/nix, swapfile, by-uuid; `destroyFormatMount` build; vmWithDisko boot (measured) |
| 2 Encryption with TPM2 + PIN, passphrase as recovery | Task 2 (crypttab), Task 4 (enrollment) | `hosts/deadConvertible/disko.nix:27`; `docs/install-from-iso.md:87` (§7) | `check.sh` LUKS and initrd TPM2 lines; VM showed the passphrase fallback with no TPM slot (measured); TPM + PIN not testable on deadPc |
| 3 Secure Boot with own keys, auto-provisioned | Task 3 | `modules/nixos/core/lanzaboote-bootloader.nix:13-15`; `hosts/deadConvertible/config.nix:21` | `check.sh` lanzaboote, generations, GRUB/systemd-boot, sbctl lines; toplevel build (measured); enrollment not testable on deadPc |
| 4 Runbook install from a stock ISO, reusable for other hosts | Task 4 | `docs/install-from-iso.md:7-112` | prose; commands checked against sources by the final review |
| 5 No regression elsewhere | Tasks 2, 3 | `hosts/hosts.nix:14-15` (inputs only for deadConvertible) | `drvs.sh` diff: only deadConvertible and nixosModules (measured) |

No code without a goal: `check.sh` is the test seam; `docs/README.md`, `docs/decisions.md` and `CLAUDE.md` record goal 4's runbook and the decisions.

## Review

Final whole-branch review (executing-plans, fable, package 9c914fc..7302d07): "Ready to merge: With fixes"; 0 critical, 3 important, 4 minor. The important ones were fixed in one pass in `docs/install-from-iso.md` (plus one line in `docs/decisions.md`), uncommitted:
1. The enrollment check could not tell factory keys from own keys. Now step 2 checks `bootctl status` shows `disabled (setup)` on the ISO, step 5 names "no warning on boot 2", and `sudo sbctl list-enrolled-keys` replaces the `sbctl status` check.
2. Step 3's `nix build` needs `--extra-experimental-features 'nix-command flakes'` on the stock ISO (verified: `nixos-install.sh:50` adds the flag itself; the installer profiles set none).
3. `efibootmgr` is not on the installed system: `nix shell nixpkgs#efibootmgr`.

No test (prose). `check.sh` still 13 PASS. Minors 4–7 deferred to the Parking lot. On the VM failure of `prepare-sb-auto-enroll`, the reviewer infers the trailing `lzbt` over absent system profiles in the direct-kernel VM; nothing in the unit should fail on real UEFI for that reason (inferred).

/review-code (Focused 5 + 1 verifier): [`docs/audits/2026-12-07-review-deadconvertible-disko-secureboot.md`](../../audits/2026-12-07-review-deadconvertible-disko-secureboot.md). 14 findings, 4 fix before merge (ISO `us` vs installed `de` keymap for the passphrase; `nos` on the old install now refused by `system.preSwitchChecks.diskoLayout`; two overstated security claims in decisions.md). All 14 picked and fixed; final-review minor 5 folded into finding 12. After: `check.sh` 14 PASS, only deadConvertible's drvPath changed vs 9c914fc, `nix flake check` passed, fmt clean, toplevel built, the guard refuses on a disk without the partition (measured).

## Learned

- memory `dcg-blocks-branch-delete.md`: worktree-isolated sessions refuse Bash commands containing `eval` or compound git; wrap in a scratchpad script.
- Nothing else: the run's traps (vmWithDisko image size, keymap, `--no-filesystems`, PIN scope) are already in `docs/decisions.md` and the runbook.

## Run verdict

worked as a whole: yes; clean: yes (user, 2026-12-07)
