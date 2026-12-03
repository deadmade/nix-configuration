---
flow: feature
phase: done
now: Abandoned: research predates the 26.11 bump, the deadNet removal and the sops move; restart with fresh grounding if hardening is still wanted.
---

# NixOS hardening: flow

<!-- Placeholders to fill when copying: `NixOS hardening`; `now:` one plain sentence. -->

## Request

Hey, what can I do to harden my nixos config more?#

## Artifacts

- Prior art: [Upstream research](prior-art.md).

- Spec:
- Plan:
- ADRs:
- Glossary:

## Gates

<!-- One line per gate: `- Gate <n>, <what>: <date>[, <extra>]`. The date stays empty while the gate is open; a
reopening is appended as `Reopened <date>: <why>`. A plan gate adds `, execution: subagent-driven | native`. -->

- Gate 1, spec approved:
- Gate 2, plan approved:

## Skipped

<!-- Phases the user chose to skip, and why. -->

## Grounding

- Offline flake evaluation confirmed that deadPi enables SSH password and keyboard-interactive authentication and permits root login. The installation-device profile contributes the root-login setting. Rest-server evaluates to 0.14.0 with `--no-auth` and TCP 8000 allowed.
- Both deadPi accounts declare the same password hash in `hosts/deadPi/default.nix`. Effective Nix trusted users include root, admin, deadmade and nixos. Deployment uses SSH as admin.
- deadNet evaluates to key-only SSH with root login disabled. Its firewall allows TCP 22, 53, 3000, 6789, 8080, 8443, 8843 and 8880, and UDP 53, 3478 and 10001. Its AdGuard and UniFi modules configure the management services.
- deadConvertible explicitly enables SSH passwords and opens TCP 22. Its WayVNC module opens TCP 5900. Flake evaluation hit the missing nixsecauditor input, which is disabled in the flake and still referenced by the host registry.
- Local block-device inspection on deadPc showed a direct ext4 root partition and direct swap partition. Its nix-mineral compatibility overrides are documented in `docs/decisions.md`.
- Remote deployed state and network reachability are unverified.

<!-- What the code looks like where this lands: modules, entry points, conventions, file:line. -->

## Prior art

The independent source check confirmed all five sourced claims. All nine distinct links opened and pinned module behavior was checked against cached source.

<!-- Approaches found, who uses them, key sources; source check: confirmed / not supported / couldn't open. -->

## Findings

<!-- /fix's reproduction and its output, when /review-code runs /fix inline. -->

## Options

<!-- One `### <decision>` heading per decision, then `Picked: <the choice in plain words>`; below it, the options
offered and the recommendation. -->

## Plan review

<!-- Round N: findings, the user's decision on each, what changed, fix checks, fresh-eyes rounds. -->

## Tasks

<!-- One line per task: `Task <N>: base <sha>`, untracked at start: <files or none>, then `files clean` or
`deviation` (see Deviations). -->

## Rulings

<!-- Calls the build made on its own (not deviation-class), one line each, as they are made. -->

## Parking lot

<!-- Cleanups and ideas outside a task, one line each (`file`: what); not done. The user picks at Finish. -->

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
