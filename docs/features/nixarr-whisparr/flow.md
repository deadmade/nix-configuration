---
flow: feature
phase: done
now: Left the flow on 2026-12-24 for a basic trial build (hosts/deadPc/nixarr.nix), uncommitted.
---

# Nixarr with Whisparr: flow


## Request

> Hey, could we pls complelty declarativ add Nixarr to the config with whisparr. I would like to try it and see how it works eg if its possible to build it complöetly declarativly also the vpn as well

## Artifacts

- Prior art: [prior-art.md](prior-art.md)

- Spec:
- Plan:
- ADRs:
- Glossary:

## Gates

<!-- One line per gate: `- Gate <n>, <what>: <date>[, <extra>]`. The date stays empty while the gate is open; a
reopening is appended as `Reopened <date>: <why>`. A plan gate adds `, execution: subagent-driven | native`. -->

- Gate 1, spec and Design section approved:
- Gate 2, plan approved:

## Skipped

<!-- Phases the user chose to skip, and why. -->

## Grounding

<!-- What the code looks like where this lands: modules, entry points, conventions, file:line. -->

## Prior art

<!-- Approaches found, who uses them, key sources; source check: confirmed / not supported / couldn't open. -->

## Findings

<!-- /fix's reproduction and its output, when /review-code runs /fix inline. -->

## Options

<!-- One `### <decision>` heading per decision, then `Picked: <the choice in plain words>`; below it, the options
offered and the recommendation. -->

### Whisparr version

Picked: Whisparr v3 (user asked for it, 2026-12-24): `nixarr.whisparr.package = pkgs.whisparr_3;`

- v3: 3.6.5-release.1886 (repo Whisparr-Eros), organised by movies and scenes; evaluates in the trial deadPc config with no failed assertions, binary is in cache.nixos.org, nixpkgs has a `whisparr_3` VM test on the same `services.whisparr` module (measured/verified). Not run yet.
- v2: 2.3.0-release.455, what `pkgs.whisparr` and so Nixarr default to.
- Prowlarr has one Whisparr application type using the v3 HTTP API and treats the season-pack field as optional (its Whisparr.cs, develop branch); that it works against Whisparr 3 is inferred, not run.

## Plan review

<!-- Round N: findings, the user's decision on each, what changed, fix checks, fresh-eyes rounds. -->

## Tasks

<!-- One line per task: `Task <N>: base <id>`, then `files clean` or `deviation` (see Deviations), then
`size <n> of ~<N>` when it is more than twice as big. -->

## Rulings

<!-- Calls the build made on its own (not deviation-class), one line each, as they are made. -->

## Parking lot

<!-- Cleanups and ideas outside a task, one line each (`file`: what); not done. The user picks at Decide. -->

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

<!-- The model's, at Decide, by Decide's rules: worked as a whole and clean, each yes | no | not checked. -->

## Note 2026-12-24: only a basic trial

The user wants to see what Nixarr is about, how hard it is to add and whether they like it; "just a basic one". Proposal: leave this flow and build one file, `hosts/deadPc/nixarr.nix` (Whisparr 3, Prowlarr, qBittorrent, all in the VPN namespace, WireGuard file from sops). It evaluates on deadPc with no failed assertions. Left out: Proton port forwarding, API sync for Whisparr's own settings, retry after an offline boot.
