---
flow: fix
phase: done
now: Done: PR handed over for fix/deadconvertible-laptop.
---

# deadConvertible laptop fixes: flow

## Request

deadconvertible-laptop — the findings below.

## How to run
- You are in a dedicated git worktree on branch `fix/deadconvertible-laptop`, cut from local `main`. It is this run's worktree and branch: create no other worktree or branch. Run `direnv allow` here once before any commit (CLAUDE.md).
- Input: findings from a full-repo /code-review on 2026-12-04. They are claims: reproduce each by eval (`nix eval .#nixosConfigurations.deadConvertible.config.<path>` / `.#homeConfigurations."deadmade@deadConvertible".config.<path>`) before fixing. One that doesn't reproduce is reported back, not fixed. This machine is deadPc, not the laptop: nothing can be tested on the laptop itself.
- One /flows:fix run with slug `deadconvertible-laptop` for the whole set: reproduce and ground every finding, show all causes and options at one Gate 1, build one task per finding in this worktree, then Phase 5 and Phase 6 once for the set.
- Read `docs/decisions.md` `#desktop` `#noctalia-plugins` `#hyprland` before touching noctalia/hyprland.

## Constraints
- CLAUDE.md private-data rule: no IPs, domains, hostnames, homelab topology or credential status in this repo, commits or flow.md. `vars.ownerSshKey` already exists in nix-private; anything else private is a handoff for the user in flow.md; never edit or push nix-private.
- Never switch, reboot or ssh to a host; never push. Eval and build only.
- Other hosts' toplevel drvPaths and home activation drvPaths must stay unchanged (`docs/features/refactor-nix-configuration/drvs.sh`), unless a shared-module change is the agreed fix.
- Commits: one Conventional-Commit sentence, no co-author lines, only when the Decide gate says so.
- Steps on the laptop itself (deleting the saved `[lockscreen_widgets]` section in `~/.local/state/noctalia/settings.toml`) are handed to the user.

## Findings
1. `hosts/deadConvertible/config.nix:74`: openssh with `PasswordAuthentication = true`, default `KbdInteractiveAuthentication = true`, `openFirewall` default true, `deadmade` in wheel with no authorized keys: password SSH on every network the laptop joins (nixsecauditor already warns). Suggested fix: authorize `vars.ownerSshKey` for `deadmade` and set both to false, or `openFirewall = false` and open 22 only on `tailscale0`.
2. `modules/home-manager/windowManager/hyprland/noctalia.nix:380`: every `lockscreen_widgets` widget and login box is bound to deadPc's outputs. On eDP-1 Noctalia adds a default login box (with live Logout/Suspend/Reboot/Shutdown) and no clock/date, then saves a snapshot to ~/.local/state/noctalia/settings.toml that overrides later Nix edits (the trap behind decisions.md's 'a login_box for every output' rule). Suggested fix: in hosts/deadConvertible/home.nix add a compact `lockscreen-login-box@eDP-1` (box_height 70, placement 1920x1200, session buttons off) plus eDP-1 clock, date and backdrop; the user deletes the saved section once.
3. `hosts/deadConvertible/config.nix:55`: `services.libinput.touchpad.clickMethod`/`tapping` only produce X11 config (nixpkgs libinput.nix:439 is `mkIf (cfg.enable && config.services.xserver.enable)`, xserver is off); Hyprland's shared touchpad block sets only `natural_scroll`, and Hyprland's InputManager.cpp sets BUTTON_AREAS when clickfinger_behavior is 0. So two-finger click is a left click. Suggested fix: `input.touchpad.clickfinger_behavior = true` in deadConvertible's Hyprland settings, drop the libinput lines (Hyprland enables tap-to-click by default — verify).
4. `hosts/deadConvertible/home.nix:77`: host overrides only `screen-off.timeout`, while shared noctalia.nix:535-539 sets `screen-off.enabled = false` (deadPc NVIDIA workaround), so the panel stays lit from lock (300 s) to suspend (900 s). Suggested fix: `screen-off.enabled = lib.mkForce true;` here, and limit the decisions.md note to deadPc.
5. (lower severity) `hosts/deadConvertible/config.nix:45`: `evdi` is loaded but no package provides it.
6. (lower severity) `modules/nixos/desktop/wayvnc.nix` (imported by deadConvertible, config.nix:33): opens 5900 on all of the laptop's interfaces with no auth config.
7. (lower severity) `hosts/deadConvertible/home.nix:58-67`: restating comments that break the CLAUDE.md comment rule.

## Artifacts

- Input: the seven findings above (full-repo /code-review, 2026-12-04).

## Gates

- Gate 1, cause approved: 2026-12-04
- Gate 2, review-code: report: 2026-12-04 (picks 1-6)
- Gate 3, fix: decide: 2026-12-04 (decisions confirmed, skipped rows accepted, two commits)

## Skipped

- /review-code lenses tests and naming, and pstack interrogate: skipped by the user's pick at the review. Accepted by the user 2026-12-04.
- Built-in `code-review`: not run (tree uncommitted); the neutral correctness brief ran. Accepted by the user 2026-12-04.
- `Hyprland --verify-config` (part of the Gate 1 check): segfaults (exit 139) on both the pre-fix and the post-fix laptop config on deadPc, so it proves nothing either way. Replaced by the generated-Lua grep and a read-only `hyprctl getoption`. Accepted by the user 2026-12-04.
- Nothing ran on the laptop itself: lock screen, touchpad, DPMS-off and SSH behaviour there are inferred from source. Accepted by the user 2026-12-04.

## Grounding

Done inline by direct source reads and greps, not through `pstack-picks:how`/`blast-radius` (the paths are short: one host's two files, one module only that host imports). No upstream issue search: each dependency's behaviour was read in its pinned source.

- History: `git log` on `hosts/deadConvertible/` and the hyprland module shows only `6194e83` (fresh history), so no recent-change suspect.
- Blast radius: `modules/nixos/desktop/wayvnc.nix` is imported only by `hosts/deadConvertible/config.nix:33` (grep, verified). Every other change lands in `hosts/deadConvertible/{config,home}.nix` or `docs/decisions.md`. Baseline `drvs.sh` output saved in the scratchpad (`drvs-before.txt`); deadConvertible toplevel `9snag40m…`, home `7gvpjndv…`.
- Users: `modules/nixos/core/user.nix` defines `users.users.${vars.username}` with no keys; deadT3/deadPi/deadMon already authorize `vars.ownerSshKey` (verified, grep).
- Hyprland 0.57.2 source (`0qnwcm4i…-source`): `InputManager.cpp:1393` sets `BUTTON_AREAS` when `clickfinger_behavior` is 0; `ConfigValues.cpp:415` default `false`; `:417` `tap-to-click` default `true` (verified). `main.cpp:39` has `--verify-config`.
- nixpkgs `services/hardware/libinput.nix:439`: the touchpad options only reach `services.xserver.inputClassSections` under `cfg.enable && config.services.xserver.enable`; `:435` (`cfg.enable` alone) adds only the udev rules (verified).
- Noctalia source (`fsg6rmq1…-source`): `lockscreen_widgets_controller.cpp:329-335` saves the snapshot when `normalizeSnapshot` grows the widget list; `lockscreen_login_box.cpp:363-441` `ensureWidgets` adds a login box for every output without one, with default settings; `desktop_widget_settings_registry.cpp:469` `show_session_buttons` defaults `true` (verified). `lock_screen.cpp:1223-1240`: `lockscreen.monitors = ["DP-3"]` falls back to all outputs when DP-3 is absent (verified).
- wayvnc 0.10.2 source `src/main.c:68`: `DEFAULT_ADDRESS "127.0.0.1"`; nothing in the repo starts wayvnc or writes its config (grep, verified).
- Kernel 7.3.7 modules (`s7cygbrg…-linux-7.3.7-modules`, listed from cache.nixos.org): 7461 `.ko`, `wacom.ko.xz` present, no `evdi`; nixpkgs ships it separately as `linuxPackages.evdi` (evdi-1.15.1) (measured).

## Findings

Reproduced 2026-12-04 by eval on deadPc (`N=.#nixosConfigurations.deadConvertible.config`, `H=.#homeConfigurations."deadmade@deadConvertible".config`). All measured unless marked.

1. **SSH password login — reproduces.** `N.services.openssh.settings` → `{"KbdInteractiveAuthentication":true,"PasswordAuthentication":true,"PermitRootLogin":"no"}`; `openFirewall` → `true`; `users.users.deadmade.openssh.authorizedKeys.keys` → `[]`; `extraGroups` → `["networkmanager","wheel","dialout"]`; `networking.firewall.allowedTCPPorts` → `[22,5900,7236,7250]`. Toplevel eval prints NixSecAuditor `openssh-password-authentication-allowed:match`, severity high. Cause: `hosts/deadConvertible/config.nix:74-80` sets password auth and no key is authorized.
2. **Lock screen on eDP-1 — reproduces (eval + source).** `H.programs.noctalia.settings.lockscreen_widgets.widget` outputs → all `DP-3`/`DP-2`/`HDMI-A-1`, none `eDP-1`. Cause (inferred from Noctalia source, not run on the laptop): `ensureWidgets` adds `lockscreen-login-box@eDP-1` with defaults (`layout` regular, `show_session_buttons` true), the widget count grows, `loadSnapshotFromConfig` saves the snapshot to `~/.local/state/noctalia/settings.toml`, and the clock/date/backdrop exist only on DP-3.
3. **Touchpad click method — reproduces.** `N.services.xserver.enable` → `false`; `N.services.libinput.touchpad` → `{"clickMethod":"clickfinger","tapping":true}`; `/etc` holds no libinput X11 section (only `X11/xorg.conf.d/00-keyboard.conf`); `H.wayland.windowManager.hyprland.settings.config.input.touchpad` → `{"natural_scroll":true}`. Cause: the libinput touchpad options are X11-only; Hyprland's `clickfinger_behavior` defaults false → software button areas, so a two-finger click is a left click (inferred from source). Tap-to-click is on by Hyprland default.
4. **Screen stays lit — reproduces.** `H.programs.noctalia.settings.idle.behavior` → `lock` 300 s enabled, `screen-off` timeout 360 s but `enabled: false`, `lock-and-suspend` 900 s enabled. Cause: `hosts/deadConvertible/home.nix:77` overrides only the timeout of the shared `enabled = false` (`noctalia.nix`, deadPc NVIDIA workaround, decisions.md `#noctalia-plugins`).
5. **evdi — reproduces.** `N.boot.kernelModules` contains `"evdi"`; `N.boot.extraModulePackages` → `[]`; the 7.3.7 kernel ships no evdi module. Effect (inferred): `systemd-modules-load` logs a failure at every boot; no DisplayLink userspace is configured either.
6. **wayvnc port — partly reproduces.** 5900 is in the global `allowedTCPPorts` (measured). But wayvnc binds `127.0.0.1` by default and nothing starts it (verified), so the open port exposes something only when wayvnc is started by hand on a non-local address — then with no auth.
7. **Comments — partly reproduces.** `hosts/deadConvertible/home.nix:58-67` is why-prose, not a restatement, but CLAUDE.md puts durable why in `docs/decisions.md`; it also cites "the keybinding preamble in the shared hyprland module", which no longer exists (`config.nix` holds only the `-- N. Title` headings, grep verified).

Each cause is confirmed by an eval value and the dependency's source; no hypothesis edits were made (tree clean).

## Options

### Check

Picked: the eval check script, drvs.sh and Hyprland --verify-config (Gate 1).

Every fix is host config; the repo has no `checks` output or test harness. Offered instead: `docs/features/deadconvertible-laptop/check.sh`, one eval assertion per finding 1–6, non-zero exit on any failure; plus `drvs.sh` (other hosts unchanged) and `Hyprland --verify-config` on the laptop's generated Lua config. Finding 7 (prose) gets no check.

### Fix 1: SSH

Picked: A, key-only with vars.ownerSshKey.

- **A (recommended):** authorize `vars.ownerSshKey` for `users.users.${vars.username}`, set `PasswordAuthentication = false` and `KbdInteractiveAuthentication = false`; port 22 stays open, key-only. Smallest change that ends password brute-force and clears the auditor warning. Files: `hosts/deadConvertible/config.nix`.
- B: A plus `openFirewall = false` and 22 only on `tailscale0`. Stricter; breaks plain-LAN SSH to the laptop.
- Either way, a client without the owner key loses SSH to the laptop.

### Fix 2: lock screen

Picked: A, eDP-1 widgets in the host plus the user deleting the saved section.

- **A (recommended):** in `hosts/deadConvertible/home.nix` add eDP-1 backdrop, clock and date plus a compact `lockscreen-login-box@eDP-1` (box_height 70, placement 1920x1200, session buttons off), DP-3's geometry shifted down 60 px for the 1200-px height. Handoff: delete the saved `[lockscreen_widgets]` section on the laptop once.
- B: move all lockscreen widgets from the shared module into each host. Larger, touches deadPc.

### Fix 3: touchpad

Picked: A, clickfinger_behavior in the host, dead libinput lines dropped.

- **A (recommended):** `settings.config.input.touchpad.clickfinger_behavior = true` in `hosts/deadConvertible/home.nix`; drop the two dead `services.libinput.touchpad.*` lines from `config.nix`, keep `services.libinput.enable` (udev rules).

### Fix 4: screen-off

Picked: A, screen-off on for the laptop, decisions.md narrowed.

- **A (recommended):** `screen-off.enabled = lib.mkForce true;` in `hosts/deadConvertible/home.nix`; narrow decisions.md's screen-off paragraph and the deadConvertible Hosts line. Untested risk: DPMS-off on the laptop's AMD GPU; the crash was seen only on deadPc's NVIDIA.

### Fix 5: evdi

Picked: A, drop evdi.

- **A (recommended):** drop `"evdi"` from `boot.kernelModules`; nothing uses it.
- B: add `config.boot.kernelPackages.evdi` to `boot.extraModulePackages` (only useful with a DisplayLink dock and its userspace, not configured).

### Fix 6: wayvnc

Picked: A, 5900 only on tailscale0.

- **A (recommended):** open 5900 only on `tailscale0` in `modules/nixos/desktop/wayvnc.nix` (only deadConvertible imports it). Rests on a guess: remote access goes over the tailnet.
- B: no firewall opening (`ssh -L 5900:localhost:5900`).
- C: leave it; not a bug (wayvnc binds localhost by default).

### Fix 7: comments

Picked: A, delete the comments, one line to decisions.md #hyprland.

- **A (recommended):** delete the eight comment lines under `-- 14. Laptop keys`; one sentence in decisions.md `#hyprland`: host bind descriptions must differ from shared ones (the cheatsheet maps a description to one category).
- B: delete only.

## Plan review

## Tasks

Files lists: 1 `hosts/deadConvertible/config.nix`; 2 `hosts/deadConvertible/home.nix`; 3 both host files; 4 `home.nix`, `docs/decisions.md`; 5 `config.nix`; 6 `modules/nixos/desktop/wayvnc.nix`; 7 `home.nix`, `docs/decisions.md`. The check script `docs/features/deadconvertible-laptop/check.sh` was written before Task 1 and failed all seven assertions (output below).

- Task 1: base 7ef156da6846edf72a7bb10e4bb473a3d8f53828, untracked at start: flow.md, check.sh; files clean
- Task 2: base 405fb79bdacf94c927e3bcdfd2a53902d2fb123c, untracked at start: flow.md, check.sh; files clean
- Task 3: base 62da1b9df7cb5b0709ee17a4defa43c16df7ccf5, untracked at start: flow.md, check.sh; files clean
- Task 4: base cd7c52123ac158258564e878aea149d95b2a68b6, untracked at start: flow.md, check.sh; files clean
- Task 5: base 06340919a65f460f234d352d1de0b68cbad3f420, untracked at start: flow.md, check.sh; files clean
- Task 6: base a2e7cd03fdc40394bbcca31d0b822ef656305e4d, untracked at start: flow.md, check.sh; files clean
- Task 7: base 3bffed50628d8ec8f4bf99b4e19c0f2b22bc69f7, untracked at start: flow.md, check.sh; files clean

Check before the fixes (author's run, 2026-12-04, HEAD 7ef156d): all seven `FAIL` (1 ssh key-only, 2 eDP-1 lock screen, 3 hyprland clickfinger, 3 no dead libinput touchpad options, 4 screen-off enabled, 5 evdi, 6 wayvnc), exit 1. Each assertion turned `PASS` right after its own task.

Full run after Task 7 (author's): `bash docs/features/deadconvertible-laptop/check.sh` → seven `PASS`, exit 0. `nix fmt -- --check hosts/deadConvertible modules/nixos/desktop/wayvnc.nix` → compliant; `deadnix --fail` on the same paths → clean. `drvs.sh` before/after diff: only `deadConvertible` toplevel (`9snag40m…` → `04i9ls9y…`) and `home@deadConvertible` (`7gvpjndv…` → `6wfryjbz…`) changed; every other host, home, devShell, registry and deploy line identical. deadConvertible toplevel eval no longer prints the NixSecAuditor finding. Generated `hypr/hyprland.lua` has `["clickfinger_behavior"] = true` beside `natural_scroll`; read-only `hyprctl getoption input:touchpad:clickfinger_behavior` on deadPc's Hyprland 0.57 returns the option (`bool: false`, unset), and `natural_scroll`, set through the same Lua table, reads `set: true`.

Proof (Phase 5, fresh agent, 2026-12-04): scratch worktree of stash 8742ddd plus the untracked check.sh. With the fix: seven `PASS`, exit 0. The four fixed files restored to 7ef156d by path: seven `FAIL`, exit 1, all assertion results (no `FAIL eval`; direct evals showed `PasswordAuthentication` true, 5900 in global ports, screen-off false). Scratch worktree removed.

## Rulings

- 2026-12-04, Task 2: eDP-1 widgets written as literals in the host, not derived from the shared DP-3 entries — `config.programs.noctalia.settings…widget` self-reference is infinite recursion (measured) — if wrong: the two copies can drift when DP-3's widgets change; an eval comparison showed them equal apart from output, cy (+60) and placement height. — confirmed
- 2026-12-04, Task 2: ids `lock-backdrop-eDP-1`, `lock-clock-eDP-1`, `lock-date-eDP-1`, `lockscreen-login-box@eDP-1` (Noctalia's login-box id form `lockscreen-login-box@<output>`) — if wrong: Noctalia renames a clashing id and saves the snapshot again. — confirmed
- 2026-12-04, Task 3: kept `services.libinput.enable = true` — it installs libinput's udev rules, which Hyprland's libinput uses — if wrong: one dead line. — confirmed
- 2026-12-04, Task 6: `networking.firewall.interfaces.${config.services.tailscale.interfaceName}` instead of a literal `tailscale0` — same size, follows a renamed interface — if wrong: none. — confirmed
- 2026-12-04, review Fix 1: check.sh stderr left visible (nix's "Using saved setting" lines now show on passing runs) — the cause of an eval failure must be visible — if wrong: cosmetic noise. — confirmed
- 2026-12-04, review Fix 4: decisions.md:55 parenthetical placed after "own numbered heading" on the fix check's nit — "otherwise" read as applying to the descriptions — if wrong: none. — confirmed

## Parking lot

- `docs/decisions.md` `#noctalia-plugins`: say that deadConvertible's eDP-1 lockscreen widgets live in `hosts/deadConvertible/home.nix` (the "login_box for every output" rule now spans two files). — drop (done by /learn)
- `modules/home-manager/windowManager/hyprland/noctalia.nix`: `lockscreen.monitors = ["DP-3"]` is deadPc-specific; harmless on the laptop (falls back to all outputs when DP-3 is absent) but would pick DP-3 if an external monitor with that name is attached. — follow-up
- `hosts/deadConvertible/config.nix`: ports 7236/7250 TCP and 7236/5353 UDP (Miracast) are open on every interface; not part of the review's findings. — follow-up
- `hosts/deadConvertible/home.nix:80-159` (review finding 7): the eDP-1 lockscreen widgets copy the shared DP-3 ones by hand; a `flake/lib/` widget function used by both would stop drift. — drop
- `docs/decisions.md` `#hyprland`: the deleted comment's other why (Fn-row brightness binds go through `noctalia msg` so the OSD shows and the shell's brightness state stays in sync) is now written nowhere. — drop

## Deviations

### Fix 6 rests on Tailscale, which the owner may no longer use

Status: decided 2026-12-04: keep Fix 6 as built (5900 on tailscale0 only). Confirmed at Decide.

Gate 1's Fix 6 A (5900 only on `tailscale0`) rested on the guess that remote access goes over the tailnet. The fix check found `docs/features/ssh-keys-secrets/flow.md:147`, a parked line from an earlier run: deadConvertible "imports `desktop.tailscale`, which the owner no longer uses". If so, Fix 6 in practice closes 5900 to every network (option B), and the decisions.md note names an interface nobody uses. Options: keep Fix 6 as built (recommended: wayvnc binds 127.0.0.1 by default and nothing starts it, so LAN VNC never worked out of the box; tailscale is still imported); switch to B (no firewall opening, drop the decisions.md clause); restore the global opening.

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| 1 SSH password login on every network | Task 1 | `hosts/deadConvertible/config.nix:73-79` | check.sh `1 ssh key-only` |
| 2 Noctalia adds a default login box on eDP-1, no clock/date | Task 2 | `hosts/deadConvertible/home.nix:80-159` | check.sh `2 eDP-1 lock screen` |
| 3 two-finger click is a left click | Task 3 | `hosts/deadConvertible/home.nix:39`, `hosts/deadConvertible/config.nix:54` | check.sh `3 hyprland clickfinger`, `3 no dead libinput touchpad options` |
| 4 panel lit from lock to suspend | Task 4 | `hosts/deadConvertible/home.nix:69-72`, `docs/decisions.md:41,151` | check.sh `4 screen-off enabled` |
| 5 evdi loaded, no module | Task 5 | `hosts/deadConvertible/config.nix:46` | check.sh `5 evdi not loaded without a module` |
| 6 5900 open on all interfaces | Task 6 | `modules/nixos/desktop/wayvnc.nix:7` | check.sh `6 wayvnc only on tailscale0` |
| 7 comments against the CLAUDE.md rule, stale reference | Task 7 | `hosts/deadConvertible/home.nix:59`, `docs/decisions.md:55` | none (prose) |

## Review


Verdict: 2 to fix before merge (report, 2026-12-04); after the fixes, none left. Audit file: [docs/audits/2026-12-04-review-fix-deadconvertible-laptop.md](../../audits/2026-12-04-review-fix-deadconvertible-laptop.md). Verifier: 7 candidates kept (6 confirmed, 1 maintainability), 1 dropped (docking: Hyprland removes mirrored outputs' wl_output global, `ProtocolManager.cpp:113-118`, checked by the author too). Picks 1-6 fixed: check.sh fails on either eval failure (was exit 0 on a broken NixOS eval, reproduced), decisions.md key-host list, heading reason, deadPc-only idle facts, wayvnc tailscale-only note; finding 3 (saved Noctalia state) carried in the final handoff. Fresh fix check: all PASS. Finding 7 parked.
/review-code branch, inline, 2026-12-04, scope `fix/deadconvertible-laptop` ← main (7ef156d), 4 tracked files +102 −20 uncommitted plus `check.sh`. Execution native (no per-task reviews). Checks (latest run, HEAD 7ef156d, tree as `git status --short` shows the four M files plus the run folder): `check.sh` 7 PASS exit 0; `nix flake check` exit 0 (only "omitted incompatible systems: aarch64-linux"); alejandra and deadnix clean; drvs.sh: only deadConvertible changed. Lenses picked by the user: correctness, lean, security, risk, docs; tests and naming skipped (only test is the proven eval check; only widget ids added); pstack interrogate offered and declined. The built-in `code-review` did not run: the tree holds uncommitted work, so correctness took the neutral ponytail brief.

## Learned

- `docs/solutions/touchpad-two-finger-click-left-click.md`: the touchpad root cause (NixOS libinput options are X11-only; Hyprland's `clickfinger_behavior`).
- `docs/decisions.md` `#noctalia-plugins`: a module cannot read `config.programs.noctalia.settings.*` while defining into it, so the laptop's eDP-1 lock widgets are literals in its `home.nix` (also settles the first Parking-lot line).
- `docs/decisions.md` `#hyprland`: `Hyprland --verify-config` segfaulted on deadPc and proved nothing; eval the generated Lua instead.
- Not kept: the check.sh exit-status slip (caught by review, fixed), wayvnc's localhost default (in the Findings).

## Run verdict

worked as a whole: yes; clean: yes (the user, 2026-12-04)
