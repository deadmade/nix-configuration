---
flow: fix
phase: done
now: Done: PR handed over for fix/deadmon-ingest-secrets.
---

# deadMon ingest and secrets: flow

## Request

/flows:fix deadmon-ingest-secrets — five findings from a full-repo /code-review on 2026-12-04, run as one fix flow in the worktree on branch `fix/deadmon-ingest-secrets`:

1. `hosts/deadMon/backend.nix`: the Talos `otelcol.receiver.tcplog` listens on 0.0.0.0:6050 and `hosts/deadMon/config.nix` opens 6050 to everyone, bypassing the basic-auth proxy that the comment above `services.nginx` calls the only way in for pushes. Suggested fix: accept 6050 only from the cluster nodes' addresses (from nix-private) via firewall rules, and correct the comment.
2. `hosts/deadMon/config.nix`: rotating `grafana-admin-password` restarts Grafana, but `security.admin_password` only applies when the admin user is first created. Suggested fix: an ExecStartPost with `grafana cli admin reset-admin-password --password-from-stdin` that tolerates first boot, or document the secret as first-boot-only and fix the comment.
3. (lower) `hosts/deadMon/alerting.nix`: Alertmanager heartbeats go out every 10 min, not the intended 5.
4. (lower) `hosts/deadMon/backend.nix`: the iRMC password briefly sits in jq's command line (visible in /proc).
5. (lower) restating comments in the deadMon files.

Constraints: no private data in repo/commits/flow.md; never edit nix-private (handoff instead); never deploy, ssh or push; other hosts' drvPaths unchanged; commits only at Decide.

## Artifacts

- Input: the findings above (code review, 2026-12-04).

## Gates

- Gate 1, cause approved: 2026-12-04
- Gate 2, review-code: report: 2026-12-04, picks 1, 2, 3
- Gate 3, decide: 2026-12-04, decisions a-f confirmed, the interrogate skip accepted, two commits approved

## Skipped

- pstack `interrogate` in /review-code (offered since execution ran natively): declined by the user, 2026-12-04. Accepted by the user at Decide, 2026-12-04.

## Grounding

All five findings sit in `hosts/deadMon/` (`config.nix`, `backend.nix`, `alerting.nix`); nothing else in the repo imports these files, so the blast radius is deadMon alone. `git log -- hosts/deadMon`: four commits since the fresh history, none touching the lines in question (the code is as first written). `pstack-picks:how` / `blast-radius` were done inline (the scope is three files of one host).

- **F1 (ingest).** Alloy's `otelcol.receiver.tcplog "talos"` listens on `0.0.0.0:6050` (`backend.nix:221-226`) and feeds `loki.process "talos"` → `loki.write` to Loki on localhost, which stamps `job="talos"`. Port 6050 is in `networking.firewall.allowedTCPPorts` (`config.nix:40-45`). Firewall backend is iptables (`networking.nftables.enable = false`, measured); NixOS' iptables module runs `extraCommands` before the final `-j nixos-fw-log-refuse` (nixpkgs `firewall-iptables.nix:235`, `:238`, verified). Talos' log forwarding supports only plain `tcp://` / `udp://` with `json_lines`, no TLS or auth (Talos docs "Logging", verified), so a source-address allowlist is the only gate available. nix-private's `homelab` has no key for the cluster nodes' addresses (keys measured: `battery`, `bmc`, `clusterLogHostLabel`, `matrix`, `nas`). deadPi only pushes to `:8080` (`hosts/deadPi/monitoring.nix:9`).
- **F2 (Grafana).** `security.admin_password = $__file{/run/credentials/grafana.service/admin-password}` (`backend.nix:493`); `restartUnits = ["grafana.service"]` on the sops secret (`config.nix:66,69`). Grafana 13.3.2; the unit is `Type=simple` with one module `ExecStartPre` (an `ln -fs` of conf into `/var/lib/grafana`), DB at `/var/lib/grafana/data/grafana.db` (`settings.database.path`, measured). The module's generated `config.ini` is a `let` binding (nixpkgs `grafana.nix:40`), not an option. `grafana cli admin reset-admin-password --password-from-stdin` exists in 13.3.2 (measured `--help`).
- **F3 (heartbeats).** Two child routes with `group_wait = "0s"`, `repeat_interval = "5m"` and the default `group_interval` (5m) (`alerting.nix:49-60`). Alertmanager 0.35.1. Upstream docs: repeat_interval is checked only at each group_interval tick and is rounded up to the next multiple of it (prometheus.io Alertmanager configuration, verified). The measured period is one tick later than that rule predicts (see Findings): the notification log timestamp is a little after the tick, so at the next tick slightly less than repeat_interval has elapsed (inferred from the measurement).
- **F4 (iRMC).** `ipmi-exporter`'s script reads the credential, truncates it to 20 chars, and passes it as `jq --arg pass "$pass"` (`backend.nix:424-428`). deadMon mounts `/proc` with `nosuid,noexec,nodev` only, no `hidepid` (measured), so any local user can read `/proc/<pid>/cmdline` while jq runs (inferred).
- **F5 (comments).** CLAUDE.md "Comments": no restating comments; durable why → `docs/decisions.md`. `docs/decisions.md:153` is the only doc line on deadMon and names none of the affected pieces.

## Findings

Reproductions (scripts in the session scratchpad, not in the repo):

- **F1 — reproduced (measured, by eval).** `nix eval .#nixosConfigurations.deadMon.config.networking.firewall.allowedTCPPorts --json` → `[22,3000,6050,8080]`; the Alloy config binds `0.0.0.0:6050`. With NixOS' iptables firewall that is `-p tcp --dport 6050 -j nixos-fw-accept` with no source match. A live injection test was not run (no deploy). Cause: the port was opened like the authenticated ones, though the receiver behind it has no auth; and the `services.nginx` comment ("The only way in for pushes") is wrong.
- **F2 — reproduced (measured).** Local Grafana 13.3.2 with `admin_password = $__file{…}`: boot 1 with `first-pass` → `first-pass` 200; file changed to `second-pass`, restart → `second-pass` **401**, `first-pass` **200**. Cause: Grafana applies `admin_password` only when it creates the admin user (empty DB); restarts don't touch it.
- **F3 — reproduced (measured, time-scaled 1:30).** Local Alertmanager 0.35.1, route `group_wait 0s`, `group_interval 10s`, `repeat_interval 10s` (stand-ins for 5m/5m), alert re-posted every 2s: webhook at 2s, 22s, 42s, 62s → every **20s**, i.e. 10 min at real scale. Same run with `repeat_interval 8s` (4m): 2s, 12s, 22s … 72s → every **10s** (5 min). Cause: repeat_interval equal to group_interval misses the tick by milliseconds and waits for the next one.
- **F4 — reproduced (measured).** `strace -f -e execve` on the built unit script (`unit-script-ipmi-exporter-start`) with a sentinel credential: the sentinel appears in the argv of `…/jq-1.8.2-bin/bin/jq`. Cause: `--arg pass "$pass"`.
- **F5 — confirmed by reading (verified).** Comments that restate the code next to them: `backend.nix:12-13` (iRMC: restates the unit description and the scrape target), `:18` ("One query for everything…"), `:127` (Alloy header listing what follows), `:294` ("nginx wants an htpasswd file…": restates the unit description and its script), `:415` second sentence ("Collectors: …", restates the `collectors` list), `:458` (VARTA: restates the unit description). The other comments in the three files give a why or an external fact the code can't show (enum values, upstream quirks) and stay; `config.nix:62-64` and `backend.nix:267-268` are rewritten by F2 and F1.

## Options

### Fix 1: Talos log port

Picked: A (the recommended option below), at Gate 1 on 2026-12-04.

- **A (recommended).** Drop 6050 from `allowedTCPPorts`; add `networking.firewall.extraCommands` with one `iptables -A nixos-fw -p tcp --dport 6050 -s <node> -j nixos-fw-accept` per entry of a new nix-private list `vars.homelab.clusterNodes`; correct the `services.nginx` comment and say why at the rule in one line. IPv6 stays closed. Touches deadMon's firewall only. Files: `hosts/deadMon/config.nix`, `hosts/deadMon/backend.nix` (comment). Needs the nix-private handoff below, then `nix flake update nix-private` here before merge; until then deadMon fails to eval on this branch (fails loud, no fallback). Check (no VM harness in the repo): eval `allowedTCPPorts` (must lack 6050) and `extraCommands` (must hold one source-restricted 6050 rule per node), built with `--override-input nix-private` pointing at a scratch copy that holds RFC 5737 placeholder addresses.
- B. Same, but `vars.homelab.clusterNodes or []`: the branch evals before nix-private changes, but with the key missing the port is silently closed and Talos logs stop. Not recommended (silent).
- Residual for both: anything that can send from a node's address (a pod whose traffic is SNATed to the node) can still write `job=talos` lines; Talos offers no auth to close that.

nix-private handoff (for the user; not done by this run): in `settings.nix`, inside `homelab = { … }`, next to `clusterLogHostLabel`, add `clusterNodeIps = ["<node address>" …];` (named `clusterNodes` until review pick 2 renamed it; deadMon rejects any entry that is not an IPv4 address or CIDR at eval time, review pick 1) with each Talos node's IPv4 address (a CIDR works too, `iptables -s` takes both); commit and push nix-private.

### Fix 2: Grafana admin password rotation

Picked: A (the recommended option below), at Gate 1 on 2026-12-04.

- **A (recommended).** A `systemd.services.grafana.serviceConfig.ExecStartPre` script, run before the server, that exits 0 when `settings.database.path` doesn't exist yet (first boot: the server then creates the admin from `admin_password`) and otherwise runs `grafana cli --homepath <pkg>/share/grafana --configOverrides cfg:default.database.path=<db> admin reset-admin-password --password-from-stdin < "$CREDENTIALS_DIRECTORY/admin-password"`; a failure fails the start (loud). Measured locally: first boot skipped, rotation → new 200 / old 401, unchanged restart → still 200. Not tolerated: a reset that fails for a real reason. Known limit (measured): sessions opened before the rotation stay valid. Rewrite the `config.nix:62-64` comment. Files: `hosts/deadMon/backend.nix`, `hosts/deadMon/config.nix`. Check: the local Grafana script (boot, rotate the credential, run the built ExecStartPre script against the scratch DB, restart, log in with new and old).
- B. Declare the secret first-boot-only: drop `restartUnits` for `grafana-admin-password`, fix the comment, rotate by hand with `grafana cli`. Smaller, but rotation stays manual and easy to forget.

### Fix 3: heartbeat interval

Picked: A (the recommended option below), at Gate 1 on 2026-12-04.

- **A (recommended).** `repeat_interval = "4m"` on both heartbeat routes, with a one-line why (it is checked on the 5m group_interval tick, so 4m yields a 5m beat). Files: `hosts/deadMon/alerting.nix`. Check: the time-scaled Alertmanager script with the built config's values (8s:10s → 10s period).
- B. `group_interval = "1m"`, `repeat_interval = "4m"`: beat at ~5m too, but more ticks and two knobs. Not recommended.

### Fix 4: iRMC password on jq's argv

Picked: A (the recommended option below), at Gate 1 on 2026-12-04.

- **A (recommended).** Feed the truncated password on stdin: `printf '%s' "${pass:0:20}" | jq -Rs --arg user … '{… pass: . …}'` (`printf` is a bash builtin, so no process gets it in argv or environ). Files: `hosts/deadMon/backend.nix`. Check: the strace script on the rebuilt unit script (sentinel must not appear in any execve argv; config.yml must still hold it once).
- B. Pass it in jq's environment (`IRMC_PASS=… jq … env.IRMC_PASS`): `/proc/<pid>/environ` is readable only by the same user and root. Also fine; stdin leaves no copy at all.

### Fix 5: restating comments

Picked: A (the recommended option below), at Gate 1 on 2026-12-04.

- **A (recommended).** Remove the six comments listed under Findings F5; move nothing to `docs/decisions.md` (none of them is a durable why). Files: `hosts/deadMon/backend.nix`. Check: none (prose); deadMon toplevel must still build.
- B. Remove only the four clear ones (`:18`, `:127`, `:415` second sentence, `:458`) and keep `:12-13` and `:294`.

All fixes: other hosts' toplevel and home drvPaths unchanged (`docs/features/refactor-nix-configuration/drvs.sh`, baseline recorded before any edit); deadMon toplevel builds (with the nix-private override for F1).

### Phase 4: checks (author's runs)

Check scripts (session scratchpad, `checks/`): `f1-firewall.sh` (eval), `f2-grafana.sh` (deadMon's built Grafana unit in a user/mount/net namespace), `f3-heartbeat.sh` (deadMon's routes, 1:30 time scale, local Alertmanager 0.35.1), `f4-irmc.sh` (strace on the built ipmi-exporter script). Each takes the nix-private override path.

- Before each fix (Task base): F1 `FAIL: 6050 open to every source`, no rule per node; F2 `after rotation: second-pass -> 401`, `first-pass -> 200`; F3 beats at 2 22 42 62 s (20 s = 10 min); F4 `password in argv of: …/jq-1.8.2-bin/bin/jq`. All `CHECK FAILED`.
- After: all four `PASS` (F3 beats every 10 s = 5 min; F4 config.yml still holds the 20-char password).
- Full suite at HEAD 7ef156d + uncommitted Tasks 1-5 (`git status --short`: ` M hosts/deadMon/{alerting,backend,config}.nix`, `?? docs/features/deadmon-ingest-secrets/`): `alejandra --check hosts/deadMon` clean (after formatting `config.nix`), `deadnix --fail hosts/deadMon` exit 0, deadMon toplevel builds with the override (incl. the `alloy validate` system check), F1-F4 `PASS`. `drvs.sh` vs. the pre-edit baseline: only the `deadMon` line differs (`FAIL … clusterNodes` missing without the override, expected until nix-private has the key); every other host, both home configs, devShell, module registries, deploy nodes and net0 hashes unchanged.
- Without the override, deadMon eval fails with `error: attribute 'clusterNodes' missing` (measured): intended, until the handoff lands.

### Phase 5: proof (fresh agent, 2026-12-04)

A fresh sonnet agent that saw none of the fixing reran the four checks in a scratch worktree of the `git stash create` snapshot 580f766 (then removed): with the fix F1-F4 all `PASS`; after `git checkout 7ef156d -- hosts/deadMon/{config,backend,alerting}.nix` all four `CHECK FAILED` for the bug itself (F1 `allowedTCPPorts: [22,3000,6050,8080]`; F2 `second-pass -> 401`, `first-pass -> 200`; F3 beats 20 s apart; F4 password in jq's argv), no crash or eval error on the way. Re-checked by the author: scratch worktree gone, `git status --short` unchanged.

## Plan review

## Tasks

Task 1 (F1, Talos port): base 7ef156da6846edf72a7bb10e4bb473a3d8f53828, untracked at start: `docs/features/deadmon-ingest-secrets/flow.md`, files clean (`hosts/deadMon/config.nix`, `hosts/deadMon/backend.nix`)
Task 2 (F2, Grafana admin password): base 3a4c24fab1226d211b16b20dd427a188ed44c4e0, untracked at start: `docs/features/deadmon-ingest-secrets/flow.md`, files clean (`hosts/deadMon/backend.nix`, `hosts/deadMon/config.nix`)
Task 3 (F3, heartbeats): base ce82415ebb8b9b741be7a02efaa36025a67ab994, untracked at start: `docs/features/deadmon-ingest-secrets/flow.md`, files clean (`hosts/deadMon/alerting.nix`)
Task 4 (F4, iRMC password): base e0c7cce875d9d6db89e6948be3ce3f189af44445, untracked at start: `docs/features/deadmon-ingest-secrets/flow.md`, files clean (`hosts/deadMon/backend.nix`)
Task 5 (F5, restating comments): base 703bed32ef813a942f333467bf81c73f97593528, untracked at start: `docs/features/deadmon-ingest-secrets/flow.md`, files clean (`hosts/deadMon/backend.nix`)

## Rulings

- 2026-12-04, Task 2: the reset runs `grafana cli` with the server's own `config.ini` (the last word of the module's ExecStart) instead of the Gate-1 text's `--configOverrides cfg:default.database.path=…` — with only the override the cli loaded Grafana's default `secret_key` and started its secrets service (measured in the log); the real config removes that question and keeps DB and paths identical to the server's — if wrong: an upstream change to the module's ExecStart layout makes the path wrong, the cli fails and Grafana does not start (loud). — confirmed 2026-12-04 (Decide)
- 2026-12-04, Task 1: the checks run against a scratch copy of nix-private with `clusterNodes = ["192.0.2.10" "192.0.2.11/32"]` (RFC 5737 placeholders), passed as `--override-input nix-private path:…`; nix-private itself is untouched — if wrong: the real key's shape differs (e.g. not a list of strings) and deadMon fails to eval after the lock bump, caught by the build then. — confirmed 2026-12-04 (Decide)
- 2026-12-04, Task 5: `alejandra` reformatted Task 1's `extraCommands` in `config.nix` during the full suite (layout only, same derivation) — formatter output, on every Files list. — confirmed 2026-12-04 (Decide)
- 2026-12-04, Fix 1 (review): tightened the assert to octets 0-255 and prefixes 0-32 after the fresh fix check found `999.1.1.1`, `/33` passing it and still aborting iptables — the message promised "an IPv4 address or CIDR" — if wrong: the regex rejects a form iptables takes (dotted netmask, leading zeros, `/08`), which fails loudly at eval and is rewritten as `/N`. — confirmed 2026-12-04 (Decide)
- 2026-12-04, Fix 1 (review): the re-check of the tightened regex is the author's run (`f1c-entry-forms.sh`: 6 forms accepted, 10 rejected), not a second fresh agent — it closes the fresh checker's own residual with the cases it named — if wrong: an untested form slips through and aborts the firewall on boot. — confirmed 2026-12-04 (Decide)
- 2026-12-04, Fix 1 (review): the lambda parameter stays `node` (the verifier dropped that naming sub-claim) — a local read on the next token — if wrong: nothing breaks. — confirmed 2026-12-04 (Decide)

## Parking lot

## Deviations

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| F1: 6050 reachable only from the cluster nodes; the comment no longer calls the proxy the only way in | Task 1; review Fix 1, Fix 2 | `hosts/deadMon/config.nix:41-56`, `hosts/deadMon/backend.nix:263-266` | `f1-firewall.sh`, `f1b-entry-assert.sh`, `f1c-entry-forms.sh` |
| F2: a rotated Grafana admin password takes effect on restart | Task 2; review Fix 3 | `hosts/deadMon/backend.nix:513-529`, `hosts/deadMon/config.nix:73-76` | `f2-grafana.sh` |
| F3: heartbeats every 5 min | Task 3 | `hosts/deadMon/alerting.nix:48-60` | `f3-heartbeat.sh` |
| F4: the iRMC password never in a process's argv | Task 4 | `hosts/deadMon/backend.nix:418-424` | `f4-irmc.sh` |
| F5: no restating comments | Task 5 | `hosts/deadMon/backend.nix` (six deletions) | none (prose); deadMon builds |

No code without a goal: every hunk of `git diff 7ef156d -- hosts/` maps to a row (measured by reading the diff).

## Review

/review-code branch, inline (execution native): audit [`docs/audits/2026-12-04-review-fix-deadmon-ingest-secrets.md`](../../audits/2026-12-04-review-fix-deadmon-ingest-secrets.md).

- Verdict line: `Verdict: 1 to fix before merge` (combined lenses on opus, verified on sonnet; 4 findings, 0 dropped, 2 sub-claims dropped).
- Gate 2 picks 1, 2, 3; all three fixed and passed a fresh fix check (sonnet). Not fixed: 4 (`serverConfig` suffix assert, plausible, hypothetical upstream change; the user left it at Gate 2 as recommended).
- What it fixed: (1) eval-time assert that every `clusterNodeIps` entry is an IPv4 address or CIDR, since a bad entry aborted the firewall script before INPUT was hooked up and left deadMon unfiltered; (2) the nix-private key renamed `clusterNodes` → `clusterNodeIps` (handoff updated); (3) the redundant first-boot guard in the Grafana reset script deleted (the cli creates DB and admin itself on first boot, measured).

## Learned

/learn (inline), 2026-12-04, wrote without asking (revert any you don't want):
- `docs/solutions/grafana-admin-password-rotation-ignored.md`: root cause F2 (admin_password seeds only a new DB; the cli reset, no guard, server config.ini).
- `docs/solutions/alertmanager-heartbeat-double-interval.md`: root cause F3 (repeat_interval equal to group_interval beats at twice the period).
- `docs/decisions.md` § Private repo: one bullet: deadMon needs `homelab.clusterNodeIps` in nix-private, and why the eval-time IPv4/CIDR assert exists.
- Dropped: F4 (a generic shell rule), F5 (prose cleanup), the nix-private override technique (already in decisions.md). No Parking-lot lines; CLAUDE.md and AGENTS.md need no change (its #private-repo pointer already covers deadMon).

## Run verdict

worked as a whole: yes; clean: yes (the user, at Decide, 2026-12-04)
