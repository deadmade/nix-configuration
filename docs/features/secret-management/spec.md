# Private repo: migration and first encrypted secret

## Intent

`nix-configuration` is public. It holds values its owner would rather not publish: the deadPi login hash, LAN addresses, a Proxmox MAC/VLAN, a personal email and domain, a home city. This run creates a separate **private repo** and moves those values there, so the public tree stops showing them. The deadPi hash moves as an encrypted **secret**; everything else moves as plain **private settings**. It is the first step of proper secret management: later runs add new secrets and rotation on top of this repo and this wiring.

## Terms

- **Private setting:** a value that is private but not secret. Plain Nix in the private repo, read at evaluation, lands in the Nix store like any config value.
- **Secret:** a value that must be encrypted. Stored as sops/age ciphertext in the private repo, decrypted on the host at activation, never in the Nix store in plaintext.

## Goals

- A private GitHub repo `deadmade/nix-private`, itself a flake, that every host's configuration reads through a `git+ssh` flake input.
- Every value in the migration list below lives only in the private repo; the public tree references it by name.
- The deadPi password hash is a sops secret; deadPi reads it through `hashedPasswordFile`.
- deadPc, deadConvertible, deadT3 and both Home Manager outputs keep byte-identical derivations. deadPi's derivation changes only by the sops wiring.

## Non-goals (later runs)

- Rotating the deadPi password, or changing `users.mutableUsers` (rotation needs it; see Parking lot in flow.md).
- New secrets: password files for other hosts, restic rest-server auth, Wi-Fi PSKs, tailscale, wireguard, nix `access-tokens`, gh / Forgejo tokens.
- Changing deadPi's SSH or root login posture.
- Rewriting public git history. Values already published stay in old commits.
- Scrubbing values from historical docs under `docs/features/*` and `docs/audits/*`.
- Disk UUIDs in `hardware-configuration.nix` files (generated, low value).
- Deploying to the Pi. The owner deploys later; this run ships a post-deploy checklist.

## Anti-goals

- A build that silently falls back to placeholder values when the private repo is unreachable.
- A secret value, a private key, or the private repo's content appearing in the public repo, its docs, commit messages, or tool output.
- Any module under `modules/` or any `hosts/<name>/` file reaching into the private input directly.
- A change that could lock `admin` or `nixos` out of the running Pi.

## Constraints

- Evaluating any host requires the private repo (no public stub). Fetching uses the owner's GitHub SSH key, as `gitluxe` does (`git+ssh`, `docs/decisions.md:150`); `nh` evaluates as the invoking user. sops-nix's `validateSopsFiles` hashes the sops file at evaluation, so this holds for deadPi too.
- Changing a private value needs `nix flake update nix-private` in the public repo.
- deadPi has `users.mutableUsers = true` and the perl user script: `hashedPassword`/`hashedPasswordFile` apply only to users not yet in `/etc/shadow` (verified, `update-users-groups.pl:293-315`). On the live Pi the switch to `hashedPasswordFile` changes no password; it matters on a fresh flash.
- On a fresh flash the SSH host key is created after activation, so the Pi cannot decrypt with its host key at first boot (inferred from code). Hence a dedicated, pre-placed age key.
- A failed decrypt under deploy-rs rolls back (autoRollback); `--dry-activate` does not report the failure except on stderr: `cannot read keyfile` (key missing) or `failed to decrypt` (wrong key).
- Untracked files are invisible to flake evaluation (both repos).

## Approaches

- **A, data-only input** (`flake = false`): smallest, no nested lock. Recommended, not picked.
- **B, private repo as a real flake** (picked): exposes `settings` and `sopsFiles` as flake outputs; can run its own `nix flake check`. Used by EmergentMind's nix-config ([prior-art.md](prior-art.md)).
- **C, inverted wrapper flake**: rejected; moves the `nh os switch .` entry point into the private repo and conflicts with "private repo required".
- Encryption: **sops-nix + age** (agent's call; the owner's earlier pick and a verified pilot on the `nix-secrets-manager` branch). agenix was the lighter alternative.
- deadPi decryption: **dedicated age key placed on the Pi** (picked) over the SSH host key (breaks on reflash) and over a plain value (smallest; live Pi ignores it anyway).

## Design

### Private repo (`~/projects/nix-private`, remote `deadmade/nix-private`)

- A flake with **no inputs**; outputs:
  - `settings`: a plain attrset from `settings.nix` with the private settings: `gitEmail`, `forgejoUrl`, `weatherLocation`, `deadPi = { ip; ownerKey; }` (`ownerKey` is the whole authorized-key line, comment included), `deadT3 = { ip; net0; }` (`net0` whole string).
  - `sopsFiles.deadPi`: path to `secrets/deadPi.yaml`.
- `secrets/deadPi.yaml`: one key, `login-password-hash`, holding today's hash unchanged. Both `nixos` and `admin` use it.
- `.sops.yaml`: one creation rule for `secrets/deadPi.yaml` with two recipients, the operator key and the deadPi key.
- `README.md`: what the repo is, the update loop (edit, commit, push, `nix flake update nix-private`, rebuild/deploy), key locations and backup, the reflash procedure (place the Pi key on the card's root partition before first boot), the post-deploy checklist, and how to edit secrets (`nix shell nixpkgs#sops`, `sops secrets/deadPi.yaml`).
- No dev shell, no git hooks; formatted with the public repo's alejandra.
- The agent creates it and commits locally; the owner creates the GitHub repo and pushes.

### Keys

- **Operator key** (also the recovery key): a new age key at `~/.config/sops/age/keys.txt` on deadPc. The agent generates it if absent, never printing the private part; the owner backs it up offline.
- **deadPi key:** a new age key generated on deadPc (agent's call: the operator key can already decrypt everything, so holding it on deadPc adds no exposure), stored at `~/.config/sops/age/deadPi-key.txt` (0600). The owner copies it to the Pi at `/var/lib/sops-nix/key.txt` (root, 0600) before deploying, and onto the card after any reflash. Backed up offline with the operator key.

### Public repo

- `flake.nix` gains `nix-private` (`git+ssh://git@github.com/deadmade/nix-private`) and `sops-nix` (rev pinned in the URL, so `nosf`'s `--update` cannot move it; `inputs.nixpkgs.follows = "nixpkgs"`).
- `flake/modules/constants.nix` merges `inputs.nix-private.settings` and `sopsFiles` flat into `vars` (plan review H): `vars.gitEmail` (name kept), `vars.forgejoUrl`, `vars.weatherLocation`, `vars.deadPi.{ip,ownerKey}`, `vars.deadT3.{ip,net0}`, `vars.sopsFiles.deadPi`. This deliberately bypasses the per-host input allowlist: every host's `vars` carries every private setting.
- Consumers read `vars`:
  - `modules/home-manager/core/git.nix` (`FJ_FALLBACK_HOST`), `modules/home-manager/windowManager/hyprland/noctalia.nix` (weather city)
  - `hosts/deadPi/default.nix`: restic `listenAddress`, admin authorized key; `nixos` and `admin` drop `hashedPassword` and set `hashedPasswordFile = config.sops.secrets.login-password-hash.path`, keeping `initialHashedPassword = lib.mkForce null` on `nixos`.
  - `hosts/deadT3/config.nix` (`net0`)
  - deploy `hostname` for deadPi and deadT3: `hosts/*/deploy.nix` stay plain attrsets (the contract in `docs/architecture.md:13`) without `hostname`; `flake/modules/deploy.nix` adds `hostname = vars.${name}.ip` in `mkNode` (plan review E).
- New `modules/nixos/core/sops.nix`: imports `inputs.sops-nix.nixosModules.sops`, sets `sops.age.keyFile = "/var/lib/sops-nix/key.txt"`, `sops.age.sshKeyPaths = []`, `sops.gnupg.sshKeyPaths = []`. sops-nix is pinned (in the URL) at the verified rev `d5abe5e53200ad48254e8e6bd95e6cef94e66577`. Imported only by deadPi; `sops-nix` added to deadPi's `inputs` allowlist in `hosts/hosts.nix`.
- deadPi declares the secret with `neededForUsers = true` and `sopsFile = vars.sopsFiles.deadPi`.
- Docs: `docs/decisions.md` gets a "Private repo" entry (why, the two terms, the seam and its allowlist bypass, the update loop, the SSH requirement, a deploy host needing `<host>.ip` in nix-private, the mutableUsers caveat, the sops-nix pin, and that the owner key body stays public in `hosts/deadT3/ssh-keys.nix` so only its email comment is private); `docs/architecture.md` notes the private settings in `vars` and the deploy `ip`; `CLAUDE.md` gets one line under Architecture, a hint on the `sudo nixos-rebuild` Commands line, and one under "Read before editing". No migrated value appears in any of them.

### Pictures

Where it sits: one seam for private values, one for decryption.

```mermaid
flowchart LR
  P["nix-private flake<br/>settings + sopsFiles"] -->|git+ssh input| C["flake/modules/constants.nix<br/>merges into vars"]
  C -->|vars| M["modules/ and hosts/<br/>read vars only"]
  C -->|vars sopsFiles.deadPi| S["deadPi sops.secrets<br/>neededForUsers"]
  K["modules/nixos/core/sops.nix<br/>age.keyFile"] --> S
  S -->|hashedPasswordFile path| U["users.users nixos, admin"]
```

Activation on the Pi, and the failure case (from code read, not run):

```mermaid
sequenceDiagram
  participant D as deploy-rs
  participant A as activation
  participant S as sops-install-secrets
  participant U as update-users-groups.pl
  D->>A: switch-to-configuration switch
  A->>S: setupSecretsForUsers (key /var/lib/sops-nix/key.txt)
  S-->>A: /run/secrets-for-users/name, or "cannot read keyfile" / "failed to decrypt"
  A->>U: users snippet reads hashedPasswordFile
  U-->>A: existing shadow entries kept (mutableUsers)
  A-->>D: exit 0, or exit 2 then autoRollback
```

Public-repo files (the private repo's files are listed under Design):

```files
~ flake.nix  adds nix-private and sops-nix inputs
~ flake.lock  locks both inputs
~ flake/modules/constants.nix  merges private settings and sopsFiles into vars
~ flake/modules/deploy.nix  adds deploy hostnames from vars
~ hosts/hosts.nix  sops-nix in deadPi's allowlist
~ hosts/deadPi/default.nix  ip, owner key and hashedPasswordFile from vars and sops
~ hosts/deadPi/deploy.nix  hostname removed (now from vars)
~ hosts/deadT3/config.nix  net0 from vars
~ hosts/deadT3/deploy.nix  hostname removed (now from vars)
~ modules/home-manager/core/git.nix  Forgejo host from vars
~ modules/home-manager/windowManager/hyprland/noctalia.nix  weather city from vars
+ modules/nixos/core/sops.nix  sops-nix import and key settings
~ docs/decisions.md  Private repo entry
~ CLAUDE.md  pointers to the entry; rebuild hint names the SSH requirement
~ docs/architecture.md  vars now also carries the private settings
flake/modules/constants.nix uses flake.nix
hosts/deadPi/default.nix uses modules/nixos/core/sops.nix
```

### Seams

- Private settings and secret file locations: resolved in `flake/modules/constants.nix` (into `vars`); never seen by `modules/`, `hosts/`, or `flake/lib/`, which only read `vars`.
- Secret decryption and the key path: resolved in `modules/nixos/core/sops.nix` and the host's `sops.secrets` declaration; never seen by consumers, which read only `config.sops.secrets.<name>.path`.
- Recipient policy: resolved in nix-private's `.sops.yaml`; never seen by any Nix code.
- Fetch credentials (GitHub SSH key): resolved by the invoking user's SSH agent; never seen by any Nix code.

### Base and order (owner decisions)

- The owner first commits the 11 uncommitted files on `refactor-nix-configuration`. This run branches from that commit; the baseline is taken there.
- Checkpoint mid-run: the agent builds nix-private with local commits and checks the public repo with `--override-input nix-private ~/projects/nix-private`. Then it stops; the owner creates the private GitHub repo and pushes. The agent then locks the input against the remote and runs the full acceptance. The public commit never lands with an unlocked or dangling input.
- Two public commits (plan review 9): first the settings move (verifiable byte-identical), then the sops wiring on deadPi, each revertible alone.
- Before relying on the change from deadConvertible, the owner confirms there that `ssh -T git@github.com` works and its Home Manager output evaluates: until now only deadPc fetched a private input (plan review B).

## Acceptance

1. Baseline before any change: `docs/features/refactor-nix-configuration/drvs.sh`, both deploy nodes' `hostname`/`sshUser`, the sha256 of deadT3's `proxmox.qemuConf.net0` (not covered by `drvs.sh`), and the `nix flake check` warning lines.
2. After: `drvs.sh` identical for every line except `deadPi` and `nixosModules` (which gains exactly `core.sops`); deploy values and the `net0` checksum equal.
3. deadPi evaluates and builds (`nix build .#nixosConfigurations.deadPi.config.system.build.toplevel`, aarch64; slow is fine), with no new warnings in `config.warnings` and no failed assertions; `users.users.{nixos,admin}.hashedPassword` are null and `hashedPasswordFile` points at `/run/secrets-for-users/…`.
4. `sops` with the operator key decrypts `secrets/deadPi.yaml`; the decrypted value's sha256 equals the sha256 of the hash in the baseline tree (compared without printing either). `.sops.yaml` and the file's metadata list exactly the operator and deadPi recipients, and the deadPi key alone also decrypts it.
5. `rg` over the public tree (excluding `docs/features/`, `docs/audits/`, `.git`) finds none of the migrated values.
6. `nix flake check` passes in nix-private; in the public repo it shows no new warnings or failures.
7. alejandra and deadnix clean in both repos.

## Post-deploy checklist (owner, after deploying later)

Copy the deadPi key to `/var/lib/sops-nix/key.txt` (root, 0600) first: `scp` it to `/tmp` on the Pi, then `ssh admin@<pi> 'sudo install -D -m 0600 -o root -g root /tmp/<key> /var/lib/sops-nix/key.txt && shred -u /tmp/<key>'`; check with `sudo stat -c '%U %a' /var/lib/sops-nix/key.txt` (`root 600`). Dry run: `nix run .#deploy -- --dry-activate .#deadPi 2>&1 | grep 'sops-install-secrets: '` prints nothing (`cannot read keyfile` = key missing, `failed to decrypt` = wrong key). Deploy with `nix run .#deploy -- .#deadPi`. Then: `/run/secrets-for-users/<name>` exists, root 0400; `admin` and `nixos` still log in with the same password; the deploy did not roll back.

## Left to the builder

Nothing beyond the plan; names, the `vars` shape, deploy hostnames and the sops-nix rev were settled in plan review round 1.
