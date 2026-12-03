# Review: private-data-to-nix-private

branch: private-data-to-nix-private ← 7941068 (named base; `origin/main` predates the refactor branch), 25 files, +714 −32024 (9 moved rule and dashboard files), 8 commits + the untracked run folder; nix-private fbefae9..6cafa7c.

Checks (ec4d795, tree clean but for the run folder): `nix flake check` passes with the known informational warnings; `alejandra --check .` clean; `drvs.sh` output identical to the Task 1 baseline; `promtool test rules` SUCCESS (rerun by the tests lens).

Lenses: correctness (neutral brief: untracked files and a non-default base), lean, tests, docs, security, risk, naming-domain, naming-pattern, naming-meaning; one verifier.

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1 | high | local refs; `docs/features/private-data-to-nix-private/flow.md:168` | Task 7 rewrote only this branch: local `refactor-nix-configuration` (tracks a public remote, 5 commits ahead) and the two `backup/pre-rewrite*` branches still hold the unscrubbed ssh-keys-secrets notes and the old commit messages; a plain push from `refactor-nix-configuration` publishes them, yet flow.md calls it resolved | confirmed: `git branch -vv`; `git diff --stat 68162cc 423df4c` shows the scrubbed lines | owner moves `refactor-nix-configuration` to 68162cc (or deletes it) and deletes both backup branches; reword flow.md:168 | fix before merge |
| 2 | high | `CLAUDE.md:38,40` | the rule lists credentials and password hashes under private values and routes values to `settings.nix` (world-readable store); "secrets → sops" is never defined, so a session following it puts a credential in `settings.nix` | confirmed: CLAUDE.md:38,40 against decisions.md:166-167 | give credentials and hashes their own **Secrets** term routed to sops; same in spec.md Terms | fix before merge |
| 3 | low | `CLAUDE.md:20`, `drvs.sh:14` | the refactor check claims every host but skips deadMon, now listed as a host; a shared-module refactor can change deadMon unseen | confirmed: drvs.sh:14 loop | add deadMon (and its net0 hash) to drvs.sh, or reword CLAUDE.md:20 | worth doing |
| 4 | low | `docs/decisions.md:187` | "Step 2" is defined relative to a working branch name and reads as pending forever after merge; collides with plan "Step 2"s | confirmed: decisions.md:187, `git grep -i 'step 2' -- docs` | "a later history-rewrite run"; drop the branch name; adjust the two pointers and the nix-private heading | worth doing |
| 5 | low | `docs/decisions.md:164`, `CLAUDE.md:32` | "private values … two kinds" uses the narrow term for the umbrella and leaves out homelab files | confirmed | "Private data … three kinds" | worth doing |
| 6 | low | `docs/decisions.md:162` | `Files:` omits `hosts/deadMon/config.nix`, which wires deadMon's sops secrets and net0 | confirmed: config.nix:7,28,65-76 | add it | worth doing |
| 7 | low | `README.md:7`, `docs/architecture.md:3` | host lists omit deadMon (predates the run) | confirmed | add deadMon (and a decisions.md Hosts entry) | worth doing |
| 8 | low | nix-private `README.md:37` | "back up both key files" while three are listed (predates the run) | confirmed | "these key files" | worth doing |
| 9 | low | nix-private `settings.nix` | `homelab.clusterLogHostLabel` breaks the `homelab.<role>.<field>` shape | confirmed | `homelab.cluster.logHost` | worth doing |
| 10 | low | `hosts/deadMon/alerting.nix:26` | `homelab.matrix.userId` is the alert bot's account but reads as the owner's identity | plausible | `homelab.matrix.botUserId` | worth doing |
| 11 | low | `plan.md:247`, `flow.md:186` | Task 6's expected diff names the ipmi-exporter; the address changes the Alloy scrape target | confirmed: backend.nix:13,195 | reword | worth doing |
| 12 | low | nix-private `README.md:18` | promtool "there" is ambiguous; fails loudly from the repo root | plausible | `cd deadMon && …` | worth doing |
| 13 | low | `docs/features/nixos-hardening/prior-art.md:13`, `ssh-keys-secrets/flow.md:47` | anonymised weakness and key-file prose about evaluated home hosts remains; borderline, mostly derivable from public config | plausible | accept, or cut to product facts | worth doing |
| 14 | low | `hosts/deadMon/backend.nix:195` | `homelab.bmc.instance` is the hypervisor's label, not the controller's | plausible | `homelab.hypervisor.{instance,bmc.*}` or a README line | worth doing |
| 15 | low | `hosts/deadMon/backend.nix:184` | `instance` hides that the value is a label the private rules match by string | plausible | `instanceLabel`, or a README note | worth doing |
| 16 | low | `CLAUDE.md:40` | the routing line doesn't say homelab files sit under their consuming host (`deadMon.*`, `deadMon/`) | plausible | add it | worth doing |
| 17 | low | `hosts/deadMon/backend.nix:13` | one device named `bmc` in settings and `irmc` in the module | confirmed | rename the locals to `bmc`/`bmcUser` | worth doing |
| 18 | low | nix-private `settings.nix` | `ruleFile` singular next to `dashboardsDir` plural | confirmed | `rulesFile` | worth doing |
| 19 | low | `flow.md:40` | "home-lab" once against "homelab" everywhere | confirmed | "homelab" | worth doing |

Dropped: 1 (no concrete case).

Picks: 1, 2, 3, 4, 5, 6, 7
Fixed 2026-12-03: 2, 3, 4, 5, 6, 7 (ef2c00c; fix check PASS on each, drvs.sh 13 lines, no FAIL).
Fixed 2026-12-03: 1 (owner moved `refactor-nix-configuration` to the rewritten commit and deleted both backup branches; checked with `git branch -vv`).

## Tasks

## Rulings

## Parking lot

## Deviations

## Skipped

- Correctness lens took the neutral brief (untracked files, non-default base); the built-in code review did not run.

## Run verdict

- Worked as a whole: yes; clean: yes (owner, 2026-12-03, recorded in the run's flow.md).
