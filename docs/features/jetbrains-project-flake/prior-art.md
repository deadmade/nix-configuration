# Prior art: project flake for JetBrains IDEs on NixOS

**Source check (2026-12-14, three independent opus checkers):** 41 confirmed, 2 not supported (fixed below), 0 couldn't open; of the [inferred] claims checked, 10 follow and 2 don't (relabelled below); 14 untagged statements, mostly process notes in Gaps, cite nothing. Locked-nixpkgs facts (Rider 2026.2.4) were checked against the store source and added under **Locked nixpkgs**.

**Gaps:** The web-search tool had no browser, so I fetched known URLs only. I found no public project flake that exports `apps.rider` or a wrapped IDE (GitHub code search needs auth, 401). That is not proof none exist. Not opened: devenv and devbox JetBrains docs (404), the nixos.wiki Jetbrains page (403), NixOS Discourse beyond one unhelpful search. Only Marketplace descriptions were read for Better Direnv, aoli-al Direnv and DirEnv Pro. No direnv plugin is verified on Rider. The JetBrains pages fetched don't document the second-`rider` hand-off (only macOS `open -n`, [CLI doc](https://www.jetbrains.com/help/idea/working-with-the-ide-features-from-command-line.html)).

## Approaches

### A. direnv plugin, per-process injection
- Shape: project `.envrc` (`use flake`); an IDE plugin runs direnv and injects the result into each process the IDE starts. The IDE's own env is untouched.
- Users: [direnv Everywhere](https://raw.githubusercontent.com/salatmaster/direnv-jetbrains-plugin/main/README.md), [Better Direnv](https://plugins.jetbrains.com/plugins/list?pluginId=com.fapiko.jetbrains.plugins.better_direnv), [aoli-al Direnv](https://plugins.jetbrains.com/plugins/list?pluginId=al.aoli.intellijdirenv), [Mise plugin](https://plugins.jetbrains.com/api/plugins/24904) (lists C# run configs).
- Good at: several projects open at once with separate envs; reload on `flake.lock` change [source: Everywhere README].
- Costs: PATH does not reach the IDE's SDK resolution, so it only *offers* JDK/GOROOT/Node/Rust, because a store path can vanish after GC [source: [Marketplace page](https://plugins.jetbrains.com/plugins/list?pluginId=io.github.salatmaster.direnv)]. Docker/SSH/remote bypass it, and Gradle can't unset variables [source: README Limitations]. Better Direnv needs a checkbox on each run configuration, and supports only the run-config types its developer added; aoli-al writes values into every run config [source: README comparison table, the Everywhere author's own claim].
- Bad fit: Rider-first. Everywhere's requirements omit Rider [source: README]; Better Direnv's list has no C# [source]. Rider's backend and MSBuild design-time processes may not pass through the hook [inferred]. No offered SDK type for .NET.

### B. Wrap the IDE once, system-wide (what this repo does)
- Shape: `wrapProgram` / `extraWrapperArgs` sets PATH, `LD_LIBRARY_PATH`, SDK vars for the IDE process; children inherit.
- Users: nixpkgs [`mkJetBrainsProduct`](https://raw.githubusercontent.com/NixOS/nixpkgs/master/pkgs/applications/editors/jetbrains/builder/linux.nix) (prefixes PATH and `LD_LIBRARY_PATH`, `--set-default JAVA_HOME`, takes `extraLdPath`/`extraWrapperArgs`). The [Rider package](https://raw.githubusercontent.com/NixOS/nixpkgs/master/pkgs/by-name/ri/rider/package.nix) adds `extraLdPath` for dotMemory's Avalonia libs.
- Good at: works from the launcher; no plugin; single instance is harmless.
- Costs: one environment for every project; a new SDK means a rebuild [inferred].
- Bad fit: a project needing an SDK major outside the combined set, or native libs of its own [inferred]. With 8+9+10 combined, `global.json` picks among them.

### C. Launch the IDE from the project shell
- Shape: `direnv exec . rider .`, `nix develop -c rider`, or an FHS env containing the IDE.
- Users: [NixOS wiki, DotNET](https://wiki.nixos.org/wiki/DotNET) (`buildFHSEnv` Rider; "better compatibility when run in FHS mode", plus a `NIX_LD_LIBRARY_PATH` devShell). [`direnv exec`](https://raw.githubusercontent.com/direnv/direnv/master/man/direnv.1.md) is documented.
- Good at: exactly the project env, including `NIX_LD_LIBRARY_PATH`.
- Costs: [IJPL-11588 comments](https://youtrack.jetbrains.com/api/issues/IJPL-11588?fields=idReadable,summary,description,resolved,votes,comments(text,created)) report one env for the whole IDE, only one direnv project open at a time, env lost when the IDE relaunches after an update [source]. `buildFHSUserEnv` needs a subshell that "does not work well with direnv" [source: [nix-ld README](https://raw.githubusercontent.com/nix-community/nix-ld/main/README.md)].
- Bad fit: the desktop-launcher workflow in the brief [inferred].

### D. Stable paths, IDE settings pointed at them
- Shape: `.envrc` links the SDK into the repo; set Rider's ".NET CLI executable path" or IDEA's JDK home to it once.
- Users: Devbox users set `.devbox/nix/profile/default/bin/php` per project [source: IJPL-11588 comment]. nix-direnv [GC-roots](https://raw.githubusercontent.com/nix-community/nix-direnv/master/direnvrc) `.direnv/flake-profile-*` and `flake-inputs/`.
- Good at: no plugin, survives GC.
- Costs: nix-direnv GC-roots the `nix print-dev-env --profile` profile; whether that path holds a usable SDK dir is unchecked, so assume a dedicated link is needed [assumed]. IDE setup stays manual per project: "this has to be done for every project" [source: IJPL-11588]. Store symlinks inside the project can break the IDE file watcher (`.devenv` case, [devenv #1258](https://api.github.com/search/issues?q=repo:cachix/devenv+jetbrains+in:title,body+is:issue&per_page=3)); `.direnv` is untested [inferred].
- Bad fit: many projects or teammates [inferred].

Not found: per-project use of Gateway/remote-dev. nixpkgs ships `jetbrains-gateway` and a `<ide>-remote-dev-server` wrapper ([builder/linux.nix](https://raw.githubusercontent.com/NixOS/nixpkgs/master/pkgs/applications/editors/jetbrains/builder/linux.nix), `ln -s … remote-dev-server-wrapped.sh`); suitability is [inferred] only.

## Docs that constrain the design
- Rider [Toolset and Build](https://www.jetbrains.com/help/rider/Settings_Toolset_and_Build.html): .NET CLI path is auto-detected, custom path allowed; "Automatically download .NET SDK" is off for manual SDK management.
- IDEA [SDK docs](https://www.jetbrains.com/help/idea/sdk.html): an SDK is a home-directory path; the IDE auto-configures JDK from `.sdkmanrc`/`.tool-versions` on open.
- nix-ld [module](https://raw.githubusercontent.com/NixOS/nixpkgs/master/nixos/modules/programs/nix-ld.nix) sets `NIX_LD`/`NIX_LD_LIBRARY_PATH` as session variables, so a launcher-started IDE inherits defaults. Libraries beyond the default list need `programs.nix-ld.libraries` or a per-process variable. Nix-built interpreters ignore them [source: nix-ld README FAQ].
- nixpkgs: `addPlugins` takes plugin drvs ([readme](https://raw.githubusercontent.com/NixOS/nixpkgs/master/pkgs/applications/editors/jetbrains/readme.md)). The [.NET manual](https://raw.githubusercontent.com/NixOS/nixpkgs/master/doc/languages-frameworks/dotnet.section.md) uses `combinePackages`.

## Pitfalls
- Rider's bundled backend runtime: nixpkgs replaces `ReSharperHost/linux-*/dotnet` with a nixpkgs SDK ([package.nix](https://raw.githubusercontent.com/NixOS/nixpkgs/master/pkgs/by-name/ri/rider/package.nix)). JetBrains says only the bundled runtime is supported; the issue reports assembly-load errors and slowness with .NET 10 swapped in ([RIDER-135335](https://youtrack.jetbrains.com/api/issues/RIDER-135335?fields=idReadable,summary,description,resolved,comments(text,created)), [nixpkgs #489048](https://api.github.com/repos/NixOS/nixpkgs/issues/489048), open). Whether our wrapper's `DOTNET_ROOT` reaches the backend host is unverified [inferred].
- Native deps: Rider profiler lacked libX11 (#304769, closed; the package now sets `extraLdPath` for such libs); `dotnet-sdk_11` breaks debuggers (#563805, open) ([search](https://api.github.com/search/issues?q=repo:NixOS/nixpkgs+rider+dotnet+nix-ld+in:title,body+is:issue&per_page=6&sort=reactions)).
- Workloads fail: `DOTNET_ROOT` is read-only ([wiki](https://wiki.nixos.org/wiki/DotNET)).
- Never auto-run `direnv allow`; Everywhere refuses to, Better Direnv has an opt-in [source: README table].

## Locked nixpkgs (checked in the store, not the web)

nixpkgs-unstable as locked in `flake.lock`, Rider 2026.2.4 (`pkgs/by-name/ri/rider/version.json`):
- The backend runtime is a symlink: `ReSharperHost/linux-*/dotnet` → `dotnetCorePackages.sdk_10_0-source` (10.0.404, runtime 10.0.15), `package.nix:99-110` [verified]. Only .NET 10.
- The builder's wrapper prefixes PATH (coreutils, git, grep, jdk, which) and `LD_LIBRARY_PATH` (e2fsprogs, libnotify, libsecret, udev, plus Rider's `extraLdPath` libice/libsm/libx11), `--set-default` JAVA_HOME and friends; Rider sets no `extraWrapperArgs` (`builder/linux.nix:205-227`) [verified].
- `addPlugins` copies the built IDE, wrapper included, and rewrites store references in `rider/bin/*`; it cannot add wrapper args itself (`plugins/default.nix:16-80`) [verified].
- Whether `DOTNET_ROOT` from an outer wrapper changes the backend runtime depends on how the tarball's launch scripts start the backend (muxer: no; apphost: yes) [unknown; needs the tarball or a running Rider].
- nix-ld (stable input) sets `NIX_LD`/`NIX_LD_LIBRARY_PATH` via pam_env, so launcher-started apps get them; default libs include openssl and libstdc++ but not icu, fontconfig, freetype, libgdiplus or libX11 (`nixos/modules/programs/nix-ld.nix:42-64`) [verified].

## Addendum: Rider SDK discovery and single instance (2026-12-14)

Two research notes (sonnet), each source-checked by a fresh opus agent, plus a local inspection of the locked Rider build (`/nix/store/…-rider-2026.2.4`, measured). Source check: SDK note 16 confirmed, 3 partly supported, 0 not supported; single-instance note 19 confirmed, 1 partly supported, 0 not supported, 0 couldn't open (YouTrack read through its REST API).

- **CLI path setting is machine-wide.** `DotNetCliExePath` is declared `machineDependentBackendSetting` in `lib/intellij.rider.jar` [measured, string]; it must be absolute ([RIDER-140027](https://youtrack.jetbrains.com/api/issues/RIDER-140027), open) [source]. A per-project link cannot be selected through this setting [inferred].
- **Auto-detection:** explicit setting, else `dotnet` on Rider's PATH, else fixed dirs (`~/.dotnet`, `/usr/share/dotnet`, `/usr/local/share/dotnet`, `/opt/dotnet`, …); a root without an `sdk/` folder is skipped [measured strings in `JetBrains.Platform.Shell.dll`; order inferred]. No repo-local `.dotnet` probe found.
- **global.json `paths` (.NET 10):** SDK search paths relative to global.json, first match wins, resolved by `hostfxr` 10+ ([MS docs](https://learn.microsoft.com/en-us/dotnet/core/tools/global-json), [design](https://github.com/dotnet/designs/blob/main/accepted/2025/local-sdk-global-json.md), [runtime#113512](https://github.com/dotnet/runtime/pull/113512)) [source]. It does not affect `dotnet app.dll` or the apphost, so running the built app still depends on `DOTNET_ROOT` [source]. Rider supports `paths` since 2026.2 EAP 6 ([RIDER-137518](https://youtrack.jetbrains.com/api/issues/RIDER-137518), Fixed) [source]; the locked build 262.11879 is later [inferred]. A muxer must be found first: with no `dotnet` at all, `paths` cannot help [inferred].
- **Rider sets `DOTNET_ROOT` for launched apps from the CLI path's directory** ([RIDER-140959](https://youtrack.jetbrains.com/api/issues/RIDER-140959)) [source]; whether it follows a `paths`-resolved SDK instead is unknown.
- **Backend runtime:** `dotnet exec --runtimeconfig Rider.Backend.netcore.runtimeconfig.json Rider.Backend.dll` through the bundled `linux-x64/dotnet` (nixpkgs links SDK 10.0.404, runtime 10.0.15); `DOTNET_ROOT` does not change it [measured with `COREHOST_TRACE`]. That muxer runs standalone with nothing on PATH and lists only SDK 10.0.404 [measured].
- **SDK auto-download** goes to `~/.dotnet` and is skipped when the CLI path is set elsewhere or global.json is already satisfied [measured strings; Toolset doc says disable it for custom installs, source].
- **Single instance:** a second launch sends only cwd and args over `<system>/.port`; the running instance keeps its own environment ([DirectoryLock.java](https://raw.githubusercontent.com/JetBrains/intellij-community/master/platform/platform-impl/bootstrap/src/com/intellij/platform/ide/bootstrap/DirectoryLock.java), [PY-73023](https://youtrack.jetbrains.com/issue/PY-73023)) [source; `.lock`/`.port` measured on disk]. A separate instance needs both `idea.config.path` and `idea.system.path` changed, e.g. through `RIDER_PROPERTIES` (`bin/rider.sh:96-97`) [measured]; cost: separate settings, caches, a second JVM and backend [inferred].
- **Restart keeps the environment:** the restarter inherits the IDE's env ([Restarter.java](https://raw.githubusercontent.com/JetBrains/intellij-community/master/platform/platform-impl/src/com/intellij/util/Restarter.java), [IJPL-42183](https://youtrack.jetbrains.com/issue/IJPL-42183)) [source]. This contradicts the IJPL-11588 comment cited under approach C, which is unverified.
- **Store links in the project:** SDK-style projects skip `**/.*/**`, so `.dotnet`/`.direnv` are not globbed (dotnet/sdk `DefaultItems.targets`) [source]; the JetBrains watcher follows such links ([devenv#1258](https://github.com/cachix/devenv/issues/1258)) [source]; nixpkgs ships a patched `fsnotifier` [unchecked].
