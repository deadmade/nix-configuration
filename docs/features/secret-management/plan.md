# Private repo migration and the deadPi secret Implementation Plan

<!-- glance -->
```
Plan: Private repo migration and the deadPi secret · 5 tasks · ~200 lines · 28 files
 1  [1 Baseline]
 2  [2 nix-private repo, keys … ←1]
 3  [3 Read private settings t… ←2]
 4  [4 Lock against GitHub, ru… ←3]
 5  [5 sops-nix on deadPi, com… ←4]

#  does                                                          files  adds                            size
1  Records what every output evaluates to today and extracts t…  1      nothing new                     ~0
2  Creates the private flake with the plain settings and the d…  6      repo `~/projects/nix-private`…  ~100
3  Points the public flake at nix-private and swaps every plai…  13     flake input `nix-private`; `v…  ~50
4  After the owner pushes nix-private, locks the public flake …  1      nothing new                     ~5
5  Makes deadPi read its password hash from the encrypted file…  7      flake input `sops-nix`; `modu…  ~45
```
<!-- /glance -->

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move this public flake's private values into a new private flake `deadmade/nix-private`, with the deadPi password hash as a sops/age secret, without changing any host except deadPi's sops wiring.

**Architecture:** A new private flake (no inputs) exposes `settings` (plain values) and `sopsFiles` (ciphertext paths). The public flake takes it as the `git+ssh` input `nix-private`; `flake/modules/constants.nix` is the only reader and merges it flat into `vars`. deadPi imports a new `modules/nixos/core/sops.nix` and reads its hash via `hashedPasswordFile`, decrypted at activation with a dedicated age key at `/var/lib/sops-nix/key.txt`. Two public commits: the settings move, then the sops wiring.

**Tech Stack:** Nix flakes, flake-parts, NixOS 26.11, Home Manager, sops-nix, sops, age.

**Spec:** [spec.md](spec.md)

## Global Constraints

- Private settings and secret file locations: resolved in `flake/modules/constants.nix` (into `vars`); never seen by `modules/`, `hosts/`, or `flake/lib/`, which only read `vars`.
- Secret decryption and the key path: resolved in `modules/nixos/core/sops.nix` and the host's `sops.secrets` declaration; never seen by consumers, which read only `config.sops.secrets.<name>.path`.
- Recipient policy: resolved in nix-private's `.sops.yaml`; never seen by any Nix code.
- Fetch credentials (GitHub SSH key): resolved by the invoking user's SSH agent; never seen by any Nix code.
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- **Never write a migrated value or a private key into this public repo**, including this run's docs, test output, or commit messages. Values are extracted once by Task 1's script and copied, never retyped. Never print a hash or private key: compare with `sha256sum`; search with `rg --hidden -F -l`.
- **`<B>`** below stands for the literal directory `/tmp/claude-1000/-home-deadmade-projects-nix-configuration/61f11fe0-a9e9-471d-bcaa-a96e5ea0f6d6/scratchpad/baseline` (0700). Write it out in full in every command: the owner's `dcg` hook blocks redirects to variable paths. Multi-command checks go in a script file (written with the Write tool) run as `bash <literal path>`.
- `drvs.sh` output stays byte-identical except: after Task 5, the `deadPi` line and the `nixosModules` line (which gains exactly `core.sops`). deadT3's `net0` checksum and the deploy values stay equal throughout.
- **After every nix-private commit, re-lock before any check:** `nix flake lock --override-input nix-private git+file:///home/deadmade/projects/nix-private` (until Task 4 re-locks against GitHub).
- Public commits only in Task 4 (settings) and Task 5 (sops), each after the input is locked against the GitHub remote, staged by path (`git add -- <paths>`), one-sentence message, no co-author lines. nix-private is committed locally; the agent never pushes and never creates remote repos.
- Tools not on PATH: `nix shell nixpkgs#sops nixpkgs#age nixpkgs#yq-go nixpkgs#alejandra nixpkgs#deadnix -c …`. Never enter the public repo's dev shell from nix-private (its `shellHook` installs git hooks in the current repo). Scripts that pipe use `set -euo pipefail`.
- Formatting: alejandra; deadnix clean (both repos). No restating comments (`CLAUDE.md`).
- Stack skill: none listed for Nix in the stack packs.

## Review Focus

1. **A migrated value retyped instead of copied:** `drvs.sh`, the deploy-value eval and the `net0` checksum (Tasks 3, 4) catch it; never "fix" a mismatch by editing a baseline.
2. **Plaintext reaching the public repo or the store:** nix-private's `git ls-files` is exactly six expected paths (Task 2); the public tree and this run's docs are swept with `rg --hidden -F -l` (Tasks 3, 5), each pattern file with a positive control in Task 1.
3. **The private repo unreachable at evaluation** (no SSH agent, plain `sudo nixos-rebuild`, deadConvertible without a GitHub key): evaluation fails loudly, never falls back. No fallback exists by construction; Task 3's docs and Task 4's owner checkpoint cover it.
4. **The Pi key missing or wrong at deploy:** decrypt fails, deploy-rs rolls back; `--dry-activate` shows it only on stderr, as `cannot read keyfile` (missing) or `failed to decrypt` (wrong key). Task 2 proves the deadPi key alone decrypts (isolated from the operator key) and a throwaway key cannot; the README checklist covers placement on the Pi.
5. **Recipients drifting:** Task 2 asserts the file's recipients are exactly the two keys.

## Test seams

- `nix eval` of host options and deploy nodes (`.#nixosConfigurations.<h>.config.…`, `.#deploy.nodes`): catches wiring and values; misses runtime decryption.
- `docs/features/refactor-nix-configuration/drvs.sh`: catches any unintended change to `toplevel`, Home Manager, devShell, registries, deploy node names; misses values that only reach other build outputs (`net0`).
- `nix build .#nixosConfigurations.deadPi.config.system.build.toplevel`: catches sops-nix's manifest check and aarch64 build failures; misses the Pi's key placement.
- `sops` CLI decrypt, compared by `sha256sum`: catches a wrong value or recipient set; misses activation on the Pi.
- `nix flake check` (both repos): catches flake-level evaluation errors and new warnings; misses per-host details.
- `rg --hidden -F -l -f <patterns>` over the public tree: catches leftovers; misses reformatted copies.

---

### Task 1: Baseline

**Does:** Records what every output evaluates to today and extracts the private values once, so later tasks can prove nothing changed.
**Depends on:** none
**Adds:** nothing new
**Size:** ~0

**Files:**
- (none in the repo; outputs go to `<B>`)

- [ ] **Step 1: Precondition.** In the run's worktree or branch (set up by the conductor), `git status --short` shows no tracked changes outside `docs/features/secret-management/`, and that folder is present. `direnv allow` (or `nix develop -c true`) has been run in the public repo, so commits get the hooks.
- [ ] **Step 2: Baseline script.** Write `<B>/baseline.sh` and run it with `bash`. It writes, from the public repo root:
  - `<B>/rev`: `git rev-parse HEAD` (if `<B>` is ever lost, rerun this script in a temporary `git worktree` at that rev);
  - `<B>/drvs.before`: `bash docs/features/refactor-nix-configuration/drvs.sh` (no `FAIL` line);
  - `<B>/deploy.before`: `nix eval --json .#deploy.nodes --apply 'ns: builtins.mapAttrs (_: n: {inherit (n) hostname sshUser;}) ns'`;
  - `<B>/net0.sha256`: `nix eval --raw .#nixosConfigurations.deadT3.config.proxmox.qemuConf.net0 | sha256sum`;
  - `<B>/hash.sha256`: the same for deadPi `users.users.admin.hashedPassword`; it also asserts that `nixos`'s checksum is identical (not appended);
  - `<B>/warnings.deadPi`: `nix eval --json .#nixosConfigurations.deadPi.config.warnings`;
  - `<B>/flakecheck.before`: `nix flake check 2>&1 | grep -E '^(warning|error)' | sort` (exit status noted; existing warnings are fine).
- [ ] **Step 3: Extraction script.** Write `<B>/extract.sh` (0700) and run it. Without printing anything, it reads each value (with `nix eval --raw` where an option exists, else from the source line) and writes, each 0600:
  - `<B>/settings.nix`: the exact Task 2 `settings` shape;
  - `<B>/values-settings.txt`: one fixed-string pattern per plain value (gitEmail, forgejoUrl, weatherLocation, deadPi ip, deadPi ownerKey, deadT3 ip, deadT3 net0);
  - `<B>/values-hash.txt`: the hash.

  Sources: gitEmail `flake/modules/constants.nix:10`; forgejoUrl `modules/home-manager/core/git.nix:20`; weatherLocation `modules/home-manager/windowManager/hyprland/noctalia.nix:549`; deadPi ip `hosts/deadPi/deploy.nix:2`; ownerKey = head of deadPi `users.users.admin.openssh.authorizedKeys.keys`; deadT3 ip `hosts/deadT3/deploy.nix:2`; net0 = deadT3 `proxmox.qemuConf.net0`.
- [ ] **Step 4: Positive controls.** `rg --hidden -F -l -f <B>/values-settings.txt . -g '!.git' -g '!docs/features/**' -g '!docs/audits/**' | sort` lists exactly: `flake/modules/constants.nix`, `hosts/deadPi/default.nix`, `hosts/deadPi/deploy.nix`, `hosts/deadT3/config.nix`, `hosts/deadT3/deploy.nix`, `modules/home-manager/core/git.nix`, `modules/home-manager/windowManager/hyprland/noctalia.nix`. The same with `values-hash.txt` lists exactly `hosts/deadPi/default.nix`.

### Task 2: nix-private repo, keys and the encrypted hash

**Does:** Creates the private flake with the plain settings and the deadPi hash encrypted to two new age keys.
**Depends on:** Task 1
**Adds:** repo `~/projects/nix-private` (`flake.nix`, `settings.nix`, `secrets/deadPi.yaml`, `.sops.yaml`, `.gitignore`, `README.md`); flake outputs `settings`, `sopsFiles.deadPi`; age keys `~/.config/sops/age/keys.txt` (operator) and `~/.config/sops/age/deadPi-key.txt`
**Size:** ~100

**Files:**
- Create: `~/projects/nix-private/flake.nix`
- Create: `~/projects/nix-private/settings.nix`
- Create: `~/projects/nix-private/.sops.yaml`
- Create: `~/projects/nix-private/secrets/deadPi.yaml`
- Create: `~/projects/nix-private/.gitignore`
- Create: `~/projects/nix-private/README.md`

**Interfaces:**
- Produces: `outputs.settings = import ./settings.nix;` with exactly `{ gitEmail; forgejoUrl; weatherLocation; deadPi = { ip; ownerKey; }; deadT3 = { ip; net0; }; }`, all strings. `outputs.sopsFiles.deadPi = ./secrets/deadPi.yaml;` holding one top-level key `login-password-hash`.

- [ ] **Step 1: Keys.** `mkdir -p -m 700 ~/.config/sops/age`. For each of `keys.txt` and `deadPi-key.txt`: if the file exists, keep it; else `age-keygen -o` it (0600). Never overwrite, never print a private key. Write both public keys (`age-keygen -y`) to `<B>/recipients.txt`.
- [ ] **Step 2: Repo and flake.** `git init ~/projects/nix-private`. `flake.nix`: `description`, no `inputs`, `outputs = _: { settings = …; sopsFiles.deadPi = …; }` per Interfaces. `.gitignore`: `*key*.txt` and `.pre-commit-config.yaml`.
- [ ] **Step 3: settings.nix.** Copy `<B>/settings.nix` to `~/projects/nix-private/settings.nix`.
- [ ] **Step 4: .sops.yaml.** One `creation_rules` entry, `path_regex: ^secrets/deadPi\.yaml$`, `age:` the two public keys from `<B>/recipients.txt`.
- [ ] **Step 5: Encrypt outside the repo.** A script, run from the nix-private root (so `.sops.yaml` matches), with `set -euo pipefail`: read the hash via `nix eval --raw /home/deadmade/projects/nix-configuration#nixosConfigurations.deadPi.config.users.users.admin.hashedPassword` (the run's worktree path if it has one), pipe `login-password-hash: <value>` into `sops encrypt --filename-override secrets/deadPi.yaml --input-type yaml --output-type yaml`, and write the ciphertext to `<B>/deadPi.yaml`. No plaintext touches disk.
- [ ] **Step 6: Verify the ciphertext.** A script on `<B>/deadPi.yaml`, always passing `--input-type yaml`:
  - operator key: `SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt sops decrypt --input-type yaml --extract '["login-password-hash"]' … | sha256sum` equals `<B>/hash.sha256`;
  - deadPi key alone: the same under `env -i PATH="$PATH" HOME=<empty dir> XDG_CONFIG_HOME=<empty dir> SOPS_AGE_KEY_FILE=~/.config/sops/age/deadPi-key.txt` (absolute path) equals it too;
  - negative control: a throwaway `age-keygen` key in the same isolated environment fails to decrypt;
  - `yq '.sops.age[].recipient'` equals the two lines of `<B>/recipients.txt`, nothing more.
  Only then copy it to `~/projects/nix-private/secrets/deadPi.yaml`.
- [ ] **Step 7: README.md.** Sections: what this repo is and that `nix-configuration` reads it as input `nix-private`; update loop (edit, commit, push, `nix flake update nix-private`, rebuild/deploy); every evaluating machine needs the GitHub SSH key (use `nh`; plain `sudo nixos-rebuild` may drop `SSH_AUTH_SOCK`); a deploy host needs `<host>.ip` here; keys (paths above, back both up offline; operator key = recovery); editing a secret (`nix shell nixpkgs#sops -c sops secrets/deadPi.yaml`); adding a recipient (`.sops.yaml`, `sops updatekeys`); placing the Pi key (live Pi: `scp` to `/tmp`, then `ssh admin@<pi> 'sudo install -D -m 0600 -o root -g root /tmp/<key> /var/lib/sops-nix/key.txt && shred -u /tmp/<key>'`; reflash: `sudo install -D -m 0600 -o root -g root` onto the mounted card's root partition before first boot; if a first boot happened without it, log in as `admin` over SSH and `sudo passwd admin` and `sudo passwd nixos`, since adding the key later does not repair the passwords); post-deploy checklist (verbatim from the spec). No values.
- [ ] **Step 8: Lint and verify.** `nix shell nixpkgs#alejandra nixpkgs#deadnix -c sh -c 'alejandra . && deadnix --fail .'` in nix-private; then `git add -A` and:
  - `git ls-files | sort` is exactly `.gitignore`, `.sops.yaml`, `README.md`, `flake.nix`, `secrets/deadPi.yaml`, `settings.nix`;
  - `nix flake check` passes (an "unknown flake output" warning is fine);
  - `nix eval --json .#settings --apply builtins.attrNames` = `["deadPi","deadT3","forgejoUrl","gitEmail","weatherLocation"]`;
  - `nix eval --raw .#sopsFiles.deadPi` names an existing file.
- [ ] **Step 9: Commit (nix-private).** `git commit -m "feat: add private settings and the deadPi login password hash"`.

### Task 3: Read private settings through vars

**Does:** Points the public flake at nix-private and swaps every plain private value for a `vars` reference, with every output unchanged.
**Depends on:** Task 2
**Adds:** flake input `nix-private`; `vars.{forgejoUrl, weatherLocation, deadPi, deadT3, sopsFiles}` (and `vars.gitEmail` now sourced privately)
**Size:** ~50

**Files:**
- Modify: `flake.nix`
- Modify: `flake.lock`
- Modify: `flake/modules/constants.nix`
- Modify: `flake/modules/deploy.nix`
- Modify: `hosts/deadPi/deploy.nix`
- Modify: `hosts/deadT3/deploy.nix`
- Modify: `hosts/deadPi/default.nix`
- Modify: `hosts/deadT3/config.nix`
- Modify: `modules/home-manager/core/git.nix`
- Modify: `modules/home-manager/windowManager/hyprland/noctalia.nix`
- Modify: `docs/decisions.md`
- Modify: `docs/architecture.md`
- Modify: `CLAUDE.md`

**Interfaces:**
- Consumes: Task 2's `settings` and `sopsFiles`.
- Produces: `vars.gitEmail`, `vars.forgejoUrl`, `vars.weatherLocation`, `vars.deadPi.{ip, ownerKey}`, `vars.deadT3.{ip, net0}`, `vars.sopsFiles.deadPi`.

- [ ] **Step 1: Input and lock.** `flake.nix` gets `nix-private.url = "git+ssh://git@github.com/deadmade/nix-private";` beside `gitluxe`; lock per Global Constraints (override to the local clone).
- [ ] **Step 2: Seam.** `flake/modules/constants.nix` takes `{inputs, ...}`; `vars = { …existing without gitEmail… } // inputs.nix-private.settings // {inherit (inputs.nix-private) sopsFiles;};`.
- [ ] **Step 3: Deploy.** Remove `hostname` from `hosts/{deadPi,deadT3}/deploy.nix` (they stay plain attrsets); `flake/modules/deploy.nix` takes `vars` and adds `hostname = vars.${name}.ip;` in `mkNode`'s `recursiveUpdate`.
- [ ] **Step 4: Consumers.** `git.nix:20` → `vars.forgejoUrl`; `noctalia.nix:549` → `vars.weatherLocation`; `hosts/deadPi/default.nix` takes `vars`: `:103` → `"${vars.deadPi.ip}:8000"`, `:135` → `vars.deadPi.ownerKey`; `hosts/deadT3/config.nix` takes `vars`: `:27` → `vars.deadT3.net0`. The hashes at `:127,137` stay for Task 5.
- [ ] **Step 5: Docs.** No values anywhere.
  - `docs/decisions.md`: new `## Private repo` section after `## Hosts`, with a `Files:` line like the others. It covers: what moves there and why; the terms *private setting* and *secret*; the `vars` seam in `flake/modules/constants.nix`, which deliberately bypasses the per-host input allowlist; the update loop (`nix flake update nix-private`; re-lock after each private commit); every evaluating machine needs the GitHub SSH key (`nh` keeps it; plain `sudo nixos-rebuild` may drop `SSH_AUTH_SOCK`); a deploy host needs `<host>.ip` in nix-private; the owner key body stays public in `hosts/deadT3/ssh-keys.nix`, so only its email comment became private; the runbook is nix-private's README.
  - `docs/architecture.md`: line 9, `vars` also carries the private settings from `nix-private`; line 13, deploy `hostname` comes from `vars.<host>.ip`.
  - `CLAUDE.md`: Architecture gets "Private values come from the private flake input `nix-private` via `vars` (`flake/modules/constants.nix`); see `#private-repo`."; the Commands `sudo nixos-rebuild` line gets "(needs the GitHub SSH key for `nix-private`; see `#private-repo`)"; Read before editing gets "sops / nix-private / deadPi password → `#private-repo`".
- [ ] **Step 6: Verify (script).** `drvs.sh` output equals `<B>/drvs.before`; the deploy eval equals `<B>/deploy.before`; the `net0` checksum equals `<B>/net0.sha256`; `rg --hidden -F -l -f <B>/values-settings.txt . -g '!.git' -g '!docs/audits/**'` prints nothing (this covers `docs/features/secret-management/`); alejandra and deadnix clean on the changed files.

### Task 4: Lock against GitHub, run acceptance, commit the settings move

**Does:** After the owner pushes nix-private, locks the public flake to the real remote, reruns the checks and makes the first public commit.
**Depends on:** Task 3
**Adds:** nothing new
**Size:** ~5

**Files:**
- Modify: `flake.lock`

- [ ] **Step 1: STOP — owner checkpoint.** Ask the owner to (a) create the private GitHub repo `deadmade/nix-private` and push `~/projects/nix-private`, and (b) on deadConvertible, confirm `ssh -T git@github.com` authenticates (its evaluation is checked after merge). Wait for the answer.
- [ ] **Step 2: Re-lock.** `nix flake update nix-private`; `flake.lock`'s `nix-private` node has the `git+ssh` URL and a `rev` equal to `git -C ~/projects/nix-private rev-parse HEAD`.
- [ ] **Step 3: Acceptance.** Task 3 Step 6 again; `nix flake check 2>&1 | grep -E '^(warning|error)' | sort` equals `<B>/flakecheck.before`.
- [ ] **Step 4: Commit (public).** `git add --` Task 3's Files; `git commit -m "feat: read private settings from the nix-private flake input"`.

### Task 5: sops-nix on deadPi, commit

**Does:** Makes deadPi read its password hash from the encrypted file at activation instead of from the config, and commits that on its own.
**Depends on:** Task 4
**Adds:** flake input `sops-nix`; `modules/nixos/core/sops.nix` (registry name `outputs.nixosModules.core.sops`); sops secret `login-password-hash` on deadPi
**Size:** ~45

**Files:**
- Modify: `flake.nix`
- Modify: `flake.lock`
- Modify: `hosts/hosts.nix`
- Create: `modules/nixos/core/sops.nix`
- Modify: `hosts/deadPi/default.nix`
- Modify: `docs/decisions.md`
- Modify: `docs/features/secret-management/flow.md`

**Interfaces:**
- Consumes: `vars.sopsFiles.deadPi` (Task 3).
- Produces: `config.sops.secrets.login-password-hash.path` = `/run/secrets-for-users/login-password-hash` on deadPi.

- [ ] **Step 1: Failing check.** `nix eval --raw .#nixosConfigurations.deadPi.config.users.users.admin.hashedPasswordFile` fails or prints `null`.
- [ ] **Step 2: Input.** `sops-nix = { url = "github:Mic92/sops-nix/d5abe5e53200ad48254e8e6bd95e6cef94e66577"; inputs.nixpkgs.follows = "nixpkgs"; };` in `flake.nix`; `nix flake lock`; `"sops-nix"` added to deadPi's `inputs` in `hosts/hosts.nix`.
- [ ] **Step 3: Module.** `modules/nixos/core/sops.nix`: imports `inputs.sops-nix.nixosModules.sops`; sets `sops.age.keyFile = "/var/lib/sops-nix/key.txt"`, `sops.age.sshKeyPaths = []`, `sops.gnupg.sshKeyPaths = []`. `git add -N` it (untracked files are invisible to the flake).
- [ ] **Step 4: deadPi.** Add the `config` argument; import `outputs.nixosModules.core.sops`; declare `sops.secrets.login-password-hash = { sopsFile = vars.sopsFiles.deadPi; neededForUsers = true; };`; `nixos` and `admin` drop `hashedPassword` and set `hashedPasswordFile = config.sops.secrets.login-password-hash.path;` (`nixos` keeps `initialHashedPassword = lib.mkForce null`).
- [ ] **Step 5: Verify eval.** For `admin` and `nixos`: `hashedPassword` is `null`, `hashedPasswordFile` is `/run/secrets-for-users/login-password-hash`. `config.sops.secrets.login-password-hash.neededForUsers` is `true`. `config.warnings` equals `<B>/warnings.deadPi`; no failed assertions.
- [ ] **Step 6: Verify drvs (script).** Write the result to `<B>/drvs.task5`; against `<B>/drvs.before` only the `deadPi` line and the `nixosModules` line differ, the latter by exactly `core.sops`. Deploy values and the `net0` checksum are unchanged.
- [ ] **Step 7: Build.** `nix build --no-link .#nixosConfigurations.deadPi.config.system.build.toplevel` succeeds (aarch64 via deadPc's binfmt; about 11 minutes; the sops manifest check runs here); its `.drvPath` equals the `deadPi` line in `<B>/drvs.task5`.
- [ ] **Step 8: Docs and sweep.** `docs/decisions.md` `## Private repo` gains: deadPi decrypts with `/var/lib/sops-nix/key.txt` placed by hand, not the SSH host key (created after activation on a fresh flash); with `mutableUsers = true` the hash only applies to new users, so rotation needs `mutableUsers = false` or `passwd`; sops-nix is pinned in its URL, and a bump means re-running the deadPi build; `Files:` adds `modules/nixos/core/sops.nix`. Then `rg --hidden -F -l -f <B>/values-hash.txt . -g '!.git' -g '!docs/audits/**'` and the settings sweep print nothing; `nix flake check` warnings equal `<B>/flakecheck.before`; alejandra and deadnix clean.
- [ ] **Step 9: Commit (public).** `git add --` this task's code and docs paths plus the run folder `docs/features/secret-management/` (its flow.md is kept by the conductor); `git commit -m "feat: decrypt the deadPi login password hash with sops-nix"`.
- [ ] **Step 10: Clean up plaintext.** Delete `<B>/settings.nix`, `<B>/values-settings.txt`, `<B>/values-hash.txt`, `<B>/extract.sh`, `<B>/deadPi.yaml` and `<B>/deploy.before` (it holds the IPs). Keys and checksums stay.
