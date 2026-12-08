---
flow: feature
phase: done
now: Done; merged into main locally.
---

# Brave Origin: flow

## Request

Lets pls add brave origin to this config and migrate all stuff from firefox to brave pls!!

## Artifacts

- Prior art: [prior-art.md](prior-art.md)

- Spec: [spec.md](spec.md)
- Plan: [plan.md](plan.md)
- Baseline: [drvs-before.txt](drvs-before.txt) (deadPi, deadT3, deadMon drvPaths at 12297fa)
- ADRs:
- Glossary:

## Gates

- Gate 1, spec approved: 2026-12-08. Reopened 2026-12-08 by plan review round 1 (remote-debugging placement, drvPath compare, xdg-settings step, engine name, DDG group); approved 2026-12-08 with Gate 2. Reopened 2026-12-08: Helium reads /etc/chromium/policies, so programs.chromium would reach it; user chose to stop installing Helium. Approved again 2026-12-08.
- Gate 2, plan approved: 2026-12-08, execution: native
- Gate 3, review: picks 1-5 (2026-12-08)

## Skipped

## Grounding

- "Firefox" here is LibreWolf: `modules/home-manager/browser/librewolf.nix`, imported by `hosts/deadPc/home.nix:8` and `hosts/deadConvertible/home.nix:9`. It sets policies (telemetry, tracking protection, no saved logins, no private browsing), uBlock admin settings + 23 filter lists via `policies."3rdparty"`, extensions from `firefox-addons` (uBlock Origin, Dark Reader, Proton Pass, SponsorBlock), five custom search engines with aliases (@np @hm @sx @a yt), default search ddg, Stylix-coloured userChrome/userContent, ~40 prefs (https-only, clear cookies on shutdown, webgl off, websites forced to Stylix monospace + icon-font allowlist).
- deadConvertible `mkForce`s `.librewolf/librewolf.overrides.cfg` (remote debugging off) — `hosts/deadConvertible/home.nix:166`.
- `vars.browser = "librewolf"` (`flake/modules/constants.nix:13`) drives Hyprland's autostart and `SUPER+W` (`modules/home-manager/windowManager/hyprland/config.nix:457-470`).
- Stylix: `librewolf.profileNames = ["Default"]` (`modules/home-manager/core/stylix.nix:7`).
- `firefox-addons` flake input in `flake.nix:52`, `hosts/hosts.nix:7,30`.
- No `xdg.mimeApps` anywhere (verified by grep): default browser isn't declared.
- Docs: `docs/decisions.md` `#librewolf` (193-203), mentions at 41 and 149; CLAUDE.md line 59.
- Measured: nixpkgs (system and unstable) has `brave-origin` 1.100.59, MPL-2.0, x86_64/aarch64-linux. Binary `bin/brave-origin`, desktop files `brave-origin.desktop`, `com.brave.Origin.desktop`; profile dir `~/.config/BraveSoftware/Brave-Origin`; the binary reads policies from `/etc/brave/policies` (strings), same as regular Brave.
- Verified: Home Manager has `programs.brave-origin` (`commandLineArgs`, `dictionaries`, `extensions`, `nativeMessagingHosts`, `package`); it writes `External Extensions/<id>.json` under `BraveSoftware/Brave-Origin` (HM `modules/programs/chromium.nix:237-257`). HM has no policy option.
- Verified: NixOS `programs.brave` writes `/etc/brave/policies/managed/{default,extra}.json` (`extensions` → `ExtensionInstallForcelist`, `policies`), and installs `cfg.package` (nixpkgs `nixos/modules/programs/brave.nix`). NixOS `programs.chromium.extraOpts` also writes `/etc/brave/policies/managed/extra.json`.
- Helium (Chromium-based) is packaged in `pkgs/helium` and installed on deadPc only.
- No GLOSSARY.md, no `docs/adr/`.

## Prior art

Report landed ([prior-art.md](prior-art.md)). Source check: 30 confirmed, 4 partly not supported (relabelled), 0 couldn't open; of the load-bearing inferences 6 follow, 2 partly, 2 don't (font-policy absence, concatenated-file rejection). Headlines:

- uBlock Origin can't be declared: Brave hosts its own MV2 uBO, enabled by hand at `brave://settings/extensions/v2`; no policy installs it, so the 23 filter lists can't be pinned from Nix.
- Origin compiles out Brave-only features, so Brave-specific policies do nothing there; it reads `/etc/brave/policies/managed` like Brave.
- Search shortcuts: `SiteSearchSettings` plus the `DefaultSearchProvider*` policies. Policies cover passwords, private mode, HTTPS-only, WebGL, cookies on exit, extension force-install.
- No policy forces site fonts.
- Theming: Stylix's NixOS `chromium` target sets only `BrowserThemeColor`.
- Measured in this session: Stylix's chromium target is on for deadPc and writes `{"BrowserThemeColor":"#1e1e2e"}` to `/etc/brave/policies/managed/extra.json`; a second writer to that file (`programs.brave.policies`) would collide, so policies go through `programs.chromium.extraOpts`.

## Findings

## Options

### Why switch
The user: "firefox is slow and buggy". Speed and stability first; exact parity with every LibreWolf tweak is secondary.

### Ad blocking
Picked: C, try to force-install Brave's hosted uBlock Origin by policy (with its filter lists), starting with a throwaway spike.
Offered: A Shields only (recommended: fastest, nothing manual), B Shields plus hosted uBO switched on by hand, C force-install by policy (untested, ID unknown).

### Ad blocking, after the spike
Picked: Shields only (Brave's built-in blocker; no uBlock Origin, filter lists not pinned in Nix).
Offered after C failed in the spike: hand-enable hosted uBO with lists pinned by `3rdparty` policy (recommended; untested), Shields only, hand-enable without pinned lists.

### Approach
Picked: A, one NixOS module `modules/nixos/desktop/brave-origin.nix` setting `programs.chromium` policies and force-installed extensions (my recommendation; the user's reply addressed only LibreWolf, so A is my call, confirmed at Gate 1).
Offered: A one NixOS module (recommended: one place, merges with Stylix's policy file, measured on 1.100.59); B Home Manager `programs.brave-origin` + NixOS policy module (user-removable extensions, two places, HM extension path untested on Origin); Lite: install, switch `vars.browser`, set the rest by hand.

### LibreWolf
Picked: disable, don't delete (user: "pls just disable librewolf but dont just remove the code!!"). Hosts stop importing the module; the module, `firefox-addons` input, Stylix profile name and deadConvertible's override file stay.

### Default browser for links
Picked (my call): not declared; one manual `xdg-settings set default-web-browser brave-origin.desktop`. `xdg.mimeApps` would take over `~/.config/mimeapps.list` and drop 8 runtime-registered handlers. Today `xdg-settings` reports `helium.desktop` (measured).

### Extensions spike result
Measured: Dark Reader `eimadpbcbfnmbkopoojfekhnkhdbieeh`, Proton Pass `ghmbeldphafepmbegfdlkpapadhbakde`, SponsorBlock `mnjggcdmjocbbbhaepdhchncahnbgone` force-install by `ExtensionInstallForcelist` on 1.100.59 (EXTERNAL_POLICY_DOWNLOAD, enabled, MV3).

### Grill
Run inline on the spec: no open branches left. Settled with recommended answers: HTTPS-only strict (`force_enabled`, matches LibreWolf's `dom.security.https_only_mode`); cookies cleared on exit only (LibreWolf cleared cookies and storage only); private windows off (`IncognitoModeAvailability = 1`, LibreWolf `DisablePrivateBrowsing`); sync left at Brave's default; `SiteSearchSettings` URLs take `{searchTerms}` and Chromium also accepts `@shortcut` (verified: Chromium `SiteSearchSettings.yaml`). No GLOSSARY.md or ADR: the repo keeps decisions in `docs/decisions.md`, which the build updates.

### Helium
Picked: stop installing Helium on deadPc (user: "lets remove helium for now. I rarly use it"). My reading of "for now": `pkgs.helium` leaves deadPc's packages; `pkgs/helium` and its tooling stay.
Offered: a Brave-only policy file via `environment.etc` (recommended), or `programs.chromium` with Helium getting the policies too.

### Spike (throwaway)
Find the hosted uBO extension ID and update URL, and test `ExtensionInstallForcelist` + `3rdparty` on brave-origin 1.100.59 in a temp profile with a bind-mounted policy dir. Not building: its code is not kept and does not pass Gate 2.

Spike results (2026-12-08, brave-origin 1.100.59, headless, throwaway profile, policy dir bind-mounted with bwrap; scripts in the session scratchpad, not kept):
- Verified: hosted uBO ID is `jcokkipkhhgiakinbnnplhkdbjbgcgpe` (brave-core `chromium_src/extensions/common/constants.h:38`, `kUBlockId`; Web Store ID `cjpalhdlnbpafiamejdnhcphjbkeiagm`); both strings are in the 1.100.59 binary (measured).
- Measured: Origin reads `/etc/brave/policies/managed` (`chrome://prefs-internals` shows `extensions.install.forcelist` as managed with `external_update_url: https://go-updater.brave.com/extensions`).
- Measured: the force-install fails. go-updater returns 200 but the manifest doesn't parse: `Forced extension jcokkipkhhgiakinbnnplhkdbjbgcgpe failed to install with data=failure_reason: 16; ... manifest_invalid_error: 1`. Brave's own MV2 installer adds a services key the generic updater doesn't send (inferred from `brave_extensions_manifest_v2_installer.cc` includes and curl's "Missing auth header").
- Measured: Origin shows `chrome://brave-origin-startup/` ("Proceed with Origin for free on Linux") on a fresh profile.
- Not settled: toggling uBO in `brave://settings/extensions/v2` from headless clicked the toggle but installed nothing in 45 s (probably an install confirmation dialog headless can't show; inferred). Whether `3rdparty` policy then configures the hand-enabled uBO is untested.

## Plan review

### Round 1 (2026-12-08): correctness (opus), fit (fable), simpler (sonnet), naming (sonnet)
No blocking findings; none dropped. Merged:
- S1 should-fix (correctness, fit, simpler; measured by all three): `tryEval` doesn't catch the missing `default.json` attribute, so the red step aborts. Rec: read `c.programs.chromium`/the policy JSON with `or` fallbacks plus a file-present line.
- S2 should-fix (fit 1, correctness 3+4, fit 6): `programs.chromium` writes the policies to `/etc/chromium`, `/etc/opt/chrome` and `/etc/brave`, so every Chromium-family browser gets them; Task 1 leaves Helium installed until Task 2. Measured by me: T3 Code's `chrome-headless-shell` 157 contains no `/etc/...policies` path; no other Chromium browser on either host once Helium is gone. Rec: Brave-only file `environment.etc."brave/policies/managed/brave-origin.json"` (spec change).
- S3 should-fix (correctness 2, fit 3): nothing hands the user `xdg-settings set default-web-browser brave-origin.desktop`; deadPc's default is `helium.desktop`, which Task 2 uninstalls. Rec: a post-rebuild user step in the plan and the final report.
- S4 should-fix (fit 4): deadConvertible's `RemoteDebuggingAllowed = false` belongs in `hosts/deadConvertible/hardening.nix` with a G5 line in `docs/features/deadconvertible-hardening/check.sh` (its LibreWolf G5 line stays green but no longer guards a browser in use).
- S5 should-fix (simpler 2): the drvPath baseline inside the permanent `check.sh` goes stale on the next input bump. Rec: compare once at the end of Task 2 and log it in flow.md.
- Decisions (user, 2026-12-08): S2 keep `programs.chromium` (Helium removal moved into Task 1); all other recommendations applied. My call while editing: the `DefaultSearchProvider*` group goes entirely into `extraOpts` (fit 5 option a), since S2's single file wasn't taken.
- Spec edits from these decisions (reopen Gate 1 for those items, approved with Gate 2): RemoteDebuggingAllowed moved to `hardening.nix` + hardening G5 line; drvPath compare once outside `check.sh`; post-rebuild `xdg-settings` step; `YouTube (Piped)`; DDG group in `extraOpts`, no suggest URL.
- Fix check (sonnet, fresh): S1 PASS, S2 PASS, S3 PASS, S5 PASS, consider items PASS; S4 FAIL (G5 expression mis-parenthesised, aborts the hardening eval) plus a trap (`\\{searchTerms\\}` is an invalid Nix regex). Fixed; recheck (haiku, fresh): S4 PASS (`FAIL G5 Brave remote debugging off` printed, no error), regex PASS.
- No fresh-eyes round: the plan's shape (tasks, order, modules, libraries) didn't change.
- Consider: DDG group split across default.json/extra.json (fit 5; gone with S2's single file); read-back check lines can't catch a key typo (simpler 3; rec: keep cross-boundary lines, add one check that every policy key name appears in the brave-origin binary); `DefaultSearchProviderSuggestURL` not in the spec (simpler 4; rec: drop); naming: "parked" → "disabled"/"no longer installed", CLAUDE.md trigger `brave / chromium policies / force-installed browser extensions`, engine name `youtube` → `YouTube (Piped)`, check line `Hyprland browser variable is brave-origin`, full path for `drvs-before.txt` (naming 1-5).

## Tasks

Worktree `.worktrees/brave-origin`, branch `brave-origin` cut from main 5424969 (one commit past the run's start; it touches deadConvertible hardening only, so deadPi/deadT3/deadMon baselines hold). Baseline: `docs/features/deadconvertible-hardening/check.sh` 40 PASS, 0 FAIL.

Task 1: base 5424969, untracked at start: docs/features/brave-origin/{drvs-before.txt,flow.md,plan.md,prior-art.md,spec.md}; files clean (5 listed files; size 111 of ~140; adds: the module and check.sh, as named). check.sh red (11 FAIL, 4 PASS) then green (15 PASS); committed c26dba8.
Task 2: base c26dba8, untracked at start: the same five run files; files clean (6 listed files; size 15 of ~35; adds nothing new). Red: brave check 4 FAIL (LibreWolf, Hyprland variable on both hosts), hardening `G5 Brave remote debugging off` FAIL; green: brave check 20 PASS, hardening 41 PASS, `nix flake check` all checks passed (x86_64). Step 5: deadPi, deadT3, deadMon drvPaths equal `drvs-before.txt` (measured). Committed 8d45940.
Task 3: base 8d45940, untracked at start: the same five run files; files clean (2 listed files; size 17 of ~25; adds nothing new). Verify: `rg brave-origin` finds the section and the CLAUDE.md line; brave check still 20 PASS. Committed 78666f0.

Final whole-branch review (fable, fresh): no Critical, no Important, 6 Minor (ledgered to Parking lot; the user picks at Decide). Verified there: policy JSON on both hosts as specced, mutation tests turn the Stylix, LibreWolf, Helium and remote-debugging lines FAIL, no other Chromium/Firefox-family package on either host, deadPi/deadT3/deadMon drvPaths unchanged.

## Rulings

- 2026-12-08, Task 1: ran `nix fmt .` instead of the plan's bare `nix fmt` — bare `nix fmt` hands alejandra stdin and fails with "unexpected end of file" — none if wrong; the pre-commit alejandra hook also passed.
- 2026-12-08, Task 2: the check line the plan called `deadPc remote debugging not restricted` is named `remote debugging not restricted` — check.sh already prefixes the host, so the plan's name printed "deadPc deadPc" — none.
- 2026-12-08, Task 1: the three extension IDs in the module carry a one-word name comment each — the IDs are opaque and the code can't say which extension they are — a little comment noise if the repo rule is read strictly.

## Parking lot

- ~~`docs/features/brave-origin/check.sh:53`: substring policy-name grep~~ resolved by review fix 4.
- ~~`docs/features/brave-origin/check.sh`: Helium scan only in Home Manager~~ resolved by review fix 3 (Helium); `LibreWolf not enabled` reads the HM option, which is the only way it is installed.
- ~~`docs/features/brave-origin/check.sh`: mode 100644~~ dropped at review (run with `bash`; siblings mixed).
- `hosts/deadConvertible/home.nix:165`, `docs/features/deadconvertible-hardening/check.sh:100`: the LibreWolf override file and its G5 line remain for a disabled browser, as the spec asks; optionally relabel the G5 line. (final review, Minor)
- deadConvertible: `/home` is noexec and `~/.config/BraveSoftware` isn't an exec folder, so Brave's downloaded Widevine CDM may fail to load (DRM sites) (inferred, not run); test one DRM site after the rebuild, then add the folder to `execDirs` or document it. (final review, Minor)

## Deviations

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| Brave Origin installed on deadPc and deadConvertible | 1 | `modules/nixos/desktop/brave-origin.nix:2`, `hosts/deadPc/config.nix:33`, `hosts/deadConvertible/config.nix:32` | check.sh `brave-origin installed` |
| Ad blocking by Shields only (no uBO) | 1 | (nothing installed; decision) `docs/decisions.md` `#brave-origin` | none (absence) |
| Dark Reader, Proton Pass, SponsorBlock force-installed | 1 | `modules/nixos/desktop/brave-origin.nix:7-11` | check.sh `extensions forced` |
| Privacy policies carried over | 1 | `modules/nixos/desktop/brave-origin.nix:13-21` | check.sh `policy names known to brave-origin` (names only) |
| DuckDuckGo default, `np hm sx a yt` shortcuts | 1 | `modules/nixos/desktop/brave-origin.nix:23-53` | check.sh `DuckDuckGo group in extra.json`, `site search entries valid` |
| Stylix colour kept in Brave's policy file | 1 | (Stylix chromium target; merge) | check.sh `Stylix colour kept` |
| Helium no longer installed on deadPc | 1 | `hosts/deadPc/home.nix` (line removed) | check.sh `Helium not installed` |
| `vars.browser = "brave-origin"` (autostart, SUPER+W) | 2 | `flake/modules/constants.nix:13` | check.sh `Hyprland browser variable is brave-origin` |
| LibreWolf disabled, code kept | 2 | `hosts/deadPc/home.nix`, `hosts/deadConvertible/home.nix` (import removed) | check.sh `LibreWolf not enabled` |
| deadConvertible blocks remote debugging; deadPc not | 2 | `hosts/deadConvertible/hardening.nix:118` | hardening check `G5 Brave remote debugging off`; check.sh `remote debugging not restricted` |
| Unaffected hosts unchanged | 2 | — | drvPath compare with `drvs-before.txt` (measured, Task 2 Step 5) |
| Decisions and CLAUDE.md pointer | 3 | `docs/decisions.md` `## Brave Origin`, `CLAUDE.md:60` | `rg brave-origin` |

No code without a goal; no goal without code.

## Review

[/review-code audit](../../audits/2026-12-08-review-brave-origin.md): combined lens (opus) + verifier (sonnet); 6 findings (2 med, 4 low), 2 dropped, 5 settled. User picked 1-5; all fixed on top of 78666f0 (`amz` shortcut, "(inferred, not run)", Helium scan covers system packages, whole-line policy-name match, unused `filter`). Fix check (sonnet, fresh): 1-5 PASS. After the fixes: brave check 20 PASS (measured); the Helium line turns FAIL with `pkgs.helium` in `environment.systemPackages` (measured). #6 (module name) left as is.

## Learned

- CLAUDE.md: `nix fmt .`, not bare `nix fmt` (stdin, "unexpected end of file").
- CLAUDE.md: in host-check expressions `builtins.tryEval` doesn't catch a missing attribute, and a Nix regex can't contain `\{`.
- `docs/decisions.md` `#brave-origin`: a site-search shortcut followed by Space switches engines, so no shortcut may be a common leading word.

## Run verdict

2026-12-08, user: decisions A-H confirmed (rulings kept; DRM test on deadConvertible, LibreWolf G5 label and optional Brave telemetry policies stay parked; module name kept). Close: merge into main locally.
