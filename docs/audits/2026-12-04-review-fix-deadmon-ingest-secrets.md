# Review: fix-deadmon-ingest-secrets

branch: fix/deadmon-ingest-secrets ← main (merge-base 7ef156d), 3 files, +37 −20, uncommitted (plus the run's untracked flow.md). Called inline by /fix `deadmon-ingest-secrets`; execution ran natively (no per-task reviews). Intent: the five causes and `Picked:` lines in `docs/features/deadmon-ingest-secrets/flow.md`.

Checks: the /fix run's latest full suite at 7ef156d + uncommitted Tasks 1-5 (`git status --short`: ` M hosts/deadMon/{alerting,backend,config}.nix`, `?? docs/features/deadmon-ingest-secrets/`): `alejandra --check hosts/deadMon` clean, `deadnix --fail hosts/deadMon` exit 0, deadMon toplevel builds with the nix-private override (incl. the `alloy validate` system check), the four regression checks PASS, `drvs.sh` differs from the baseline only on the deadMon line (eval fails until nix-private has the new key). Green.

Lenses: combined (small diff: 3 files, ~57 lines), one fresh opus agent running correctness (neutral brief: the built-in `code-review` needs a committed branch and this tree is uncommitted), lean, tests, security, risk, naming-pattern, naming-meaning; skipped docs (no doc changed besides the run's own flow.md) and naming-domain (no glossary, no spec). Verify: one fresh sonnet agent.

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1 | med | `hosts/deadMon/config.nix:47-51` | A `clusterNodes` entry that `iptables -s` rejects (an IPv6 address, or a hostname not resolvable before `network-pre.target`) aborts the `-e` firewall start script before it adds `INPUT -j nixos-fw`, so deadMon runs with no input filtering at all, 6050 included. | confirmed: nixpkgs `firewall-iptables.nix:54` (`-e` shebang), `:235` (extraCommands), `:242` (INPUT jump after it); simulated in `unshare -Urn` with iptables 1.8.13: IPv4 and CIDR entries OK, `host/network … not found` for IPv6 and an unresolvable name, `INPUT` left with policy ACCEPT and no jump. A deploy-time failure is rolled back by deploy-rs; a boot-time one is not. | Assert at eval time that every entry is an IPv4 address or CIDR (`lib.assertMsg`, message without the value). | fix before merge |
| 2 | low | `hosts/deadMon/config.nix:51` | `clusterNodes` doesn't say its entries must be addresses (they go to `iptables -s`); neighbouring address values are named `.ip`. A reader filling nix-private may put node names there, which triggers #1. | confirmed: `config.nix:49`; `vars.homelab.{nas,bmc,battery}.ip`. The key does not exist in nix-private yet, so a rename is free now. | Rename to `clusterNodeIps` (here and in the handoff). | worth doing |
| 3 | low | `hosts/deadMon/backend.nix:525` | The first-boot guard `[ -e <db> ] \|\| exit 0` is redundant: with no database, `grafana cli … reset-admin-password` runs the migrations, creates the default admin and sets the password itself. | confirmed: reviewer's and verifier's runs of deadMon's built ExecStartPre list with the guard removed: `Created default admin` from the CLI, first boot 200, rotation new 200 / old 401, unchanged restart 200, PASS. | Delete the line (and update Fix 2's text in flow.md). | worth doing |
| 4 | low | `hosts/deadMon/backend.nix:522` | `serverConfig` takes the last word of the module's ExecStart; if nixpkgs ever appends an argument after `-config <file>`, it picks the wrong word and every Grafana start fails, with nothing catching it at build time. | plausible: `grafana.nix:2096` today ends in `-config ${configFile}`; `lib.last` on a mock string with a trailing `-extra` returned `-extra`. The upstream change is hypothetical; deploy-rs rollback would catch it at deploy. | `assert lib.hasSuffix "-config.ini" …` on the value. | worth doing |

Dropped: 0 candidates; 2 sub-claims (the "postgres switch silently skips the reset" part of #3, speculative; the lambda parameter `node` in #2, a local read on the next token).

Picks: 1, 2, 3 (Gate 2, review-code, 2026-12-04)

Fixed 2026-12-04: 1 (fresh fix check PASS; its residual, out-of-range octets and prefixes, closed by tightening the regex, author's check `f1c-entry-forms.sh` PASS)
Fixed 2026-12-04: 2 (fresh fix check PASS)
Fixed 2026-12-04: 3 (fresh fix check PASS)

## Tasks

Fix 2: base 1840a72511cd24deca7f897ef38b826e89b40c29, untracked at start: `docs/audits/2026-12-04-review-fix-deadmon-ingest-secrets.md`, `docs/features/deadmon-ingest-secrets/flow.md`, files clean (`hosts/deadMon/config.nix`)
Fix 1: base 2f3b71334927684049d71d6bbee48203bb691698, untracked at start: `docs/audits/2026-12-04-review-fix-deadmon-ingest-secrets.md`, `docs/features/deadmon-ingest-secrets/flow.md`, files clean (`hosts/deadMon/config.nix`)
Fix 3: base 2979a4d616fd03f05b227f9d0446859c4a32c8d5, untracked at start: `docs/audits/2026-12-04-review-fix-deadmon-ingest-secrets.md`, `docs/features/deadmon-ingest-secrets/flow.md`, files clean (`hosts/deadMon/backend.nix`)

## Rulings

- 2026-12-04, Fix 1: tightened the assert to octets 0-255 and prefixes 0-32 after the fresh fix check found `999.1.1.1`, `/33` passing it and still aborting iptables — the message promised "an IPv4 address or CIDR" — if wrong: the regex rejects a form iptables takes (dotted netmask, leading zeros, `/08`), which fails loudly at eval and is rewritten as `/N`. — confirmed 2026-12-04 (Decide)
- 2026-12-04, Fix 1: the re-check of the tightened regex is the author's run (`f1c-entry-forms.sh`, 6 accepted, 10 rejected forms), not a second fresh agent — it closes the fresh checker's own residual with the cases it named — if wrong: an untested form slips through and aborts the firewall on boot. — confirmed 2026-12-04 (Decide)
- 2026-12-04, Fix 1: the lambda parameter stays `node` (the verifier dropped that naming sub-claim) — a local read on the next token — if wrong: nothing breaks. — confirmed 2026-12-04 (Decide)

## Parking lot

## Deviations

## Skipped

- pstack `interrogate` (offered because execution ran natively): declined by the user on 2026-12-04, recommended skip (each fix already had a failing-first check and an independent proof). Accepted by the user at Decide, 2026-12-04.
- docs lens: no doc changed besides the run's own flow.md.
- naming-domain lens: no glossary, no spec.

## Run verdict

worked as a whole: yes; clean: yes (the user, at Decide, 2026-12-04)
