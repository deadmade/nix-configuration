# Private data to nix-private Implementation Plan

<!-- glance -->
```
Plan: Private data to nix-private · 5 tasks · ~65480 lines · 47 files
 1  [1 Clean start and baseline]
 2  [2 nix-private holds the h… ←1]
 3  [3 deadMon and deadPi read… ←2]
 4  [4 Docs and run notes hold… ←3]
 5  [5 The rule in CLAUDE.md, … ←3,4]

#  does                                                          files  adds                            size
1  Gets both repos to a clean, pushed starting point (the owne…  2      nothing new                     ~10
2  Copies deadMon's rules, rule tests and seven dashboards int…  11     nix-private `settings.nix` at…  ~32700
3  Replaces every private literal in deadMon's and deadPi's mo…  13     nothing new                     ~32650
4  Reads every doc in the public tree and rewrites the places …  19     nothing new                     ~80
5  Adds the private-data rule to CLAUDE.md and the boundary, s…  2      CLAUDE.md section "Private da…  ~40
```
<!-- /glance -->

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move every private value and the homelab topology still in the public tree into nix-private, scrub the docs, and write the rule into CLAUDE.md.

**Architecture:** nix-private stays plain data: `settings.nix` gains `homelab.*` values and `deadMon.*` file paths, and the moved rules, rule tests and dashboards sit beside it. `flake/modules/constants.nix` already merges `settings` into `vars`, so the public modules only swap literals for `vars` lookups. Docs are scrubbed by hand; the rule lives in CLAUDE.md with its why in `docs/decisions.md`.

**Tech Stack:** Nix flakes (flake-parts), NixOS modules, Grafana Alloy config text, Prometheus `promtool`, `nix-diff`, `git grep`.

**Spec:** [spec.md](spec.md)

## Global Constraints

- Private values and homelab files: resolved in nix-private (`settings.nix`, its files), read only by `flake/modules/constants.nix` into `vars`; never seen as literals by public modules, host files or docs.
- What counts as private data: resolved in CLAUDE.md's rule (why in `docs/decisions.md` `#private-repo`); never encoded in code.
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- No private value or homelab topology (spec **Terms**) in any public-repo file, comment, run note or commit message, this run's own docs included. Baselines and sweep files hold values, so they live only in `<scratch>` = `/tmp/claude-1000/-home-deadmade-projects-nix-configuration/46033dc7-e3ef-4987-9f92-8877c35a7aa4/scratchpad/private-data` (redirect only to this literal path) and are deleted after the run's closing commits are swept (Task 5 Step 6).
- Stays public (spec **Decisions**): product and vendor names in code, generic role words (nas, bmc, hypervisor, cluster), ports, the Matrix receiver's room-mapping key, account names this repo's own config defines, disk UUIDs, the username `deadmade`, the commit author identity, config that is itself a weakness.
- Test a local nix-private commit with `--override-input nix-private git+file:///home/deadmade/projects/nix-private`, written out in full in each `nix eval`/`nix build` command (no shell variable: zsh does not word-split it); never `nix flake lock --override-input` (`docs/decisions.md` `#private-repo`).
- Pushing nix-private and the public repo is the owner's. The build stops and asks when a push is needed.
- nix-private lives at `/home/deadmade/projects/nix-private`; every command uses that absolute path (a relative `../nix-private` fails from `.worktrees/*`). **Files** lists write it as `../nix-private/…`, relative to the main checkout, for the diagram checker.
- Commits: one sentence, Conventional Commits, no co-author lines, staged by path (`git add -- <paths>`, `git rm -r --`), never `git add -A`. The pre-commit hooks (alejandra, deadnix, convco) must pass; a worktree needs `direnv allow` once (CLAUDE.md).
- `rg` is a shell function here, not a binary: sweeps use `git grep` or plain `grep`, never `xargs rg`.
- Every drvPath in `drvs.sh` stays as after Task 1; deadMon's toplevel differs from its baseline only in the `ipmi-exporter` unit's description.
- Stack pack: none (Nix; no matching row in `stack-packs.md`).

## Test seams

- **drvPaths via `nix eval`** (`drvs.sh` for deadPc, deadConvertible, deadPi, deadT3, HM configs, module registries, deploy nodes; deadMon's toplevel separately): equal drvPaths mean byte-identical builds; misses runtime behaviour (nothing is deployed in this run).
- **`nix-diff` of deadMon's toplevel** against the baseline drv: names every changed leaf; says nothing about runtime.
- **`promtool test rules rules-test.yaml`** (`nixpkgs#prometheus.cli`) in nix-private's `deadMon/`: catches rules and tests broken by the move; misses whether Prometheus on the host loads them.
- **One-off `git grep` sweep** over tracked and untracked files and over this run's commit messages, with patterns built from nix-private's settings plus IP, MAC and email regexes and a positive control: catches literal values left behind; misses paraphrased topology, which the full read in Task 4 covers.

## Review Focus

1. An instance label or Matrix value changes in transit (typo, wrong attribute): rules and dashboards then silently match nothing. Pinned by Task 3 Step 5: `nix-diff` allows only the ipmi-exporter description, and the Matrix values live in the receiver config inside the diffed closure.
2. The lock points at `file://` or at a nix-private rev without the new attributes. Pinned by Task 3 Step 7: `locked.type` is `git`, `locked.url` starts with `ssh://`, `locked.rev` equals nix-private's `HEAD`, and deadMon's drvPath without the override equals the diffed one.
3. deadPi's push target changes. Pinned by Task 3 Step 4: deadPi's drvPath equals the baseline.
4. A value reaches a commit message. Pinned by Task 5 Step 4: the sweep runs over `git log $(cat <scratch>/base)..HEAD --format=%B`.
5. The moved files differ from the originals (encoding, trailing newline). Pinned by Task 2 Step 4: `cmp` of each moved file against its public original.

---

### Task 1: Clean start and baseline

**Does:** Gets both repos to a clean, pushed starting point (the owner's pending nix-private commit locked in, the old run's abandon note committed) and records the baseline every later check compares with.
**Depends on:** none
**Adds:** nothing new
**Size:** ~10

**Files:**
- Modify: `flake.lock`
- Modify: `docs/features/ssh-keys-secrets/flow.md`

- [ ] **Step 1: Owner push.** nix-private is one commit ahead of origin (`fbefae9`, the owner's `net0` edit). Stop and ask the owner to push it (`git -C /home/deadmade/projects/nix-private push`); wait for their word. Then `git -C /home/deadmade/projects/nix-private status -sb` shows no `ahead`.

- [ ] **Step 2: Lock it.** `nix flake update nix-private`. Check `nix run nixpkgs#jq -- -r '.nodes."nix-private".locked | "\(.type) \(.url) \(.rev)"' flake.lock`: `git`, a url starting `ssh://`, and the rev of `git -C /home/deadmade/projects/nix-private rev-parse HEAD`. Commit `git add -- flake.lock`, message `chore(flake): bump nix-private for the deadT3 and deadMon NIC bridges`.

- [ ] **Step 3: Old run note.** `docs/features/ssh-keys-secrets/flow.md` carries an uncommitted edit marking that run abandoned. `git add -- docs/features/ssh-keys-secrets/flow.md`, commit `docs: mark the ssh-keys-secrets run abandoned`.

- [ ] **Step 4: Baseline.** `mkdir -p <scratch>`; `git rev-parse HEAD > <scratch>/base` (literal path). `docs/features/refactor-nix-configuration/drvs.sh > <scratch>/drvs.before`, no line starting `FAIL`. `nix build --out-link <scratch>/deadmon-before .#nixosConfigurations.deadMon.config.system.build.toplevel` and `nix eval --raw .#nixosConfigurations.deadMon.config.system.build.toplevel.drvPath > <scratch>/deadmon.drv.before`. From `hosts/deadMon/`: `nix shell nixpkgs#prometheus.cli -c promtool test rules rules-test.yaml` prints `SUCCESS`; save the output to `<scratch>/promtool.before`.

### Task 2: nix-private holds the homelab values and files

**Does:** Copies deadMon's rules, rule tests and seven dashboards into nix-private, adds the homelab values and the file paths to its `settings.nix`, and documents what lives where.
**Depends on:** Task 1
**Adds:** nix-private `settings.nix` attributes `homelab.nas.{ip, instance}`, `homelab.bmc.{ip, username, instance}`, `homelab.clusterLogHostLabel`, `homelab.matrix.{homeserverUrl, userId}`, `deadMon.{ruleFile, dashboardsDir}`; nix-private files `deadMon/rules.yaml`, `deadMon/rules-test.yaml`, `deadMon/dashboards/*.json`
**Size:** ~32700

About 32600 of those lines are copied rules, tests and dashboards; about 40 are hand-written.

**Files:**
- Modify: `../nix-private/settings.nix`
- Create: `../nix-private/deadMon/rules.yaml`
- Create: `../nix-private/deadMon/rules-test.yaml`
- Create: `../nix-private/deadMon/dashboards/backups.json`
- Create: `../nix-private/deadMon/dashboards/cilium.json`
- Create: `../nix-private/deadMon/dashboards/flux.json`
- Create: `../nix-private/deadMon/dashboards/kubernetes.json`
- Create: `../nix-private/deadMon/dashboards/node.json`
- Create: `../nix-private/deadMon/dashboards/proxmox.json`
- Create: `../nix-private/deadMon/dashboards/unraid.json`
- Modify: `../nix-private/README.md`

**Interfaces:**
- Produces (as `vars.*` through `constants.nix`, unchanged): `vars.homelab.nas.ip` (string, the NAS IPv4 from `hosts/deadMon/backend.nix:8`), `vars.homelab.nas.instance` (string, `:183`), `vars.homelab.bmc.ip` (string, `:12`), `vars.homelab.bmc.username` (string, `:13`), `vars.homelab.bmc.instance` (string, `:194`), `vars.homelab.clusterLogHostLabel` (string, `:241`), `vars.homelab.matrix.homeserverUrl` (string, `hosts/deadMon/alerting.nix:24`), `vars.homelab.matrix.userId` (string, `:25`), `vars.deadMon.ruleFile` (path to `rules.yaml`), `vars.deadMon.dashboardsDir` (path to the dashboards directory). Existing `deadMon.ip` and `deadMon.net0` stay.

- [ ] **Step 1: Copy the files.** `mkdir -p /home/deadmade/projects/nix-private/deadMon/dashboards`, then `install -m 0644 -t /home/deadmade/projects/nix-private/deadMon hosts/deadMon/rules.yaml hosts/deadMon/rules-test.yaml` and `install -m 0644 -t /home/deadmade/projects/nix-private/deadMon/dashboards hosts/deadMon/dashboards/*.json`. `rules-test.yaml` keeps `rule_files: [rules.yaml]`, which resolves beside it.

- [ ] **Step 2: Settings.** Add to `settings.nix` the `homelab` attribute set with the values copied exactly from the public lines named under **Interfaces**, and `deadMon.ruleFile = ./deadMon/rules.yaml; deadMon.dashboardsDir = ./deadMon/dashboards;`. `homelab` holds single values; `deadMon` holds deadMon's values and its files.

- [ ] **Step 3: Stage.** `git -C /home/deadmade/projects/nix-private add -- settings.nix deadMon` (the flake only sees tracked files).

- [ ] **Step 4: Verify.** `cmp` each moved file against its public original: no output. From nix-private: `nix eval --json .#settings.homelab --apply builtins.attrNames` = `["bmc","clusterLogHostLabel","matrix","nas"]`; `nix eval --json .#settings.deadMon --apply 'd: [(builtins.hashFile "sha256" d.ruleFile) (builtins.attrNames (builtins.readDir d.dashboardsDir))]'` gives the `sha256sum` of `hosts/deadMon/rules.yaml` and the seven dashboard names. From `deadMon/`: `nix shell nixpkgs#prometheus.cli -c promtool test rules rules-test.yaml` output equals `<scratch>/promtool.before`.

- [ ] **Step 5: README.** In nix-private's `README.md`:
  - In the existing opening bullet list (no new section), edit the `settings.nix` bullet and add a `deadMon/` bullet; leave the `secrets/` and `.sops.yaml` bullets: `settings.nix` (plain values: identity, deploy IPs, `net0`, under `homelab` the home network's IPs, instance names, the BMC username and the Matrix identity), `deadMon/` (rules, rule tests, dashboards, read by `nix-configuration` as `vars.deadMon.{ruleFile,dashboardsDir}`), `secrets/` (sops).
  - Under the `deadMon/` bullet, the names the public code shares with it: the alert names `Watchdog` and `ClusterAlive` (routed in `hosts/deadMon/alerting.nix`), the datasource uids `prometheus` and `loki` (defined in `hosts/deadMon/backend.nix`), the Alloy `job` and `instance` labels; renaming one side breaks the other with every check green.
  - Extend the existing "Update loop" section (no second one): for `deadMon/`, run `nix shell nixpkgs#prometheus.cli -c promtool test rules rules-test.yaml` there after editing.
  - A "History (step 2 input)" section (landed as `## History inventory (step 2 input)`): the content of `/tmp/claude-1000/-home-deadmade-projects-nix-configuration/46033dc7-e3ef-4987-9f92-8877c35a7aa4/scratchpad/history-inventory.md` (written during planning; categories and first commits). If it is gone (reboot, cleanup), stop and report: the coordinating session regenerates it with a read-only history sweep. Delete that scratch file after copying.

- [ ] **Step 6: Commit in nix-private (local).** `git -C /home/deadmade/projects/nix-private add -- README.md` and commit `feat: add the homelab settings and deadMon's rules, rule tests and dashboards`. Do not push.

### Task 3: deadMon and deadPi read the homelab values and files through vars

**Does:** Replaces every private literal in deadMon's and deadPi's monitoring code with `vars` lookups, points Prometheus and Grafana at the nix-private files, deletes the public copies, and bumps the lock once the owner has pushed nix-private.
**Depends on:** Task 2
**Adds:** nothing new
**Size:** ~32650

About 32600 of those lines are the deleted moved files; about 40 are changed code lines plus the `flake.lock` bump.

**Files:**
- Modify: `hosts/deadMon/backend.nix`
- Modify: `hosts/deadMon/alerting.nix`
- Modify: `hosts/deadPi/monitoring.nix`
- Delete: `hosts/deadMon/rules.yaml`
- Delete: `hosts/deadMon/rules-test.yaml`
- Delete: `hosts/deadMon/dashboards/backups.json`
- Delete: `hosts/deadMon/dashboards/cilium.json`
- Delete: `hosts/deadMon/dashboards/flux.json`
- Delete: `hosts/deadMon/dashboards/kubernetes.json`
- Delete: `hosts/deadMon/dashboards/node.json`
- Delete: `hosts/deadMon/dashboards/proxmox.json`
- Delete: `hosts/deadMon/dashboards/unraid.json`
- Modify: `flake.lock`

**Interfaces:**
- Consumes: Task 2's `vars.homelab.*`, `vars.deadMon.ruleFile`, `vars.deadMon.dashboardsDir`; existing `vars.deadMon.ip`.

- [ ] **Step 1: backend.nix.** Take `vars` in the module arguments. The `let` bindings `nasApi`, `scrutinyApi`, `irmc`, `irmcUser` (`:8-13`) keep their names and produce the same text, built from `vars.homelab.nas.ip` and `vars.homelab.bmc.{ip,username}` with the ports left literal (e.g. `"https://${vars.homelab.nas.ip}:446/graphql"`). Replace the address at `:134` and `:139` (port stays), the instance labels at `:183-184` and `:194`, and the host label at `:241` with `vars.homelab.*`. Comments `:10-11` and the unit description at `:406` lose the owner's device name ("the hypervisor's management controller (iRMC)", "Reads the hypervisor's iRMC over IPMI for Prometheus"). `pushUser = "alloy"` stays: an account name this repo's own config defines (spec **Decisions**).

- [ ] **Step 2: alerting.nix.** `vars` in the arguments; `homeserver-url` and `user-id` at `:24-25` from `vars.homelab.matrix.{homeserverUrl,userId}`. The room-mapping key at `:27` and `:65` stays literal. `ruleFiles = [vars.deadMon.ruleFile];` (`:36`); the Grafana provider's `options.path = vars.deadMon.dashboardsDir;` (`:103`).

- [ ] **Step 3: deadPi.** `hosts/deadPi/monitoring.nix:9`: `deadmon = "http://${vars.deadMon.ip}:8080";`. The header comment `:1` becomes ("Ships deadPi's metrics and logs to deadMon:").

- [ ] **Step 4: Delete the public copies and verify against the local nix-private commit.** `git rm -r -q -- hosts/deadMon/rules.yaml hosts/deadMon/rules-test.yaml hosts/deadMon/dashboards`. Then `nix eval --raw --override-input nix-private git+file:///home/deadmade/projects/nix-private .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath` for deadPi, deadT3, deadPc, deadConvertible: each equals its line in `<scratch>/drvs.before`.

- [ ] **Step 5: nix-diff deadMon.** `nix build --no-link --override-input nix-private git+file:///home/deadmade/projects/nix-private .#nixosConfigurations.deadMon.config.system.build.toplevel`; then `nix eval --raw --override-input nix-private git+file:///home/deadmade/projects/nix-private .#nixosConfigurations.deadMon.config.system.build.toplevel.drvPath > <scratch>/deadmon.drv.after` (literal path). `nix shell nixpkgs#nix-diff -c nix-diff $(cat <scratch>/deadmon.drv.before) $(cat <scratch>/deadmon.drv.after)`: the only changed leaf is `unit-ipmi-exporter.service`, and inside it only the description (check with `nix derivation show` on both, `.derivations[].structuredAttrs` or `env`). Anything else is a deviation: stop and report.

- [ ] **Step 6: Owner push.** Stop and ask the owner to push nix-private (`git -C /home/deadmade/projects/nix-private push`). Wait for their word.

- [ ] **Step 7: Lock and full check.** `nix flake update nix-private`. `nix run nixpkgs#jq -- -r '.nodes."nix-private".locked | "\(.type) \(.url) \(.rev)"' flake.lock`: `git`, url starting `ssh://`, rev equal to `git -C /home/deadmade/projects/nix-private rev-parse HEAD`. `drvs.sh > <scratch>/drvs.after`: identical to `<scratch>/drvs.before`. deadMon's drvPath without the override equals `<scratch>/deadmon.drv.after`. `nix flake check`: only the existing informational warnings.

- [ ] **Step 8: Commit.** `git add -- hosts/deadMon/backend.nix hosts/deadMon/alerting.nix hosts/deadPi/monitoring.nix flake.lock` (the deletions are already staged; `git status --short` shows nothing else staged) and commit `refactor(deadMon): read the homelab addresses, rules and dashboards from nix-private`.

### Task 4: Docs and run notes hold no private data

**Does:** Reads every doc in the public tree and rewrites the places that name private values or describe homelab topology (including weaknesses and reachability of specific home hosts) in generic words, keeping each decision.
**Depends on:** Task 3
**Adds:** nothing new
**Size:** ~80

**Files:**
- Modify: `docs/README.md`
- Modify: `docs/architecture.md`
- Modify: `docs/decisions.md`
- Modify: `docs/audits/2026-12-01-review-refactor-nix-configuration.md`
- Modify: `docs/audits/2026-12-01-review-secret-management.md`
- Modify: `docs/features/hyprland-start-warnings/flow.md`
- Modify: `docs/features/nixos-hardening/flow.md`
- Modify: `docs/features/nixos-hardening/prior-art.md`
- Modify: `docs/features/refactor-nix-configuration/flow.md`
- Modify: `docs/features/refactor-nix-configuration/plan.md`
- Modify: `docs/features/secret-management/flow.md`
- Modify: `docs/features/secret-management/plan.md`
- Modify: `docs/features/secret-management/prior-art.md`
- Modify: `docs/features/secret-management/spec.md`
- Modify: `docs/features/ssh-keys-secrets/flow.md`
- Modify: `docs/features/ssh-keys-secrets/plan.md`
- Modify: `docs/features/ssh-keys-secrets/prior-art.md`
- Modify: `docs/features/ssh-keys-secrets/spec.md`
- Modify: `docs/solutions/git-hooks-prek-not-found.md`

- [ ] **Step 1: Patterns.** From nix-private, write `<scratch>/patterns.txt`: every string leaf of `settings`, plus the host of every URL leaf and that host's last two labels (the bare domain): `nix eval --json .#settings | nix run nixpkgs#jq -- -r '[.. | strings] as $s | ($s + ($s | map(select(test("^https?://")) | capture("^https?://(?<h>[^/:]+)").h) | (. + map(split(".")[-2:] | join("."))))) | unique | .[]'` (paths serialise to store paths and match nothing). Positive control, which fails if the sweep flags or patterns are wrong: `git grep -h -o -I -i -w -F -f <scratch>/patterns.txt $(cat <scratch>/base) -- hosts/deadMon | sort -u` must contain every string leaf of `settings.homelab` (compare with `nix eval --json .#settings.homelab | nix run nixpkgs#jq -- -r '.. | strings' | sort -u` from nix-private, via `comm -13`: no output).

- [ ] **Step 2: Sweep.** From the public repo:
  - `git grep -n -I -i -w -F --untracked -f <scratch>/patterns.txt -- . ':!flake.lock' ':!.serena'`
  - `git grep -n -I -P --untracked '\b(10\.\d+\.\d+\.\d+|192\.168\.\d+\.\d+|172\.(1[6-9]|2\d|3[01])\.\d+\.\d+)\b|\b([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}\b|[\w.+-]+@[\w-]+\.[\w.]+' -- . ':!flake.lock' ':!.serena'`
  Classify every hit in `<scratch>/hits.txt` as private (to fix) or an exception (e.g. `git@github.com`, `noreply@…`, a placeholder, a generic English word in unrelated prose).

- [ ] **Step 3: Read every listed file in full.** Mark each passage that names a private value, an owner's instance or device name, which home host reaches which, tailnet membership, or weaknesses or reachability of specific home hosts, including where a credential or key file sits. Also run a keyword grep for credential-status words over `docs` and read each hit. Record "nothing to change" for each file without a hit.

- [ ] **Step 4: Rewrite.** Per marked passage and per private hit: generic wording ("a backup service without auth", "the hypervisor", "its management ports"), keeping the decision or finding the sentence carries; a statement about a specific credential's status or where it sits shrinks to "history is cleaned in step 2". Product names and retired NixOS host names (where they name the retired NixOS config) stay.

- [ ] **Step 5: Verify.** Rerun Step 2: only the exceptions in `<scratch>/hits.txt` remain. Read each changed paragraph once: it still says what was decided.

- [ ] **Step 6: Commit.** `git add --` the changed files; commit `docs: scrub home-network specifics from run notes`.

### Task 5: The rule in CLAUDE.md, the why in decisions.md, and the final sweep

**Does:** Adds the private-data rule to CLAUDE.md and the boundary, shape and reasons to `docs/decisions.md` `#private-repo`, reads this run's own docs against the rule, then sweeps the whole tree and this run's commit messages one last time.
**Depends on:** Task 3, Task 4
**Adds:** CLAUDE.md section "Private data"
**Size:** ~40

**Files:**
- Modify: `CLAUDE.md`
- Modify: `docs/decisions.md`

- [ ] **Step 1: CLAUDE.md.** New section `## Private data` after **Architecture (short)**, at most 10 lines:
  - "Private data never enters this repo: not in code, comments, docs, run notes or commit messages." Then the definition from spec **Terms**: private values (IP addresses of home hosts and services, MACs, email addresses, domains and hostnames under the owner's domains, locations, SSH key comments, usernames on devices or services this repo's config does not define) and homelab topology (the owner's own device and instance names, which services and containers run where, cluster namespaces and workloads, prose describing weaknesses or reachability of specific home hosts including where a credential or key file sits, alert rules, rule tests and dashboards written for the home network). (Review finding 2 later split credentials into their own **Secrets** term, routed to sops.)
  - Where it goes: values → nix-private `settings.nix` (home-network values under `homelab`), read as `vars.*`; homelab files → nix-private files exposed as paths in `settings.nix`; secrets → sops in nix-private `secrets/`.
  - Stays public: product and vendor names in code, generic role words (nas, bmc, hypervisor, cluster), ports, the Matrix receiver's room-mapping key, account names this repo's own config defines, disk UUIDs, the username `deadmade`, the commit author identity, config that is itself a weakness.
  - Add to "Read before editing": "home network, deadMon, IPs, domains → `#private-repo`".

- [ ] **Step 2: decisions.md `#private-repo`.** Add: the boundary (values and homelab topology; the public repo stays a working config the owner can show); homelab files as paths in `settings.nix` so `constants.nix` stays the only reader; the edit loop for deadMon's rules and dashboards (nix-private commit, push, lock bump; `--override-input` while iterating); why the rule is text in CLAUDE.md and not a hook or check (owner: no flaky script); why the commit author email stays (owner's choice; the rule exempts it); that ports, the receiver's room-mapping key and account names this repo defines stay public; that history is cleaned in a later run (step 2), whose inventory lives in nix-private's README. Name no host, credential or weakness here. Extend the "Private setting" bullet's list with homelab IPs, instance names and the Matrix identity, and name nix-private's `deadMon/` beside `settings.nix` in the `Files:` line.

- [ ] **Step 3: This run's docs.** Read `docs/features/private-data-to-nix-private/{spec,plan,flow,prior-art}.md` in full against the rule (they are untracked and committed at the run's close): no private value, no owner's instance name, no weakness prose about a specific home host, no statement about any credential's status or where it sits. Fix what you find (spec, plan and flow.md edits are reported to the coordinating session, which owns them).

- [ ] **Step 4: Final sweep.** Rebuild `<scratch>/patterns.txt` as in Task 4 Step 1 (positive control included) and rerun both sweeps of Task 4 Step 2: only the exceptions in `<scratch>/hits.txt`. Commit messages: `git log $(cat <scratch>/base)..HEAD --format=%B | grep -n -i -w -F -f <scratch>/patterns.txt` and the same with `grep -n -P` and the Task 4 regex: no hit except listed exceptions.

- [ ] **Step 5: Commit.** `git add -- CLAUDE.md docs/decisions.md`; commit `docs: add the private-data rule and record its boundary`. Rerun the commit-message sweep of Step 4 on this last message. Keep `<scratch>`.

- [ ] **Step 6 (coordinating session, at the run's close).** Before the closing commits: re-read the run folder against the rule, sweep its file contents and the closing commit messages with `<scratch>/patterns.txt` and the regex. Commit the run folder (`git add -- docs/features/private-data-to-nix-private`). Then `rm -r <scratch>` and confirm it is gone, and point the owner in chat to the `## History inventory (step 2 input)` section of nix-private's README.

### Task 6: nix-private holds the BMC's new address

**Depends on:** Task 5
**Added:** 2026-12-03, by the user's decision "BMC IP" (relayed from the homelab thread, confirmed by the owner at the deviations stop).

**Does:** Sets `homelab.bmc.ip` in nix-private's `settings.nix` to the BMC's new management-VLAN address, bumps the lock once the owner has pushed, and removes the `.worktrees/irmc-mgmt` worktree whose uncommitted literal it replaces.

**Files:**
- Modify: `../nix-private/settings.nix`
- Modify: `flake.lock`

- [ ] **Step 1:** Edit `homelab.bmc.ip` in nix-private; commit locally (`fix: move the BMC to its management VLAN address`). Check: with `--override-input`, deadPc, deadConvertible, deadPi and deadT3 drvPaths equal `<scratch>/drvs.before`; deadMon's `nix-diff` against `<scratch>/deadmon.drv.after` changes only the ipmi-exporter's configured address.
- [ ] **Step 2:** Owner pushes nix-private (with 30493e8 and 7d98c95).
- [ ] **Step 3:** `nix flake update nix-private`; lock check as in Task 3 Step 7; commit `chore(flake): bump nix-private for the BMC address and README updates`.
- [ ] **Step 4:** `git -C .worktrees/irmc-mgmt diff --numstat` shows one line in `hosts/deadMon/backend.nix`; `git worktree remove --force .worktrees/irmc-mgmt`. The owner deletes the branch `fix/irmc-management`.

### Task 7: The unpushed range arrives scrubbed

**Depends on:** Task 6
**Added:** 2026-12-03, by the user's decision "Unpushed" (final review Important 1).

**Does:** Rebuilds the local, unpushed commits from the commit that added the ssh-keys-secrets notes on so the ssh-keys-secrets run notes are added already scrubbed and Task 4's commits become one with the plan's message; the final tree stays byte-identical.

**Files:** none changed in the final tree (history only).

- [ ] **Step 1:** Record the old head. Rebuild on its parent (`7941068`) with plain commits and cherry-picks (no interactive rebase): that commit with the ssh-keys-secrets files at their scrubbed content, then Task 1, Task 3, one Task 4 commit (`docs: scrub home-network specifics from run notes`), Task 5, the final fix wave and Task 6, keeping their messages.
- [ ] **Step 2:** `git diff <old head> HEAD` is empty; no commit in the new range adds unscrubbed ssh-keys-secrets text or the old Task 4 fix-round messages (sweep plus a message check).
- [ ] **Step 3:** Update the SHAs flow.md cites.
