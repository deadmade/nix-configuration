---
flow: feature
phase: execute
now: Waiting for you: /implement jetbrains-project-flake
---

# JetBrains project flake: flow

## Request

Hey, how would someone build a project flake that is able to properly make Rider and other Jetbrains Products run on Nixos? THe major issus are with the flake shells

Why (brainstorm, 2026-12-14): "more of a general I can start rider, open a c# projkect and it just works and not bring many nix specific problems with it"

## Artifacts

- Prior art: [prior-art.md](prior-art.md)

- Spec: [spec.md](spec.md)
- Plan: [plan.md](plan.md) (Design section + 4 tasks)
- ADRs: none (D10: reasoning goes to `docs/decisions.md` `#rider`)
- Glossary: terms IDE launcher and SDK link, written into `GLOSSARY.md` by plan Task 4 (draft lines removed from the main checkout, F12)

## Gates

- Gate 1, spec and Design section approved: 2026-12-14. Reopened 2026-12-14: plan review F1–F3 changed D7 (native libraries move from global nix-ld to the template), D6 (no `$host$`, errorMessage) and D2 (`jb` → `jbopen`). Reopened 2026-12-14: plan review round 2 G1–G3 changed D3 (running check reads the `.port` socket), D16 (Rider's bundled muxer on its PATH, R1/R7) and D2 (log file, R2). Reopened 2026-12-14: plan review round 3 H1 changed D16 (runtime-only muxer on Rider's PATH, R1), approved again 2026-12-14
- Gate 2, plan approved: 2026-12-14, execution: subagent-driven

## Skipped

- pstack `how`: done inline (Rider module, direnv module, nix-ld, flake wiring are four short files, all read directly) instead of an Explore agent.

## Grounding

- Rider today: `modules/home-manager/coding/rider.nix` wraps `pkgs.unstable.rider` (plugins via `nix-jetbrains-plugins`, indexed by exact Rider version) with one machine-wide `DOTNET_ROOT`/`PATH` for SDK 8+9+10 combined (`rider.nix:24-34`); `global.json` picks the SDK. `docs/decisions.md` `#rider` records why: Rider is one long-lived process and a second `rider <path>` hands off to it, so a per-project devshell cannot give it an SDK.
- No host imports `coding.rider` (grep of `hosts/`: verified). deadPc gets `coding.direnv`, `platformio`, `zed`; only deadPc lists the `nix-jetbrains-plugins` input (`hosts/hosts.nix:42`).
- direnv + nix-direnv + lorri in Home Manager (`modules/home-manager/coding/direnv.nix`), on deadPc and deadConvertible.
- `programs.nix-ld.enable = true` on every host (`modules/nixos/core/packages.nix:9`), default library set only (deadT3 extends it).
- Flake exports only `overlays`, `nixosModules`, `homeManagerModules` (`flake/modules/exports.nix`), plus per-system `packages`, `formatter` and one `devShells.default` (`flake/modules/per-system.nix`). No `templates` output.
- Domain docs: `GLOSSARY.md` (installer terms only); no `docs/adr/`.

## Prior art

[prior-art.md](prior-art.md). Source check (three opus checkers, 2026-12-14): 41 confirmed, 2 not supported (fixed), 0 couldn't open, 2 inferences that don't follow (relabelled), 14 untagged notes. A fourth agent read Rider 2026.2.4 in the locked nixpkgs (section **Locked nixpkgs**).

- A, direnv plugin per process: per-process env, several projects at once, but no plugin lists Rider or C# (Everywhere, Better Direnv) [source].
- B, wrap the IDE once: what `rider.nix` does; one env for all projects.
- C, launch the IDE from the project shell (`direnv exec`, `nix develop -c`, FHS Rider on the NixOS wiki): full env, but one env per Rider process, lost on update relaunch (IJPL-11588) [source].
- D, stable SDK link plus an IDE setting: survives GC, manual setting per project [source]; SDK only.
- Locked nixpkgs: Rider's backend runtime is a symlink to `sdk_10_0-source`; nix-ld's defaults lack icu, fontconfig, freetype, libgdiplus, libX11 [verified]. Whether `DOTNET_ROOT` reaches the backend: unknown.
- Addendum (second workflow: 2 research notes, 2 opus source checks, 1 local inspection of the built Rider 2026.2.4): SDK note 16 confirmed / 3 partly / 0 not supported; single-instance note 19 / 1 / 0; 0 couldn't open. Findings: Rider's CLI path setting is machine-wide [measured]; global.json `paths` (.NET 10) is supported by Rider 2026.2 but needs some muxer found first [source]; `DOTNET_ROOT` doesn't change the backend runtime [measured]; a second `rider <path>` keeps the first instance's env, a separate instance needs its own config and system dirs [source + measured]; restart keeps the env [source].

## Findings

## Options

### Where the project's environment comes from

Picked: mostly B. The user's own repos carry a flake that pins the SDK and tools, and Rider follows that flake per project ("im using nix to utilize it but Rider makes it really hard").

- A: the machine handles it (Rider wrapper, SDKs and native libraries in the NixOS/HM config); a project flake is optional. Rejected as the primary path.
- C: A as a baseline plus B as a template. Not picked; the user leans B.

### How much of the flake Rider must see

Picked (brainstorm, 2026-12-14): as much as possible, so Rider behaves as it does on Windows or another distro ("if its possible it would be great to run the same as on windows or on another distros"). Read as: SDK, tools, environment variables and native libraries all reach Rider, with no per-project IDE setup and no Nix-specific workarounds inside Rider. Several projects open at once: not answered.

### What may be global

Constraint (2026-12-14): "I have no problem installing rider globally. I just dont realy like having global developer dependencis". Rider itself may be global; SDKs and tools come from each project's flake. This contradicts today's `rider.nix`, which wraps Rider with a global SDK 8+9+10.

### How Rider gets the project's SDK and tools

Picked (2026-12-14): A + B, no global SDK. Rider is installed bare; each project's devShell keeps a stable SDK link that Rider opened from the menu finds; a launcher started in a project folder gives Rider the full shell for that session.

- A only (launch from project): rejected, menu-started Rider would get no SDK.
- B only (stable link): rejected, tools and env vars would not reach Rider.
- C (write a Rider direnv plugin): rejected, L effort and unproven for Rider's backend and MSBuild.
- D (FHS Rider): not offered in the final round; SDK would not come from the flake.
- Lite (`rider-here` alias): the launcher half of A.

### Native libraries for NuGet binaries

Picked (2026-12-14): global nix-ld baseline (add icu, fontconfig, freetype, X11 libs to the existing list), so they work however Rider starts. Rejected: per project via `NIX_LD_LIBRARY_PATH` in the devShell (reaches Rider only through the launcher).

### Which IDEs

Picked (2026-12-14): Rider plus a generic launcher. The launcher runs any JetBrains IDE inside the project shell; only Rider gets the SDK link and global.json `paths` setup. Rejected: Rider only; several IDEs with per-language links (`.jdk` etc.).

### Spike: Rider's own .NET 10 host plus global.json `paths`

Agreed 2026-12-14, throwaway, in the session scratchpad only; not building, does not pass Gate 2. Question: does the bundled .NET 10 muxer, with nothing else on PATH, build/run/test a net8/net9 project whose SDK is a `.dotnet` link into the store, and which `DOTNET_ROOT` does a run need?

Result (opus spike, sonnet independent rerun: 4 reproduced, 2 partly, 2 not rerun, 0 contradicted; log in the scratchpad, not kept):
- Measured: with `"paths": [".dotnet", "$host$"]`, Rider's bundled .NET 10 muxer (nothing on PATH) resolves the `.dotnet` SDK (8.0.428, 9.0.321) and `build` and `test` pass for net8 and net9; testhost runs on the project's runtime.
- Measured: `run` fails (exit 150) for net8/net9: the SDK starts the app with `DOTNET_ROOT_X64` = the host's root, which has only runtime 10. `add package` fails the same way. A built apphost runs only with `DOTNET_ROOT` = the project's `.dotnet`.
- Measured: missing `.dotnet` with `latestFeature` is a hard error; without `paths` the link is ignored. The nixpkgs SDK's `share/dotnet` is the real muxer root (wrapper is only `bin/dotnet`).
- Measured: Grpc.Tools' `protoc` runs through nix-ld with the default libraries (not rerun).
- Not measured (needs the GUI): Rider's own toolset detection with `paths`, and the `DOTNET_ROOT` Rider gives run/debug configs.
- Consequence [inferred]: menu-started Rider on its own host gets build and test, not run/debug of net8/net9 apps or NuGet adds; net10 projects are unaffected.

### What menu-started Rider does

Picked (2026-12-14): the launcher is the way to open a project; `.dotnet` plus global.json `paths` stay as a fallback that gives menu-started Rider build and test, with the run/debug limit documented. Rejected: launcher only (drop the link); a `dotnet` dispatcher shim on Rider's PATH (unproven, fragile).

### Second project while the IDE runs

Picked (2026-12-14): warn and stop. The launcher detects the running instance and refuses, naming it. Rejected: a separate instance per project (separate settings, caches, second JVM); plain hand-off (silently wrong environment).

## Plan review

### Plan review round 1 (2026-12-14)

Reviewers: Correctness (fable), Fit (opus), Simpler (sonnet), Naming (opus); fresh agents, spec + plan + Grounding/Prior art only. 25 raw findings, merged to 14; none dropped.

- **F1 blocking** (Correctness 1, Fit 1, Simpler 1; measured by three reviewers): nix-ld cannot fix SkiaSharp. The nixpkgs `dotnet` muxer and every built apphost use the store glibc loader, which ignores `NIX_LD_LIBRARY_PATH`; `LD_LIBRARY_PATH` with fontconfig loads `libSkiaSharp.so`. SkiaSharp needs only `libfontconfig.so.1`; Grpc.Tools' `protoc` already runs on the default nix-ld list. Reopens D7.
- **F2 should-fix** (Correctness 3; measured): with `"$host$"` in `paths`, a missing or dangling `.dotnet` silently falls back to Rider's bundled SDK 10.0.404; D6's "clear error" is wrong. Reopens D6.
- **F3 should-fix** (Naming 1): `jb` is already the command of JetBrains' ReSharper Command Line Tools (a dotnet tool a C# shell may provide) and nixpkgs `jsonnet-bundler`; inside a loaded project shell the project's `jb` wins. Reopens D2.
- **F4 should-fix** (Fit 4; measured): `~/.dotnet` already holds a downloaded SDK 11.0.100 (nix-ld loader); a menu-started Rider would find it, against G2/R1.
- **F5 should-fix** (Correctness 2; measured): a flake whose dev shell fails to evaluate makes nix-direnv fall back to the previous or no environment with exit 0, so the foreground probe passes and the IDE opens without the project env. nix-direnv exports `NIX_DIRENV_DID_FALLBACK=1` then.
- **F6 should-fix** (Correctness 4, Fit 6; measured stale lock with dead PID): `kill -0` alone refuses when a stale lock's PID was reused; the IDE itself compares the process command.
- **F7 should-fix** (Correctness 5; measured): `jb` checks the IDE found on the caller's PATH but `direnv exec` resolves the name again on the project's PATH.
- **F8 should-fix** (Correctness 6, Fit 3): `check.sh` expects `libX11` (name is `libx11`); "no `dotnet-sdk`" cannot see the old combined SDK (`dotnet-wrapped-combined`, never in `home.packages`).
- **F9 should-fix** (Correctness 9, Fit 2): `drvs.sh` also prints the module-name lists, which change by design; "only deadPc differs" is wrong.
- **F10 should-fix** (Naming 2, 3): glossary "Launcher" clashes with Noctalia's app launcher (`hyprland/config.nix:478`); test name/placeholder "host" clashes with NixOS hosts.
- **F11 consider** (Correctness 7, Simpler 2; measured): the hook already runs in the `.envrc` folder; the ancestor search and its test are dead.
- **F12 consider** (Correctness 8, 10; Fit 7, 8): `template-test.sh` loses nix-direnv under an isolated `XDG_CONFIG_HOME`; `jb`'s `runtimeInputs` leak tools into the IDE's PATH and pin a different direnv than `programs.direnv.package`; the worktree needs `direnv allow` before its first commit; the glossary lines drafted in the main checkout would duplicate.
- **F13 consider** (Simpler 3, 4): ship R7 later; drop `[dir]`, the glossary terms and `manual-checks.md`. These reverse user decisions (D2, D10, the A+B pick).
- **F14 consider** (Naming 4, 5; Fit 5): `nix-ld-libraries.nix` too broad; `blocked envrc` test name lacks its outcome; deadPi's nix-ld line can never fail (deadPi has nix-ld off).

Decisions (user, 2026-12-14): F1 → A, `LD_LIBRARY_PATH` with fontconfig in the template, global nix-ld module dropped (D7). F2 → drop `$host$`, add `errorMessage` (D6). F3 → rename to `jbopen` (D2). F4–F12, F14 → applied as recommended (D3, D5, D10–D14; check.sh names, drvs.sh expectations, test names, worktree `direnv allow`, nix-direnv in tests). F13 → skipped (D15).

Changed: spec R2–R5, R7, R8 and a non-goal; Design section (wiring map, files, seams, D2–D15; Task 1 lost the nix-ld module and the deadPc `config.nix` import); tasks rewritten; draft glossary lines removed from the main checkout.

### Plan review round 2 (2026-12-14)

Fix check of round 1 (sonnet, fresh): 7 PASS, 3 FAIL. F1 left the `#rider` plugin paragraph's nix-ld sentence; F6's `/proc/<pid>/cmdline` check misses a Rider started from the app menu (the cmdline shows the start path, not the install folder); F8's check read `rider/bin/rider`, not the wrapped `bin/rider`. Fresh eyes (fable, sonnet; spec + plan only):

- **G1 blocking**: the running check misses a menu-started or older-generation Rider, so `jbopen` would hand the project to an IDE with no project environment. Measured: `ss -xlnH` lists a live listener on a socket and not Rider's stale `.port` from a past session.
- **G2 should-fix**: once `~/.dotnet` is deleted a menu-started Rider has no `dotnet` at all, so `global.json` `paths` never runs and R7 cannot hold.
- **G3 should-fix**: the detached start hides IDE start failures; plus: `template-test.sh` hits the trusted-settings y/N prompt under an isolated HOME; `path:$repo` copies the whole checkout (284M) and hides untracked files; the template's nixpkgs is unpinned in the test; `--list-sdks` prints `<proj>/.dotnet/sdk`, not the link target; no Grpc.Tools test; the broken-flake test needs a real `mkShell` and a first good load; `''${}` escaping, `type -P` and `runtimeShell` in the script; `product-info.json` is one level down once Rider has an outer wrapper; the template lacks `lib = nixpkgs.lib`; `.gitignore` lacks `bin/`, `obj/`, `*.user`; `docs/architecture.md` must name `templates`; `git add flake.nix` before `direnv allow`; fonts reach the IDE through `LD_LIBRARY_PATH` (manual check); the flow node `jb`.

Decisions (user, 2026-12-14): G1 → A, the listening `.port` socket (D3). G2 → A, Rider's bundled muxer appended to Rider's PATH (D16) (superseded in round 3 by H1: `runtime_10_0`). G3 → log to `$XDG_STATE_HOME/jbopen/<ide>.log` and apply all (D2, D17; Tasks 1–4).

Changed: spec R1 (bundled muxer on Rider's PATH), R2 (log), R3 (refusal wording, any start, stale socket); Design section (summary, wiring rows for `rider.nix` and `docs/architecture.md`, flow node `launch`, files, D2, D3, D16, D17, Test seams, Review Focus); Task 1 wrapper and checks, Task 2 tests and script steps, Task 3 test order, pin and cases, Task 4 `#rider` content, manual checks and `docs/architecture.md`.

### Plan review round 3 (2026-12-14)

Fix check of round 2 (sonnet, fresh): 19 PASS, 0 FAIL, 8 new problems. Fresh eyes: Correctness (opus), Fit (sonnet), spec + plan only.

- **H1 should-fix** (Correctness 1; measured): Rider's bundled `ReSharperHost/linux-x64/dotnet` is a full SDK 10.0.404 (`sdk/`, `packs`, `dnx`), so D16's PATH suffix puts an SDK on Rider's PATH, against R1 and G2; Rider's GUI detection could build with it where R7 wants the `errorMessage`; the check.sh no-SDK line could not see it. Measured this session: nixpkgs `runtime_10_0` (10.0.15) has `dotnet`, `host/fxr` and `shared` and no `sdk/`; with `paths` it builds net8 through `.dotnet` (exit 0), with the link missing it prints the `errorMessage` (exit 155), outside a project it finds no SDK (exit 155), run fails with exit 150 as already documented.
- **H2 consider** (Correctness 3; measured Rider sets no fontconfig and JBR needs `libfontconfig.so.1`; glibc break inferred): under `jbopen` Rider's JVM loads the project's fontconfig from `LD_LIBRARY_PATH`; a project locked far ahead of the system can break Rider across a glibc bump.
- **H3 should-fix** (fix check 1, Correctness 2, Fit 1; measured): `stale socket starts` passes vacuously, socat deletes its socket on SIGTERM; `kill -9` leaves it.
- **H4 rest**: `git add flake.nix flake.lock` fails before the lock exists (fix check 2); stale `.gitignore` wording in the Design section (3); `docs/architecture.md` line is 10, not 9 (4); Test seams isolation list (5); racy log assertion, the stub must echo before writing `out` (6); "nothing on PATH" wording (7); nothing checks the suffixed folder holds `dotnet` (8); no manual item for a menu-started Rider without the link, or Grpc.Tools in a `jbopen` session (Fit 2).

Decisions (user, 2026-12-14): H1 → `runtime_10_0`'s `share/dotnet` on Rider's PATH (D16). H2 → document in `#rider` plus a manual check with a newer-locked project (D18). H3, H4 → apply all.

Changed: spec R1; Design section (summary, `rider.nix` wiring row, `.gitignore` row and files line, `architecture.md:10`, flow node, D16, D18, Test seams); Task 1 checks (no `ReSharperHost`, runtime suffix, `readDir` holds `dotnet` and no `sdk`, eval on `.#nixosConfigurations.deadPc` since `config` has no `pkgs`, measured), Step 4 and commit; Task 2 stub order and `kill -9` stale case; Task 3 muxer is `runtime_10_0`; Task 4 `#rider` text (runtime muxer, fontconfig coupling, `git add` order) and manual items 8–10.

## Tasks

## Rulings

## Parking lot

## Deviations

## Walkthrough

| goal | plan task | file:line | test |
| ---- | --------- | --------- | ---- |

## Review

## Learned

## Run verdict
