# SSH keys into secrets

## Intent

SSH key material today lives only on the disks of the machines it belongs to. A reinstall or reflash produces new host keys (no host overrides `services.openssh.hostKeys`), and a new machine needs the personal keys copied by hand. This run moves the existing keys, unchanged, into nix-private as sops secrets, so that:

- a reinstalled or reflashed deadT3 or deadPi keeps its SSH host identity;
- deadPc gets the personal keys from nix-private, and so will any machine added as a recipient later;
- nix-private holds one encrypted copy of every key as the backup.

It builds on the secret-management run ([../secret-management/spec.md](../secret-management/spec.md), `docs/decisions.md` `#private-repo`), and completes that run's pending deadPi deploy.

## Terms

- **Host key:** an sshd host private key, `/etc/ssh/ssh_host_<type>_key`.
- **Personal key:** a private key of the user `deadmade` in `~/.ssh`, with its `.pub`.
- **Host age key:** the per-host age identity at `/var/lib/sops-nix/key.txt` that decrypts that host's secrets. Placed by hand.
- **Bootstrap key:** the personal key that GitHub accepts for `git+ssh` fetches of nix-private and gitluxe. It cannot be delivered by nix-private on a fresh machine (inferred: the flake input must be fetched before evaluation).

## Goals

- Every existing host key of deadT3 and deadPi is a sops secret, and sshd serves exactly the same keys after the deploy and after a reboot (same fingerprints).
- Every existing personal key (and its `.pub`) is a sops secret and is present at its current path in `~/.ssh` on deadPc as a regular file, owned by `deadmade`; a missing one is created from its secret (0600, `.pub` 0644).
- deadPc, deadT3 and deadPi import `core.sops` and have their own host age key.
- deadPi's deploy from the secret-management run (its sops wiring) is done, with that run's post-deploy checklist (nix-private README).

## Non-goals

- **deadConvertible** (owner, 2026-12-01: "ignore it for now"). No host-key extraction, no age key, not a recipient, no wiring, no switch. Adding it later: generate its age key, add it to `.sops.yaml` for `secrets/personal-keys.yaml` and its own file, `sops updatekeys`, import the modules.
- deadPc host keys: none exist (measured: no `ssh_host_*` in `/etc/ssh`; sshd never ran).
- Tokens, Wi-Fi, tailscale, restic, other password hashes (owner scope answer).
- Generating new SSH keys or replacing existing ones. Updating an existing `~/.ssh` file from a changed secret is out of scope: the copy never overwrites.
- `~/.ssh/config`, `known_hosts`, `authorized_keys` content (public; `docs/decisions.md:33` keeps no `~/.ssh/config`).
- Changing deadPi's SSH settings: parked in the secret-management run.
- Enabling sshd on deadPc.
- Removing the bootstrap step: a fresh machine still needs the bootstrap key and its host age key placed by hand.

## Anti-goals

- A key lost or changed: no host may come up with a host key other than today's, and no personal key file may be deleted or overwritten.
- Plaintext key material in the public repo, the Nix store, this session's output, the scratchpad after the run, or any git history.
- deadPi or deadT3 able to decrypt personal keys; any host able to decrypt another host's host keys.
- A deploy that locks the owner out of deadT3 or deadPi.

## Decisions (owner, 2026-12-01 and 2026-12-02)

- Approach A: NixOS-level sops-nix, decrypted at system activation. Home Manager sops (B) and backup-only (C) rejected; see flow.md **Options**.
- File layout: `secrets/<host>.yaml` per host for its host keys (recipients: operator + that host's age key); `secrets/personal-keys.yaml` for personal keys (recipients: operator + deadPc).
- The agent extracts and encrypts the keys itself (sudo locally, SSH to deadT3 and deadPi), never printing plaintext. Reading `~/.ssh` needs the owner's approval in the session.
- Personal keys: every private key in `~/.ssh` with a matching `.pub` (`config`, `known_hosts`, `authorized_keys` excluded); the agent shows the name list for the owner to confirm before encrypting. The `.pub` files are stored too, encrypted, in the same nix-private file.
- No `GLOSSARY.md`, no ADR: terms here and in `docs/decisions.md` `#private-repo`.
- nix-private README gets a "fresh machine" procedure.
- Host keys: `services.openssh.hostKeys` points at `/run/secrets/ssh_host_<type>_key`; the existing `/etc/ssh` files stay untouched as the rollback copy. `generateHostKeys` stays at its default, so a failed decrypt at boot yields a temporary key, not a lockout; `restartUnits = ["sshd.service"]` on the host-key secrets replaces a temporary key once the real one is installed (plan review S2).
- Personal keys reach `~/.ssh` through `systemd.tmpfiles` `C` rules: copy when missing, never overwrite or delete (plan review S1; replaces the earlier copy service with `.bak`).
- Hosts in order deadT3 → deadPi → deadPc, with a fingerprint/checksum check and a stop point after each; deadT3 and deadPi are also rebooted and re-checked. deadT3 and deadPi by deploy-rs (auto-rollback), deadPi including the secret-management run's sops wiring. deadPc with `nh os boot .`, a `dry-activate` decrypt check, then the owner reboots; the run waits and checks after.
- Commits: nix-private local commits, pushed by the owner; two public commits: (1) host keys on deadT3/deadPi (`core.sops` on deadT3); (2) `core.sops` and personal keys on deadPc. Each revertible alone (plan review S6).

## Design

### nix-private

- New `secrets/deadT3.yaml` (host keys); `secrets/deadPi.yaml` gains the host keys beside `login-password-hash`; new `secrets/personal-keys.yaml`.
- Secret names, literally (not derived from the `hostKeys` type): `ssh_host_rsa_key`, `ssh_host_ed25519_key`, `ssh_host_mldsa44_ed25519_key` (deadT3 and deadPi have all three, measured); personal keys by file name in `~/.ssh` (e.g. `id_ed25519`, `id_ed25519.pub`). Secrets that stand for a file keep its name.
- `.sops.yaml`: one rule per file with the recipients above. New age recipients for deadPc and deadT3.
- `flake.nix`: `sopsFiles.{deadT3,personalKeys}` beside `deadPi`.
- README: "Placing a host age key" (generalised from deadPi); "SSH host keys" (files, `/run/secrets` serving, `/etc/ssh` kept, fingerprint check); "SSH personal keys" (tmpfiles copy, never overwrites); "Fresh machine" (copy the bootstrap key and the host age key from the offline backup, then switch; all other keys follow); the deadConvertible case folded into "Adding a recipient".

### Keys

- Host age keys for deadPc and deadT3 are generated like deadPi's and placed by the agent at `/var/lib/sops-nix/key.txt` (root, 0600) on each host before its first switch; deadPi's existing key is placed on the Pi the same way. The owner backs the new keys up offline.

### Public repo

- `hosts/hosts.nix`: `sops-nix` in the `inputs` of deadT3 (commit 1) and deadPc (commit 2).
- `outputs.nixosModules.core.sops` imported by deadT3 (commit 1) and deadPc (commit 2); deadPi already.
- Each host using sops sets `sops.defaultSopsFile = vars.sopsFiles.<host>` (deadT3, deadPi). deadPi's `networking.hostName` is `deadpi` (measured), so modules cannot derive the file from the host name.
- New `modules/nixos/core/ssh-host-keys.nix`: declares the three host-key secrets (root, 0400, default path `/run/secrets/…`, `restartUnits = ["sshd.service"]`, file from `sops.defaultSopsFile`), and sets `services.openssh.hostKeys` to those paths with the types `rsa` (`bits = 4096`), `ed25519`, `mldsa44-ed25519`. sshd serves the same keys, so `known_hosts` everywhere stays valid. `/etc/ssh/ssh_host_*` are no longer referenced and stay on disk, so an older generation serves the same keys (verified: sshd reads only its `HostKey` lines, `servconf.c:327`). Imported by deadT3 and deadPi; needs `core.sops`.
- New `modules/nixos/core/ssh-personal-keys.nix`, imported by deadPc; needs `core.sops`:
  - one secret per personal key file from `vars.sopsFiles.personalKeys`, at the default `/run/secrets/<name>` path (root, 0400);
  - `systemd.tmpfiles.rules`: `d /home/<user>/.ssh 0700 <user> <group> -` and per file `C /home/<user>/.ssh/<name> <0600|0644> <user> <group> - /run/secrets/<name>`. `C` copies only when the target is missing; an existing file is never touched.
  - Why a copy and not a sops symlink: a custom `path` replaces the file with a symlink that dangles after a rollback plus reboot, which would also take the bootstrap key away (verified chain in flow.md **Findings**).
- Docs: extend `docs/decisions.md` `#private-repo` (which keys live where, the bootstrap key, why NixOS-level and not HM, why `/run/secrets` host keys and a tmpfiles copy instead of custom paths, `restartUnits`, `defaultSopsFile` per host, both modules need `core.sops`, deadConvertible not yet a recipient).

### Pictures

Where it sits: nix-private feeds `vars`; one module decrypts, two modules consume.

```mermaid
flowchart LR
  P["nix-private<br/>secrets/deadT3, deadPi, personal-keys.yaml"] -->|vars.sopsFiles| V["host files<br/>sops.defaultSopsFile"]
  K["modules/nixos/core/sops.nix<br/>age keyFile per host"] --> S["sops-install-secrets<br/>/run/secrets"]
  V --> H["core/ssh-host-keys.nix<br/>deadT3, deadPi"]
  P -->|vars.sopsFiles.personalKeys| U["core/ssh-personal-keys.nix<br/>deadPc"]
  H --> S
  U --> S
  S -->|hostKeys paths| D["sshd"]
  S -->|tmpfiles C| C["~/.ssh regular files"]
```

Boot or switch on a host, and the failure case (from code read, not run; flow.md **Findings**):

```mermaid
sequenceDiagram
  participant A as activation
  participant S as sops-install-secrets
  participant G as sshd-keygen
  participant D as sshd
  participant T as tmpfiles
  A->>S: setupSecrets (age key /var/lib/sops-nix/key.txt)
  S-->>A: /run/secrets/ssh_host_* and personal keys, or "cannot read keyfile" / "failed to decrypt"
  A->>G: units start after activation
  G-->>D: keys present, nothing generated (on failure a temporary key in /run/secrets)
  D-->>D: serves HostKey /run/secrets/* (same fingerprints as /etc/ssh)
  T-->>T: deadPc only: copy missing files, leave existing ones
```

Public-repo files (nix-private's are listed under Design):

```files
~ hosts/hosts.nix  sops-nix in deadT3 and deadPc allowlists
~ hosts/deadT3/config.nix  imports core.sops and core.ssh-host-keys, defaultSopsFile
~ hosts/deadPi/default.nix  imports core.ssh-host-keys, defaultSopsFile
~ hosts/deadPc/config.nix  imports core.sops and core.ssh-personal-keys
+ modules/nixos/core/ssh-host-keys.nix  host key secrets and sshd hostKeys
+ modules/nixos/core/ssh-personal-keys.nix  personal key secrets and tmpfiles copies
~ flake.lock  nix-private bumped
~ docs/decisions.md  private-repo entry: SSH keys
hosts/deadT3/config.nix uses modules/nixos/core/ssh-host-keys.nix
hosts/deadPi/default.nix uses modules/nixos/core/ssh-host-keys.nix
hosts/deadPc/config.nix uses modules/nixos/core/ssh-personal-keys.nix
```

### Seams

- Decryption identity: resolved in `modules/nixos/core/sops.nix`; never seen by `ssh-host-keys.nix`, `ssh-personal-keys.nix` or host files.
- Which sops file a host's host keys come from: resolved in the host file as `sops.defaultSopsFile = vars.sopsFiles.<host>`; host key paths resolved in `ssh-host-keys.nix`; neither seen by the other (amended at plan review, owner 2026-12-02).
- Which personal keys exist and where they land: resolved in `ssh-personal-keys.nix` and `secrets/personal-keys.yaml`; never seen by host files or Home Manager.
- Recipient policy: resolved in nix-private's `.sops.yaml`; never seen by Nix code.

### Order

1. Baseline: drvs, host key fingerprints of deadT3 and deadPi (`ssh-keyscan` from deadPc and on-host `ssh-keygen -lf`), the confirmed personal key names.
2. Encrypt into nix-private by streaming each key into `sops set --value-stdin`; verify each secret against its source inline (no checksum files).
3. Generate host age keys; owner pushes nix-private; lock.
4. Public commit 1, then deadT3: dry-activate before the key is placed (expects `cannot read keyfile`), place the key, dry-activate, deploy, check, reboot, check. Stop point.
5. deadPi: the same, plus the secret-management run's post-deploy checklist. Stop point.
6. Public commit 2, then deadPc: place its key, `nh os boot .`, dry-activate decrypt check; the owner reboots; check personal keys and `ssh -T git@github.com`.

On a failed check after a deploy: switch back to the previous generation, re-run the keyscan, stop.

## Acceptance

1. Baseline recorded (drvs, fingerprints, personal key names) before any change.
2. Every extracted secret decrypts (operator key) to exactly its source; each host age key decrypts its own files (deadPc: `secrets/personal-keys.yaml`) and fails on every other file (negative controls).
3. `.sops.yaml` and each file's metadata list exactly the recipients in the layout.
4. All hosts evaluate; after commit 1 only deadT3, deadPi and `nixosModules` (+`core.ssh-host-keys`) change; after commit 2 additionally deadPc and `nixosModules` (+`core.ssh-personal-keys`); deadConvertible and Home Manager outputs unchanged. Changed hosts build.
5. After each deploy and after each reboot: host key fingerprints (on-host `ssh-keygen -lf` and `ssh-keyscan` from deadPc) equal the baseline on deadT3 and deadPi, and `/run/secrets/ssh_host_*_key` equal `/etc/ssh/ssh_host_*_key` byte for byte; no rollback; deadPi `admin` and `nixos` can log in. After deadPc's reboot: each `~/.ssh` file equals its `/run/secrets` copy, owned by `deadmade`, `~/.ssh` 0700 owned by `deadmade`, `ssh -T git@github.com` works.
6. No plaintext key material in either repo, the scratchpad, or session output (sweep for `BEGIN OPENSSH PRIVATE KEY`).
7. `nix flake check` in both repos, alejandra, deadnix clean; flake-check warnings unchanged.

## Left to the builder

- Nothing beyond the plan.
