---
flow: fix
phase: done
now: Done: PR handed over for fix/low-severity-cleanup.
---

# Low-severity cleanup: flow

## Request

low-severity-cleanup — lower-severity findings from a full-repo /code-review on 2026-12-04, run as one /flows:fix set:

1. `modules/nixos/desktop/printing.nix` is imported by no host, so deadPc lost the avahi block it had. Importing it on deadConvertible would fail evaluation: nixsecauditor rejects UDP 5353, which that host already lists. Decide with the user whether deadPc should import it.
2. `modules/nixos/desktop/logitech.nix:12-23`: logiops has no `restartTriggers` and no `Restart`.
3. `overlays/default.nix:9-14`: the `flake-inputs` overlay has latent bugs; identify and fix them.
4. Settings that do nothing — fix the key or remove: GRUB `fontSize`; the bat template hook; LibreWolf's `Bookmarks` and `InstallAddonsPermission` policy types; superfile `zoxide` (the key is `zoxide_support`); bluetooth `General.Enable`.
5. `docs/features/ssh-keys-secrets/flow.md:100`: host-reachability prose, which CLAUDE.md's private-data rule forbids; remove it.
6. `docs/decisions.md`: the Ebook2audiobook entry describes a package that no longer exists; remove or correct it.

Constraints: nothing private in repo, commits or flow.md; never deploy, switch or push; unaffected hosts keep their drvPaths; commits only at Decide. Other sessions own deadPi, deadMon, deadConvertible, `homeConfig.nix`/`podman.nix` and Hyprland `config.nix` beyond the items listed.

## Artifacts

- Baseline drvPaths (before any change, scratchpad, not committed): `drvs-before.txt` from `docs/features/refactor-nix-configuration/drvs.sh`.

## Gates

- Gate 1, cause approved: 2026-12-04
- Gate 2, review-code: report: 2026-12-04 (picks 1–5)

## Skipped

- pstack `interrogate` before the review lenses: offered, user skipped it (2026-12-04). Accepted by the user at Decide (2026-12-04).
- naming-domain and naming-meaning lenses: no glossary or spec, and no names added in source or tests (only the upstream-defined key `zoxide_support` and the check script). Accepted by the user at Decide (2026-12-04).
- Grounding ran inline (rg over host imports, `nix eval`, upstream source read from the store) instead of pstack `how`/`blast-radius`; no upstream issue search, since each claim was checked against the upstream source itself. Accepted by the user at Decide (2026-12-04).
- Built-in `code-review` for the correctness lens: tree uncommitted, the neutral ponytail brief ran instead. Accepted by the user at Decide (2026-12-04).

## Grounding

- History: the repo history starts at `6194e83` (fresh history), so `git log` gives no recent-change signal for any of these files, and "deadPc lost the avahi block it had" cannot be checked against history.
- Importers (rg `hosts/`): `grub2-bootloader` and `bluetooth` → deadPc, deadConvertible; `logitech` → deadPc; `browser.librewolf`, `core.homeConfig` (superfile), hyprland/`noctalia.nix` (bat hook) → home@deadPc, home@deadConvertible; `printing` → none.
- Overlays: NixOS applies only `unstable-packages` + `modifications` (`modules/nixos/core/defaults.nix:3-6`); Home Manager applies all four (`modules/home-manager/core/nixConfig.nix:3`), built per host from its input allowlist (`flake/lib/host-args.nix:11`). Nothing in the repo reads `pkgs.inputs.*` (rg).
- Expected drvPath changes: deadPc (logiops, bluetooth, printing if picked), deadConvertible (bluetooth), home@deadPc and home@deadConvertible (librewolf, superfile, bat hook). Unchanged: deadPi, deadT3, deadMon, devShell; GRUB `fontSize` and the overlay fix are expected to leave every drvPath unchanged.

## Findings

All on 2026-12-04, worktree at `7ef156d`, clean tree.

**F1 printing** (measured). `rg printing hosts` → no hits; deadPc and deadConvertible eval `services.printing.enable = false`, `services.avahi.enable = false`. `extendModules` with `printing.nix`: deadPc evaluates (`…-nixos-system-deadPc-….drv`); deadConvertible fails: `security.nixsecauditor.rules.firewall-allowed-ports: matches must have unique id, but the following are duplicated: "allowedUDPPorts_5353"` (its own `allowedUDPPorts` lists 5353, avahi `openFirewall` adds it again). Not a bug in the module; a decision.

**F2 logiops** (measured). deadPc `systemd.services.logiops` → `restartTriggers = []`, `serviceConfig` has no `Restart`; live `systemctl show logiops` → `Restart=no`. Cause: the unit is hand-written and reads `/etc/logid.cfg` at runtime, so a config change neither changes the unit nor restarts it on switch, and a crash leaves it dead. `startLimitIntervalSec = 0` is set, which only matters with a restart policy. Upstream nixpkgs has `services.logiops` (`nixos/modules/services/hardware/logiops.nix`), whose unit also has no `Restart=` (packaged `logid.service`, verified).

**F3 `flake-inputs` overlay** (measured), two bugs:
- `final.system` is a deprecated alias: forcing `pkgs.inputs` in home@deadPc prints `evaluation warning: 'system' has been renamed to/replaced by 'stdenv.hostPlatform.system'` (nixpkgs `pkgs/top-level/aliases.nix:2696`, `warnAlias`; it becomes an error with `allowAliases = false`).
- `legacyPackages` wins outright over `packages`: inputs that expose both lose every `packages` attr. Measured hidden attrs: home-manager (`home-manager`, `docs-html`, …), sops-nix (`sops-install-secrets`, `ssh-to-pgp`, …), git-hooks (`default`).
Latent: no consumer reads `pkgs.inputs.*` today, and NixOS doesn't apply the overlay.

**F4a GRUB `fontSize`** (verified + measured). Both hosts eval `font = …/grub-2.14/share/grub/unicode.pf2`, `fontSize = 48`, `theme = ""`. nixpkgs `grub.nix:139` uses `convertedFont` (the only reader of `fontSize`, `:157`) only when `font` isn't a `.pf2`; option doc `:594`: "Ignored unless `font` is set to a ttf or otf font."

**F4b bat hook** (measured). `noctalia.nix:205` adds `bat cache --build` to `hooks.colors_changed`. The bat community template's own `post_hook` (`~/.local/state/noctalia/community-templates/bat/template.toml` → `apply.sh`) already runs `bat cache --build` after writing the theme, so the hook repeats it.

**F4c LibreWolf policies** (verified + measured). Firefox 161 `policies-schema.json` (from LibreWolf's `omni.ja`): `Bookmarks` is `array` of `{Title, URL, …}`; `InstallAddonsPermission` is `object {Allow: [origin], Default: bool}`. Ours: `Bookmarks = false`, `InstallAddonsPermission = "Allow"`, both present in the built `policies.json`. `EnterprisePoliciesParent.sys.mjs:247-252` reports `Invalid parameters specified for …` and `continue`s, so both are dropped. LibreWolf's own policies already set `NoDefaultBookmarks = true` and `ExtensionSettings."*".installation_mode = "allowed"`.

**F4d superfile `zoxide`** (verified + measured). `~/.config/superfile/config.toml` has `zoxide = true`; superfile's `src/internal/common/config_type.go:114` reads `toml:"zoxide_support"`, default `false` (`superfile_config/config.toml:171`), and `config_function.go:79` only starts the zoxide client when `ZoxideSupport` is set.

**F4e bluetooth `General.Enable`** (verified + measured). BlueZ 5.87 `src/main.c:71-93` `supported_options` for `[General]` has no `Enable`; live journal: `bluetoothd[…]: src/main.c:check_options() Unknown key Enable for group General in /etc/bluetooth/main.conf`. (`Enable=Source,Sink,…` was a BlueZ 4 `audio.conf` key.)

**F5 ssh-keys-secrets flow.md** (verified). Line 100's Q12 sentence is host-to-host deployment/reachability prose that CLAUDE.md's private-data rule (homelab topology) forbids. Not restated here.

**F6 Ebook2audiobook** (verified). `docs/decisions.md:138-142` names `pkgs/ebook2audiobook/default.nix` and `hosts/deadPc/config.nix`; `pkgs/` has no such dir, rg finds no `ebook` in `hosts/` or `pkgs/`.

**Phase 4 runs** (author's, measured, 2026-12-04):

- `bash docs/features/low-severity-cleanup/check.sh .` before the fix: all 10 lines `FAIL` (eval succeeded, so each FAIL is the value, not an error). After: all 10 `PASS`.
- `drvs.sh` against the baseline: only deadPc, deadConvertible, home@deadPc, home@deadConvertible changed; deadPi, deadT3, deadMon, devShell, module registries, deploy nodes and net0 hashes unchanged.
- `nix-diff`: deadConvertible differs only in `bluetooth/main.conf` (so dropping GRUB `fontSize` changed no derivation); deadPc in `main.conf` and `unit-logiops.service` (+ `X-Restart-Triggers-logiops`); home@deadPc in librewolf `policies.json`, `superfile-config.toml`, `noctalia-config.toml` and what depends on them (the overlay change touches no derivation).
- Built and read: deadPc `main.conf` (no `Enable`), `logiops.service` (`Restart=on-failure`, `RestartSec=1`, `X-Restart-Triggers=…`), home@deadPc generation (`zoxide_support = true`, `colors_changed = ["hyprctl eval '_G.noctalia_apply()'"]`, policies without `Bookmarks`/`InstallAddonsPermission`).
- `nix flake check --no-build`: all checks passed. `nix fmt -- --check modules overlays`: clean.

**Phase 5 proof** (fresh sonnet agent, 2026-12-04): fixed snapshot `330d7b9` (`git stash create` over HEAD `7ef156d`) extracted with `git archive`; `check.sh` there → 10 × PASS. Same tree with the 9 Files restored from `7ef156d` (`diff -rq` lists exactly those 9) → 10 × FAIL, no `FAIL eval`. Both trees deleted afterwards.

## Options

### F1 printing

Picked: C, leave it (user, Gate 1). No task.

- A. deadPc imports `outputs.nixosModules.desktop.printing` (CUPS + Canon drivers + avahi mDNS, opens UDP 5353). Files: `hosts/deadPc/config.nix`.
- B. Delete `modules/nixos/desktop/printing.nix` (no host wants it). Files: that file.
- C. Leave it.
Recommendation: A if you print from deadPc (the module names two Canon driver packages, so it served a real printer); else B. deadConvertible stays out of scope (its 5353 entry is another session's file).

### F2 logiops

Picked: A, `restartTriggers` + `Restart = "on-failure"` + `RestartSec = 1`.

- A. Add `restartTriggers = [config.environment.etc."logid.cfg".source]`, `serviceConfig.Restart = "on-failure"` and `RestartSec = 1` (with `startLimitIntervalSec = 0`, no delay would spin a crash loop). Files: `modules/nixos/desktop/logitech.nix`.
- B. Switch to upstream `services.logiops` with the config in Nix (store path restarts it on change), rename the udev rule to `logid.service`, still add `Restart`. Bigger, translates the whole libconfig.
Recommendation: A.

### F3 flake-inputs overlay

Picked: A, `stdenv.hostPlatform.system` and `legacyPackages // packages`.

- A. Use `final.stdenv.hostPlatform.system` and merge `legacyPackages // packages` (packages win on a name clash). Files: `overlays/default.nix`.
- B. Delete the overlay (unused) and the `pkgs.inputs.<flake>` mentions in CLAUDE.md/`docs/architecture.md`.
Recommendation: A — you asked for a fix, and CLAUDE.md documents `pkgs.inputs` as a feature.

### F4 no-op settings

Picked: remove GRUB `fontSize`; remove the bat hook line; remove both LibreWolf policies; rename superfile `zoxide` → `zoxide_support`; remove bluetooth `Enable`.

- a GRUB: A remove `fontSize` (recommended, no behaviour change); B set `font` to a TTF so 48 takes effect (visible boot change, unverifiable without a reboot). Files: `modules/nixos/core/grub2-bootloader.nix`.
- b bat: remove the `"bat cache --build"` hook line. Files: `modules/home-manager/windowManager/hyprland/noctalia.nix`.
- c LibreWolf: remove `Bookmarks` and `InstallAddonsPermission` (recommended; the correct `InstallAddonsPermission.Default = true` equals the default). Files: `modules/home-manager/browser/librewolf.nix`.
- d superfile: rename `zoxide` → `zoxide_support` (turns the integration on, as intended). Files: `modules/home-manager/core/homeConfig.nix`.
- e bluetooth: remove `Enable`. Files: `modules/nixos/desktop/bluetooth.nix`.

### F5 private prose

Picked: A, remove the Q12 sentence.

- A. Remove the Q12 sentence from line 100 (recommended). B. Remove the whole Q11–Q15 line. History keeps the text either way; rewriting history is out of scope. Files: `docs/features/ssh-keys-secrets/flow.md`.

### F6 Ebook2audiobook

Picked: A, remove the section.

- A. Remove the section (recommended). B. Replace with a one-line "removed" note. Files: `docs/decisions.md`.

### Regression check

Picked: `check.sh` (per-finding eval/rg PASS/FAIL) plus `drvs.sh` against the baseline, in place of tests (user, Gate 1).

The changes are config and prose, so no test harness applies. Proposed runnable check: `docs/features/low-severity-cleanup/check.sh`, one PASS/FAIL line per finding from `nix eval` of the effective value (avahi/printing on deadPc, logiops `restartTriggers`/`Restart`, `pkgs.inputs` without the warning and with `home-manager.home-manager`, `grub.fontSize == null`, noctalia `colors_changed`, LibreWolf `policies` keys, superfile settings, rendered `bluetooth/main.conf`) and `rg` for the two doc items; plus `drvs.sh` compared with the baseline (only the expected hosts change).

## Plan review

## Tasks

Untracked at start of every task: `docs/features/low-severity-cleanup/{flow.md,check.sh}`. Regression check for all: `check.sh`.

- Task 1 (F2 logiops): base 7ef156d; Files `modules/nixos/desktop/logitech.nix` — files clean
- Task 2 (F3 overlay): base 7ef156d; Files `overlays/default.nix` — files clean
- Task 3 (F4a GRUB): base 7ef156d; Files `modules/nixos/core/grub2-bootloader.nix` — files clean
- Task 4 (F4b bat hook): base 7ef156d; Files `modules/home-manager/windowManager/hyprland/noctalia.nix` — files clean
- Task 5 (F4c LibreWolf): base 7ef156d; Files `modules/home-manager/browser/librewolf.nix` — files clean
- Task 6 (F4d superfile): base 7ef156d; Files `modules/home-manager/core/homeConfig.nix` — files clean
- Task 7 (F4e bluetooth): base 7ef156d; Files `modules/nixos/desktop/bluetooth.nix` — files clean
- Task 8 (F5 private prose): base 7ef156d; Files `docs/features/ssh-keys-secrets/flow.md` — files clean
- Task 9 (F6 Ebook2audiobook): base 7ef156d; Files `docs/decisions.md` — files clean

## Rulings

- 2026-12-04, Tasks 1–9: one base (7ef156d) for all nine, built in one pass — their Files lists are disjoint, so `git diff --name-only 7ef156d` still maps each changed file to exactly one task — if wrong, a stray edit could hide under another task's file (none: 9 files, 9 tasks). — confirmed
- 2026-12-04, Phase 5: the proof ran in `git archive` copies (path flakes), not a scratch `git worktree` — the run's instructions forbid creating another worktree — if wrong, a path flake could see files a git flake ignores (only the run folder, which the 9 Files don't depend on). — confirmed
- 2026-12-04, review: base is local `main` (7ef156d), not `origin/HEAD` — the branch was cut from local main, and origin may lag it, which would pull other runs' commits into the diff — if wrong, the review misses nothing of this run's diff. — confirmed
- 2026-12-04, review: lenses run as two combined agents (opus: correctness, security, risk, lean; sonnet: docs + instruction files, tests, naming-pattern) instead of one per lens; the built-in `code-review` can't run (uncommitted work), so correctness takes the neutral ponytail brief — the diff is +12/−20 lines — if wrong, lenses inside one agent saw each other's findings. — confirmed
- 2026-12-04, regression check: `check.sh` lives in the run folder next to flow.md, like `refactor-nix-configuration/drvs.sh` — if wrong, it is one file to move or drop. — confirmed

## Parking lot

- `docs/features/ssh-keys-secrets/spec.md:142,157` and `flow.md:131`: recheck against the private-data rule (same kind of host-to-host prose as F5). — follow-up
- `hosts/deadPc/config.nix:83`: `nvidia-container-toolkit` was documented only for the removed Ebook2audiobook wrapper; check whether anything still needs it. — follow-up
- `modules/nixos/core/defaults.nix:3-6`: NixOS applies neither `additions` nor `flake-inputs`; CLAUDE.md lists `pkgs.inputs.<flake>` and `pkgs/` overlays without saying they are Home-Manager-only. — drop (documented by review fix 5)
- `hosts/deadConvertible/config.nix:69`: the hand-listed UDP 5353 is what blocks `printing.nix` there (deadConvertible session's file). — drop
- `docs/features/low-severity-cleanup/check.sh`: exits 0 even when it prints FAIL lines (same as `drvs.sh`); only the printed lines show a failure (review fix check). — drop
- flows `fix` conductor, Phase 5 (via `writing-skills`): it requires a scratch `git worktree`; when the run forbids new worktrees it has no sanctioned alternative — allow a `git archive` copy (this run's Ruling) (/learn). — follow-up
- deadPc rendered `main.conf` has `[Policy] AutoEnable=false` despite `powerOnBoot = true`; something overrides it, check intent. — follow-up

## Deviations

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| F2 logiops restarts on config change and on failure | Task 1 | `modules/nixos/desktop/logitech.nix:22`, `:27-28` | `check.sh` F2-logiops |
| F3 overlay: no deprecated alias, packages not shadowed | Task 2 | `overlays/default.nix:9-11` | `check.sh` F3-overlay-packages, F3-overlay-no-system-warning |
| F4a GRUB `fontSize` gone | Task 3 | `modules/nixos/core/grub2-bootloader.nix:5-8` | `check.sh` F4a-grub-fontSize |
| F4b duplicate bat cache hook gone | Task 4 | `modules/home-manager/windowManager/hyprland/noctalia.nix:202` | `check.sh` F4b-bat-hook |
| F4c invalid LibreWolf policies gone | Task 5 | `modules/home-manager/browser/librewolf.nix:23` | `check.sh` F4c-librewolf |
| F4d superfile zoxide on via `zoxide_support` | Task 6 | `modules/home-manager/core/homeConfig.nix:24` | `check.sh` F4d-superfile |
| F4e bluetooth `Enable` gone | Task 7 | `modules/nixos/desktop/bluetooth.nix:5` | `check.sh` F4e-bluetooth |
| F5 private prose gone | Task 8 | `docs/features/ssh-keys-secrets/flow.md:100` | `check.sh` F5-private-prose |
| F6 stale Ebook2audiobook entry gone | Task 9 | `docs/decisions.md:136-138` | `check.sh` F6-ebook2audiobook |

F1 has no row: left as is at Gate 1. No code without a goal.

## Review

Audit: [`docs/audits/2026-12-04-review-low-severity-cleanup.md`](../../audits/2026-12-04-review-low-severity-cleanup.md). Verdict at report: 3 to fix before merge (all in the run's own check script and one dangling doc reference; no findings in the config changes). Picks 1–5 fixed: `check.sh` now reports eval/grep failures as FAIL and asserts `RestartSec`; `ssh-keys-secrets/flow.md:104` no longer names the removed Q12; CLAUDE.md and `docs/architecture.md` say `pkgs.inputs`/`additions` are Home-Manager-only. Fresh fix check: all five fixed. #6 (nvidia-container-toolkit) left for Decide (parking lot).

Latest run after the fixes (HEAD 7ef156d, snapshot a8c8732): `check.sh` 10 × PASS; `drvs.sh` identical to the post-fix run; `nix flake check --no-build` passed.

## Learned

- `docs/decisions.md` `#librewolf`: policies are schema-checked and a wrong-typed one is silently dropped; check `policies-schema.json` first (cost: two dead policies until a review caught them).
- Dropped: GRUB `fontSize`/pf2, superfile key name, BlueZ `Enable` — each setting is gone now, and the root cause is one upstream doc line away; the check-script pipe bug is a generic shell gotcha, now fixed in the script.
- Parked: one conductor fix (Parking lot).

## Run verdict

Worked as a whole: yes; clean: yes (user, 2026-12-04).
