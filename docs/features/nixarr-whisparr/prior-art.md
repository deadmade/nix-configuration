# Prior art: declarative Nixarr + Whisparr behind Proton VPN

**Gaps:** Whisparr's OpenAPI docs didn't render, so API claims come from controller source. Configarr, Nixflix and the devopsarr provider were read, not run. declarative-jellyfin was not researched. Older VPN-Confinement issues: titles missing, not read.

**No project covers the whole goal.** Local sources: `N` = nixarr `8bbadb5`, `V` = VPN-Confinement `cc37bcf`, `P` = nixpkgs in use.

## Configuring the apps

### A. NixOS options + API sync units
**Shape:** Nix options become JSON; a oneshot unit after each app starts compares by name or path and calls the REST API. Synchronous, no state file.
**Used by:** Nixarr, Nixflix.

- Nixarr syncs Prowlarr, Sonarr, Radarr and Bazarr ([changelog](https://raw.githubusercontent.com/nix-media-server/nixarr/main/CHANGELOG.md)). Whisparr is only a Prowlarr *target*; [its module](https://raw.githubusercontent.com/nix-media-server/nixarr/main/nixarr/whisparr/default.nix) has no root folder, client or profile options, also on main.
- Decision 1, undeclared items: Nixarr never deletes (`N/nixarr/prowlarr/settings-sync/default.nix:262`); Nixflix [deletes nearly everything undeclared](https://github.com/kiriwalawren/nixflix/blob/main/docs/adrs/0006-undeclared-items.md).
- Decision 2, API keys: Nixarr scrapes generated keys from `config.xml` (`N/nixarr/lib/apis.nix:57`); Nixflix [injects them from credentials](https://raw.githubusercontent.com/kiriwalawren/nixflix/main/modules/arr-common/mkArrServiceModule.nix).
- **Good at:** one language, sops paths, systemd ordering; [rootFolders.nix](https://raw.githubusercontent.com/kiriwalawren/nixflix/main/modules/arr-common/rootFolders.nix) is a small template [inferred].
- **Costs:** write the Whisparr sync yourself; nixarr-py already bundles a client (`N/nixarr/lib/nixarr-py/python-deps.nix:119`) [inferred].
- **Bad fit:** you want TRaSH-style profiles [inferred], or keep UI edits under Nixflix's rule [source: ADR above].

### B. External reconciler: Configarr
**Shape:** YAML with `!secret`/`!env`/`!file`; a run-once job diffs against the API.
**Used by:** Configarr. [Recyclarr](https://recyclarr.dev/guide/features/) (Sonarr/Radarr) and [Buildarr](https://buildarr.github.io/plugins/) lack Whisparr.

- **Good at:** [root folders, download clients](https://configarr.de/docs/configuration/config-file/), quality profiles, and Prowlarr in dependency order [source].
- **Costs:** Whisparr **v3 only**, [experimental, "could be dropped"](https://configarr.de/docs/configuration/experimental-support/) [source]; not in nixpkgs, so package it or run a container [inferred].
- **Bad fit:** Whisparr v2 (not mentioned there) [inferred].

### C. Terraform: devopsarr
**Shape:** HCL resources such as [`whisparr_root_folder`](https://github.com/devopsarr/terraform-provider-whisparr/blob/main/docs/resources/root_folder.md); plan/apply against stored state.

- **Good at:** typed resources, drift and deletion [inferred].
- **Costs:** [last changelog entry 1.2.0, March 2023](https://github.com/devopsarr/terraform-provider-whisparr/blob/main/CHANGELOG.md) [source]; state holds secrets; apply runs outside `nos` [inferred].
- **Bad fit:** a single host rebuilt by one command [inferred].

## Confining the VPN

### D1. Network namespace + renew loop (Nixarr's way)
[Nixflix's Proton example](https://kiriwalawren.github.io/nixflix/examples/vpn-port-forwarding/#qbittorrent) runs `natpmpc` in the namespace every 45 s and pushes changed ports to qBittorrent.
**Bad fit:** none found; the pitfalls below need handling [inferred].

### D2. gluetun container
[Native Proton port forwarding](https://github.com/qdm12/gluetun-wiki/blob/main/setup/advanced/vpn-port-forwarding.md) with an up-command for qBittorrent [source].
**Bad fit:** Nixarr's native units, which would have to move into containers [inferred].

[namespaced-openvpn](https://github.com/slingamn/namespaced-openvpn) is OpenVPN-only.

## Constraints

- **Versions:** `pkgs.whisparr` = v2 (2.3.0); `whisparr_3` = 3.6.5 (`P/pkgs/top-level/all-packages.nix:6961`). One module instance, so running both needs a second unit [inferred].
- **v2 ignores auth env vars.** The [wiki](https://wiki.servarr.com/whisparr/environment-variables) lists them, but [v2 source](https://raw.githubusercontent.com/Whisparr/Whisparr/v2.3.0-release.455/src/NzbDrone.Core/Configuration/ConfigFileProvider.cs) reads key and auth from `config.xml` only; [v3](https://raw.githubusercontent.com/Whisparr/Whisparr-Eros/v3.6.5-release.1886/src/NzbDrone.Core/Configuration/ConfigFileProvider.cs) honours them. `P/nixos/tests/whisparr.nix:19` agrees. For v2, seed `config.xml` before start [inferred].
- **Env keys break Nixarr's scraping:** [Prowlarr](https://raw.githubusercontent.com/Prowlarr/Prowlarr/v3.1.0.5799/src/NzbDrone.Core/Configuration/ConfigFileProvider.cs) doesn't save an env key to `config.xml` [inferred]. Seed the same key there.
- **Secrets:** `settings` land in the store; use `environmentFiles` (`P/nixos/modules/services/misc/servarr/settings-options.nix:57`).
- **Provider API:** [names must be unique; creating an enabled client tests it even with `forceSave`](https://raw.githubusercontent.com/Whisparr/Whisparr/v2.3.0-release.455/src/Whisparr.Api.V3/ProviderControllerBase.cs) ([v3 same](https://raw.githubusercontent.com/Whisparr/Whisparr-Eros/v3.6.5-release.1886/src/Whisparr.Api.V3/ProviderControllerBase.cs)). Look up first, start qBittorrent first [inferred].
- **Root folders:** [path must exist and be writable; no update endpoint](https://raw.githubusercontent.com/Whisparr/Whisparr/v2.3.0-release.455/src/Whisparr.Api.V3/RootFolders/RootFolderController.cs).
- **Proton:** [paid plan, P2P server, NAT-PMP on, Moderate NAT off; mappings last 60 s](https://protonvpn.com/support/port-forwarding-manual-setup). Keys [last a year](https://github.com/qdm12/gluetun-wiki/blob/main/setup/providers/protonvpn.md) (gluetun's docs).

## Pitfalls

- **Nixarr has no NAT-PMP:** requested in [#88](https://github.com/nix-media-server/nixarr/issues/88). `peerPort` is static, and only that port is opened (`N/nixarr/qbittorrent/default.nix:402`), so the loop must also open the new port [inferred].
- **Proton's gateway is misrouted:** `exposeOnLAN` routes `10.0.0.0/8` over the bridge (`N/nixarr/default.nix:271`), the range [#48](https://github.com/nix-media-server/nixarr/issues/48) reports breaking Proton DNS. Port 53 now has its own route; NAT-PMP to `10.2.0.1` doesn't, so the kill switch should drop it (`V/modules/vpn-up.nix:286-307`) [inferred]. Set `exposeOnLAN = false` (nginx keeps its own `proxyListenAddr`).
- **Boot:** the locked revision fails the namespace and its services if the endpoint ignores ping (`V/modules/vpn-up.nix:159`); [PR 62](https://github.com/Maroka-chan/VPN-Confinement/pull/62) removes this and fixes MTU. Update the input.
- **Restarts:** qBittorrent's config is reinstalled at each start (`P/nixos/modules/services/torrent/qbittorrent.nix:197`), so re-push the port [inferred].
- **qui** needs web setup (`N/nixarr/qbittorrent/default.nix:356`); disable it.

## Reading

A + D1 fits best; v3 allows env-based keys and keeps B as fallback [inferred].
