---
flow: fix
phase: done
now: Done: PR handed over for fix/session-environment.
---

# Session environment: flow

## Request

/flows:fix session-environment: three findings from a full-repo /code-review on 2026-12-04, fixed as one run with one
task per finding. Findings, verbatim in substance:

1. `modules/home-manager/core/homeConfig.nix:28`: `home.sessionPath` puts `~/.local/bin` first; the self-updating
   native `claude` there shadows the node-wrapped `/run/current-system/sw/bin/claude` from
   `modules/nixos/core/claude-code.nix`, so `claude` in a terminal runs without node and plugin hooks calling `node …`
   exit 127. decisions.md's Claude-code entry assumes the wrapper wins everywhere except T3 Code.
2. `modules/nixos/virtualization/podman.nix:22`: `environment.sessionVariables` is also written to
   `/etc/pam/environment`; NixOS rewrites only `$HOME`/`$USER` there and pam_env refuses `$XDG_RUNTIME_DIR`, so the
   systemd user manager and everything it starts get the literal `unix://$XDG_RUNTIME_DIR/podman/podman.sock`.
   deadConvertible and deadT3 import the same module.
3. `modules/home-manager/core/homeConfig.nix:6` and `modules/home-manager/desktop/gtk.nix:27`: `NIXOS_OZONE_WL=1` and
   `GTK_THEME` are Home Manager `home.sessionVariables`, sourced only by zsh; apps launched from Noctalia or keybinds
   lack them. Check the interaction with finding 2's pam_env behaviour.

Constraints: no switch, reboot or push; eval and build only. Hosts the change shouldn't affect keep their drvPaths.
Commits only at Decide, one Conventional-Commit sentence, no co-author lines.

## Artifacts

- Baseline drvPaths (before any change): deadPc `n5i0h062…`, deadConvertible `9snag40m…`, deadPi `1sqycn46…`, deadT3
  `kczw3mnh…`, deadMon `5s49c5rw…`, home@deadPc `wxsghlbf…`, home@deadConvertible `7gvpjndv…`, devShell `7c6jikpa…`
  (`docs/features/refactor-nix-configuration/drvs.sh`, 2026-12-04).

## Gates

- Gate 1, cause approved: 2026-12-04
- Gate 2, review-code: report: 2026-12-04
- Gate 3, decide: 2026-12-04

## Skipped

- Interrogate (pstack, offered because execution ran natively): skipped by the user's choice, 2026-12-04.
- All four skips in this section accepted by the user at Decide, 2026-12-04.
- Review security lens: the diff touches no input parsing, auth, network, secrets or dependencies; findings.sh runs only
  local nix, zsh and the systemd generator.
- Review naming-domain lens: no glossary and no spec.
- Review correctness via the built-in `code-review`: the tree has uncommitted and untracked work, so the neutral brief
  ran instead.

## Grounding

- **F1.** `home.sessionPath = ["$HOME/.local/bin"]` (`modules/home-manager/core/homeConfig.nix:28`) is prepended to
  PATH by `hm-session-vars.sh`, sourced from zsh. The wrapper (`modules/nixos/core/claude-code.nix`) is in
  systemPackages on deadPc, deadConvertible, deadT3. `~/.local/bin` holds only the native installer's `claude` symlink.
  Shell aliases live in `modules/home-manager/core/aliases.nix` (`home.shellAliases`), imported by both Home Manager
  hosts. `docs/decisions.md#claude-code` says terminals get the wrapper (verified, lines 130-136).
- **F2.** nixpkgs `nixos/modules/config/system-environment.nix:96-110` (verified): `environment.sessionVariables` goes
  into `/etc/pam/environment` with only `$HOME`/`$USER` rewritten to PAM syntax, and is also merged into
  `environment.variables` (`/etc/profile`'s set-environment). The same file (`:93`) writes
  `/etc/environment.d/50-systemd-path.conf` for the user manager, with `${XDG_STATE_HOME}` expansion: NixOS's own
  precedent for user-manager variables. Imported by deadPc, deadConvertible, deadT3 (deadT3 has no Home Manager).
- **F3.** greetd runs tuigreet → `start-hyprland` (`hosts/deadPc/config.nix:74`, `hosts/deadConvertible/config.nix:85`);
  `/etc/pam.d/greetd` includes `login`, whose session stack runs pam_env. `~/.profile` doesn't exist. Noctalia runs as
  `noctalia.service` under the user manager; apps it launches land in `app-*.scope` under it. `modules/nixos/desktop/base.nix`
  is imported by deadPc and deadConvertible, the same two hosts whose Home Manager imports `core.homeConfig` and
  `desktop.gtk`.
- History: all four files are unchanged since the fresh-history commit `6194e83`; no recent change to suspect.
- Upstream: no dependency bug; behaviour is nixpkgs' documented design (`sessionVariables` description: "not possible
  to use PAM style variables").

## Findings

**F1 reproduces (measured).** Terminal PATH = Hyprland's PATH with `~/.local/bin` prefixed:

```
$ env -i PATH="$HOME/.local/bin:<Hyprland PATH>" sh -c 'command -v claude; command -v node || echo "node: not found (127)"'
/home/deadmade/.local/bin/claude
node: not found (127)
$ zsh -ic 'whence -a claude'
/home/deadmade/.local/bin/claude
/run/current-system/sw/bin/claude
```

Installed dead-skills plugin `hooks.json` files call `node …`. **Cause:** sessionPath prepends `~/.local/bin`, so the
native binary (no node) wins over the wrapper in every zsh; node isn't on any global PATH by design.

**F2 reproduces (measured).**

```
$ systemctl --user show-environment | grep DOCKER_HOST
DOCKER_HOST=$'unix://$XDG_RUNTIME_DIR/podman/podman.sock'
$ grep DOCKER /etc/pam/environment
DOCKER_HOST   DEFAULT="unix://$XDG_RUNTIME_DIR/podman/podman.sock"
journal: pam_env(systemd-user:session) / (greetd:session) / (sudo:session): Expandable variables must be wrapped in {} <$XDG_RUNTIME_DIR/podman/podman.sock> - ignoring
```

`noctalia.service` and the xdg-desktop-portal-hyprland process carry the literal value; Hyprland itself has the expanded
value because `/etc/profile` re-exports it in sh. **Cause:** `sessionVariables` is written verbatim to pam_env, which
needs `${…}`. Adding braces is not enough: pam_env runs at session order 10100, before pam_systemd (12000) sets
`XDG_RUNTIME_DIR` (measured in `/etc/pam.d/systemd-user` and `login`), so it would expand to empty (inferred).
The environment-d generator does expand it (measured: a test `environment.d` file with
`DOCKER_HOST=unix://${XDG_RUNTIME_DIR}/podman/podman.sock` run through `30-systemd-environment-d-generator` printed
`unix:///run/user/1000/podman/podman.sock`).

**F3 reproduces (measured).** `NIXOS_OZONE_WL` and `GTK_THEME` are absent from the Hyprland process, the user manager
(`systemctl --user show-environment`), `noctalia.service`, and the Element, Legcord and Spotify processes.
`hyprctl clients`: `Spotify xwayland=true`. **Cause:** both are only in `hm-session-vars.sh`, which only zsh sources;
neither greetd's session (no `~/.profile`) nor the user manager reads it. **Interaction with F2:** the values have no
`$`, so pam_env passes them as-is; pam_env is the path that already carries `DOCKER_HOST` into both the greetd session
and the user manager (measured), so `environment.sessionVariables` reaches both.

## Options

### Fix F1: terminals run the native claude

Picked: A, `home.shellAliases.claude` to the wrapper, and correct decisions.md.

- **A (recommended):** `home.shellAliases.claude = "/run/current-system/sw/bin/claude"` in
  `modules/home-manager/core/aliases.nix`; update `docs/decisions.md#claude-code`. Interactive zsh gets the wrapper; T3
  Code keeps the native binary it calls by absolute path. Touches home@deadPc, home@deadConvertible. Limit: a script
  calling `claude` non-interactively still finds the native one.
- B: drop `$HOME/.local/bin` from `home.sessionPath`. Wrapper wins in every shell, but anything else installed there
  later (uv, pipx, the native installer's own checks) loses PATH.
- C: put nodejs on the user PATH. Contradicts the decision not to have a global node.

Recommendation A: smallest, matches what decisions.md already intends, keeps the native install for T3 Code.

### Fix F2: DOCKER_HOST literal in the user manager

Picked: A, `environment.variables` plus `/etc/environment.d/50-podman.conf` in podman.nix.

- **A (recommended):** in `modules/nixos/virtualization/podman.nix`, `environment.variables.DOCKER_HOST` (shells and the
  Hyprland session via `/etc/profile`, not pam) plus
  `environment.etc."environment.d/50-podman.conf".text = "DOCKER_HOST=unix://\${XDG_RUNTIME_DIR}/podman/podman.sock"`
  for the user manager, the mechanism NixOS uses for PATH. One module, works on deadT3 without Home Manager. Touches
  deadPc, deadConvertible, deadT3.
- B (as suggested): `environment.variables` + Home Manager `systemd.user.sessionVariables`. Splits podman config across
  NixOS and Home Manager, and deadT3's user manager gets nothing.
- C: braces only, `${XDG_RUNTIME_DIR}` in `sessionVariables`. Expands to empty (pam_env runs before pam_systemd).

Recommendation A.

### Fix F3: NIXOS_OZONE_WL and GTK_THEME missing from the desktop session

Picked: A, NixOS `environment.sessionVariables` in desktop/base.nix, Home Manager lines removed.

- **A (recommended):** `environment.sessionVariables = { NIXOS_OZONE_WL = "1"; GTK_THEME = "adw-gtk3-dark"; }` in
  `modules/nixos/desktop/base.nix`; remove the two `home.sessionVariables` lines from `homeConfig.nix` and `gtk.nix`.
  Reaches greetd → Hyprland → keybind apps and systemd-user → Noctalia → its apps. Touches deadPc, deadConvertible and
  their Home Manager configs. Cost: the theme name is written twice (here and `gtk.theme.name`).
- B: Home Manager side: `systemd.user.sessionVariables` for the user manager plus Hyprland `env =` lines for the
  compositor. Keeps `GTK_THEME` next to `gtk.theme.name`, but two mechanisms per variable and TTY logins miss them.

Recommendation A.

### Regression check (no test harness for session environment)

A runnable check, `docs/features/session-environment/findings.sh`, one PASS/FAIL line per finding, from eval and build
only: F1 builds deadPc's home-files and runs `ZDOTDIR=<home-files> zsh -ic 'whence -v claude'` (expects the wrapper);
F2 evals `/etc/pam/environment` (expects no `$XDG_RUNTIME_DIR`) and `environment.variables.DOCKER_HOST` on deadPc,
deadConvertible and deadT3, and runs deadPc's `environment.d` file through the environment-d generator (expects
`/run/user/<uid>/podman/podman.sock`); F3 evals `/etc/pam/environment` on deadPc and deadConvertible (expects
`NIXOS_OZONE_WL` and `GTK_THEME`). Plus drvs.sh: deadPi, deadMon, devShell unchanged. It replaces a unit test on your
yes at Gate 1. Named `check.sh` until review finding 5 renamed it; earlier records below use the new name.

Picked: findings.sh plus drvs.sh, accepted in place of a unit test.

### Build runs (author's, 2026-12-04, on HEAD `7ef156d` plus the uncommitted fix)

- `bash docs/features/session-environment/findings.sh` before any fix: `FAIL F1` (`claude is /home/deadmade/.local/bin/claude`),
  `FAIL F2` (pam/environment names `XDG_RUNTIME_DIR` on deadPc, deadConvertible, deadT3; user manager `<unset>`),
  `FAIL F3` (no `NIXOS_OZONE_WL`/`GTK_THEME` in pam/environment on deadPc, deadConvertible); exit 1. Each FAIL is
  the stated bug.
- After Task 1: F1 PASS (`claude is an alias for /run/current-system/sw/bin/claude`), F2 and F3 FAIL. After Task 2:
  F1, F2 PASS (`DOCKER_HOST=unix:///run/user/<uid>/podman/podman.sock`), F3 FAIL. After Task 3: all PASS, exit 0.
- Suite, final tree (stash snapshot `186e848`): findings.sh exit 0; `alejandra --check modules/` 0; `deadnix --fail` on
  the five changed modules 0; `shellcheck findings.sh` 0 (after fixing SC2319/SC2016); `nix flake check --no-build` "all
  checks passed!"; `nix build` deadPc toplevel and `deadmade@deadPc` activationPackage ok. Built `/etc`:
  `environment.d/50-podman.conf` = `DOCKER_HOST=unix://${XDG_RUNTIME_DIR}/podman/podman.sock`; `set-environment`
  exports `DOCKER_HOST`, `GTK_THEME`, `NIXOS_OZONE_WL`; `pam/environment` holds `GTK_THEME` and `NIXOS_OZONE_WL`,
  no `DOCKER_HOST`. The built `hm-session-vars.sh` no longer sets either variable.
- drvs.sh vs baseline: changed deadPc, deadConvertible, deadT3, home@deadPc, home@deadConvertible (all expected);
  unchanged deadPi, deadMon, devShell, nixosModules, homeManagerModules, deployNodes, net0 hashes.

## Plan review

## Tasks

Task 1: base 7ef156da6846edf72a7bb10e4bb473a3d8f53828, untracked at start: docs/features/session-environment/flow.md; Files: docs/features/session-environment/findings.sh, modules/home-manager/core/aliases.nix, docs/decisions.md; files clean
Task 2: base 34b536f6ba8526cd4d36b0d619227b1479b84392, untracked at start: docs/features/session-environment/{flow.md,findings.sh}; Files: modules/nixos/virtualization/podman.nix; files clean
Task 3: base 5a946fe840c72c40d184c812c7be2dd2712d7a6b, untracked at start: docs/features/session-environment/{flow.md,findings.sh}; Files: modules/nixos/desktop/base.nix, modules/home-manager/core/homeConfig.nix, modules/home-manager/desktop/gtk.nix; files clean
Fix 1-10 (review picks, one change set): base 09a89b302383509dbd3173b6c0f031b5e12c967c, untracked at start: docs/audits/2026-12-04-review-session-environment.md, docs/features/session-environment/{check.sh,flow.md}; Files: docs/features/session-environment/check.sh → findings.sh, docs/features/session-environment/flow.md, docs/decisions.md, CLAUDE.md; files clean

## Rulings

- 2026-12-04, review: naming-pattern and naming-meaning ran as one agent — the diff adds about a dozen names, two agents
  would cost more than they find — the two kinds saw each other's findings. confirmed

## Parking lot

- `flake/modules/` (a check): fail `nix flake check` when any host's `/etc/pam/environment` holds a `$` other than PAM's `@{…}` rewrites, so a `$VAR` in `environment.sessionVariables` can't come back; it must fail on `7ef156d` (the `DOCKER_HOST` line) — from /learn. Follow-up.

## Deviations

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |
| F1: terminal `claude` runs the node wrapper | Task 1 | `modules/home-manager/core/aliases.nix:8`, `docs/decisions.md:136` | findings.sh F1 |
| F2: `DOCKER_HOST` out of pam_env, expanded for the user manager | Task 2 | `modules/nixos/virtualization/podman.nix:22-25` | findings.sh F2 |
| F3: `NIXOS_OZONE_WL`, `GTK_THEME` in the greetd session and user manager | Task 3 | `modules/nixos/desktop/base.nix:4-7`; removals in `modules/home-manager/core/homeConfig.nix`, `modules/home-manager/desktop/gtk.nix` | findings.sh F3 |

No code without a goal, no goal without code.

## Prove

Fresh agent (sonnet), scratch worktree of `186e848` with findings.sh copied in, 2026-12-04: with the fix, three PASS,
exit 0; with the six fixed files restored to `7ef156d`, three FAIL, exit 1, each the bug (F1
`claude is /home/deadmade/.local/bin/claude`; F2 pam/environment names `XDG_RUNTIME_DIR` on deadPc, deadConvertible,
deadT3, user manager `<unset>`; F3 both variables missing on deadPc, deadConvertible), no eval errors. Scratch worktree
removed. Not covered: a real activated session (eval/build proxies only).

## Review

Verdict: 1 to fix before merge, 9 worth doing (before fixes); all ten picked and fixed, fix check PASS on all ten.
Audit: [docs/audits/2026-12-04-review-session-environment.md](../../audits/2026-12-04-review-session-environment.md).
Fixed: `ok`/`f1` polarity renamed to `status`; check script renamed `findings.sh`, `pam`/`res` renamed
`pam_environment`/`report`, F2 fails on an empty pam eval; decisions.md gained `#session-environment`, the Desktop
entry names the second `GTK_THEME` copy, `#claude-code` says why `~/.local/bin` stays; CLAUDE.md points to both;
this file's regression-check host lists corrected; the re-login note is in `#session-environment` and goes in the
commit message.

## Learned

- Root cause note: [docs/solutions/session-variables-missing-or-literal.md](../../solutions/session-variables-missing-or-literal.md).
- The where-variables-go rule: `docs/decisions.md#session-environment` and its CLAUDE.md pointer (written as review fixes 2 and 6).
- Memory (outside the repo): the existing shell-tools note gained "the Bash tool's shell is zsh, so `PIPESTATUS` is empty".
- Parked: a flake check (Parking lot).

## Run verdict

Worked as a whole: yes; clean: yes (the user's, 2026-12-04).
