# Private data to nix-private

## Intent

The public repo `deadmade/nix-configuration` keeps gaining home-network detail as hosts are added (deadMon most of all), and every such value lands in public git history. The owner wants all private data in the private flake `nix-private`, behind a rule every session follows. The public repo stays a working config the owner can show to others, minus anything specific to their home network.

This run is step 1: the current tree. Step 2, a later run, cleans most of the public history once this is merged to `main`.

Builds on the secret-management run (`docs/decisions.md` `#private-repo`), which moved the first values (email, deploy IPs, `net0`, city, Forgejo URL, deadPi's key comment) to nix-private's `settings.nix` and the deadPi/deadMon secrets to sops. Replaces the abandoned ssh-keys-secrets run.

## Terms

- **Private value:** a literal that identifies the owner or their home network: an IP address of a home host or service, a MAC, an email address, a domain or hostname under the owner's domains, a location, an SSH key comment, a username on a device or service this repo's config does not define (e.g. the BMC's user).
- **Secret:** a password hash, password, API key, token or other credential; it goes to sops, never to `settings.nix` (review finding 2).
- **Homelab topology:** what describes the home network beyond single values: the owner's own device and instance names, which services and containers run where, cluster namespaces and workloads, prose describing weaknesses or reachability of specific home hosts (including where a credential or key file sits), and the alert rules, rule tests and dashboards written for them.
- **Private data:** private values, secrets and homelab topology.
- **The rule:** the CLAUDE.md section that says private data never enters this repo and where it goes instead.

## Goals

1. Every private value in the current tree of the public repo moves to nix-private's `settings.nix` and is read through `vars`.
2. The homelab topology in deadMon moves to nix-private: the rules, the rule tests and all seven dashboards as files, instance names and addresses as settings. The public deadMon modules keep the monitoring stack (Alloy, Prometheus, Loki, Grafana, Alertmanager wiring) and read the homelab part through `vars`.
3. Docs and run notes in the public tree (`CLAUDE.md`, `docs/**`, including `docs/features/**` and `docs/audits/**`) hold no private data; existing ones are scrubbed in place, keeping their decisions.
4. CLAUDE.md carries the rule: what counts as private data, that it never enters this repo (code, comments, docs, run notes, commit messages), and where it goes instead. `docs/decisions.md` `#private-repo` gets the why.

## Non-goals

- **Step 2, the history rewrite** (owner, 2026-12-03: "thats step 2"). Its scope, local clones, deleting the stale remote branches (all but `main`, owner yes) and GitHub Support all belong to that run. This run commits nothing for it.
- Commit author email: commits keep the owner's normal email (owner: "its okay to use my normal email"). The rule exempts the commit author identity; `vars.gitEmail` stays in nix-private as today.
- Anything about the old history beyond "step 2 cleans it": its inventory is step 2's input and lives in nix-private's README, not in the public tree.
- SSH keys as sops secrets (the abandoned ssh-keys-secrets run's scope).
- Any check script, pre-commit hook, flake check or CI for leaks (owner: "just in claude.md - dont want a flaky script!"). Sweeps during this run are one-off commands, not committed.
- Disk UUIDs in `hardware-configuration.nix` and deadPi's data disks, and the username `deadmade` (the public GitHub handle): stay public (agent's call, said to the owner; not identifying).
- Changing what deadMon monitors or how: the rendered configs stay identical.
- The local branches `feat/nix-secrets` and `nix-secrets-manager`: scrapped tries; the owner deletes them.

## Anti-goals

- A host that stops evaluating, building or deploying, or a deadMon whose rendered Alloy, Prometheus, Alertmanager, receiver or Grafana provisioning differs from today's.
- A private value written into the public repo by this run itself, including its own spec, plan, flow.md and audit files, or into a commit message.
- Clobbering work in nix-private: its tree was clean at `fbefae9` (2026-12-03, the owner's `net0` edit committed on their word).

## Decisions (owner, 2026-12-03)

- Boundary 2: private values and homelab topology move; the public repo stays a working config. Values-only and fully-private homelab hosts rejected (flow.md **Options**).
- Shape A: nix-private holds data only (values and files); no NixOS modules there. `flake/modules/constants.nix` stays the only reader of the input.
- Enforcement: the rule in CLAUDE.md, nothing executable.
- All seven deadMon dashboards move, so deadMon keeps one dashboard directory; the product names in them and in the plan are public like any product name (plan review R2).
- Existing run notes and audits are scrubbed in place, not deleted.
- No GLOSSARY.md, no ADR: the terms live in the CLAUDE.md rule, the why in `docs/decisions.md` `#private-repo`.
- Product and vendor names in code that works against them stay public (e.g. the NAS GraphQL query, the BMC exporter, the log pipeline, Proxmox images, the cluster tools, secret names), and so are generic role words (nas, bmc, hypervisor, cluster); only addresses, the owner's own instance names and the files describing the network move.
- Ports stay public, the NAS API ports included, and so does the Matrix receiver's room-mapping key: a local label, while the room ID is a sops secret (plan review S7, S8; owner 2026-12-03).
- Weaknesses that are the config itself (e.g. a service without auth) stay; prose describing weaknesses of specific home hosts counts as topology.
- Account names this repo's own config defines stay public (deadMon's push user, the Grafana admin, deadPi's login users); usernames on outside devices, such as the BMC's, are private (plan review R3).
- The public docs say only that history is cleaned in step 2; the history inventory lives in nix-private's README (plan review R1).
- The rule in CLAUDE.md also names statements about whether a specific credential was rotated or is still live as topology, and lists this repo's NixOS host names (also retired ones naming the config), public upstream URLs and browser extension and theme IDs as public (final review, 2026-12-03).

## Design

### nix-private

- `settings.nix` gains the homelab values: the NAS (IP, instance name), the BMC (IP, username, instance name), the log-shipping host label, the Matrix homeserver URL and bot user ID, and whatever else the inventory finds. Agent's call: grouped under a `homelab` attribute (`vars.homelab.*`), since these describe the network, not one host; deadMon-only fields stay under `deadMon`.
- Homelab files live in nix-private (agent's call: `deadMon/rules.yaml`, `deadMon/rules-test.yaml`, `deadMon/dashboards/`) and are exposed as paths inside `settings.nix` (e.g. `deadMon.ruleFile = ./deadMon/rules.yaml;`), so `constants.nix` needs no change. Their contents land in the world-readable store on deadMon, as today.
- README: what lives where (settings, homelab files, secrets), the names public code shares with the moved files, and the history inventory (step 2 input).

### Public repo

- `hosts/deadMon/backend.nix`, `alerting.nix`: literals replaced by `vars.homelab.*`/`vars.deadMon.*`; `ruleFiles` and the Grafana dashboard provider (`alerting.nix:100-103`) point at the nix-private paths. `rules.yaml`, `rules-test.yaml` and `dashboards/` leave the public tree.
- `hosts/deadPi/monitoring.nix:9`: the hard-coded deadMon address becomes `vars.deadMon.ip`.
- Comments that name homelab devices (e.g. backend.nix's BMC comment) are rewritten generically.
- Docs: `docs/decisions.md`, `docs/architecture.md`, `docs/features/**`, `docs/audits/**` scrubbed in place: specifics replaced by generic wording, decisions kept.
- `CLAUDE.md`: a new section with the rule (Terms above, the mapping "values → nix-private `settings.nix`, homelab files → nix-private files, secrets → sops", that it covers code, comments, docs, run notes and commit messages, and that the commit author identity is exempt), plus `#private-repo` in the "Read before editing" list for any home-network work.
- `docs/decisions.md` `#private-repo`: the boundary, the shape, why no script, why the author email stays, that history is step 2 (no host or credential named).

### Pictures

Before and after: where deadMon's homelab part comes from (drawn from `hosts/deadMon/*.nix` and `flake/modules/constants.nix` as read 2026-12-03).

```mermaid
flowchart LR
  S["nix-private settings.nix<br/>values + homelab file paths"] --> C["flake/modules/constants.nix<br/>vars"]
  F["nix-private deadMon/<br/>rules, rule tests, dashboards"] -->|paths in settings| S
  C --> B["hosts/deadMon/backend.nix<br/>Alloy scrape targets"]
  C --> A["hosts/deadMon/alerting.nix<br/>rules, receiver, Grafana provider"]
  C --> P["hosts/deadPi/monitoring.nix<br/>push target"]
  B --> R["rendered configs<br/>identical to today"]
  A --> R
```

Today the same three modules carry the values as literals, and `alerting.nix` reads `./rules.yaml` and `./dashboards` from the public tree.

Public-repo files (nix-private gains `settings.nix` fields, `deadMon/rules.yaml`, `deadMon/rules-test.yaml`, `deadMon/dashboards/*.json`, README):

```files
~ hosts/deadMon/backend.nix  literals become vars.homelab.* and vars.deadMon.*
~ hosts/deadMon/alerting.nix  Matrix values, ruleFiles and dashboard provider from vars
~ hosts/deadPi/monitoring.nix  deadMon address from vars.deadMon.ip
- hosts/deadMon/rules.yaml  moves to nix-private
- hosts/deadMon/rules-test.yaml  moves to nix-private
- hosts/deadMon/dashboards/node.json  moves to nix-private, like the other six
~ flake.lock  nix-private bumped
~ CLAUDE.md  the rule
~ docs/decisions.md  private-repo entry, scrub
~ docs/architecture.md  scrub
hosts/deadMon/alerting.nix uses hosts/deadMon/rules.yaml
```

Not drawn: the docs scrub reads every doc under `docs/`; the plan lists them.

### Seams

- Private values and homelab files: resolved in nix-private (`settings.nix`, its files), read only by `flake/modules/constants.nix` into `vars`; never seen as literals by public modules, host files or docs.
- What counts as private data: resolved in CLAUDE.md's rule (why in `docs/decisions.md` `#private-repo`); never encoded in code.

### Order

1. Clean start (owner pushes nix-private, lock bump) and baseline: drvPaths of every host and HM config, deadMon's toplevel.
2. nix-private: settings and files (local commit, tested with `--override-input`, owner pushes).
3. Public repo: deadMon and deadPi code, lock bump; drvs: only deadMon changes, and only in the ipmi-exporter unit's description.
4. Docs scrub, CLAUDE.md rule, decisions.md.
5. Merge to `main` (owner). Step 2 follows in its own run.

## Acceptance

1. A one-off sweep of the public tree (all tracked files) for every value in nix-private's `settings.nix` (plus URL hosts and the bare domain), private IP ranges, MACs and email addresses finds nothing except the agreed exceptions classified in the sweep's hits list (e.g. UUIDs, `deadmade`, `git@github.com`, generic words that equal a private value).
2. All hosts and HM configs evaluate; drvPaths unchanged except deadMon's, whose `nix-diff` against the baseline shows only the ipmi-exporter unit's description (the moved files keep their store paths, measured in plan review); deadMon builds.
3. `promtool test rules` on the moved `rules-test.yaml` passes as before.
4. CLAUDE.md holds the rule; decisions.md the why.

## Left to the builder

- Attribute names inside `settings.nix` beyond the `homelab`/`deadMon` grouping.
