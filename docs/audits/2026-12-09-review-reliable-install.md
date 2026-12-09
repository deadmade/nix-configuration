# Review: reliable-install

branch: reliable-install ← main (merge-base a545174), 15 files, +499 −14, 7 commits; HEAD 8c164bd, untracked: the run's notes only. Called inline from build-feature (`docs/features/reliable-install/flow.md`), execution subagent-driven with per-task reviews and a final whole-branch review.

Checks (measured at 8c164bd): `nix flake check` all checks passed; `bash docs/features/reliable-install/check.sh .` 10/10 PASS; `sudo bash docs/features/reliable-install/make-stick-test.sh` nine PASS; VM test (`nix build --impure --expr 'import ./docs/features/reliable-install/vm-test.nix { … }'`) green; `docs/features/refactor-nix-configuration/drvs.sh`: only deadConvertible's toplevel differs from the base.

Lenses: correctness (sonnet, neutral brief: the built-in code-review needs a tree with no untracked files), lean (opus), tests (flows:pr-test-analyzer, sonnet), docs + CLAUDE.md improver (sonnet), security + risk combined (opus), naming-domain + pattern + meaning combined (sonnet); combining was the user's pick. Verifier: one fresh opus agent.

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1 | minor | `hosts/deadConvertible/config.nix:89` | `nos` run from inside `safe-display` switches to the main config, because nh reads `/etc/specialisation`, which the specialisation doesn't set. greetd/Hyprland then start on tty1 under nomodeset. | confirmed: eval `environment.etc ? specialisation` = false; nh 4.5.2 binary strings; greetd start inferred | `environment.etc.specialisation.text = "safe-display";` in the specialisation | worth doing |
| 2 | minor | `installer/make-stick.sh:26-53` | An SSID over 32 bytes passes the prompts and fails in `nmcli --offline` only after `dd`/`sfdisk`/zeroing. The stick is left with a zeroed p3 and no filesystem. | confirmed: nmcli exits 2 "is not valid" (measured) | build the keyfile before `exec 9<` (line 33) | worth doing |
| 3 | minor | `installer/config.nix:68`, `vm-test.nix:38` | No test shows NetworkManager loaded the profile. Removing `before = ["NetworkManager.service"]` still passes. | confirmed (mutation read) | `withSecrets.succeed("nmcli -t -f NAME connection show \| grep -qx test-wifi")` | worth doing |
| 4 | minor (security) | `installer/make-stick.sh:13-36` | The device is checked before three prompts and `dd` reopens it by path. A stick swapped mid-prompt for another removable disk under the same sdX gets written. | plausible | after `flock`, re-run lines 13-20 and compare `lsblk -dno SERIAL` with the value from before the prompt | worth doing |
| 5 | minor | `installer/config.nix:23-36` | install-host past `ssh-add` (pull, Enter, install.sh call, Wi-Fi copy, `$2` key arg) is never exercised; deleting lines 34-36 passes every test. | confirmed (mutation read) | VM: `url.insteadOf` to a local bare repo + stub `hosts/install.sh`; assert the copied profile, mode 600 | worth doing |
| 6 | low | `installer/make-stick.sh:10` | A passphrase-free key with mode 644 is refused as "not a passphrase-free private key". ssh-keygen's "bad permissions" reason is hidden. | confirmed: ssh-keygen exits 255 "bad permissions" (measured) | drop `2>&1` | worth doing |
| 7 | low | `docs/decisions.md:127` | "One configuration, no relaxed boot entry." is false now that `safe-display` exists. | confirmed (quote) | append "(the temporary `safe-display` entry excepted)" | worth doing |
| 8 | low | `docs/decisions.md:134`, `:266`; `CLAUDE.md:68` | The two black-screen causes (IOMMU/busmaster vs amdgpu in the initrd) don't point at each other. The route omits `#deadconvertible-hardening`. | confirmed (quotes) | cross-link both bullets; add the anchor to the route | worth doing |
| 9 | low | `docs/install-from-iso.md:99`, `docs/decisions.md:267` | Removing `safe-display` as the docs say makes check.sh's two G5 lines FAIL, with no note. | confirmed | add "and drop check.sh's G5 lines" | worth doing |
| 10 | low | `hosts/install.sh:2` | The header says "run from the stock ISO"; install-host on the stick runs it too. | confirmed (quote) | "run from the installer stick (via install-host) or a stock ISO" | worth doing |
| 11 | low | `make-stick.sh:30`, `make-stick-test.sh:106` | The Wi-Fi password's upper bound (63) is untested; `-le 100` survives. A 64-char PSK is written silently. | confirmed (nmcli accepts 64 chars, measured) | add a 64-char case to `bad_key_or_password` | worth doing |
| 12 | low | `make-stick.sh:26`, `:28` | `IFS=`/`-r` are untested (fixtures have no spaces or backslashes). | confirmed | fixtures with a space and a backslash in `wrote_all` | worth doing |
| 13 | low | `make-stick.sh:2`, `:18` | A holder on a partition and a by-id symlink argument are untested; deleting `realpath` or the partition glob survives. | confirmed | dmsetup case on `${disk}1`; a by-id path case | worth doing |
| 14 | low | `make-stick.sh:38`, `:44` | 64 MiB is written twice; a future change to one zeroes only part. | confirmed | one `size_mib=64` | worth doing |
| 15 | low (security) | `make-stick.sh:50` | The Wi-Fi PSK sits in nmcli's argv; deadPc's `/proc` has no hidepid. | confirmed (mount options measured) | write the keyfile from a heredoc | worth doing |
| 16 | low | `docs/install-from-iso.md:94` | "comes before `nomodeset` matters" is imprecise; the advice is right. | confirmed | "no KMS driver is in the initrd any more, so …" | worth doing |
| 17 | low | `make-stick.sh:11` | The non-root `exec sudo` path never runs in a test. | confirmed | stub-sudo case as an unprivileged user | worth doing |
| 18 | low | `make-stick-test.sh:42`, `:59`, `:111` | `newdisk` breaks the file's underscore pattern; `head64` returns a hash; `ms` is vague. | confirmed | `new_disk`, `head_hash`, `make_stick` | worth doing |
| 19 | low | `make-stick.sh:41`, `:44`, `:53` | `part` holds the secrets partition; too broad. | confirmed | `secrets_part` | worth doing |

Dropped (no case): 4 — C3 why-comment at `installer/config.nix:53` (repo precedent for inline trap comments), C5 redundant `chown` in vm-test.nix, C19 CLAUDE.md layout proposals, C24 `install-host` name.

Settled: C10 MBR window 446–509 — plan.md:63, :196
Settled: C11 G3 checks named keys — plan.md:126, spec.md:107
Settled: C22 smaller ISO leaves old secrets past p3 — flow.md (final-review ruling), docs/decisions.md:270
Settled: C25 `safe-display` name — spec.md:31, GLOSSARY.md:7
Settled: C26 check.sh bindings `c s inst has i` — plan.md:81, :119
Settled: C29 G1 labels on install-host/mount/ninth case — plan.md:123-125, :180
Settled: C30 `con-name wifi` — plan.md:214, :42

Picks: 1, 2, 3, 6, 7, 8, 9, 10
Fixed 2026-12-09: 1 (check.sh "G5 nos from safe-display stays in it" FAIL before, PASS after)
Fixed 2026-12-09: 2 (make-stick-test `bad_key_or_password` 36-byte SSID case FAIL before, PASS after)
Fixed 2026-12-09: 3 (VM test green with the `nmcli connection show` line; fix check: catches NM started before the copy)
Fixed 2026-12-09: 6 (make-stick-test mode-644 key case FAIL before, PASS after)
Fixed 2026-12-09: 7
Fixed 2026-12-09: 8
Fixed 2026-12-09: 9
Fixed 2026-12-09: 10
Fix check (fresh sonnet agent): all 8 PASS; keyfile byte-identical to the old path (uuid masked), errexit stops on a failed `$(nmcli …)`.

## Tasks

Fix 1, 2, 3, 6, 7, 8, 9, 10: base 8c164bd, untracked at start: docs/features/reliable-install/{flow,plan,prior-art,spec}.md, this file — files clean (9 files, 20+/10−; each in its finding's files).

## Rulings

## Parking lot

- Findings 4, 5, 11–19 (not picked).
- `docs/features/deadconvertible-hardening/check.sh` fails to evaluate (`fileSystems' can't be topologically sorted … cycle`) at HEAD; the branch touches none of its files, so pre-existing (inferred, not run on the merge-base).

## Deviations

## Skipped

- The built-in `code-review` skill for the correctness lens: the tree has untracked run notes; the neutral brief ran instead.
- Lens independence for security+risk and the three naming lenses: combined into two agents at the user's pick (2026-12-09).

## Run verdict

Called inline from build-feature; the verdict is in docs/features/reliable-install/flow.md (worked: yes; clean: yes).
