# Review: brave-origin

branch: brave-origin ← main (5424969), 11 files, +137 −5, 3 commits + untracked run notes (docs/features/brave-origin/)

Checks (latest run, 78666f0, `git status --short`: only the untracked run notes): `bash docs/features/brave-origin/check.sh .` 20 PASS, exit 0; `bash docs/features/deadconvertible-hardening/check.sh .` 41 PASS, 0 FAIL; `nix flake check` all checks passed (x86_64-linux; aarch64-linux omitted by nix).

Lenses: combined (one fresh opus agent: correctness with the neutral ponytail brief, because untracked files rule out the built-in review; lean; tests; docs with the CLAUDE.md review; security; risk; naming domain, pattern, meaning). Verifier: one fresh sonnet agent.

## Findings

| #   | severity | where | finding | evidence | fix (recommended) | bucket |
| --- | -------- | ----- | ------- | -------- | ----------------- | ------ |
| 1 | med | `modules/nixos/desktop/brave-origin.nix:45` | The bare `a` shortcut space-triggers: typing "a cheap flight …" in the address bar searches amazon.de, not DuckDuckGo (LibreWolf's alias was `@a`). | confirmed: Chromium `SiteSearchSettings.yaml` ("typing the shortcut or @shortcut … followed by Space or Tab"); `omnibox.keyword_space_triggering_enabled` in the 1.100.59 binary; `librewolf.nix:155` `@a` | rename the shortcut to `amz` (and the expected list in `check.sh`) | fix before merge |
| 2 | med | `docs/decisions.md:216` | States "Brave's own MV2 installer sends a services key the generic updater doesn't" as fact; the spike only inferred it. | confirmed: flow.md spike notes "inferred from `brave_extensions_manifest_v2_installer.cc` includes and curl's 'Missing auth header'" | append "(inferred, not run)" | fix before merge |
| 3 | low | `docs/features/brave-origin/check.sh:36` | `Helium not installed` looks only at `hm.home.packages`; Helium added to `environment.systemPackages` passes while reading `/etc/chromium/policies`. | confirmed: `hasPkg "helium" hm.home.packages` | scan `hm.home.packages ++ c.environment.systemPackages` | worth doing |
| 4 | low | `docs/features/brave-origin/check.sh:53` | The policy-name check is a substring grep, so a truncated key (`HttpsOnlyMod`, `SiteSearchSetting`) passes. | confirmed: `strings` on the binary; the 14 real keys each match as whole lines with `grep -xF` | `strings "$bin" \| grep -qxF "$key"` | worth doing |
| 5 | low | `docs/features/brave-origin/check.sh:8` | `filter` is inherited but unused. | confirmed: no use in the expression | delete it | worth doing |
| 6 | low | `modules/nixos/desktop/brave-origin.nix` (name) | The name says Brave, but `programs.chromium` also writes `/etc/chromium` and `/etc/opt/chrome`; a reader of the file alone can miss that other Chromium browsers inherit it. | plausible: `nix eval` of deadPc `environment.etc` lists all three dirs; documented at `decisions.md:214` and `CLAUDE.md:60` | leave; or rename to `chromium-policies.nix` (naming Meaning, low) | worth doing |

Dropped: 2 (C2 Brave telemetry not disabled: Origin's standalone app has usage ping, P3A and Web Discovery removed per Brave's blog and its policy manager, no active case shown; C12 `check.sh` mode 100644: invoked with `bash`, siblings are mixed).

Settled: force-installed extensions instead of `normal_installed` — `docs/features/brave-origin/spec.md:15`, flow.md `### Approach` (Picked: A)
Settled: privacy policy values not read back by the check — `docs/features/brave-origin/spec.md:85-94`, flow.md Plan review round 1 (consider items)
Settled: CLAUDE.md trigger wording — flow.md Plan review round 1 (naming), `CLAUDE.md:60`
Settled: check line name `site search entries valid` pins the list — `docs/features/brave-origin/plan.md:87`, Gate 2
Settled: module under `modules/nixos/desktop/` rather than a `browser` domain — `docs/features/brave-origin/spec.md:10`, Gate 1

Picks: 1,2,3,4,5 (user, 2026-12-08)

Fixed 2026-12-08: 1 (`amz` shortcut, check list updated), 2 ("(inferred, not run)"), 3 (Helium scan includes `environment.systemPackages`; mutation adding `pkgs.helium` there turns it FAIL, measured), 4 (whole-line match; `HttpsOnlyMod` reported missing, measured), 5 (`filter` removed). Fix check (sonnet, fresh): 1-5 PASS; check.sh 20 PASS.

## Tasks

- Fix 1-5: base 78666f0; files: `modules/nixos/desktop/brave-origin.nix`, `docs/features/brave-origin/check.sh`, `docs/decisions.md`; check.sh red on the `amz` list first, then 20 PASS.

## Rulings

- 2026-12-08, fix 4: the key list is matched against `tr -c '[:print:]' '\n'` output, not `strings` — the fix check noted `strings` (binutils) is not in the dev shell; `tr` is coreutils — none.

## Parking lot

- `modules/nixos/desktop/brave-origin.nix`: optionally set `BraveP3AEnabled = false; BraveStatsPingEnabled = false;` as a belt-and-braces (names exist in the binary; Origin is documented to keep them off). (verifier, C2)

## Deviations

## Skipped

- Built-in `code-review` correctness lens: untracked run notes in the tree; the neutral ponytail brief ran instead.
- Independent lenses: combined into one agent (user's choice, 2026-12-08).
- Runtime: nothing was launched in Brave Origin after the change; `brave://policy` and DRM are post-rebuild checks for the user.

## Run verdict

2026-12-08, user: fixes 1-5 accepted; #6 left; parking-lot line stays parked.
