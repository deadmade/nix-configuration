# Brave Origin Implementation Plan

<!-- glance -->
```
Plan: Brave Origin · 3 tasks · ~200 lines · 13 files
 1  [1 Brave Origin policy mod…]
 2  [2 Make Brave Origin the b… ←1]
 3  [3 Record the decisions ←2]

#  does                                                          files  adds                            size
1  Adds a NixOS module that installs Brave Origin and writes i…  5      `modules/nixos/desktop/brave-…  ~140
2  Makes Brave Origin the browser Hyprland launches, stops imp…  6      nothing new                     ~35
3  Documents why Brave is configured this way, that LibreWolf …  2      nothing new                     ~25
```
<!-- /glance -->

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Brave Origin replaces LibreWolf as the browser on deadPc and deadConvertible, configured by Brave managed policies from Nix.

**Architecture:** A new NixOS module sets `programs.chromium` (`extensions`, `extraOpts`), which writes `/etc/{brave,chromium,opt/chrome}/policies/managed/{default,extra}.json`; Stylix's chromium target already adds `BrowserThemeColor` to the same `extraOpts`, and the module system merges both. Helium (the only other Chromium-family browser, deadPc) stops being installed in the same task, so no commit hands it the policies. `vars.browser` switches Hyprland to `brave-origin`. LibreWolf and Helium code stays.

**Tech Stack:** NixOS 26.11 + Home Manager (NixOS module), flake-parts, nixpkgs `brave-origin` 1.100.59, Stylix.

**Spec:** [spec.md](spec.md)

## Global Constraints

- browser choice: resolved in `flake/modules/constants.nix` (`vars.browser`); never seen by `modules/nixos/desktop/brave-origin.nix`
- browser policy (privacy, search, extensions): resolved in `modules/nixos/desktop/brave-origin.nix`; never seen by Home Manager modules or `hosts/deadPc`; deadConvertible adds only `RemoteDebuggingAllowed`
- browser theme colour: resolved in Stylix's chromium target; never seen by `modules/nixos/desktop/brave-origin.nix`
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- No custom `mkOption` (CLAUDE.md). No restating comments; durable why goes in `docs/decisions.md`.
- LibreWolf and Helium code is kept: `modules/home-manager/browser/librewolf.nix`, `flake.nix` `firefox-addons`, `hosts/hosts.nix` allowlist entries, `modules/home-manager/core/stylix.nix` `librewolf.profileNames`, `hosts/deadConvertible/home.nix` `librewolf.overrides.cfg`, `pkgs/helium` and its dev-shell tooling stay untouched.
- Private data rule (CLAUDE.md): only public upstream URLs; the search URLs are the ones already in `librewolf.nix`.
- deadPi, deadT3 and deadMon `drvPath`s stay as recorded in `docs/features/brave-origin/drvs-before.txt` (compared once, Task 2 Step 5).
- Stack skill: none (no stack pack covers Nix).
- New `.nix` files must be `git add`ed before `nix eval` sees them (untracked files are invisible to flake evaluation).

## Test seams

- `docs/features/brave-origin/check.sh [repo-dir]` (PASS/FAIL lines from `nix eval` of `nixosConfigurations.<host>.config`, plus one grep of the built `brave-origin` binary): catches a missing policy file, Stylix's colour lost in the merge, a missing extension, an invalid search entry, a misspelled policy key, the package missing, LibreWolf/Helium still installed, `vars.browser` not reaching `hyprland.lua`. Misses whether Brave honours a policy at runtime (the user checks `brave://policy` once after the rebuild; the spike measured policy reading and extension install on 1.100.59).
- `docs/features/deadconvertible-hardening/check.sh`: its new G5 line catches the laptop allowing remote debugging.
- `nix flake check` and `nix fmt`: evaluation and formatting on all outputs; miss behaviour.

## Review Focus

1. Stylix's `BrowserThemeColor` disappears from `extra.json` after the merge. → `Stylix colour kept`, Task 1.
2. A `SiteSearchSettings` entry with a URL missing `{searchTerms}` or a shortcut starting with `@` is silently ignored by Chromium. → `site search entries valid`, Task 1.
3. The DuckDuckGo default needs `DefaultSearchProviderEnabled`, `…Name` and `…SearchURL` together (atomic group); split across files it may not apply. → `DuckDuckGo group in extra.json`, Task 1.
4. deadConvertible's `RemoteDebuggingAllowed = false` must not leak to deadPc. → G5 line and `deadPc remote debugging not restricted`, Task 2.
5. LibreWolf still autostarts because `vars.browser` didn't reach `hyprland.lua`. → `Hyprland browser variable is brave-origin`, Task 2.

## After the rebuild (the user, once per host)

1. `nos` (or on the nix-mineral hosts `nixos-rebuild boot` + reboot, CLAUDE.md).
2. `xdg-settings set default-web-browser brave-origin.desktop` (deadPc's default today is `helium.desktop`, which Task 1 uninstalls).
3. Open Brave Origin, click "Proceed with Origin for free on Linux", check `brave://policy` lists the policies with status OK and the three extensions are installed.

---

### Task 1: Brave Origin policy module on both hosts; Helium no longer installed

**Does:** Adds a NixOS module that installs Brave Origin and writes its policies, wires it into deadPc and deadConvertible, stops installing Helium on deadPc, and adds the check script.
**Depends on:** none
**Adds:** `modules/nixos/desktop/brave-origin.nix` (registry name `outputs.nixosModules.desktop.brave-origin`), `docs/features/brave-origin/check.sh`
**Size:** ~140

**Files:**
- Create: `modules/nixos/desktop/brave-origin.nix`
- Create: `docs/features/brave-origin/check.sh`
- Modify: `hosts/deadPc/config.nix`
- Modify: `hosts/deadConvertible/config.nix`
- Modify: `hosts/deadPc/home.nix`

**Interfaces:**
- Produces: `outputs.nixosModules.desktop.brave-origin`; `check.sh [repo-dir]` printing `PASS <host> <name>` / `FAIL <host> <name>`, exit 1 on any FAIL (pattern: `docs/features/deadpi-hardening/check.sh`).

- [ ] **Step 1: Write `check.sh` with the Task 1 lines**

Bash, `cd "${1:-.}"`, one `nix eval --raw .#nixosConfigurations.<host>.config --apply "$expr"` per host (deadPc, deadConvertible). In the expression: `etc = c.environment.etc; pol = f: builtins.fromJSON (etc."brave/policies/managed/${f}".text or "{}"); x = pol "extra.json"; d = pol "default.json"; hm = c.home-manager.users.deadmade;` (no `tryEval`: it doesn't catch a missing attribute). Lines, both hosts unless noted:
- `policy files present`: `etc ? "brave/policies/managed/extra.json" && etc ? "brave/policies/managed/default.json"`
- `brave-origin installed`: `any (p: (p.pname or "") == "brave-origin") c.environment.systemPackages`
- `extensions forced`: sorted `d.ExtensionInstallForcelist or []` == sorted `["eimadpbcbfnmbkopoojfekhnkhdbieeh" "ghmbeldphafepmbegfdlkpapadhbakde" "mnjggcdmjocbbbhaepdhchncahnbgone"]`
- `Stylix colour kept`: `x ? BrowserThemeColor`
- `DuckDuckGo group in extra.json`: `(x.DefaultSearchProviderEnabled or false) && (x.DefaultSearchProviderName or "") == "DuckDuckGo" && (x.DefaultSearchProviderSearchURL or "") == "https://duckduckgo.com/?q={searchTerms}"`
- `site search entries valid`: `map (e: e.shortcut) (x.SiteSearchSettings or []) == ["np" "hm" "sx" "a" "yt"]`, every `url` contains `{searchTerms}` (Nix regex: `.*[{]searchTerms[}].*`; an escaped `\\{` is an invalid regex), no shortcut starts with `@`
- deadPc only: `Helium not installed`: `!any (p: (p.pname or "") == "helium") hm.home.packages`
Then a bash block, per host: the key names `builtins.attrNames (x // d)` (via `nix eval --json`) and the package path (`nix build --no-link --print-out-paths .#nixosConfigurations.<host>.pkgs.brave-origin`); print `PASS|FAIL <host> policy names known to brave-origin` depending on every name passing `grep -aqF "$name" "$pkg/opt/brave.com/brave-origin/brave"`. End with exit 1 if any output line starts with `FAIL`.

- [ ] **Step 2: Run it and see it fail**

Run: `bash docs/features/brave-origin/check.sh .`
Expected: exit 1; `policy files present`, `brave-origin installed`, `extensions forced`, `DuckDuckGo group…`, `site search…`, `Helium not installed` FAIL; `Stylix colour kept` and `policy names known to brave-origin` PASS.

- [ ] **Step 3: Create `modules/nixos/desktop/brave-origin.nix`**

`{pkgs, ...}: { … }` setting:
- `environment.systemPackages = [pkgs.brave-origin];`
- `programs.chromium.enable = true;` `programs.chromium.extensions = [ the three IDs above ];`
- `programs.chromium.extraOpts`: `PasswordManagerEnabled = false; IncognitoModeAvailability = 1; HttpsOnlyMode = "force_enabled"; Disable3DAPIs = true; ClearBrowsingDataOnExitList = ["cookies_and_other_site_data"]; MetricsReportingEnabled = false; DefaultBrowserSettingEnabled = false; BookmarkBarEnabled = false; DefaultSearchProviderEnabled = true; DefaultSearchProviderName = "DuckDuckGo"; DefaultSearchProviderSearchURL = "https://duckduckgo.com/?q={searchTerms}";` (the typed `defaultSearchProvider*` options stay unset: they write `default.json` and would split the atomic group) and `SiteSearchSettings`, entries `{name; shortcut; url;}`:
  - `np` "Nix Packages" `https://search.nixos.org/packages?type=packages&query={searchTerms}`
  - `hm` "Home Manager" `https://home-manager-options.extranix.com?query={searchTerms}`
  - `sx` "Searx" `https://paulgo.io/search?q={searchTerms}`
  - `amz` "Amazon" `https://www.amazon.de/s?k={searchTerms}`
  - `yt` "YouTube (Piped)" `https://efy.piped.pages.dev/results?search_query={searchTerms}`
Then `git add modules/nixos/desktop/brave-origin.nix`.

- [ ] **Step 4: Import it on both hosts; drop Helium**

Add `outputs.nixosModules.desktop.brave-origin` to the desktop block of `imports` in `hosts/deadPc/config.nix` and `hosts/deadConvertible/config.nix`. Remove `pkgs.helium` from `hosts/deadPc/home.nix`.

- [ ] **Step 5: Run the check and see it pass**

Run: `bash docs/features/brave-origin/check.sh .` → every line PASS, exit 0. Then `nix fmt` → no diff after formatting.

- [ ] **Step 6: Commit**

`git add -- modules/nixos/desktop/brave-origin.nix docs/features/brave-origin/check.sh hosts/deadPc/config.nix hosts/deadConvertible/config.nix hosts/deadPc/home.nix` and commit "feat: add a Brave Origin NixOS module with managed policies and stop installing Helium on deadPc."

### Task 2: Make Brave Origin the browser; disable LibreWolf; laptop blocks remote debugging

**Does:** Makes Brave Origin the browser Hyprland launches, stops importing LibreWolf on both hosts (code kept), and moves the laptop's remote-debugging block to its hardening module.
**Depends on:** Task 1
**Adds:** nothing new
**Size:** ~35

**Files:**
- Modify: `flake/modules/constants.nix`
- Modify: `hosts/deadPc/home.nix`
- Modify: `hosts/deadConvertible/home.nix`
- Modify: `hosts/deadConvertible/hardening.nix`
- Modify: `docs/features/brave-origin/check.sh`
- Modify: `docs/features/deadconvertible-hardening/check.sh`

- [ ] **Step 1: Add the Task 2 lines**

In `docs/features/brave-origin/check.sh`, both hosts unless noted:
- `LibreWolf not enabled`: `!hm.programs.librewolf.enable`
- `Hyprland browser variable is brave-origin`: `builtins.match ".*local browser = \"brave-origin\".*" (hm.xdg.configFile."hypr/hyprland.lua".text or "") != null`
- deadPc only: `deadPc remote debugging not restricted`: `!(x ? RemoteDebuggingAllowed)`
In `docs/features/deadconvertible-hardening/check.sh`, in the NixOS expression: `(ok "G5 Brave remote debugging off" (((builtins.fromJSON (c.environment.etc."brave/policies/managed/extra.json".text or "{}")).RemoteDebuggingAllowed or true) == false))`. The existing `G5 Librewolf remote debugging off` line stays.

- [ ] **Step 2: Run them and see the new lines fail**

Run: `bash docs/features/brave-origin/check.sh .` → `LibreWolf not enabled`, `Hyprland browser variable is brave-origin` FAIL; `deadPc remote debugging not restricted` PASS; exit 1. Run: `bash docs/features/deadconvertible-hardening/check.sh .` → `G5 Brave remote debugging off` FAIL, every other line as before.

- [ ] **Step 3: Make the change**

- `flake/modules/constants.nix`: `browser = "brave-origin";`
- `hosts/deadPc/home.nix` and `hosts/deadConvertible/home.nix`: remove `outputs.homeManagerModules.browser.librewolf` from `imports`.
- `hosts/deadConvertible/hardening.nix`: `programs.chromium.extraOpts.RemoteDebuggingAllowed = false;`

- [ ] **Step 4: Run them and see them pass**

Run: `bash docs/features/brave-origin/check.sh .` and `bash docs/features/deadconvertible-hardening/check.sh .` → all PASS, exit 0. Then `nix flake check` → succeeds (the custom-output warnings are expected).

- [ ] **Step 5: Compare the unaffected hosts once**

For deadPi, deadT3, deadMon: `nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath` equals the line in `docs/features/brave-origin/drvs-before.txt`. Record the result under **Tasks** in flow.md (not in `check.sh`).

- [ ] **Step 6: Commit**

`git add -- flake/modules/constants.nix hosts/deadPc/home.nix hosts/deadConvertible/home.nix hosts/deadConvertible/hardening.nix docs/features/brave-origin/check.sh docs/features/deadconvertible-hardening/check.sh` and commit "feat: make Brave Origin the browser, disable LibreWolf and block Brave remote debugging on deadConvertible."

### Task 3: Record the decisions

**Does:** Documents why Brave is configured this way, that LibreWolf is disabled and that Helium is no longer installed, so a later session doesn't undo it.
**Depends on:** Task 2
**Adds:** nothing new
**Size:** ~25

**Files:**
- Modify: `docs/decisions.md`
- Modify: `CLAUDE.md`

- [ ] **Step 1: `docs/decisions.md`**

Add `## Brave Origin` (after `## Librewolf`), `Files: modules/nixos/desktop/brave-origin.nix`, covering: policies go through `programs.chromium` so they merge with Stylix's `BrowserThemeColor` in one `extra.json` (a second writer such as `programs.brave.policies` concatenates two JSON documents in that file); `programs.chromium` writes the same policies to `/etc/chromium` and `/etc/opt/chrome`, so any Chromium-family browser added later inherits them, the reason Helium (reads `/etc/chromium/policies`) is no longer installed; the `DefaultSearchProvider*` group lives in `extraOpts`, not the typed options, so it stays in one file; Shields only, because force-installing Brave's hosted uBO (`jcokkipkhhgiakinbnnplhkdbjbgcgpe`) by policy fails on 1.100.59 with an invalid update manifest; no policy for toolbar CSS or forced site fonts; a fresh profile shows `chrome://brave-origin-startup/` once ("Proceed with Origin for free on Linux"); cookies are cleared on exit (`ClearBrowsingDataOnExitList`, not verified at runtime on Origin), so logins don't survive a restart; the default browser for links is set by hand (`xdg-settings set default-web-browser brave-origin.desktop`) because `xdg.mimeApps` would take over `mimeapps.list`. Under `## Librewolf`: one line, disabled since 2026-12-08 (no host imports it), code kept for re-enabling. Under `## Helium`: one line, no longer installed on deadPc; package and tooling kept. In `## DeadConvertible hardening` (the "Librewolf remote debugging off" mention, about line 149): remote debugging is off via Brave's `RemoteDebuggingAllowed` in `hardening.nix`; the LibreWolf override stays for re-enabling.

- [ ] **Step 2: `CLAUDE.md`**

In "Read before editing" add `- brave / chromium policies / force-installed browser extensions → #brave-origin`.

- [ ] **Step 3: Verify**

Run: `rg -n 'brave-origin' docs/decisions.md CLAUDE.md` → the new section and line are present; `bash docs/features/brave-origin/check.sh .` → still all PASS.

- [ ] **Step 4: Commit**

`git add -- docs/decisions.md CLAUDE.md` and commit "docs: record the Brave Origin decisions, that LibreWolf is disabled and that Helium is no longer installed on deadPc."
