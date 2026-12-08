# Brave Origin: spec

## Why

LibreWolf is slow and buggy (the user). Brave Origin becomes the main browser on deadPc and deadConvertible; speed and
stability come first, exact parity with every LibreWolf tweak second.

## What changes

1. **New NixOS module `modules/nixos/desktop/brave-origin.nix`**, imported by deadPc and deadConvertible. It installs
   `pkgs.brave-origin` (nixpkgs, 1.100.59) and writes Brave's managed policies through `programs.chromium`
   (`extensions`, `extraOpts`), which lands in `/etc/brave/policies/managed/` next to the colour Stylix already sets
   there. Brave Origin reads that folder (measured in the spike).
   - Ad blocking: Brave Shields only (user's pick). No uBlock Origin; filter lists are not pinned in Nix.
   - Extensions, force-installed (measured: all three install by policy on 1.100.59): Dark Reader
     `eimadpbcbfnmbkopoojfekhnkhdbieeh`, Proton Pass `ghmbeldphafepmbegfdlkpapadhbakde`, SponsorBlock
     `mnjggcdmjocbbbhaepdhchncahnbgone`.
   - Privacy, carried over from LibreWolf: `PasswordManagerEnabled = false`, `IncognitoModeAvailability = 1`,
     `HttpsOnlyMode = "force_enabled"`, `Disable3DAPIs = true`,
     `ClearBrowsingDataOnExitList = ["cookies_and_other_site_data"]` (logins don't survive a restart, as in LibreWolf;
     skipped after a crash), `MetricsReportingEnabled = false`, `DefaultBrowserSettingEnabled = false`,
     `BookmarkBarEnabled = false`.
   - Search: DuckDuckGo default via the `DefaultSearchProvider*` group (Enabled, Name, SearchURL, all in `extraOpts` so the group sits in one file; no suggest URL, as in LibreWolf); `SiteSearchSettings` with shortcuts `np`
     (nixpkgs packages), `hm` (Home Manager options), `sx` (the SearX instance), `amz` (Amazon; `a` + Space would trigger keyword mode), `yt` (`YouTube (Piped)`, the Piped
     instance), same URLs as `librewolf.nix`. Chromium also accepts `@np` etc. (policy docs), so the old aliases keep
     working.
2. **`vars.browser = "brave-origin"`** in `flake/modules/constants.nix`: Hyprland's autostart and `SUPER+W` open Brave.
3. **deadConvertible** sets `RemoteDebuggingAllowed = false` in `hosts/deadConvertible/hardening.nix`, guarded by a G5 line in `docs/features/deadconvertible-hardening/check.sh` (the laptop kept LibreWolf's remote debugging off; deadPc
   leaves it at Chromium's default, allowed).
4. **LibreWolf is disabled, not deleted** (user): the hosts stop importing `outputs.homeManagerModules.browser.librewolf`.
   `modules/home-manager/browser/librewolf.nix`, the `firefox-addons` input and its host allowlist entries, Stylix's
   `librewolf.profileNames` and deadConvertible's `librewolf.overrides.cfg` override stay, so re-enabling is one import
   line per host.
5. **Helium is no longer installed on deadPc** (user: "lets remove helium for now. I rarly use it"): `pkgs.helium` leaves `hosts/deadPc/home.nix`. Reason found while planning: `programs.chromium` also writes `/etc/chromium/policies`, which Helium reads (measured), so Helium would have picked up Brave's policies and extensions.
6. **Docs:** `docs/decisions.md` gets a `## Brave Origin` section (policies via `programs.chromium` so they merge with
   Stylix's `BrowserThemeColor`; why Shields and not uBO; Origin's free-on-Linux startup page) and `#librewolf` says it is
   disabled. CLAUDE.md's "Read before editing" gains a Brave line.

## Not doing

- uBlock Origin (policy force-install of Brave's hosted uBO fails on 1.100.59: invalid update manifest, measured).
- Toolbar CSS and forced monospace site fonts: no Chromium policy; Brave only takes Stylix's `BrowserThemeColor`.
- Declaring the default browser: Home Manager's `xdg.mimeApps` would take over `~/.config/mimeapps.list` and drop the
  8 handlers apps registered there. The user runs `xdg-settings set default-web-browser brave-origin.desktop` once.
- Deleting Helium's package code: `pkgs/helium`, `helium-update` and the dev-shell check stay, so reinstalling is one line.
- Migrating LibreWolf data (bookmarks, history): cookies are cleared on exit in both, and nothing was asked.

## Pictures

```files
+ modules/nixos/desktop/brave-origin.nix  installs brave-origin, sets programs.chromium policies and extensions
~ flake/modules/constants.nix  vars.browser becomes brave-origin
~ hosts/deadPc/config.nix  imports the new NixOS module
~ hosts/deadConvertible/config.nix  imports the new NixOS module
~ hosts/deadConvertible/hardening.nix  sets RemoteDebuggingAllowed = false
~ docs/features/deadconvertible-hardening/check.sh  G5 line for RemoteDebuggingAllowed
~ hosts/deadPc/home.nix  stops importing the LibreWolf module and installing Helium
~ hosts/deadConvertible/home.nix  stops importing the LibreWolf module
~ docs/decisions.md  new Brave Origin section, LibreWolf marked disabled
~ CLAUDE.md  Read-before-editing line for Brave
+ docs/features/brave-origin/check.sh  PASS/FAIL evaluation checks
hosts/deadPc/config.nix uses modules/nixos/desktop/brave-origin.nix
hosts/deadConvertible/config.nix uses modules/nixos/desktop/brave-origin.nix
```

Where the policy file comes from (the Stylix part exists today, measured):

```mermaid
flowchart LR
  B[brave-origin.nix: extensions + extraOpts] --> C[programs.chromium]
  S[Stylix chromium target: BrowserThemeColor] --> C
  K[deadConvertible: RemoteDebuggingAllowed] --> C
  C --> E[/etc/brave/policies/managed/default.json + extra.json/]
  E --> O[Brave Origin reads policies at start]
  V[vars.browser = brave-origin] --> H[Hyprland autostart and SUPER+W]
  H --> O
```

## Seams

- browser choice: resolved in `flake/modules/constants.nix` (`vars.browser`); never seen by `modules/nixos/desktop/brave-origin.nix`
- browser policy (privacy, search, extensions): resolved in `modules/nixos/desktop/brave-origin.nix`; never seen by Home Manager modules or `hosts/deadPc`; deadConvertible adds only `RemoteDebuggingAllowed`
- browser theme colour: resolved in Stylix's chromium target; never seen by `modules/nixos/desktop/brave-origin.nix`

## How we know it works

A `check.sh` in this folder printing PASS/FAIL from `nix eval` on both hosts, for what crosses module boundaries: both
policy files present, Stylix's `BrowserThemeColor` kept, `ExtensionInstallForcelist`, the DuckDuckGo group and the
site-search entries valid by Chromium's rules, every policy key name present in the `brave-origin` binary (catches a
typo), `brave-origin` installed, Helium not installed on deadPc, LibreWolf not enabled, `hyprland.lua`'s browser
variable, deadPc's remote debugging not restricted. deadConvertible's `RemoteDebuggingAllowed = false` is checked in its
hardening check. deadPi's, deadT3's and deadMon's `drvPath`s are compared once with `drvs-before.txt` at the end of the
build (not in `check.sh`; they change with every input bump). After the first rebuild, on each host the user runs
`xdg-settings set default-web-browser brave-origin.desktop`, then checks `brave://policy` and the startup page once.
