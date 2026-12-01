# Review: secret-management

branch: secret-management ← 0aeabe3 (refactor-nix-configuration), 19 files, +691 −22, 2 commits + uncommitted flow.md; plus nix-private `f2ee85d` (6 new files)

Lenses: correctness (neutral brief: base is not the default branch, tree has an uncommitted edit), lean, tests, docs, security, risk, naming-domain, naming-pattern, naming-meaning. Interrogate: 4 adversaries (fable, opus, sonnet, haiku) in worktrees. Verifiers: one for lens candidates, one re-running adversary commands. Workflow `wf_ca417b91-1f8`.

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1 | med | `docs/decisions.md:178`, nix-private `README.md:69`, `docs/features/secret-management/spec.md:42,107,161`, `plan.md:52` | A missing Pi key prints `cannot read keyfile`, not `failed to decrypt`, so the documented dry-run grep passes in exactly the case it should catch; the checklist also doesn't name the `--dry-activate` flag | confirmed: deadPi's real `sops-install-secrets` run against its manifest in a user namespace: no key → `cannot read keyfile … no such file or directory`, exit 1; throwaway key → `failed to decrypt … 0 successful groups`, exit 1 (all 4 adversaries; correctness, docs lenses; locked source `main.go:1437-1439` vs `:353`) | Name both messages; checklist greps for `sops-install-secrets` / `setupSecretsForUsers' failed`; command `nix run .#deploy -- --dry-activate .#deadPi` | fix before merge |
| 2 | med | `modules/home-manager/core/git.nix:12`; `docs/decisions.md` #private-repo | The email moved to nix-private is still this repo's commit author/committer, so both new commits and every future one publish it | confirmed: equality count only: author and committer of `767e3b2`, `55f9655` equal `settings.gitEmail` (2/2); not a noreply address; branch not pushed yet (security lens, opus adversary) | Use a GitHub noreply identity for this repo (repo-local `user.email` or `vars.gitEmail`), re-author the 2 unpushed commits; or document that the email stays public via commit metadata | worth doing |
| 3 | med | `docs/decisions.md:172`, nix-private `README.md:15` | The documented pre-push test `nix flake lock --override-input …` rewrites tracked `flake.lock` to a local `git+file` URL; no warning not to commit it | confirmed: temp clone at `55f9655`: `Updated input 'nix-private': git+ssh://… → git+file://…`, `M flake.lock` (docs lens, opus, haiku) | Document `nix eval`/`nix build … --override-input` (no lock write) instead | worth doing |
| 4 | low | nix-private `README.md:51-56,69` | Checklist repeats the key-placement commands with different placeholders; one copy will go stale | confirmed: `:55` vs `:69` (lean, tests, docs) | Checklist says "place the key as above, check `root 600`"; drop the copy | worth doing |
| 5 | low | `docs/features/refactor-nix-configuration/drvs.sh:23` | No standing check forces deploy `hostname` or deadT3 `net0`, so a nix-private edit can break them with every check green | confirmed: drvs.sh lists only `attrNames` of deploy.nodes; `net0` is not in any toplevel (tests lens) | drvs.sh prints hashes of each node's `hostname@sshUser` and of `net0` | worth doing |
| 6 | low | `README.md:13-18` | Public README lists `nix flake check` / `sudo nixos-rebuild` as just working; doesn't say every host needs `nix-private` over GitHub SSH | confirmed: README lines vs `constants.nix:18-19` (risk lens) | One line under Common commands linking `docs/decisions.md#private-repo` | worth doing |
| 7 | low | nix-private `README.md:33-39` | "Editing a secret" doesn't say a changed `login-password-hash` never reaches the live Pi (`mutableUsers = true`) | confirmed: caveat only at `:65` (fresh flash) and in decisions.md (docs lens) | One sentence under Editing a secret | worth doing |
| 8 | low | `CLAUDE.md:28`, `docs/architecture.md:28` | "Add a host" doesn't say a deploy host needs `<host>.ip` in nix-private; following it fails at `deploy.nix:16` | confirmed (docs lens) | Append "a deploy host also needs `<host>.ip` in nix-private (`#private-repo`)" | worth doing |
| 9 | low | `hosts/deadPi/default.nix:143` | `ownerKey` doesn't say it is admin's SSH authorized_keys line; docs call the age key "operator key", and the repo names this key `sshKeys` elsewhere | confirmed (3 naming lenses) | Rename to `adminAuthorizedKey` (nix-private + deadPi + docs); no drv change | worth doing |
| 10 | low | `flake/modules/constants.nix:19`, `hosts/deadPi/default.nix:127` | `vars.sopsFiles.deadPi` is kind-first while the other per-host values are host-first (`vars.deadPi.ip`) | confirmed (naming-pattern) | Merge as `vars.deadPi.sopsFile`, or record the exception in decisions.md | worth doing |
| 11 | low | nix-private `README.md:5`, `docs/decisions.md:162-166` | The attribute contract of `settings.nix` (names and shapes) lives only in the run's spec | plausible (docs lens) | Names-and-shapes table in decisions.md #private-repo | worth doing |
| 12 | low | nix-private README Update loop | No standing leak sweep; trufflehog doesn't match IPs, emails, hostnames | plausible (tests lens) | Document a one-line sweep built from `nix eval --json .#settings` | worth doing |
| 13 | low | nix-private `.sops.yaml`, `secrets/deadPi.yaml` | Nothing re-checks that the file stays encrypted to the deadPi key after `updatekeys` | plausible (tests lens) | A pure `checks` output comparing recipients, or a step in "Adding a recipient" | worth doing |
| 14 | low | `modules/home-manager/windowManager/hyprland/noctalia.nix:549` | `weatherLocation` feeds noctalia's general `location.address`, which can also drive sunrise/sunset schedules | plausible (naming-meaning) | Rename to `homeCity`/`locationAddress`, or accept | worth doing |

Dropped: 1 (docs: "SSH-key requirement is overstated" — conservative guidance, no wrong result). Adversary findings: 7 raised, all merged into 1, 2, 3; none dropped.

Picks: 1, 3, 4, 5, 6, 7, 8

Fixed 2026-12-01: 1 (second attempt: grep narrowed to `sops-install-secrets: ` after the fix check showed `nix copy` prints the package name), 3, 4, 5, 6, 7, 8

## Tasks

## Rulings

- 2026-12-01, Fix 5: the refactor run's committed `docs/features/refactor-nix-configuration/baseline.txt` is not regenerated with the new hash lines — those are unsalted sha256 of low-entropy values (IP@user, a MAC-bearing net0), brute-forceable if committed — a diff against that old baseline now differs on `deployNodes` and the new `deadT3.net0` line.
- 2026-12-01, Fixes 1,3,4,7: nix-private README edited but not re-locked in the public flake — README changes no flake output, and the lock needs your push first — the lock stays at `f2ee85d` until the next `nix flake update nix-private`.

## Parking lot

## Deviations

## Skipped

- Pi activation, deadConvertible evaluation, and a fetch from GitHub by another machine: not runnable in this review.

## Run verdict

Worked as a whole: yes; clean: no (the review found a wrong runbook check, #1, fixed on the second attempt). Owner, 2026-12-01.
