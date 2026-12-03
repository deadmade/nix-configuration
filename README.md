# nix-configuration

Personal NixOS + Home Manager flake configuration for multiple hosts.

## Repository layout

- `hosts/`: host-specific NixOS and Home Manager entrypoints (`deadPc`, `deadConvertible`, `deadT3`, `deadPi`, `deadMon`)
- `modules/nixos/`: reusable NixOS modules grouped by domain (`core`, `desktop`, `virtualization`)
- `modules/home-manager/`: reusable Home Manager modules
- `flake/modules/`: flake-parts wiring for outputs, host builders, and per-system tooling
- `docs/`: living notes for humans and agents (`architecture.md`, `decisions.md`)

## Common commands

- `nix flake show --all-systems`
- `nix flake check`
- `sudo nixos-rebuild switch --flake .#<host>`
- `home-manager switch --flake .#deadmade@<host>`

Every host needs the private flake input `nix-private`, fetched over GitHub SSH, so these work only with that key loaded (`nh os switch .`, or sudo keeping `SSH_AUTH_SOCK`). See [`docs/decisions.md#private-repo`](docs/decisions.md#private-repo).

## Notes on flake outputs

This repo intentionally exports custom flake outputs such as `nixosModules` and
`homeManagerModules` in addition to standard outputs.
`nix flake check` may show informational warnings for these custom outputs.

## Assets

Wallpapers source: https://wall.alphacoders.com/
