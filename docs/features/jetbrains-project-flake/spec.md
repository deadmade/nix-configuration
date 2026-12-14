# JetBrains project flake: spec

## Summary

Open a C# project in Rider on NixOS and have it build, run, debug and test the way it does on Windows or another
distro, with the SDK and tools coming from the project's own flake instead of anything installed globally. One
command starts any JetBrains IDE inside a project's dev shell, and one template sets up a new .NET project for it.

## Problem

Rider is one long-lived process with one environment. Started from the app menu it sees none of a project's
`nix develop` / direnv shell, and a second `rider <path>` hands the folder to the running instance, which keeps the
first project's environment. The current workaround bakes one machine-wide set of .NET SDKs into Rider, which the
user does not want: developer dependencies should come from each project, not the machine. Without either, Rider on
NixOS finds no SDK, and NuGet packages that ship native binaries can fail for missing system libraries.

## Goals

- G1 A C# project opened through the launcher builds, runs, debugs, tests and restores NuGet packages in Rider with no Nix-specific step inside Rider.
- G2 No developer dependency (SDK, CLI tool) is installed globally; each project's flake provides its own.
- G3 A new .NET project gets the whole setup from one command.
- G4 The same launcher opens a project in any other JetBrains IDE.

## Non-goals

- Several projects open at once in one IDE instance, each with its own environment: Rider cannot hold two environments; the launcher refuses instead.
- A direnv plugin for Rider: no existing plugin supports Rider or C#, and writing one is a separate project.
- Full run and debug from a menu-started Rider: measured to fail for net8 and net9 apps without a global SDK; menu start keeps build and test only, without the project's native library path.
- Declarative Rider settings (theme, toolset, SDK auto-download): Rider rewrites its own settings files.
- Per-language stable links for other IDEs (a `.jdk` link for IntelliJ, toolchains for CLion): added when such a project exists.
- FHS-wrapped Rider, JetBrains Gateway or remote development.

## Requirements

### P0

- **R1** Rider is installed on the desktop without any .NET SDK of its own beyond what Rider ships for its own backend (not on any PATH); only a .NET 10 runtime muxer with no SDK is on Rider's own PATH, after any project SDK, so Rider started from the app menu finds no SDK outside a project.
  - Given the rebuilt desktop, when the user runs `dotnet` in a shell outside any project, then no command is found.
  - Given the rebuilt desktop, when Rider is opened from the app menu, then it starts and shows its welcome screen.
- **R2** Running the launcher in a project folder opens the IDE inside that project's dev shell.
  - Given a project whose `.envrc` loads its flake's dev shell, when the user runs `jbopen rider` in that folder, then Rider opens that project and its build, run, debug, test, NuGet restore and terminal all use the project's SDK, tools and environment variables.
  - Given the launcher was run from a terminal, when that terminal is closed, then the IDE keeps running.
  - Given the IDE fails to start, when the user looks for why, then its output is in `~/.local/state/jbopen/<ide>.log`.
- **R3** The launcher never silently opens a project in an IDE that carries another project's environment.
  - Given Rider is already running, when the user runs `jbopen rider` in any project folder, then nothing opens, and the launcher says Rider is already running and must be closed first, and exits with an error. This holds however Rider was started (app menu, an older generation, another `jbopen`), and a leftover socket file from a crashed Rider does not count as running.
- **R4** The launcher refuses a folder whose dev shell cannot load, and says why in the terminal.
  - Given a folder without an `.envrc`, when the user runs `jbopen rider` there, then nothing opens, and the launcher says there is no `.envrc` to load and exits with an error.
  - Given an `.envrc` that is not yet allowed, or a flake whose dev shell fails to evaluate (also after it loaded once), when the user runs `jbopen rider` there, then direnv's error shows in the terminal, nothing opens, and the launcher exits with an error.
  - Given an IDE command that is not installed, when the user runs `jbopen clion`, then the launcher says `clion` was not found and exits with an error.
- **R5** NuGet packages that ship native Linux binaries run.
  - Given a project that uses Grpc.Tools, when it is built from Rider opened through the launcher, then its bundled `protoc` runs.
  - Given a template project that uses SkiaSharp, when it is run from Rider opened through the launcher, then SkiaSharp loads without a missing-library error.

### P1

- **R6** A template sets up a .NET project for the launcher in one command.
  - Given an empty folder, when the user runs `nix flake init -t <this flake>#dotnet` and `direnv allow`, then the folder has a flake with a dev shell pinning one .NET SDK, an `.envrc`, a `global.json` and a `.gitignore`, and `dotnet --version` there prints that SDK's version.
- **R7** Rider opened from the app menu still builds and tests a template project.
  - Given a template project whose dev shell has been loaded once, when Rider is opened from the app menu and the project is opened in it, then build and tests run on the project's SDK.
  - Given a template project whose shell never loaded, when a menu-started Rider builds it, then the build fails with a message saying to load the dev shell once, not with another SDK.
  - Given the same project, when the user runs the app from a menu-started Rider, then this is a known limit, written down where the Rider setup is documented.
- **R8** The launcher works for any JetBrains IDE on the user's PATH.
  - Given another JetBrains IDE installed, for example IntelliJ IDEA as `idea`, when the user runs `jbopen idea` in a project folder, then that IDE opens inside the project's dev shell, with the same already-running check.

### P2

- **R9** The repo documents how to use and maintain the setup.
  - Given a future reader of `docs/decisions.md`, when they read the Rider section, then it says how to start a project, what the template sets up, why no SDK is global, and the menu-start limit.
