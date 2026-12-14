# JetBrains project flake: plan

<!-- glance -->
```
Plan: JetBrains project flake: plan · 4 tasks · ~400 lines · 18 files
 1  [1 Bare Rider on deadPc]  [3 The `dotnet` flake temp…]
 2  [2 The `jbopen` launcher ←1]
 3  [4 Documentation and the m… ←1,2,3]

#  does                                                          files  adds                            size
1  Installs Rider on deadPc with its plugins and without any .…  3      `docs/features/jetbrains-proj…  ~50
2  Adds a `jbopen <ide> [dir]` command that starts a JetBrains…  4      `modules/home-manager/coding/…  ~170
3  Adds a `nix flake init` template that gives a .NET project …  6      `templates.dotnet` flake outp…  ~120
4  Rewrites the Rider section of the decisions doc for the new…  5      `docs/features/jetbrains-proj…  ~60
```
<!-- /glance -->

## Design

Rider goes on deadPc without an SDK; its wrapper only appends a runtime-only .NET 10 muxer (`runtime_10_0`, no SDK inside) to Rider's PATH, so a
menu-started Rider has a `dotnet` host to resolve `global.json` `paths` with. A `jbopen <ide>` launcher in Home Manager starts any JetBrains IDE inside the
current folder's direnv shell and refuses when that IDE already runs or the shell did not load. A `dotnet` flake
template gives projects a pinned SDK, `DOTNET_ROOT`, fontconfig on `LD_LIBRARY_PATH` for native NuGet libraries, an
`.envrc`, a `.dotnet` link the shell keeps current, and `global.json` `paths`, so Rider started from the menu still
builds and tests and a missing link is an error rather than a silent fallback.

### Wiring map

| kind | where | what | req |
| --- | --- | --- | --- |
| module touched | `modules/home-manager/coding/rider.nix:24` | the `symlinkJoin` wrapper drops `DOTNET_ROOT` and the SDK 8+9+10; it keeps only `--suffix PATH` with `runtime_10_0`'s `share/dotnet`; plugins stay | R1, R7 |
| call site | `hosts/deadPc/home.nix:27` | import `coding.rider` and the new launcher module next to `coding.direnv` | R1, R2 |
| new file | `modules/home-manager/coding/jetbrains-launcher.nix` | `jbopen <ide> [dir]`: checks `.envrc`, the IDE's running instance and the shell load, then runs the IDE under `direnv exec`, detached | R2, R3, R4, R8 |
| entry point | `flake/modules/exports.nix:3` | add the `templates` output (`dotnet`) | R6 |
| new file | `templates/dotnet/flake.nix` | dev shell with one pinned SDK, `DOTNET_ROOT`, fontconfig on `LD_LIBRARY_PATH`; shell hook keeps `.dotnet` pointing at the SDK | R5, R6, R7 |
| new file | `templates/dotnet/global.json` | `"paths": [".dotnet"]` with an `errorMessage` | R7 |
| new file | `templates/dotnet/.envrc` | `use flake` | R6 |
| new file | `templates/dotnet/.gitignore` | `.direnv/`, `.dotnet`, `bin/`, `obj/`, `*.user` | R6 |
| module touched | `docs/decisions.md:188` | rewrite `#rider`: launcher, template, no global SDK, `~/.dotnet`, menu-start limit, spike findings | R9 |
| module touched | `docs/architecture.md:10` | the `exports.nix` line also names the `templates` output | R9 |
| must not change | `modules/nixos/core/packages.nix:9` | `programs.nix-ld.enable` and its default library list | |
| must not change | `hosts/deadT3/config.nix:68` | deadT3's own nix-ld library list | |
| must not change | `overlays/default.nix:33` | the `unstable` import's `permittedInsecurePackages` for the pinned Rider | |
| must not change | `flake/modules/per-system.nix:45` | this repo's own `devShells.default` | |
| must not change | `modules/home-manager/coding/direnv.nix:3` | direnv + nix-direnv, which the launcher runs through | |

### Flow

```flow
you     @1,1  You                            {stage 1}
launch  @2,1  jbopen rider | launcher        {key, new, stage 1}
shell   @3,1  Project shell | direnv, flake  {stage 1}
ide     @4,1  Rider | runtime muxer on PATH      {key, stage 1}
sdk     @5,1  Project SDK | .dotnet link     {db, new, stage 1}
menu    @2,2  App menu                       {stage 2}
you -> launch: in project folder             {hot, stage 1}
launch -> shell: direnv exec                 {hot, new, stage 1}
shell -> ide: env, PATH, DOTNET_ROOT         {hot, stage 1}
ide -> sdk: build, run, debug, test          {hot, stage 1}
you -> menu: opens Rider                     {stage 2}
menu -> ide: global.json paths               {new, stage 2}
stage 1: The launcher starts the IDE inside the project's shell, so everything comes from the flake.
stage 2: Rider opened from the menu finds the SDK through the link: build and test only.
```

### Files

```files
~ modules/home-manager/coding/rider.nix  Rider with plugins, no SDK in its wrapper
    ~ rider  the wrapper keeps only a PATH suffix to the .NET 10 runtime muxer
    - dotnet  the combined SDK 8+9+10
+ modules/home-manager/coding/jetbrains-launcher.nix  the jbopen launcher
~ hosts/deadPc/home.nix  imports rider and the launcher
~ flake/modules/exports.nix  exports templates.dotnet
+ templates/dotnet/flake.nix  pinned SDK dev shell, keeps .dotnet current
+ templates/dotnet/global.json  SDK search path for menu-started Rider
+ templates/dotnet/.envrc  loads the flake
+ templates/dotnet/.gitignore  ignores .direnv, .dotnet, bin, obj, *.user
~ docs/decisions.md  the Rider section
~ docs/architecture.md  names the templates output
~ GLOSSARY.md  terms IDE launcher and SDK link
~ CLAUDE.md  points Rider readers at #rider
+ docs/features/jetbrains-project-flake/check.sh  deadPc wiring checks
+ docs/features/jetbrains-project-flake/jbopen-test.sh  launcher tests against a stub IDE
+ docs/features/jetbrains-project-flake/template-test.sh  template and runtime-muxer tests
+ docs/features/jetbrains-project-flake/manual-checks.md  the Rider GUI checklist
hosts/deadPc/home.nix uses modules/home-manager/coding/jetbrains-launcher.nix
```

### Seams

- Project environment (SDK, tools, env vars, native libraries): resolved in the project's flake dev shell and `.envrc`; never seen by `rider.nix` or `jbopen`, which only runs `direnv exec`.
- One-instance policy: resolved in `jbopen`; never seen by `rider.nix` or the template.

### Decisions

- **D1** Which hosts get Rider and the launcher → deadPc only, the one host with the `nix-jetbrains-plugins` input; deadConvertible stays without Rider.
- **D2** Launcher name and shape → `jbopen <ide> [dir]`, `dir` defaulting to the current folder; it starts the checked IDE binary under `direnv exec <dir>` with `setsid`, output appended to `${XDG_STATE_HOME:-~/.local/state}/jbopen/<ide>.log` (G3). Reopened by F3: `jb` is the ReSharper Command Line Tools' command and nixpkgs jsonnet-bundler's.
- **D3** How `jbopen` detects a running IDE → read `dataDirectoryName` from the IDE package's `product-info.json`; the IDE runs when `${XDG_CACHE_HOME:-~/.cache}/JetBrains/<dataDirectoryName>/.port` is a listening Unix socket (`ss -xlnH`), the socket a second launch would hand off to. Catches menu starts, older generations and reused PIDs; a stale socket file is not listening (G1, measured). Replaces the `.lock` PID check (F6 fix failed: the cmdline shows the start path, not the install folder).
- **D4** Template flake shape → one `nixpkgs` input (`nixos-unstable`), `lib.genAttrs` over systems, one SDK (`dotnetCorePackages.sdk_10_0`), `DOTNET_ROOT` set to it in the shell; no `combinePackages`, flake-utils or flake-parts.
- **D5** How the SDK link is kept → the shell hook runs `ln -sfn "$DOTNET_ROOT" .dotnet`; direnv runs it in the `.envrc` folder (measured by two reviewers), so no root search (F11); nix-direnv's profile keeps the target alive.
- **D6** The template's `global.json` → `version` 10.0.100, `rollForward` `latestFeature`, `paths` `[".dotnet"]`, and an `errorMessage` telling the user to load the dev shell once; no `$host$`, which silently fell back to Rider's SDK (F2, measured).
- **D7** How native NuGet libraries reach the app → the template's dev shell sets `LD_LIBRARY_PATH` to fontconfig's lib folder; no global nix-ld module. Reopened by F1: Nix-built `dotnet` and apphosts use the store loader, which ignores nix-ld (measured); Grpc.Tools' `protoc` already runs on the default nix-ld list.
- **D8** Where the template is exported → `templates.dotnet` in the outputs `flake/modules/exports.nix` builds.
- **D9** Rider's SDK auto-download → documented as a one-time manual switch-off in `docs/decisions.md` `#rider`; not managed by Nix.
- **D10** Where the reasoning lives → `docs/decisions.md` `#rider` plus the glossary terms IDE launcher and SDK link (renamed from Launcher, F10: Noctalia's app launcher); no ADR.
- **D11** Blocked or broken `.envrc`, missing IDE → `jbopen` first runs a foreground probe `direnv exec <dir>` that fails when direnv fails or when nix-direnv fell back (`NIX_DIRENV_DID_FALLBACK` set, F5), and fails with "not found" for an IDE command not on PATH; only then it starts the IDE detached.
- **D12** The SDK already in `~/.dotnet` (F4, measured 11.0.100) → `#rider` and the manual checklist say to delete `~/.dotnet` and switch off auto-download first; nothing in the plan deletes it.
- **D13** Which binary `jbopen` starts (F7) → the absolute path it checked, not the name resolved again on the project's PATH.
- **D14** `jbopen`'s own tools (F12) → `direnv` is `config.programs.direnv.package`; tools are called by absolute store path so none lands on the IDE's PATH.
- **D15** Smaller first slice without R7, no `[dir]`, no glossary terms or checklist (F13) → skipped; it reverses D2, D10 and the A + B pick.
- **D16** What `dotnet` a menu-started Rider starts from (G2) → `rider.nix`'s wrapper appends `${upkgs.dotnetCorePackages.runtime_10_0}/share/dotnet` to Rider's PATH with `--suffix`, so a project shell's `dotnet` still wins under `jbopen`. Not Rider's bundled `ReSharperHost/linux-x64/dotnet`: that is a full SDK 10.0.404 (H1, measured), which would put an SDK on Rider's PATH and let it build where no project SDK applies. The runtime muxer has no `sdk/` (measured: outside a project it finds no SDK, exit 155; with `paths` it builds net8 through `.dotnet`; with the link missing it prints the `errorMessage`, exit 155; run fails with exit 150, the documented limit). Whether Rider's GUI detection then follows `paths` is expected (spike: the muxer does) and confirmed by the manual check.
- **D17** Where `jbopen` finds `product-info.json` once Rider has an outer wrapper → `$install/product-info.json`, else the single `$install/*/product-info.json` (the outer `bin/rider` is a real script, so `realpath` stops at `<out>/bin`).
- **D18** Rider and the project's fontconfig (H2) → under `jbopen` Rider's JVM inherits the template's `LD_LIBRARY_PATH`, so JBR's font libraries load the project's `libfontconfig.so.1` (measured: Rider's wrapper sets no fontconfig; JBR's `libfontmanager.so` needs it). A project locked to a much newer nixpkgs than the system may break Rider's start or fonts across a glibc bump (inferred). Documented in `#rider` with the fix (update the system or relock), plus a manual check with a newer-locked project; not engineered around.

## Global Constraints

- Project environment (SDK, tools, env vars, native libraries): resolved in the project's flake dev shell and `.envrc`; never seen by `rider.nix` or `jbopen`, which only runs `direnv exec`.
- One-instance policy: resolved in `jbopen`; never seen by `rider.nix` or the template.
- One implementation gets no interface; one caller gets no helper; no option nobody sets.
- Stack: Nix modules and bash scripts; no stack pack in `stack-packs.md` matches, none is named.
- Build in a git worktree off `main`; run `direnv allow` in it once before the first commit (CLAUDE.md: otherwise commits fail on the missing `.pre-commit-config.yaml`). The main checkout carries unrelated uncommitted work (including `docs/decisions.md`, `CLAUDE.md`, `GLOSSARY.md`); never stage it.
- `git add` every new file before any `nix eval` or `nix build`: untracked files are invisible to flake evaluation.
- `docs/features/refactor-nix-configuration/drvs.sh`, compared before and after each task: the host lines for deadConvertible, deadPi, deadMon and deadT3 never change; the deadPc line changes in Tasks 1 and 2; the `homeManagerModules` line gains exactly `coding.jetbrains-launcher` in Task 2; nothing else changes.
- Values from the spec and decisions, verbatim: `jbopen <ide> [dir]`; SDK `dotnetCorePackages.sdk_10_0`; `global.json` `{"sdk": {"version": "10.0.100", "rollForward": "latestFeature", "paths": [".dotnet"], "errorMessage": "No .NET SDK in .dotnet. Load this project's dev shell once (direnv allow, or jbopen rider) to create the link."}}`; `LD_LIBRARY_PATH` = `lib.makeLibraryPath [pkgs.fontconfig]`; template name `dotnet`.
- No restating comments; durable why goes to `docs/decisions.md`. No private data in scripts, docs or commits. Commit messages are Conventional Commits, one sentence, no co-author lines.
- deadPc runs nix-mineral: the user applies the result with `nixos-rebuild boot` and a reboot, not `nos`. No task switches the running system or touches `~/.dotnet`.

## Test seams

- `docs/features/jetbrains-project-flake/check.sh` (PASS/FAIL lines from `nix eval` on deadPc's config): catches wiring (Rider present, its wrapper free of `DOTNET_ROOT` and any SDK but carrying the runtime-muxer PATH suffix to a folder with `dotnet` and no `sdk/`, no dotnet in package lists, `jbopen` installed); misses everything at run time.
- `docs/features/jetbrains-project-flake/jbopen-test.sh` (runs the built `jbopen` against a stub IDE with isolated `HOME`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME`, `XDG_DATA_HOME` and `XDG_STATE_HOME`, the real nix-direnv lib linked in): catches launcher behaviour (environment reaches the IDE, detached start and its log, every refusal, a listening versus a stale `.port` socket, other IDE names); misses how the real Rider uses that environment.
- `docs/features/jetbrains-project-flake/template-test.sh` (`nix flake init` from this flake into a temp folder, then `direnv exec`, and the runtime muxer with no `dotnet` on PATH): catches the template's files, `DOTNET_ROOT`, the SDK link, `paths` resolution and its error, Grpc.Tools' `protoc` and SkiaSharp loading; misses Rider's own toolset detection.
- Manual, in the Rider GUI after the user reboots into the new generation (Task 4's checklist): run and debug through `jbopen`, a second `jbopen` while a menu-started Rider runs, build and test from a menu-started Rider and its `errorMessage` without the link, Grpc.Tools from a `jbopen` session, fonts in the IDE (also with a project locked to a newer nixpkgs). Catches what the scripts cannot; not automated.

## Review Focus

- A stale `.port` socket left by a crash: `jbopen` must start the IDE, not refuse (Task 2 test `stale socket starts`).
- An IDE started some other way (app menu, an older generation): `jbopen` must refuse, since it only asks whether the socket listens (Task 2 test `running refuses`, a listener with no relation to `jbopen`).
- A flake whose dev shell fails to evaluate after it loaded once: nix-direnv falls back with exit 0, and `jbopen` must refuse (Task 2 test `broken flake refuses`).
- A fresh clone where the shell never loaded: a menu-started Rider must get the `errorMessage`, not another SDK (Task 3 test `missing link errors`).
- No SDK on Rider's PATH: the wrapper's suffix must be the runtime-only muxer, never Rider's bundled SDK folder (Task 1 checks `runtime muxer holds no SDK` and `carries no SDK`; manual items 7, 8).
- A project shell that has its own `rider` on PATH: `jbopen` must start the binary it checked (Task 2 test `checked binary starts`).

---

### Task 1: Bare Rider on deadPc

**Does:** Installs Rider on deadPc with its plugins and without any .NET SDK, with only a runtime-only .NET 10 muxer at the end of Rider's PATH.
**Delivers:** R1, R7
**Depends on:** none
**Adds:** `docs/features/jetbrains-project-flake/check.sh`
**Size:** ~50

**Files:**
- Modify: `modules/home-manager/coding/rider.nix`
- Modify: `hosts/deadPc/home.nix`
- Create: `docs/features/jetbrains-project-flake/check.sh`

```files
~ modules/home-manager/coding/rider.nix  Rider with plugins, no SDK in its wrapper
    ~ rider  the wrapper keeps only a PATH suffix to the .NET 10 runtime muxer
    - dotnet  the combined SDK 8+9+10
```

**Interfaces:**
- Produces: `check.sh <repo>` prints `PASS|FAIL <name>` lines and exits 1 on any FAIL.

- [ ] **Step 1: Record the baseline.** In the worktree: `direnv allow`, then `bash docs/features/refactor-nix-configuration/drvs.sh . > <scratchpad>/drvs-before.txt`.
- [ ] **Step 2: Write `check.sh`** in the form of `docs/features/deadpi-hardening/check.sh` (`nix eval --raw .#nixosConfigurations.deadPc --apply 'h: let c = h.config; … in <expr>'` for every line, so all lines share one form), with `hm = c.home-manager.users.deadmade` and `nameOf = p: (builtins.parseDrvName p.name).name`:
  - `R1 rider installed on deadPc`: some `hm.home.packages` element's `nameOf` starts with `rider`.
  - `R1 rider wrapper carries no SDK`: the Rider element's outer wrapper text (`builtins.readFile "${p}/bin/rider"`, where the old `wrapProgram` wrote; an import-from-derivation read, so the eval may need `--impure`) contains neither `DOTNET_ROOT` nor `dotnet-wrapped-combined` nor `dotnet-sdk` nor `ReSharperHost`.
  - `R7 rider wrapper appends the runtime muxer`: the same text contains `${h.pkgs.unstable.dotnetCorePackages.runtime_10_0}/share/dotnet` in a `PATH` suffix. `h.pkgs` is needed because `config` has no `pkgs` (`c._module` is missing, measured); `h.pkgs.unstable…` evaluates to the store path (measured).
  - `R1 runtime muxer holds no SDK`: `builtins.readDir` of that folder (import-from-derivation) has a `dotnet` entry and no `sdk` entry.
  - `R1 no dotnet in deadPc package lists`: no element of `hm.home.packages` or `c.environment.systemPackages` has a `nameOf` containing `dotnet`.
- [ ] **Step 3: Prove the lines bite:** run `check.sh` now; `rider installed` fails (not imported yet). With `--impure --expr` over `(nixosConfigurations.deadPc.extendModules { modules = [{ home-manager.users.deadmade.imports = [<the current rider.nix>]; }]; }).config` (CLAUDE.md, host-config check), see `rider wrapper carries no SDK` fail on the old wrapper.
- [ ] **Step 4: Change `rider.nix`:** delete `dotnet`; keep the `symlinkJoin` `rider` (renamed `rider-${upkgs.rider.version}` so it no longer says `with-dotnet`) with one `wrapProgram $out/bin/rider --suffix PATH : ${upkgs.dotnetCorePackages.runtime_10_0}/share/dotnet`. Keep the plugins, `meta.mainProgram` and `.ideavimrc`.
- [ ] **Step 5: Import** `outputs.homeManagerModules.coding.rider` in `hosts/deadPc/home.nix` after `coding.direnv`.
- [ ] **Step 6: Run `check.sh`:** all PASS. `drvs.sh` against the baseline: only the deadPc line differs.
- [ ] **Step 7: Build deadPc** without switching: `nix build --no-link .#nixosConfigurations.deadPc.config.system.build.toplevel`. Expected: success.
- [ ] **Step 8: Commit** `git add -- modules/home-manager/coding/rider.nix hosts/deadPc/home.nix docs/features/jetbrains-project-flake/check.sh` and `git commit -m "feat(rider): install Rider on deadPc with only a .NET runtime muxer on its PATH"`.

### Task 2: The `jbopen` launcher

**Does:** Adds a `jbopen <ide> [dir]` command that starts a JetBrains IDE inside the folder's direnv shell, detached, and refuses when it cannot do that safely.
**Delivers:** R2, R3, R4, R8
**Depends on:** Task 1
**Adds:** `modules/home-manager/coding/jetbrains-launcher.nix` (the `jbopen` package), `docs/features/jetbrains-project-flake/jbopen-test.sh`
**Size:** ~170

**Files:**
- Create: `modules/home-manager/coding/jetbrains-launcher.nix`
- Modify: `hosts/deadPc/home.nix`
- Create: `docs/features/jetbrains-project-flake/jbopen-test.sh`
- Modify: `docs/features/jetbrains-project-flake/check.sh`

```files
+ modules/home-manager/coding/jetbrains-launcher.nix  the jbopen launcher
    + jbopen  writeShellScriptBin with every tool called by store path
```

**Interfaces:**
- Consumes: `check.sh` from Task 1.
- Produces: `jbopen <ide> [dir]` on deadPc's PATH. Exit 0 after the IDE was started; exit 1 with a message on stderr for every refusal; exit 2 with `usage: jbopen <ide> [dir]` for a missing `ide`. Registry name `outputs.homeManagerModules.coding.jetbrains-launcher`.

- [ ] **Step 1: Write `jbopen-test.sh`.** Before isolating anything, it builds `jbopen` with `nix build --no-link --print-out-paths --impure --expr` over `(builtins.getFlake (toString ./.)).nixosConfigurations.deadPc.config.home-manager.users.deadmade.home.packages`, picking the element named `jbopen`, and resolves this repo's locked nixpkgs-unstable store path (`…inputs.nixpkgs-unstable.outPath`). Each case runs in a fresh short temp root (`mktemp -d /tmp/jbo.XXXX`: a Unix socket path must stay under 108 bytes) with `HOME`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME`, `XDG_DATA_HOME` and `XDG_STATE_HOME` inside it; `$XDG_CONFIG_HOME/direnv/lib/hm-nix-direnv.sh` links to the real `~/.config/direnv/lib/hm-nix-direnv.sh`, so `use flake` is nix-direnv. Each case prints `PASS|FAIL <case>`. The stub IDE is `<root>/ide/fake/bin/fakeide` (bash: writes `$PWD`, `$JBTEST`, `$1`, `$0`, `$PATH` and `ps -o sid= $$` to `<root>/out`, echoes `stub-started` to stdout before writing `out`, then exits) with `<root>/ide/fake/product-info.json` `{"dataDirectoryName": "Fake2026.2"}`, linked onto `PATH` as `<root>/bin/fakeide`. The project `<root>/proj` has `.envrc` `export JBTEST=loaded`, allowed with `direnv allow`. The test waits up to 10 s for `<root>/out`.
  - `starts in shell`: `jbopen fakeide <root>/proj` exits 0; `out` has `$PWD` = proj, `JBTEST=loaded`, `$1` = proj; the stub's session id differs from the test's; `$PATH` holds no `jq`, `iproute2`, `util-linux` or `coreutils` store path that the caller's `PATH` lacked; `$XDG_STATE_HOME/jbopen/fakeide.log` contains `stub-started`.
  - `defaults to cwd`: from `cd <root>/proj`, `jbopen fakeide` gives the same `out`.
  - `relative dir` and `dir with spaces`: `jbopen fakeide ./proj/` from `<root>`, and a project `<root>/my proj`; `$1` is the absolute path without a trailing slash.
  - `checked binary starts`: the project's `.envrc` also has `PATH_add bin` with its own `bin/fakeide`; `out`'s `$0` resolves to `<root>/ide/fake/bin/fakeide`.
  - `running refuses`: a listener unrelated to `jbopen` (`socat UNIX-LISTEN:$XDG_CACHE_HOME/JetBrains/Fake2026.2/.port,fork OPEN:/dev/null &`, standing in for an IDE started from the menu); `jbopen fakeide proj` exits 1, stderr contains `already running`, no `out`; kill the listener afterwards.
  - `stale socket starts`: start the same `socat` listener, stop it with `kill -9` (a plain `kill` makes socat delete the socket file, measured), and fail the case unless `test -S` still finds `.port` and `ss -xlnH` does not list it; then `jbopen fakeide proj` exits 0 and `out` appears.
  - `no envrc refuses`: a folder without `.envrc`; exit 1, stderr contains `no .envrc`, no `out`.
  - `blocked envrc refuses`: an `.envrc` never allowed; exit 1, stderr contains `is blocked`, no `out`.
  - `broken flake refuses`: a project whose `.envrc` is `use flake` on a flake with one input, `nixpkgs.url = "path:<locked nixpkgs-unstable store path>"`, and `devShells.x86_64-linux.default = pkgs.mkShell {}`; `git init && git add -A`; load it once and assert `direnv exec . sh -c 'test -z "${NIX_DIRENV_DID_FALLBACK-}"'` exits 0; then make `devShells` throw; `jbopen fakeide` exits 1, stderr contains `did not load`, no `out`.
  - `ide not found`: `jbopen clion-not-here proj`; exit 1, stderr contains `clion-not-here` and `not found`.
  - `usage`: `jbopen` with no arguments exits 2 and prints `usage: jbopen <ide> [dir]`.
- [ ] **Step 2: Add to `check.sh`:** `R2 jbopen installed on deadPc` (an `hm.home.packages` element named `jbopen`).
- [ ] **Step 3: Run both** and see them fail (no `jbopen`).
- [ ] **Step 4: Write `jetbrains-launcher.nix`:** `{config, pkgs, lib, ...}:`, `home.packages = [jbopen]`, `jbopen = pkgs.writeShellScriptBin "jbopen" …` with `set -euo pipefail` and every tool by store path (`${pkgs.coreutils}/bin/…`, `${pkgs.jq}/bin/jq`, `${pkgs.iproute2}/bin/ss`, `${pkgs.util-linux}/bin/setsid`, `${pkgs.runtimeShell}`; direnv is `lib.getExe config.programs.direnv.package`), so nothing is added to the PATH the IDE inherits. Shell `${…}` expansions inside the Nix `''…''` string are written `''${…}`. In order:
  1. usage check (exit 2);
  2. `dir` = `realpath -- "${2:-$PWD}"`;
  3. `exe` = `type -P -- "$ide"` (handled with `||`, so `set -e` cannot exit silently) resolved with `realpath`, or `jbopen: <ide> not found`;
  4. `<dir>/.envrc` must exist, or `jbopen: no .envrc in <dir>`;
  5. `install` = `dirname "$(dirname "$exe")"`; `info` = `$install/product-info.json`, else the single match of `$install/*/product-info.json` (D17); none: `jbopen: <ide> is not a JetBrains IDE (no product-info.json)`;
  6. `port` = `${XDG_CACHE_HOME:-$HOME/.cache}/JetBrains/<dataDirectoryName>/.port`; if `ss -xlnH` lists it as listening, refuse with `jbopen: <ide> is already running; close it first`;
  7. foreground probe `direnv exec "$dir" ${pkgs.runtimeShell} -c 'test -z "${NIX_DIRENV_DID_FALLBACK-}"'`; on failure `jbopen: the dev shell in <dir> did not load` (direnv's own message passes through above it);
  8. `log` = `${XDG_STATE_HOME:-$HOME/.local/state}/jbopen/<ide>.log` (folder created); `cd "$dir"` and `setsid -f direnv exec "$dir" "$exe" "$dir" >>"$log" 2>&1 </dev/null`; print `jbopen: started <ide> in <dir> (log: <log>)`.
  Messages go to stderr.
- [ ] **Step 5: Import** `outputs.homeManagerModules.coding.jetbrains-launcher` in `hosts/deadPc/home.nix` after `coding.rider`; `git add` the new files.
- [ ] **Step 6: Run `jbopen-test.sh` and `check.sh`:** all PASS. `drvs.sh` against the baseline: the deadPc line and the `homeManagerModules` line (gains `coding.jetbrains-launcher`) differ, nothing else.
- [ ] **Step 7: Check against the real Rider package** without starting it: for the Rider in deadPc's `home.packages` (Task 1's wrapped one), steps 3 and 5 of the script find exactly one `product-info.json` with `dataDirectoryName` `Rider2026.2` (the outer `bin/rider` is a real script, so the `*/product-info.json` fallback is the one taken).
- [ ] **Step 8: Commit** `git add -- modules/home-manager/coding/jetbrains-launcher.nix hosts/deadPc/home.nix docs/features/jetbrains-project-flake/jbopen-test.sh docs/features/jetbrains-project-flake/check.sh` and `git commit -m "feat(jetbrains): add jbopen, which opens an IDE inside a project's direnv shell"`.

### Task 3: The `dotnet` flake template

**Does:** Adds a `nix flake init` template that gives a .NET project a pinned SDK, the native library path NuGet packages need, an `.envrc`, a maintained `.dotnet` SDK link and a `global.json` that menu-started Rider can follow.
**Delivers:** R5, R6, R7
**Depends on:** none
**Adds:** `templates.dotnet` flake output; `templates/dotnet/{flake.nix,global.json,.envrc,.gitignore}`; `docs/features/jetbrains-project-flake/template-test.sh`
**Size:** ~120

**Files:**
- Modify: `flake/modules/exports.nix`
- Create: `templates/dotnet/flake.nix`
- Create: `templates/dotnet/global.json`
- Create: `templates/dotnet/.envrc`
- Create: `templates/dotnet/.gitignore`
- Create: `docs/features/jetbrains-project-flake/template-test.sh`

```files
~ flake/modules/exports.nix  exports templates.dotnet
    ~ projectOutputs  gains templates
+ templates/dotnet/flake.nix  dev shell with one SDK, DOTNET_ROOT, LD_LIBRARY_PATH, keeps .dotnet
```

**Interfaces:**
- Produces: `templates.dotnet = { path = ../../templates/dotnet; description = "…"; }` in `projectOutputs`; usable as `nix flake init -t <this flake>#dotnet`.

- [ ] **Step 1: Write `template-test.sh`** (`PASS|FAIL` lines). First, with the user's own `HOME` (so the repo flake's trusted `nixConfig` raises no y/N prompt) and `</dev/null`: `nix flake init -t "$repo#dotnet"` into `<root>/proj` (the git ref, so an untracked template file fails here as it would for the user), build `<runtime>` with `nix build --no-link --print-out-paths --impure --expr` over `(builtins.getFlake (toString ./.)).nixosConfigurations.deadPc.pkgs.unstable.dotnetCorePackages.runtime_10_0`, and read this repo's locked nixpkgs-unstable revision from `flake.lock`. Then isolate `HOME`, `XDG_DATA_HOME`, `XDG_CONFIG_HOME` (real nix-direnv lib linked in, as in Task 2) and `NUGET_PACKAGES` inside `<root>`. In `<root>/proj`: `nix flake lock --override-input nixpkgs github:NixOS/nixpkgs/<that rev>` (so a nixpkgs change outside this repo cannot fail the test), `git init`, `git add -A`, `direnv allow`. `<muxer>` is `<runtime>/share/dotnet/dotnet`, the one Rider's wrapper appends, run under `env -i PATH=/run/current-system/sw/bin HOME=… NUGET_PACKAGES=…`.
  - `files`: `flake.nix`, `.envrc`, `global.json`, `.gitignore` exist; `.gitignore` lists `.direnv/`, `.dotnet`, `bin/`, `obj/` and `*.user`; `jq -c .sdk.paths` is `[".dotnet"]` and `.sdk.errorMessage` is non-empty.
  - `sdk version`: `direnv exec <root>/proj dotnet --version` starts with `10.0.`.
  - `dotnet root`: `direnv exec <root>/proj printenv DOTNET_ROOT` is a `/nix/store/…/share/dotnet` path with an `sdk/` folder.
  - `native library path`: `direnv exec <root>/proj printenv LD_LIBRARY_PATH` contains fontconfig's `lib` folder.
  - `link`: after that load, `<root>/proj/.dotnet` is a symlink whose `realpath` equals `realpath` of `DOTNET_ROOT`.
  - `runtime muxer builds and tests`: in `<root>/proj` create a console project and an xunit project from the shell (`direnv exec … dotnet new console -o App`, `dotnet new xunit -o Tests`, `dotnet new sln`, `dotnet sln add …`); every path `<muxer> --list-sdks` prints is `<root>/proj/.dotnet/sdk` (the muxer prints the link path, measured), and `<muxer> build` and `<muxer> test` exit 0.
  - `missing link errors`: remove `.dotnet`; `<muxer> build` exits non-zero and prints the `errorMessage` text.
  - `skia loads`: from the shell, add SkiaSharp and SkiaSharp.NativeAssets.Linux to a console app that creates an `SKTypeface.Default` and prints its family name; `direnv exec <root>/proj dotnet run --project Skia` exits 0 and prints a family name.
  - `grpc builds`: from the shell, a console app with Grpc.Tools and Google.Protobuf and one `<Protobuf Include="hello.proto" />` message; `dotnet build` exits 0 and `obj/` holds the generated `Hello.cs`.
- [ ] **Step 2: Run it** and see `nix flake init` fail (no template).
- [ ] **Step 3: Write the template.** `flake.nix`: input `nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable"`; `outputs = {nixpkgs, ...}: let lib = nixpkgs.lib; systems = ["x86_64-linux" "aarch64-linux"]; in { devShells = lib.genAttrs systems (system: let pkgs = nixpkgs.legacyPackages.${system}; sdk = pkgs.dotnetCorePackages.sdk_10_0; in { default = pkgs.mkShell { packages = [sdk]; DOTNET_ROOT = "${sdk}/share/dotnet"; LD_LIBRARY_PATH = lib.makeLibraryPath [pkgs.fontconfig]; shellHook = ''ln -sfn "$DOTNET_ROOT" .dotnet''; }; }); }`. `.envrc`: `use flake`. `global.json` exactly as in Global Constraints. `.gitignore`: `.direnv/`, `.dotnet`, `bin/`, `obj/`, `*.user`.
- [ ] **Step 4: Export:** in `flake/modules/exports.nix`, add `templates.dotnet = { path = ../../templates/dotnet; description = "A .NET dev shell with a pinned SDK, an .envrc and the SDK link Rider follows"; };` to `projectOutputs`. `git add` the new files.
- [ ] **Step 5: Run `template-test.sh`:** all PASS. `nix flake check` passes (informational warnings expected). `drvs.sh` against the previous task's output: unchanged.
- [ ] **Step 6: Commit** `git add -- flake/modules/exports.nix templates/dotnet docs/features/jetbrains-project-flake/template-test.sh` and `git commit -m "feat(templates): add a dotnet flake template with an SDK link for Rider"`.

### Task 4: Documentation and the manual Rider checklist

**Does:** Rewrites the Rider section of the decisions doc for the new setup, adds the two glossary terms, and gives the user a short checklist for what only the Rider GUI can show.
**Delivers:** R9
**Depends on:** Task 1, Task 2, Task 3
**Adds:** `docs/features/jetbrains-project-flake/manual-checks.md`
**Size:** ~60

**Files:**
- Modify: `docs/decisions.md`
- Modify: `GLOSSARY.md`
- Modify: `CLAUDE.md`
- Modify: `docs/architecture.md`
- Create: `docs/features/jetbrains-project-flake/manual-checks.md`

**Interfaces:**
- Consumes: the `jbopen` messages from Task 2, the template from Task 3, `check.sh`, `jbopen-test.sh`, `template-test.sh`.

- [ ] **Step 1: Rewrite `## Rider` in `docs/decisions.md`** (files line: `rider.nix`, `jetbrains-launcher.nix`, `templates/dotnet`, `overlays/default.nix` (`unstable-packages`), input `nix-jetbrains-plugins`). Say:
  - no global SDK, each project brings one; delete `~/.dotnet` (Rider's auto-download target, found by Rider's detection) and switch off "Automatically download .NET SDK" once;
  - Rider's wrapper appends only `runtime_10_0`'s muxer to Rider's PATH, so a menu-started Rider has a host for `global.json` `paths` but no SDK; Rider's bundled `ReSharperHost/linux-x64/dotnet` is a full SDK 10.0.404 and is deliberately not on PATH; under `jbopen` the project's `dotnet` comes first;
  - start a project with `jbopen rider`, which logs to `~/.local/state/jbopen/`; why a second project is refused (one environment per process, a second launch hands over only the path through the `.port` socket) and that `jbopen` asks whether that socket listens, so a stale socket after a crash does not block;
  - the template: `DOTNET_ROOT` (nixpkgs doesn't set it, Rider needs it), fontconfig on `LD_LIBRARY_PATH` (Nix-built `dotnet` and apphosts ignore nix-ld; Grpc.Tools' `protoc` runs on the default nix-ld list; under `jbopen` the IDE inherits that path too, so Rider's own font libraries load the project's fontconfig: a project locked to a much newer nixpkgs than the system can break Rider's start or fonts after a glibc bump; update the system or relock the project), `.dotnet` + `global.json` `paths` with `errorMessage` and no `$host$`; in an existing repo, `git add flake.nix` before `direnv allow`, then `git add flake.lock` once it exists;
  - menu-started Rider is expected to build and test (the muxer does with `paths`, measured; the GUI is the manual check) but cannot run or debug net8/net9 apps, add NuGet packages or load native NuGet libraries, because the SDK sets `DOTNET_ROOT_X64` to the muxer's own root (measured in this run's spike);
  - Rider's own backend runs on that same bundled SDK 10.0.404 link (nixpkgs' `sdk_10_0`), and `DOTNET_ROOT` does not change it;
  - keep the `permittedInsecurePackages` paragraph and the plugin paragraph, but replace its last sentence ("Native NuGet binaries … need `programs.nix-ld`") with the template's `LD_LIBRARY_PATH` reason above.
- [ ] **Step 2: Add the glossary terms** to `GLOSSARY.md` after **Target**:
  - `- **IDE launcher:** \`jbopen <ide> [dir]\` from Home Manager on deadPc. Starts a JetBrains IDE (\`rider\`, \`idea\`, …) inside the folder's direnv shell, detached; refuses when that IDE already runs or the shell did not load. Not Noctalia's app launcher.`
  - `- **SDK link:** the \`.dotnet\` symlink in a project root, kept by the project's dev shell, pointing at the shell's .NET SDK. Found by \`global.json\` \`paths\`, so a menu-started Rider builds with the project's SDK.`
- [ ] **Step 3: Update `CLAUDE.md`:** in **Read before editing**, extend the rider line to `rider / jetbrains plugins / jbopen / dotnet template / dotnet SDK → #rider`; under Commands add one line: `nix flake init -t <this flake>#dotnet` starts a .NET project for Rider (`#rider`).
- [ ] **Step 4: Write `manual-checks.md`:** after `nixos-rebuild boot` and a reboot: (1) delete `~/.dotnet`, start Rider from the app menu once and switch off the SDK auto-download; (2) `dotnet` outside a project: not found; (3) in a template project, `jbopen rider`: build, run, debug with a breakpoint, test, NuGet restore, a terminal showing the project's `DOTNET_ROOT`, and the IDE's own fonts render normally; (4) a second `jbopen rider` elsewhere: refused; (5) with Rider started from the app menu, `jbopen rider` in a project: refused; (6) a SkiaSharp console app run through `jbopen rider`: no missing-library error; (7) Rider from the app menu, open the template project: build and test pass on the project's SDK, run is the documented limit; (8) the same with `.dotnet` removed: the build shows the `No .NET SDK in .dotnet` message and Rider's toolset settings list no SDK; (9) in a `jbopen rider` session, build a project with Grpc.Tools and a `.proto`: it builds; (10) a template project relocked to a newer nixos-unstable than the system's, `jbopen rider`: Rider starts and its fonts render. Any item that fails goes back to the user before `#rider` is trusted.
- [ ] **Step 4b: Update `docs/architecture.md`:** the `exports.nix` line (line 10) names `templates` among the flake outputs.
- [ ] **Step 5: Verify** every path in the new `#rider` text exists (`ls`), and `check.sh`, `jbopen-test.sh`, `template-test.sh` all still PASS.
- [ ] **Step 6: Commit** `git add -- docs/decisions.md GLOSSARY.md CLAUDE.md docs/architecture.md docs/features/jetbrains-project-flake/manual-checks.md` and `git commit -m "docs(rider): document jbopen, the dotnet template and the menu-start limit"`.
