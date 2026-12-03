---
flow: feature
phase: done
now: "abandoned: owner restarted it 2026-12-03 as the broader private-data-to-nix-private run (move all private data into nix-private)."
---

# SSH keys into secrets: flow

## Request

Hey, could we now also move all ssh keys etc into the secrets!?

## Artifacts

- Prior art: [prior-art.md](prior-art.md)

- Spec: [spec.md](spec.md)
- Plan: [plan.md](plan.md)
- ADRs:
- Glossary:

## Gates

<!-- One line per gate: `- Gate <n>, <what>: <date>[, <extra>]`. The date stays empty while the gate is open; a
reopening is appended as `Reopened <date>: <why>`. A plan gate adds `, execution: subagent-driven | native`. -->

- Gate 1, spec approved: 2026-12-01. Reopened 2026-12-02: plan review round 1 changed Q9 (tmpfiles `C`, no `.bak`), the host-file seam line (`sops.defaultSopsFile`), the commit split, names (`personal-keys`), reboots and checks
- Gate 2, plan approved:

## Skipped

<!-- Phases the user chose to skip, and why. -->

## Grounding

<!-- What the code looks like where this lands: modules, entry points, conventions, file:line. -->

Explore agent (sonnet), read-only, 2026-12-01; claims verified by its file:line reads unless noted.

- No SSH private key, token or password material in either repo; only sops secret is deadPi `login-password-hash` (`hosts/deadPi/default.nix:126-129`).
- sshd: deadPc off; deadConvertible, deadT3 and deadPi on (`hosts/deadConvertible/config.nix:73-79`; `hosts/deadT3/config.nix:46-63`, public key `hosts/deadT3/ssh-keys.nix:2`; `flake/modules/hosts.nix:15-17`); deadPi's authorized key from `vars.deadPi.ownerKey` (`hosts/deadPi/default.nix:142-144`).
- Host keys: no `services.openssh.hostKeys` override anywhere; defaults `/etc/ssh/ssh_host_*`, regenerated on reinstall/reflash.
- Home Manager: no `programs.ssh`, ssh-agent, gpg-agent or git signing (`modules/home-manager/core/git.nix:6-20`); `docs/decisions.md:33` records "no `~/.ssh/config`". gnome-keyring via `modules/nixos/core/security.nix:2-3` (deadPc, deadConvertible); `SSH_AUTH_SOCK` source is outside the repo.
- sops: `modules/nixos/core/sops.nix` (age keyFile `/var/lib/sops-nix/key.txt`, no ssh host key identity), imported by deadPi only; `sops-nix` allowlisted only for deadPi (`hosts/hosts.nix:49`). `vars.sopsFiles` from `flake/modules/constants.nix:18-19`.
- Home Manager is standalone (`flake/modules/home.nix:12-17`, `extraSpecialArgs = hostArgs`): home modules get the same filtered `inputs` and `vars`; no `osConfig`. Only deadPc and deadConvertible have `enableHome`. sops-nix `homeManagerModules.sops` options not verified locally.
- nix-private: `.gitignore`, `.sops.yaml` (one rule, deadPi, 2 recipients), `README.md`, `flake.nix` (`settings`, `sopsFiles.deadPi`), `secrets/deadPi.yaml`, `settings.nix`.
- Live host keys (file names only, 2026-12-01, measured): deadPc has none in `/etc/ssh` (sshd never ran); deadT3 and deadPi have rsa, ed25519, mldsa44-ed25519 (+ `.pub`). deadConvertible: left out of the run. All four hosts evaluate `hostKeys` to those three types at `/etc/ssh` (measured, `nix eval`).
- Bootstrap: the GitHub key fetching `nix-private` (`flake.nix:102`) cannot come from nix-private itself (inferred).
- Scope picked by the owner (2026-12-01): personal SSH private keys and SSH host keys. Not tokens or other credentials.
- Goals (owner): reinstall keeps host identity; a new machine gets the personal keys; one encrypted source as backup. Host keys for all four hosts (deadPc's sshd is off today). Personal keys: "not many".

## Prior art

<!-- Approaches found, who uses them, key sources; source check: confirmed / not supported / couldn't open. -->

[prior-art.md](prior-art.md) (sonnet; pages fetched with curl/`gh api`, weaker provenance: web-mcp down). Approaches: 1 HM sops-nix with an age key on disk (EmergentMind); 2 host SSH key as root of trust at NixOS level (EmergentMind, ryan4yin, Misterio77); 3 SSH key as age identity (agenix/homeage HM, docs only); 4 key never leaves hardware (FIDO2, gpg-agent). HM decrypts in user unit `sops-nix.service` into `$XDG_RUNTIME_DIR`, symlinked to `path`. Source check (workflow `wf_5db44fcc-e63`, 4 opus checkers + critic): ~45 confirmed / 4 not supported or overstated / 0 couldn't open; 2 inferences didn't hold; report corrected. Gaps the critic named: no approach covers sshd host keys stored as secrets, or the GitHub-key bootstrap.

## Findings

<!-- /fix's reproduction and its output, when /review-code runs /fix inline. -->

Fact check, sshd keygen and sops-nix (workflow `wf_15fa78ee-f6f`: 2 opus fact agents + fable adversarial verifier; locked nixpkgs `pbcj8sd…`, sops-nix `d5abe5e`, OpenSSH 10.6p2; source read and eval, nothing built or deployed):

- sops-nix installs regular secrets in activation (`setupSecrets`, after users/groups), which completes before `sshd-keygen` and sshd at boot (activation now runs from the systemd initrd, verifier correction) and on switch (verified).
- A custom `path` (e.g. `/etc/ssh/ssh_host_*_key`, `~/.ssh/id_*`) is a symlink to `/run/secrets/<name>`; an existing regular file is deleted, non-atomically, only after all decrypts succeed (`main.go` L250, L1463-1494; verified). No code removes stale custom-path symlinks (verified).
- Rollback or boot into a generation without that secret, then reboot: the custom-path symlink dangles (inferred from verified lines). For `/etc/ssh` host keys, `sshd-keygen` keeps the dangling link and `ssh-keygen` fails writing through it; `set -e` aborts the rest; with all keys gone sshd exits "no hostkeys available" (verified lines, inferred chain): a lockout on deadT3/deadPi.
- `hostKeys` pointing at `/run/secrets/<name>` is the pattern sops-nix guards for (`modules/sops/default.nix:181-191`, verified). `/etc/ssh` files are then left alone (old generations still use them). If decryption fails at boot, `sshd-keygen` generates a fresh random key in `/run/secrets` and sshd starts with it (verified lines; temporary identity, not a lockout). sshd needs no `.pub` and no regular file; root 0400 passes (verified).
- Missing keyFile: no secret installed, previous ones kept on switch, activation exits 1, switch exits 2 (verified).
- A missing parent such as `~/.ssh` is created root:root 0755 (verified `MkdirAll`, umask 0022).
- deadPc: `/home`, `/etc`, `/var/lib` and others are separate `fsType = auto` mounts, none `neededForBoot` (measured, eval); likely nix-mineral bind mounts (inferred).

## Options

<!-- One `### <decision>` heading per decision, then `Picked: <the choice in plain words>`; below it, the options
offered and the recommendation. -->

### Approach

Picked: A, NixOS-level sops-nix on every host: each host imports `core.sops` with its own age key at `/var/lib/sops-nix/key.txt`; SSH host keys and (on deadPc, deadConvertible) personal keys are NixOS secrets decrypted at system activation.

- A NixOS sops for everything (recommended, picked): one module, one hand-placed key per host, deadPi pattern; no HM user-service timing. Costs: root-owned `~/.ssh` if missing (#381, tmpfiles fix); personal keys update on `nos`, not `nhs`.
- B NixOS for host keys + HM sops-nix for personal keys: rejected; two modules, a user-readable age key per desktop, `sops-nix.service` timing, symlink replaces hand-copied keys.
- C lite, encrypted backup only, restore with `sops -d`: rejected; not declarative.
### Brainstorm answers (2026-12-01)

Picked: per-host sops files for host keys plus a shared `secrets/deadmade.yaml` for personal keys; deadPc host key backed up, not wired; the agent extracts and encrypts; deadConvertible, deadT3, deadPi in scope this run.

### Grill rounds 1–2 (2026-12-01)

Picked: all recommendations (owner: "yes to all").

- Q1 drop deadPc host keys (none exist). Q2 `deadConvertible.ip` into nix-private. Q3 every `~/.ssh` private key with a `.pub`, list confirmed before encrypting. Q4 `.pub` stored encrypted. Q5 no GLOSSARY.md/ADR. Q6 README fresh-machine procedure.
- Q7 `hostKeys` → `/run/secrets/…`, `/etc/ssh` files untouched (over sops symlinks at `/etc/ssh`: rollback + reboot lockout risk). Q8 keep `generateHostKeys` (temporary key over lockout). Q9 copy service with `.bak` on differing files (over sops symlink in `~/.ssh`, and over `/run/secrets` + `ssh_config`).

### Grill round 3 (2026-12-01)

Picked: all recommendations (owner: "yes to all :)").

- Q10 deadConvertible address: reopened, then void (deadConvertible left out of the run).
- Q11 deadPi's pending sops deploy (last run) done in this run, with its post-deploy checklist. Q12 deadConvertible switched from deadPc with `nixos-rebuild --target-host … --sudo`, sudo password via private prompt, dry activation first. Q13 deadPc: `nh os boot .`, owner reboots, run waits. Q14 order deadT3 → deadPi → deadConvertible → deadPc, fingerprint check and stop point after each. Q15 nix-private local commits pushed by the owner; two public commits (hosts + host keys; personal keys + copy service).

### deadConvertible (2026-12-01)

Picked: left out of this run entirely ("lets ignore it for now"). Agent's reading: no extraction, age key, recipient, wiring or switch; Q2, Q10 and Q12 void. Personal-key recipients are operator + deadPc. Re-adding it later is in the spec's Non-goals and the README.

- All options: host identity is kept only by importing the current `/etc/ssh` keys; the GitHub fetch key and each host's age key stay a manual bootstrap.

## Plan review

<!-- Round N: findings, the user's decision on each, what changed, fix checks, fresh-eyes rounds. -->

### Round 1 (2026-12-02)

Four reviewers (workflow `wf_cdab625a-d62`: correctness fable, fit opus, simpler sonnet, naming sonnet). 0 blocking, 6 should-fix (merged from 9), 6 consider groups; none dropped.

- S1 copy service: a missing source (`cmp -s` exit 2) moves the bootstrap key to `.bak` and then fails (correctness 1, fit F2, measured `cmp` exit 2); `.bak` clobbered on a second difference (F8); runs as root in a user dir (F7). Simpler 1: `systemd.tmpfiles` `C` rules copy only when the target is missing and never overwrite (measured on dummy data).
- S2 the boot path is never exercised on deadT3/deadPi (correctness 2); after a reinstall sshd keeps a temporary key until restarted (fit F1: `restartUnits`).
- S3 dry-activate grep passes when the dry run failed earlier; no positive control (correctness 3).
- S4 deadPc gets no decrypt check before its reboot (fit F3).
- S5 Task 3 Step 1 evaluates `config._module.args.vars`, which does not exist (fit F4, measured); `_module.specialArgs.vars` works.
- S6 `core.sops` on deadPc in commit 1 is inert (deadPc drv unchanged, measured) and makes commit 2 depend on it (simpler 2, fit F5, correctness 4).
- Consider: owner check should be `uid 0`/`owner null` (F6); deadPc could use the operator key (simpler 3); `sops set --value-stdin` instead of hand-built YAML (simpler 4, measured); redundant checks and checksum files of private keys (simpler 5); names: `ssh-user-keys` vs the term "personal key", `deadmade.yaml` reads as a host, secret-name spelling, README sections, scratch names, "last run" (naming 1–7); post-check failure has no prescribed rollback (correctness 5).
- Decisions (owner, 2026-12-02): S1 A, tmpfiles `C` rules (reopens Gate 1 for Q9: no `.bak`, never overwrite); S2–S6, consider 1–6 and the `sops.defaultSopsFile` seam amendment all as recommended.
- Changed: spec (Goals, Non-goals, Anti-goals, Decisions, Design, seams, pictures, Order, Acceptance) and plan rewritten: tmpfiles copy; `restartUnits`; reboots of deadT3 and deadPi; dry-activate check with exit code, log and a `cannot read keyfile` positive control; deadPc dry-activate before reboot; `_module.specialArgs.vars`; deadPc's sops moved to run commit 2; `owner = null`/`uid 0`; `sops set --value-stdin`; no checksum files of private keys; names `ssh-personal-keys`, `secrets/personal-keys.yaml`, `sopsFiles.personalKeys`, README sections; rollback step on a failed check.

### Round 2 (2026-12-02)

Fix check (opus) plus fresh eyes (fable, sonnet), workflow `wf_8cc10cd0-31b`. 0 blocking.

- Fix check PASS: S3, S5, `sops set --value-stdin` (round-tripped on dummy data), no checksum files, names, README sections. FAIL: S1 docs (`C` resets mode/owner; a deleted file comes back only on reboot or `systemd-tmpfiles --create`, not `nos`), S2 (`restartUnits` does not fire after a failed-decrypt boot: `handleModifications` returns early, main.go:966-968), S4 (dry-activate exit status ignored; chain with `&&`, check profile), S6 ("each revertible alone" false: lock bump only in commit 1), Task 6 eval lacks `uid 0`, rollback unreachable over plain ssh after a key change.
- Should-fix (merged): R1 deadPc sudo needs a password, so Task 6 Steps 6–7 cannot be agent-run (fable 3, sonnet 1, measured); R2 the rollback path must be reachable after a host-key change, keyscan before ssh (fable 1, fix check); R3 `git add -N` new modules before eval (fable 2, sonnet 4); R4 sweep pattern misses PEM/age keys and hits the run's own docs and scratch fixtures (sonnet 3); R5 `restartUnits` docs (sonnet 2, fix check).
- Consider: C1 empty-`cmp` false pass, add a non-empty guard and a fingerprint derived from each decrypted host key (fable 4, sonnet 6, measured); C2 `C` mode/owner wording and mode asserts (fable 5, sonnet 7, measured); C3 revert order (fable 6); C4 test the nix-private commit via `--override-input` before the push (fable 7); C5 deadPi key already present branch (fable 8); C6 `git ls-remote` and `IdentitiesOnly` for the bootstrap key, `test -f`/`! -L` (fable 9, sonnet 9); C7 baselines `drvs.after3`, warnings, fingerprint fields 1, 2, last (sonnet 5); C8 docs gaps: decisions.md:162/:176, "why NixOS not HM", "which keys live where", README checklist link, deadT3 reinstall note (sonnet 8); C9 key-name regex assert, log deploy output to `<B>`, deploy the lock commit separately, session handoff across the deadPc reboot, spec Order (sonnet 9, fix check).

## Tasks

<!-- One line per task: `Task <N>: base <sha>`, untracked at start: <files or none>, then `files clean` or
`deviation` (see Deviations). -->

## Rulings

<!-- Calls the build made on its own (not deviation-class), one line each, as they are made. -->

## Parking lot

<!-- Cleanups and ideas outside a task, one line each (`file`: what); not done. The user picks at Finish. -->

- `hosts/deadConvertible/config.nix:32`: imports `desktop.tailscale`, which the owner no longer uses.
- deadConvertible: add as a sops recipient (host keys + personal keys) once it is in scope.

## Deviations

<!-- Decisions that go to the user, one per `### <deviation>` heading, then `Status: open` or
`Status: decided <date>: <what>`; below it, why the plan doesn't hold and the options with a recommendation. -->

## Walkthrough

<!-- One row per goal: the spec goal, the ticket criterion or the fixed cause. -->

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |

## Review

<!-- /review-code's verdict and what it fixed. -->

## Learned

<!-- What /learn kept, and where. -->

## Run verdict

<!-- The user's, at Finish: worked as a whole: yes | no; clean: yes | no. -->
