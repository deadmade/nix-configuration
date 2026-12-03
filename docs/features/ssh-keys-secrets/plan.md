# SSH keys into secrets Implementation Plan

<!-- glance -->
```
Plan: SSH keys into secrets · 6 tasks · ~130 lines · 19 files
 1  [1 Baseline]
 2  [2 nix-private: age keys, … ←1]
 3  [3 Host keys on deadT3 and… ←2]
 4  [4 Deploy deadT3 ←3]
 5  [5 Deploy deadPi (with the… ←4]
 6  [6 Personal keys on deadPc… ←5]

#  does                                                          files  adds                            size
1  Records what every output evaluates to and what each host k…  1      nothing new                     ~0
2  Creates age keys for deadPc and deadT3 and stores the host …  6      age keys for deadT3 and deadPc  ~60
3  Makes deadT3 and deadPi serve their host keys from sops, wi…  6      `modules/nixos/core/ssh-host-…  ~40
4  Places deadT3's age key and deploys it, then proves it serv…  1      nothing new                     ~0
5  Places deadPi's age key and deploys both the password hash …  1      nothing new                     ~0
6  Gives deadPc sops and copies any missing personal key into …  4      `modules/nixos/core/ssh-perso…  ~30
```
<!-- /glance -->

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move deadT3's and deadPi's SSH host keys and deadPc's personal SSH keys, unchanged, into nix-private as sops secrets, wire them on those hosts, and deploy with the same fingerprints and bytes as today.

**Architecture:** nix-private gains `secrets/deadT3.yaml`, host keys in `secrets/deadPi.yaml`, and `secrets/personal-keys.yaml`, exposed as `sopsFiles.*`. A new `core.ssh-host-keys` module declares the host-key secrets at `/run/secrets/…` and points `services.openssh.hostKeys` there; hosts name their sops file with `sops.defaultSopsFile`. A new `core.ssh-personal-keys` module declares the personal keys and copies missing ones into `~/.ssh` with `systemd.tmpfiles` `C` rules. Two public commits: host keys on deadT3/deadPi, then sops and personal keys on deadPc.

**Tech Stack:** Nix flakes, flake-parts, NixOS 26.11, sops-nix (pinned `d5abe5e`), sops, age, deploy-rs, nh, systemd-tmpfiles.

**Spec:** [spec.md](spec.md)

## Global Constraints

- Decryption identity: resolved in `modules/nixos/core/sops.nix`; never seen by `ssh-host-keys.nix`, `ssh-personal-keys.nix` or host files.
- Which sops file a host's host keys come from: resolved in the host file as `sops.defaultSopsFile = vars.sopsFiles.<host>`; host key paths resolved in `ssh-host-keys.nix`; neither seen by the other.
- Which personal keys exist and where they land: resolved in `ssh-personal-keys.nix` and `secrets/personal-keys.yaml`; never seen by host files or Home Manager.
- Recipient policy: resolved in nix-private's `.sops.yaml`; never seen by Nix code.
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- **No plaintext key material** in either repo, the Nix store, session output, commit messages, or files in the scratchpad. Keys travel only through pipes into `sops set --value-stdin`; comparisons are done inline in scripts (`cmp`, or `sha256sum` piped into a comparison) and print only `OK`/`MISMATCH <name>`. No checksum of a private key is written to a file. Reading `~/.ssh` needs the owner's approval in the session.
- **`<B>`** stands for the literal directory `/tmp/claude-1000/-home-deadmade-projects-nix-configuration/a4a20add-6d89-440f-b8d0-8525881c98e1/scratchpad/ssh-baseline` (0700). Write it out in full in every command (the `dcg` hook blocks redirects to variable paths). Multi-command checks go in script files written with the Write tool and run as `bash <literal path>`, with `set -euo pipefail`. `rg` is a zsh function, not on PATH in `bash`: use `nix shell nixpkgs#ripgrep -c rg`, and fail closed.
- Deploy addresses come from `nix eval --raw .#deploy.nodes.<host>.hostname` / `.sshUser` inside scripts and are never printed.
- Host-key secret names, literally (not derived from the `hostKeys` type): `ssh_host_rsa_key`, `ssh_host_ed25519_key`, `ssh_host_mldsa44_ed25519_key`. `hostKeys` types `rsa` (`bits = 4096`), `ed25519`, `mldsa44-ed25519`, paths `/run/secrets/<name>`. `generateHostKeys` stays default. Each host-key secret has `restartUnits = ["sshd.service"]` (`startWhenNeeded = false` on both hosts, measured).
- Personal keys: every private key in `~/.ssh` with a matching `.pub` (excluding `config`, `known_hosts*`, `authorized_keys`), plus each `.pub`; secret names = file names. The owner confirms the name list before any encryption.
- Recipients: `secrets/deadT3.yaml` operator + deadT3; `secrets/deadPi.yaml` operator + deadPi; `secrets/personal-keys.yaml` operator + deadPc. Host age keys are backed up offline and placed on hosts at `/var/lib/sops-nix/key.txt` (root:root 0600).
- deadConvertible is untouched: its drv and its Home Manager drv stay byte-identical.
- `drvs.sh` (`docs/features/refactor-nix-configuration/drvs.sh`): after Task 3 only `deadT3`, `deadPi` and `nixosModules` (+`core.ssh-host-keys`) differ from the baseline; after Task 6 additionally `deadPc` and `nixosModules` (+`core.ssh-personal-keys`). Home Manager, devShell, `deployNodes`, `deadT3.net0`, `deadConvertible` lines equal throughout.
- After a nix-private commit, test with `--override-input nix-private git+file:///home/deadmade/projects/nix-private` on `nix eval`/`nix build` only (never `nix flake lock --override-input`). Lock with `nix flake update nix-private` only after the owner pushed.
- **Dry-activate check** (Tasks 4, 5): `nix run .#deploy -- --dry-activate .#<host>` with stdout and stderr saved to `<B>/dry.<host>.<n>.log`; it passes only if the command exits 0, the log contains no `sops-install-secrets: ` line, and the log shows the dry activation ran (a `would restart` / `would start` / `would reload` line, or the dry-activation header switch-to-configuration prints).
- **On a failed check after a deploy or reboot:** on the host, `nix-env -p /nix/var/nix/profiles/system --rollback && /nix/var/nix/profiles/system/bin/switch-to-configuration switch` (as root / with `sudo`), re-run the keyscan, report, stop.
- Tools: `nix shell nixpkgs#sops nixpkgs#age nixpkgs#yq-go nixpkgs#jq nixpkgs#alejandra nixpkgs#deadnix -c …`. Never enter the public dev shell from nix-private.
- Commits: nix-private committed locally by the agent; the owner pushes. Public commits only in Task 3 and Task 6 ("run commit 1/2"), plus the precondition commit(s) of Task 1 on the owner's yes; staged by path (`git add -- <paths>`), one sentence, Conventional Commits, no co-author lines. The agent never pushes.
- Each host task (4, 5, 6) ends at a stop point: the agent reports the checks and waits for the owner.
- Formatting: alejandra, deadnix clean. No restating comments. Stack skill: none listed for Nix in the stack packs.

## Review Focus

1. **A host coming up with a different host key** (decrypt failure, missing age key): the dry-activate check with its `cannot read keyfile` positive control, deploy-rs auto-rollback, a reboot of each host, and keyscan checks after deploy and after reboot (Tasks 4, 5).
2. **A personal key overwritten or lost:** `C` never touches an existing file (Task 6 Step 1 test); after deadPc's reboot each file equals its secret.
3. **The wrong host able to decrypt:** negative controls per age key (Task 2).
4. **Plaintext leaking:** keys only in pipes; a sweep for `BEGIN OPENSSH PRIVATE KEY` over both repos and the scratchpad (Tasks 2, 6).
5. **deadPc decrypt failing at its first boot into the new generation:** the `dry-activate` decrypt check before the owner reboots (Task 6).

## Test seams

- `nix eval` of host options (`sops.secrets`, `services.openssh.hostKeys`, `systemd.tmpfiles.rules`, `_module.specialArgs.vars`): catches wiring, paths, modes; misses runtime decryption.
- `drvs.sh`: catches unintended changes to any output; misses runtime behaviour.
- `nix build` of the changed toplevels: catches sops-nix manifest validation (secret names must exist in the file) and build errors; misses activation.
- `sops decrypt --extract` with each age key in an isolated environment, compared inline with the source: catches wrong values and wrong recipients; misses activation.
- `systemd-tmpfiles --create` on a scratch config with the module's evaluated rule lines rewritten to temp paths: catches the copy-when-missing, leave-existing behaviour; misses boot ordering.
- Deploy dry-activate log, deploy-rs, reboot, `ssh-keyscan`, on-host `ssh-keygen -lf` and `cmp`: catches decrypt failures and changed keys on the real hosts.
- `nix flake check` (both repos): catches flake-level errors and new warnings.

---

### Task 1: Baseline

**Does:** Records what every output evaluates to and what each host key's fingerprint is today, and fixes the list of personal keys.
**Depends on:** none
**Adds:** nothing new
**Size:** ~0

**Files:**
- (none in the repo; outputs go to `<B>`)

- [ ] **Step 1: Precondition.** The owner's uncommitted work (`flake.lock`, `hosts/deadT3/config.nix`, `docs/features/nixos-hardening/flow.md`) is committed first, on the owner's yes, as its own commit(s); the branch `ssh-keys-secrets` is cut from that commit, and the run folder moved onto it. `git status --short` then shows only `docs/features/ssh-keys-secrets/` and `.serena/` untracked. `direnv allow` has been run in the checkout.
- [ ] **Step 2: Baseline script** `<B>/baseline.sh` writes:
  - `<B>/rev`; `<B>/drvs.before` (`bash docs/features/refactor-nix-configuration/drvs.sh`, no `FAIL`); `<B>/flakecheck.before` (`nix flake check 2>&1 | grep -E '^(warning|error)' | sort`);
  - `<B>/fp.<host>.keyscan` for deadT3 and deadPi: `ssh-keyscan -t rsa,ed25519,mldsa44-ed25519` against the deploy hostname, piped to `ssh-keygen -lf -`, addresses masked, sorted;
  - `<B>/fp.<host>.onhost`: over SSH, `ssh-keygen -lf` on each `/etc/ssh/ssh_host_*_key.pub`, sorted.
  The two fingerprint sets agree per host.
- [ ] **Step 3: Personal key names.** With the owner's approval, list `~/.ssh` file names; the candidate list (private keys with a `.pub`, plus those `.pub`) is shown to the owner and confirmed. `<B>/personal-keys.names` holds the confirmed names, one per line.

### Task 2: nix-private: age keys, SSH key secrets, README

**Does:** Creates age keys for deadPc and deadT3 and stores the host keys and personal keys, encrypted, in nix-private.
**Depends on:** Task 1
**Adds:** age keys for deadT3 and deadPc (backed up offline); nix-private files `secrets/deadT3.yaml`, `secrets/personal-keys.yaml`; flake outputs `sopsFiles.deadT3`, `sopsFiles.personalKeys`; `.sops.yaml` rules for both
**Size:** ~60

**Files:**
- Create: `~/projects/nix-private/secrets/deadT3.yaml`
- Create: `~/projects/nix-private/secrets/personal-keys.yaml`
- Modify: `~/projects/nix-private/secrets/deadPi.yaml`
- Modify: `~/projects/nix-private/.sops.yaml`
- Modify: `~/projects/nix-private/flake.nix`
- Modify: `~/projects/nix-private/README.md`

**Interfaces:**
- Produces: `outputs.sopsFiles = { deadPi = ./secrets/deadPi.yaml; deadT3 = ./secrets/deadT3.yaml; personalKeys = ./secrets/personal-keys.yaml; }`. `deadT3.yaml` and `deadPi.yaml` hold top-level keys `ssh_host_rsa_key`, `ssh_host_ed25519_key`, `ssh_host_mldsa44_ed25519_key` (deadPi also keeps `login-password-hash`). `personal-keys.yaml` holds one top-level key per name in `<B>/personal-keys.names`.

- [ ] **Step 1: Age keys.** For the deadT3 and deadPc age keys: keep if present, else `age-keygen -o` (0600). Never print a private key. Public keys of all four keys to `<B>/recipients.<name>`.
- [ ] **Step 2: `.sops.yaml`.** Add rules `^secrets/deadT3\.yaml$` (operator + deadT3) and `^secrets/personal-keys\.yaml$` (operator + deadPc); deadPi's rule unchanged.
- [ ] **Step 3: Encrypt** (script, run from the nix-private root, writing to copies in `<B>`):
  - new files start as `printf '{}' | sops encrypt --filename-override secrets/<file>.yaml --input-type json --output-type yaml`, saved to `<B>/<file>.yaml`; deadPi starts from a copy of `secrets/deadPi.yaml`;
  - per key: `ssh <user>@<host> 'sudo cat /etc/ssh/<name>' | jq -Rs . | sops set --value-stdin <B>/<file>.yaml '["<name>"]'` (deadT3 as `root` without `sudo`); personal keys from `~/.ssh/<name>` the same way into `<B>/personal-keys.yaml`.
- [ ] **Step 4: Verify** (script) before copying into the repo; prints only `OK`/`MISMATCH`/`FAIL` lines:
  - operator key: for every secret, `cmp` of `sops decrypt --extract '["<name>"]'` against its source (`ssh … sudo cat` streamed, or the `~/.ssh` file) via process substitution; deadPi's `login-password-hash` in `<B>/deadPi.yaml` `cmp`-equals its value decrypted from the committed `secrets/deadPi.yaml` (unchanged by `sops set`);
  - each host age key alone (isolated: `env -i PATH="$PATH" HOME=<empty dir> XDG_CONFIG_HOME=<empty dir> SOPS_AGE_KEY_FILE=<absolute path>`) decrypts its own file and fails on the two others (deadT3 key: only `deadT3.yaml`; deadPi key: only `deadPi.yaml`; deadPc key: only `personal-keys.yaml`);
  - `yq '.sops.age[].recipient'` of each file equals exactly its two recipients.
  Then copy the three files into `~/projects/nix-private/secrets/`.
- [ ] **Step 5: flake.nix and README.** `sopsFiles` per Interfaces. README: rename `Placing the deadPi key` to `Placing a host age key` (any host; deadPi's reflash notes stay); add `SSH host keys` (which files, served from `/run/secrets`, `/etc/ssh` kept as rollback copy, `restartUnits`, fingerprint check `ssh-keyscan … | ssh-keygen -lf -`), `SSH personal keys` (tmpfiles copy when missing, never overwrites; to take a changed secret, delete the file and `nos`), `Fresh machine` (copy the bootstrap key to `~/.ssh` and the host age key to `/var/lib/sops-nix/key.txt` from the offline backup, then switch; all other keys follow); add a "new host" paragraph to `Adding a recipient` (deadConvertible: age key, `.sops.yaml`, `sops updatekeys`, import the modules); list the two new key files under `Keys` for offline backup. No values.
- [ ] **Step 6: Lint, check, commit.** alejandra + `deadnix --fail` in nix-private; `nix flake check`; `git ls-files` is exactly the previous six plus `secrets/deadT3.yaml`, `secrets/personal-keys.yaml`; sweep `<B>` and nix-private for `BEGIN OPENSSH PRIVATE KEY` (no match); commit locally `feat: add SSH host keys for deadT3 and deadPi and the personal SSH keys`. **Stop: the owner pushes nix-private and backs up the two new age keys offline.**

### Task 3: Host keys on deadT3 and deadPi (run commit 1)

**Does:** Makes deadT3 and deadPi serve their host keys from sops, without deploying yet.
**Depends on:** Task 2
**Adds:** `modules/nixos/core/ssh-host-keys.nix` (registry `outputs.nixosModules.core.ssh-host-keys`); `sops.defaultSopsFile` on deadT3 and deadPi
**Size:** ~40

**Files:**
- Create: `modules/nixos/core/ssh-host-keys.nix`
- Modify: `hosts/hosts.nix`
- Modify: `hosts/deadT3/config.nix`
- Modify: `hosts/deadPi/default.nix`
- Modify: `flake.lock`
- Modify: `docs/decisions.md`

```files
+ modules/nixos/core/ssh-host-keys.nix  host key secrets and sshd hostKeys
~ hosts/hosts.nix  sops-nix in deadT3 inputs
~ hosts/deadT3/config.nix  imports core.sops and core.ssh-host-keys, defaultSopsFile
~ hosts/deadPi/default.nix  imports core.ssh-host-keys, defaultSopsFile
hosts/deadT3/config.nix uses modules/nixos/core/ssh-host-keys.nix
hosts/deadPi/default.nix uses modules/nixos/core/ssh-host-keys.nix
```

**Interfaces:**
- Consumes: `vars.sopsFiles.{deadT3,deadPi}` (Task 2).
- Produces: `config.sops.secrets.{ssh_host_rsa_key,ssh_host_ed25519_key,ssh_host_mldsa44_ed25519_key}` on deadT3 and deadPi.

- [ ] **Step 1: Lock.** After the owner's push: `nix flake update nix-private`; `nix eval --json .#nixosConfigurations.deadT3._module.specialArgs.vars.sopsFiles --apply builtins.attrNames` = `["deadPi","deadT3","personalKeys"]`.
- [ ] **Step 2: Failing eval check** (script `<B>/check-hostkeys.sh`): for deadT3 and deadPi, `services.openssh.hostKeys` = `[{type="rsa"; bits=4096; path="/run/secrets/ssh_host_rsa_key";} {type="ed25519"; path="/run/secrets/ssh_host_ed25519_key";} {type="mldsa44-ed25519"; path="/run/secrets/ssh_host_mldsa44_ed25519_key";}]` (compare `type`, `path`, and `bits` where set); each of the three `sops.secrets` has `mode = "0400"`, `owner = null`, `uid = 0`, `restartUnits = ["sshd.service"]`, `sopsFile` = that host's file; `services.openssh.generateHostKeys = true`. Run: FAIL.
- [ ] **Step 3: Implement.** `ssh-host-keys.nix`: the three secrets (no `sopsFile`, taken from `sops.defaultSopsFile`; `restartUnits`) and `services.openssh.hostKeys` built from their `.path`. `hosts/hosts.nix`: `"sops-nix"` in deadT3's `inputs`. deadT3 imports `core.sops` + `core.ssh-host-keys` and sets `sops.defaultSopsFile = vars.sopsFiles.deadT3` (add `vars` to its args if missing); deadPi imports `core.ssh-host-keys` and sets `sops.defaultSopsFile = vars.sopsFiles.deadPi` (`login-password-hash` keeps its explicit `sopsFile`).
- [ ] **Step 4: Checks.** `<B>/check-hostkeys.sh` passes. `drvs.sh` vs `<B>/drvs.before`: only `deadT3`, `deadPi`, `nixosModules` (+`core.ssh-host-keys`) differ. `nix build` the deadT3 and deadPi (aarch64) toplevels. deadT3/deadPi `config.warnings` unchanged; no failed assertions. `nix flake check` warnings equal `<B>/flakecheck.before`. alejandra, deadnix clean.
- [ ] **Step 5: Docs.** `docs/decisions.md` `#private-repo`: SSH host keys paragraph (in `secrets/<host>.yaml`, served from `/run/secrets`, `/etc/ssh` kept as the rollback copy and why a custom path would dangle; `generateHostKeys` kept on purpose; `restartUnits`; `sops.defaultSopsFile` per host because deadPi's hostname is `deadpi`; the module needs `core.sops`; deadConvertible not yet a recipient; the bootstrap key stays manual). No values.
- [ ] **Step 6: Commit.** `git add -- modules/nixos/core/ssh-host-keys.nix hosts/hosts.nix hosts/deadT3/config.nix hosts/deadPi/default.nix flake.lock docs/decisions.md`; `feat: serve deadT3 and deadPi SSH host keys from sops`.

### Task 4: Deploy deadT3

**Does:** Places deadT3's age key and deploys it, then proves it serves the same host keys after the switch and after a reboot.
**Depends on:** Task 3
**Adds:** nothing new
**Size:** ~0

**Files:**
- (none in the repo)

- [ ] **Step 1: Positive control.** The dry-activate check before the key is placed: exits 0, and the log contains `sops-install-secrets: ` with `cannot read keyfile`.
- [ ] **Step 2: Place the key** (script): `scp` deadT3's age key to `/tmp` on deadT3, `install -D -m 0600 -o root -g root … /var/lib/sops-nix/key.txt && shred -u` the temp copy; `stat -c '%U %a'` prints `root 600`.
- [ ] **Step 3: Dry run.** The dry-activate check passes (Global Constraints).
- [ ] **Step 4: Deploy.** `nix run .#deploy -- .#deadT3`; exit 0, no rollback in the output.
- [ ] **Step 5: Verify** (script): `ssh-keyscan` fingerprints equal `<B>/fp.deadT3.keyscan`; on the host, each `/run/secrets/ssh_host_*_key` `cmp`-equals its `/etc/ssh` counterpart; on-host fingerprints equal `<B>/fp.deadT3.onhost`.
- [ ] **Step 6: Reboot and verify.** `ssh root@<deadT3> systemctl reboot`; wait until SSH answers (Proxmox console as fallback); repeat Step 5. **Stop: report, wait.**

### Task 5: Deploy deadPi (with the secret-management run's pending deploy)

**Does:** Places deadPi's age key and deploys both the password hash and the host keys, reboots, then runs the secret-management run's post-deploy checklist.
**Depends on:** Task 4
**Adds:** nothing new
**Size:** ~0

**Files:**
- (none in the repo)

- [ ] **Step 1: Positive control** as Task 4 Step 1 for `.#deadPi`.
- [ ] **Step 2: Place the key** as Task 4 Step 2 with deadPi's age key, user `admin` + `sudo`.
- [ ] **Step 3: Dry run** passes.
- [ ] **Step 4: Deploy** `nix run .#deploy -- .#deadPi`; exit 0, no rollback.
- [ ] **Step 5: Verify** as Task 4 Step 5 against `<B>/fp.deadPi.*`; `/run/secrets-for-users/login-password-hash` exists, root 0400.
- [ ] **Step 6: Reboot and verify** as Task 4 Step 6 (`sudo systemctl reboot`); then the nix-private README `Post-deploy checklist`: the owner confirms `admin` and `nixos` can log in. Record in this run's flow.md that the secret-management run's deferred deploy and checklist are done (that run's flow.md is not edited). **Stop: report, wait.**

### Task 6: Personal keys on deadPc (run commit 2)

**Does:** Gives deadPc sops and copies any missing personal key into `~/.ssh` from its secret, then boots deadPc into it after a decrypt check.
**Depends on:** Task 5
**Adds:** `modules/nixos/core/ssh-personal-keys.nix` (registry `outputs.nixosModules.core.ssh-personal-keys`); `sops-nix` in deadPc's inputs
**Size:** ~30

**Files:**
- Create: `modules/nixos/core/ssh-personal-keys.nix`
- Modify: `hosts/hosts.nix`
- Modify: `hosts/deadPc/config.nix`
- Modify: `docs/decisions.md`

```files
+ modules/nixos/core/ssh-personal-keys.nix  personal key secrets and tmpfiles copies
~ hosts/hosts.nix  sops-nix in deadPc inputs
~ hosts/deadPc/config.nix  imports core.sops and core.ssh-personal-keys
hosts/deadPc/config.nix uses modules/nixos/core/ssh-personal-keys.nix
```

**Interfaces:**
- Consumes: `vars.sopsFiles.personalKeys`, `vars.username`, `config.users.users.<user>.{home,group}`; the names in `<B>/personal-keys.names` as the module's literal list.
- Produces: `/run/secrets/<name>` (root, 0400) and the tmpfiles rules below.

- [ ] **Step 1: Failing copy test** (script `<B>/test-tmpfiles.sh`): evaluates deadPc's `systemd.tmpfiles.rules`, keeps the `d` line for `~/.ssh` and the `C` lines, rewrites `/home/<user>/.ssh` and `/run/secrets` to two temp dirs and the owner/group to the current user, writes them to a scratch `.conf`, and runs `systemd-tmpfiles --create <conf>` as the user, with dummy files as sources. Asserts: (a) target missing → copied, private 0600, `.pub` 0644; (b) target present and different → untouched (content and mtime); (c) target equal → untouched; (d) source missing → target untouched; the `.ssh` dir ends 0700. Run: FAIL (no rules yet).
- [ ] **Step 2: Implement** `ssh-personal-keys.nix`: one `sops.secrets.<name>` per listed name (`sopsFile = vars.sopsFiles.personalKeys`, defaults otherwise); `systemd.tmpfiles.rules` = `d <home>/.ssh 0700 <user> <group> -` plus per name `C <home>/.ssh/<name> <mode> <user> <group> - <secret path>` (mode `0644` for `*.pub`, else `0600`). `hosts/hosts.nix`: `"sops-nix"` in deadPc's `inputs`. deadPc imports `core.sops` and `core.ssh-personal-keys`.
- [ ] **Step 3: Checks.** `<B>/test-tmpfiles.sh` passes. Eval: deadPc `sops.secrets` names = `<B>/personal-keys.names`, each `mode = "0400"`, `owner = null`. `drvs.sh`: only `deadPc` and `nixosModules` (+`core.ssh-personal-keys`) differ from Task 3's state. `nix build` deadPc toplevel. alejandra, deadnix clean; flake check warnings unchanged.
- [ ] **Step 4: Docs.** `docs/decisions.md` `#private-repo`: personal keys via tmpfiles `C` (why not a sops symlink: dangling after rollback plus reboot, taking the bootstrap key; why not overwrite: no data loss; a changed secret needs the file deleted, then `nos`), `nos` updates them, `nhs` does not; the module needs `core.sops`.
- [ ] **Step 5: Commit.** `git add -- modules/nixos/core/ssh-personal-keys.nix hosts/hosts.nix hosts/deadPc/config.nix docs/decisions.md`; `feat: install personal SSH keys on deadPc from sops`.
- [ ] **Step 6: Place the key, boot, decrypt check.** `sudo install -D -m 0600 -o root -g root <deadPc age key> /var/lib/sops-nix/key.txt`; `nh os boot .`; then `sudo /nix/var/nix/profiles/system/bin/switch-to-configuration dry-activate` with output saved to `<B>/dry.deadPc.log`: exit 0, no `sops-install-secrets: ` line. **Stop: the owner reboots.**
- [ ] **Step 7: Verify after reboot** (script): `/run/secrets/<name>` present for every name; each `~/.ssh/<name>` `cmp`-equals its secret, owned by `deadmade`; `~/.ssh` is 0700 `deadmade`; `ssh -T git@github.com` authenticates; `nix flake metadata` fetches nix-private.
- [ ] **Step 8: Final sweep and cleanup.** `BEGIN OPENSSH PRIVATE KEY`: no match in the public tree (excluding `.git`), nix-private, this run's folder, or the scratchpad. Remove `<B>` (the owner runs the removal if the `rm` hook blocks it).
