---
flow: feature
phase: done
now: Done: merged into refactor-nix-configuration.
---

# Secret management: flow

## Request

Hey, could we pls build now a proper secret management. But I would like to move the secrets to its own repo so they stay out of the publich repo

## Artifacts

- Prior art: [prior-art.md](prior-art.md)

- Spec: [spec.md](spec.md) (builder check run 2026-12-01: two owner questions, folded in)
- Plan: [plan.md](plan.md)
- ADRs: none (why goes in `docs/decisions.md`, owner's choice)
- Glossary: none (terms in spec and the decisions entry, owner's choice)

## Gates

- Gate 1, spec approved: 2026-12-01. Reopened 2026-12-01: plan review round 1 amended acceptance 1–2, names, `vars` shape, deploy overlay, two commits. Round 2 amended the sops-nix pin (rev in URL), `vars.sopsFiles.deadPi`, the Docs bullet, and the post-deploy key placement and `stat` check
- Gate 2, plan approved: 2026-12-01, with the round-2 spec amendments (Gate 1 re-approved). Execution: native, inline.
- Gate 3, review-code: report: 2026-12-01, picks 1, 3, 4, 5, 6, 7, 8
- Gate 4, decide: 2026-12-01, decisions a–l confirmed (parking lot as follow-ups), skipped S1–S3 accepted

## Skipped

- deadConvertible: `ssh -T git@github.com` and evaluating there (laptop down; owner deferred at Task 4). Accepted by the owner 2026-12-01.
- deadPi activation and the post-deploy checklist (owner deploys later, by design: spec Q11). Accepted by the owner 2026-12-01.
- A fetch of nix-private from GitHub by a machine other than deadPc (none available). Accepted by the owner 2026-12-01.

## Grounding

- No secret tooling on `main` or the current branch (`refactor-nix-configuration`, uncommitted work in 11 files). `grep` for sops/agenix/secret finds none in `.nix` (verified).
- Earlier attempts, all unmerged or removed (verified, git history):
  - `5665c51` (2026-06-20) removed an older sops-nix setup (`.sops.yaml`, `secrets/`, per-host `sops.nix`).
  - Branch `feat/nix-secrets` (5 commits): `unnamed-systems/nix-secrets`, ciphertext in-repo `secrets/github/token.enc`, personal SSH key `~/.ssh/id_ed25519` as age identity, GitHub token → `GH_TOKEN` (zsh) and nix `access-tokens` via template + `!include`.
  - Branch `nix-secrets-manager` (`a6ff718`): a verified sops-nix + age pilot on deadPc (`modules/nixos/core/sops.nix`, key at `/var/lib/sops-nix/key.txt`), spec/plan/prior-art/runbook `docs/secrets.md` there. Ciphertext was planned in-repo.
- Precedent for a private input: `gitluxe.url = "git+ssh://git@github.com/deadmade/gitluxe"` (`flake.nix:100`), documented in `docs/decisions.md:150`: works wherever the GitHub SSH key is loaded.
- Inputs are allowlisted per host (`hosts/hosts.nix`, applied by `flake/lib/host-args.nix:6-7`); builders in `flake/modules/` read unfiltered `inputs`.
- deploy-rs targets: deadPi (`hosts/deadPi/deploy.nix`, sshUser admin) and deadT3 (`hosts/deadT3/deploy.nix`, root), evaluated on the deploying machine (inferred).
- Candidate consumers (verified): deadPi `hashedPassword` literals for two users (`hosts/deadPi/default.nix:127,137`); `programs.gh` (`modules/home-manager/core/git.nix:17`); one personal SSH pubkey reused in `hosts/deadT3/ssh-keys.nix` and `hosts/deadPi/default.nix:135`. Public keys are not secrets.
- Standalone Home Manager (`homeConfigurations."deadmade@<host>"`) is a separate output from NixOS; deadPi and deadT3 have no Home Manager.
- No CI workflows in the repo (verified: no `.github/workflows`). No `GLOSSARY.md` or `docs/adr/`.
- Inventory (workflow: 4 sweeps + completeness critic, names only; full list kept outside the public repo in the session scratchpad). In-repo secrets: only the deadPi yescrypt hash, one value for both `nixos` and `admin`, public since `3fc02c3`, also in a world-readable store `users-groups.json` on deadPc. Secret-taking options unset today: user password files (all hosts), deadPi rest-server auth, tailscale auth key, Wi-Fi PSKs, wireguard key, nix `access-tokens`, gh / Forgejo tokens. Private-not-secret in tree: deploy IPs, deadT3 MAC/VLAN/bridge, email (`flake/modules/constants.nix:10`, key comment), the Forgejo domain, weather city, hostnames, disk UUIDs. App-managed OAuth stores (Claude, Codex, opencode, T3) are out of Nix's reach.

## Prior art

[prior-art.md](prior-art.md). Approaches: A non-flake ciphertext input + agenix/sops (ryan4yin, Dustin Lyons); B private flake input exposing plain "soft" values + per-host sops files (EmergentMind); C inverted private wrapper flake (gvolpe, greenfield; blogs). Pitfalls: lock bump per secret change; sudo dropping `SSH_AUTH_SOCK`; passphrase keys look like a hang; no optional inputs in Nix. Source check: 49 confirmed / 2 not supported / 3 inferences don't hold / 0 couldn't open; report corrected. deploy-rs evaluation location is unverified.

## Findings

Fact check for sops on deadPi (workflow: 3 fact agents + adversarial verifier; locked nixpkgs 8ffbc60, sops-nix master d5abe5e; code read, a bwrap sandbox run of `update-users-groups.pl`, no deploy):

- deadPi uses the perl user script with `mutableUsers = true`: `hashedPassword`/`hashedPasswordFile` apply only to users with no `/etc/shadow` entry (`update-users-groups.pl:293-315`). On the live Pi, switching to an encrypted file changes nothing; later sops rotations would not propagate either (verified, sandbox-run).
- Fresh flash: the SSH host key is created by `sshd-keygen.service` after stage-2 activation, so a host-key recipient cannot decrypt at first activation; users get `!` and, being mutable, stay locked (inferred from code). Reflash also changes the host key, so the recipient goes stale.
- A decrypt failure: activation continues, `switch-to-configuration` exits 2, deploy-rs auto-rollback re-activates the previous generation (verified by code read). `dry-activate` decrypts but discards the failure status; only stderr "failed to decrypt" shows it (verifier correction).
- `sopsFile` accepts a store path from another flake input; `validateSopsFiles` hashes it at eval, so every evaluator needs private-repo access (verified). sops-nix CI covers unstable and 26.05, not 26.11; eval clean, Go builds for aarch64 (verified eval, not built).

## Options

### What the private repo holds

Picked: encrypted secrets plus a private, plain-Nix settings file (IPs, emails, internal domains, VLANs) that the public repo reads.

- Secrets only: simpler; private repo a dumb store; network layout and identity stay public.
- Secrets + private settings (recommended, picked): public repo stops leaking layout and identity; more hosts (deadT3, deadPi) need the private input to evaluate.

### Evaluating without the private repo

Picked: required. Every host needs the private input; no public stub.

- Required (recommended, picked): simplest; matches the `gitluxe` precedent; the public repo alone no longer builds any host.
- Public stub + `--override-input`: forkable and checkable without keys; a second value source to keep in sync and a risk of building with placeholders.

### Scope of this run

Picked: migration only, no behaviour changes. Existing values move to the private repo as they are; no rotation, no history rewrite, no new secrets (password files, rest-server auth, Wi-Fi, tokens). Those come in later runs.

- History: leave as is (recommended rotate-later accepted); rewrite rejected.

### Private repo shape

Picked: B, the private repo is a real flake exposing `settings` (and later sops file paths); the public flake reads it as a `git+ssh` input.

- A data-only input (`flake = false`, recommended): smallest; no nested lock; nothing validates the private repo.
- B real flake (picked): own `nix flake check`, room for helpers; own lock to keep in step.
- C inverted wrapper: rejected; conflicts with "required" and moves the `nh` entry point.
- Smallest that works (lite): A with a single `settings.nix`.
- Encryption tool for later runs (agent's call, not wired this run): sops-nix + age.

### Grill round 1 (2026-12-01)

- Q1 seam via `vars` in `flake/modules/constants.nix`: yes. Q2 `deadmade/nix-private`, `~/projects/nix-private`, input `nix-private`: yes. Q4 coarse values: yes. Q5 why in `docs/decisions.md`: yes. Q6 two terms (private setting, secret) defined there, no GLOSSARY.md: yes. Q7 bare private repo: yes.
- Q3 deadPi hash: user chose **encrypted in nix-private now** (over the recommended plain-for-now). Scope grows: sops-nix wired into deadPi this run; deadPi's derivation changes; a deploy to the Pi is needed. Same hash, no rotation.

### Grill round 2 (2026-12-01)

- Q8 editing key: new dedicated age key on deadPc (`~/.config/sops/age/keys.txt`), backed up offline by the owner; it is also the recovery key.
- Q9 one secret `deadPi/password-hash` for both `nixos` and `admin`: yes.
- Q10 wiring: `modules/nixos/core/sops.nix` imported by deadPi only; `sops-nix` in deadPi's allowlist; private flake exposes `sopsFiles.deadPi`, reaching deadPi via `vars`; `.sops.yaml` in nix-private: yes.
- Q11 deploy: the owner deploys later, outside this run. The run verifies offline only (eval, build, recipients, decrypted value equals today's hash by checksum); the runtime checks go into a post-deploy checklist.

### Grill round 3 (2026-12-01)

- Q12 deadPi decryption: (a) a dedicated age key placed at `/var/lib/sops-nix/key.txt` by the owner (recommended). (b) host SSH key (breaks on reflash) and (c) plain value rejected.
- Q13 `mutableUsers` stays `true` this run: yes; rotation caveat parked.
- Agent's calls folded into the spec: deadPi key generated on deadPc (`~/.config/sops/age/deadPi-key.txt`); runbook and checklist in nix-private's README; why in `docs/decisions.md`; no GLOSSARY.md or ADR (terms defined in spec and decisions entry).

## Plan review

### Round 1 (2026-12-01)

Four reviewers (correctness: fable, fit: opus, simpler and naming: sonnet). 0 blocking; none dropped. Owner accepted every recommendation.

- Should-fix A–H, all applied: A re-lock after every nix-private commit; B deadConvertible now needs GitHub SSH (owner check, docs, CLAUDE.md hint); C `net0` checksum (not in `drvs.sh`); D allow `deadPi` + `nixosModules` (+`core.sops`) lines to change (spec acceptance 2 amended); E `deploy.nix` stays plain, `flake/modules/deploy.nix` overlays `hostname`; F flake-check baseline and nix-private lint; G worktree docs + `direnv allow`; H flat `vars` (`forgejoUrl`, `weatherLocation`, `deadPi.{ip,ownerKey}`, `deadT3.{ip,net0}`, `sopsFiles`).
- Consider 1–9 applied: Task 2 hardening; README recovery line; `rg -l` sweeps; allowlist bypass documented; sops-nix locked at `d5abe5e`; one extraction script; drop `generateKey`; renames (`ip`, `forgejoUrl`, `login-password-hash`, `deadPi-key.txt`); two public commits (settings, then sops), which reorders tasks.
- Skipped by owner: rename slug to `private-repo`; switch to approach A.
- Changed: plan rewritten to 5 tasks (Baseline; nix-private; vars + docs; lock + commit 1; sops + commit 2). Spec amended (acceptance 1–2, names, `vars` shape, deploy overlay, two commits, deadConvertible precondition).
- Fix check and fresh-eyes round (shape changed): done; became round 2.

### Round 2 (2026-12-01)

Fix check plus fresh-eyes builder (verified Tasks 3 and 5 drvs behaviour and the aarch64 sops build, about 11 min). 0 blocking. The owner accepted every recommendation.

- R1: encrypt to the scratchpad, verify, then copy; nix-private `git ls-files` is exactly 6 files. R2: deadPi-key decrypt isolated with `env -i` (sops also reads `~/.config/sops/age/keys.txt`), plus a negative control. R3: literal scratchpad paths (dcg), checks as script files. R4: lint nix-private with `nix shell`, never the public dev shell.
- c2 to c10 applied: 7-file positive control and deadPi warnings baseline; `vars` arg on deadPi; sops-nix rev in the URL; deadT3 key-body note; `--hidden` sweeps and a hash positive control; plaintext scratch cleanup; README key placement and `stat`; baseline rev; `<host>.ip` docs. Task 5 commits the run folder.
- Fix check (1 agent, sonnet): all 14 fixed. New: `config` arg added in Task 3 would fail deadnix, so it moved to Task 5 Step 4 (fixed); `deploy.before` added to cleanup; flow.md key name corrected. Rejected: "`ssh admin@pi sudo` needs `-t`", because deadPi has `wheelNeedsPassword = false` (verified by eval).

## Tasks

- Base: owner-approved commits `57722ad` (helium 0.22.5.1) and `0aeabe3` (cleanup follow-ups) on `refactor-nix-configuration`, made by the agent at the owner's request; branch `secret-management` cut from `0aeabe3`.
- Task 1 Baseline: done. drvs, deploy, `net0`, hash, warnings and flake-check baselines recorded; positive controls matched (7 files; hash in 1).
- Task 2 nix-private: done, local commit `f2ee85d`. Operator and deadPi age keys created; operator key and deadPi key alone each decrypt to the baseline hash checksum; a throwaway key fails; recipients exactly the two keys; `git ls-files` exactly 6.
- Task 3 vars: done, committed in Task 4. drvs, deploy values and `net0` unchanged; settings sweep clean; hash still in `hosts/deadPi/default.nix` (Task 5); lint clean.
- Task 4: owner created the private repo `deadmade/nix-private` and pushed `f2ee85d`; locked over `git+ssh` at that rev; drvs, deploy, `net0`, sweeps, lint and flake-check warnings unchanged; committed `767e3b2`. deadConvertible `ssh -T` check deferred by the owner (laptop down); open until checked or waived.
- Task 5: eval checks pass (both users `hashedPassword = null`, `hashedPasswordFile = /run/secrets-for-users/login-password-hash`, `neededForUsers`, warnings unchanged, 0 failed assertions); drvs differ only in `deadPi` and `nixosModules` (+`core.sops`); deploy and `net0` unchanged; both sweeps clean (including this folder); lint clean; flake-check warnings unchanged. aarch64 build passed; its drvPath equals the `deadPi` line. Committed with the run folder.

## Rulings

- 2026-12-01, Base: committed the owner's 11 files as two commits (helium bump on its own, `57722ad`; the rest `0aeabe3`) — unrelated changes — one extra commit if wrong. — confirmed
- 2026-12-01, Task 1: built `settings.nix` with `lib.generators.toPretty` and asserted a round-trip eval instead of hand-escaping strings — no value retyped — none. — confirmed
- 2026-12-01, Task 3: per-task files check done from the commits (Task 3 `767e3b2`: 13 listed files, 81 lines of ~50; Task 5 `55f9655`: listed files plus the run folder, 56 of ~45) — no base snapshots were written at task start — a missed stray file would show in `git status`, which was clean. — confirmed
- 2026-12-01, Task 5: also deleted earlier scratch files holding test patterns (`hash-test.txt`, `pat-test.txt`, `chk-patterns.txt`) with the planned plaintext cleanup — they held plaintext — none. — confirmed
- 2026-12-01, Fix 5: the refactor run's committed `docs/features/refactor-nix-configuration/baseline.txt` is not regenerated with the new hash lines — those are unsalted sha256 of low-entropy values (IP@user, a MAC-bearing net0), brute-forceable if committed — a diff against that old baseline now differs on `deployNodes` and the new `deadT3.net0` line. — confirmed
- 2026-12-01, Fixes 1,3,4,7: nix-private README edited but not re-locked in the public flake — README changes no flake output, and the lock needs your push first — the lock stays at `f2ee85d` until the next `nix flake update nix-private`. — confirmed

## Parking lot

- `~/.zsh_history`, T3 provider log (0644), a homelab transcript: plaintext GitHub fine-grained PAT; rotate it and scrub the copies (security, outside the repo). — follow-up
- `hosts/deadPi/default.nix:126`: root keeps the installer's empty `initialHashedPassword` while sshd allows root + password login; real state on the Pi unverified. — follow-up
- GitHub Actions secret `CACHIX_AUTH_TOKEN` still set; `cachix.yml` survives on 5 stale origin branches. — follow-up
- `~/.config/Element/EventStore/seshat-index.key` is 0644. — follow-up
- `hosts/deadPi/default.nix:123`: with `mutableUsers = true` a rotated sops hash never reaches existing users; the rotation run needs `mutableUsers = false` (handle root) or a manual `passwd`. — follow-up
- deadPi keeps the installer posture: `PermitRootLogin = yes`, password SSH, passwordless wheel sudo, console autologin as `nixos`. — follow-up

## Deviations

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| Private flake `deadmade/nix-private` read over `git+ssh` | 2, 3, 4 | `flake.nix:102`, `flake.lock` (`nix-private` node), nix-private `flake.nix` | lock shows `ssh://…/nix-private` at `f2ee85d` = remote `main`; nix-private `nix flake check` passes |
| Migrated values only in the private repo, referenced via `vars` | 3 | `flake/modules/constants.nix:18-19`, `flake/modules/deploy.nix:16`, `modules/home-manager/core/git.nix:20`, `modules/home-manager/windowManager/hyprland/noctalia.nix:549`, `hosts/deadPi/default.nix:106,143`, `hosts/deadT3/config.nix:28` | 7-file positive control before; `rg --hidden -F` sweep (incl. `docs/features/secret-management/`) clean after |
| deadPi hash is a sops secret read through `hashedPasswordFile` | 2, 5 | `modules/nixos/core/sops.nix:1-9`, `hosts/deadPi/default.nix:126-129,135,145`, `hosts/hosts.nix:49`, `flake.nix:128-131` | eval: both users `hashedPassword = null`, file `/run/secrets-for-users/login-password-hash`, `neededForUsers`; operator key and isolated deadPi key decrypt to the baseline checksum; throwaway key fails; aarch64 build passes |
| Other hosts and Home Manager byte-identical; deadPi changes only by sops | 3, 5 | n/a | `drvs.sh` vs baseline: only `deadPi` and `nixosModules` (+`core.sops`) differ; deploy values and `net0` checksum equal; warnings and flake-check warnings unchanged |

## Review

- /review-code branch, inline, base `0aeabe3`; 15 code/doc files +113 −22 plus nix-private `f2ee85d` (6 files). Execution was native, so pstack `interrogate` was offered; owner said run it (4 adversaries: fable, opus, sonnet, haiku, in worktrees). Lenses: all 9 (correctness neutral brief: base is not the default branch and the tree has an uncommitted flow.md edit). Workflow `wf_ca417b91-1f8`.
- Verdict: 1 to fix before merge (#1: a missing Pi key prints `cannot read keyfile`, not `failed to decrypt`; proven by all 4 adversaries running the real binary). 14 findings, 1 dropped. Audit: `docs/audits/2026-12-01-review-secret-management.md`.
- Fixed (picks 1, 3–8): dry-run check and messages in decisions.md, spec, plan, nix-private README (grep `sops-install-secrets: `, `--dry-activate`); pre-push test via `nix eval/build --override-input` (no lock write); README checklist de-duplicated; `drvs.sh` prints hashes of deploy `hostname@sshUser` and deadT3 `net0`; public README notes the GitHub SSH need; mutableUsers caveat under Editing a secret; Add-a-host notes in CLAUDE.md and architecture.md. Fix check (sonnet): 7 pass, #1 failed once (grep also matched `nix copy`), narrowed; re-checked by reading. Checks re-run after fixes: drvs (new hash lines equal base `0aeabe3`, rest equal Task 5), flake check warnings unchanged, nix-private flake check, leak sweep clean.
- Not picked: 2 (email in commit metadata), 9–14 (renames, contract table, sweep recipe, recipient check).
- Cleanup: the 4 adversary worktrees (clean) removed; their branches `worktree-wf_ca417b91-1f8-{1..4}` remain for you to delete.

## Learned

- Memory (updated) `dcg-blocks-branch-delete.md`: dcg also blocks inline `perl -e` edits and dynamic redirects; use Edit and script files with literal paths.
- Memory (new) `shell-functions-not-in-bash-scripts.md`: `rg` is a zsh function, missing inside `bash script.sh`, so a sweep can read as clean; wrap in `nix shell nixpkgs#ripgrep` and fail closed.
- Not kept separately: the sops `cannot read keyfile` vs `failed to decrypt` trap and the `nix flake lock --override-input` trap are now in `docs/decisions.md` `#private-repo` (review fixes 1, 3).

## Run verdict

Worked as a whole: yes; clean: no (the review found a wrong runbook check, #1, fixed on the second attempt). Owner, 2026-12-01.
