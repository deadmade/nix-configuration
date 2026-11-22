**Research gaps.** Live listeners, routed LAN/VLAN access, backup client versions and repository paths, UniFi features in use, and deployment dependencies remain unverified. Ubiquiti’s port reference and AdGuard’s configuration guide are rolling docs. The pinned Nixpkgs module URLs returned 404, so module behavior was checked against the flake’s cached source.

Independent source check confirmed all five sourced claims. All nine distinct links opened. The reviewer checked pinned NixOS module behavior against cached source.

# NixOS hardening prior art

Offline evaluation used NixOS 26.05 at `94c3211`, with rest-server 0.14.0, AdGuard Home 0.107.79, UniFi Network 10.2.105, OpenSSH 10.6p2 and Nix 2.34.9. The five built-ins below cover service authentication, management reachability and administrative privilege.

Local evidence is recorded in [the flow notes](flow.md). See also [the Pi service and account settings](../../../hosts/deadPi/default.nix), [the AdGuard listener and credential wiring](../../../hosts/deadNet/adguardhome.nix), [the UniFi host module](../../../hosts/deadNet/unifi.nix), and [the SD-image installer import](../../../flake/modules/hosts.nix#L15).

## Authenticate backup clients at the repository server

**1. rest-server Basic authentication, TLS and append-only mode.** deadPi binds TCP 8000 to its LAN address, opens it in the host firewall and passes `--no-auth`. [source] rest-server 0.14.0 supports bcrypt htpasswd, TLS, per-user repository paths and append-only writes. Plain HTTP exposes Basic credentials. With authentication enabled, an unreadable password file prevents startup. Releases through 0.9.7 instead disabled authentication when the file was unreadable or absent. [rest-server authentication and security](https://github.com/restic/rest-server/blob/v0.14.0/README.md#usage)

[inferred] Keep the existing socket and repository paths for the initial auth migration. Provision a runtime password file readable by the service, remove `--no-auth`, and update each client’s credentials and TLS trust together. Enable `privateRepos` only after checking that existing URLs start with the matching username directory. Append-only suits unattended writers when a separate trusted path handles retention. It conflicts with running deletion or pruning through that same endpoint. [rest-server repository path and append-only rules](https://github.com/restic/rest-server/blob/v0.14.0/README.md#usage)

## Restrict management reachability while preserving client traffic

**2. AdGuard Home separate HTTP and DNS listeners.** [source] AdGuard controls the web listener independently of DNS `bind_hosts`. The pinned NixOS wrapper generates `http.address` from `host` and `port`, and `openFirewall` adds the web TCP port. The upstream CLI deprecates its old host and port flags in favor of `--web-addr`. [AdGuard configuration and CLI](https://adguard-dns.io/kb/adguard-home/configuration/)

[inferred] Bind deadNet’s TCP 3000 UI to loopback or a management address and turn off its automatic firewall opening. Preserve DNS on TCP/UDP 53 for intended clients and keep the existing systemd credential injection for the admin hash. Loopback requires an access path such as an SSH tunnel and can interrupt management clients that expect direct access.

**3. NixOS scoped firewall allowances for UniFi.** [source] NixOS applies its firewall to IPv4 and IPv6 and supports interface-scoped allowances. Ubiquiti identifies TCP 8080 for device communication, UDP 3478 for STUN, UDP 10001 for adoption discovery and TCP 8443 for GUI/API on UniFi consoles. In the pinned module, `services.unifi.openFirewall` opens device, discovery, portal and speed-test ports. The pinned NixOS module also documents TCP 8443 for remote controller login. deadNet adds it separately. [NixOS firewall](https://nixos.org/manual/nixos/stable/#sec-firewall), [Ubiquiti port roles](https://help.ui.com/hc/en-us/articles/218506997-Required-Ports-Reference#unifi-network)

[inferred] Scope 8443 to administrators and explicitly preserve the device flows in use before dropping broad allowances. Interface rules fit a dedicated management interface. On a shared interface, use source-address rules or upstream VLAN policy. Cutting 8080 or discovery along with the UI can disrupt device communication or adoption.

## Require keys for login and limit daemon privilege

**4. OpenSSH authentication policy.** [source] `AuthenticationMethods publickey` requires public-key authentication. OpenSSH has separate password, keyboard-interactive and root-login controls. [OpenSSH authentication methods](https://man.openbsd.org/sshd_config#AuthenticationMethods), [10.6p2 portable manual](https://raw.githubusercontent.com/openssh/openssh-portable/V_10_6_P2/sshd_config.5)

[inferred] Apply deadNet’s explicit password, keyboard-interactive and root-login restrictions to deadPi, whose evaluated settings allow all three. Confirm a fresh admin key login and deployment access while a recovery session is available. Password-only operators need keys first, and direct root SSH consumers need another activation path.

**5. Nix daemon user and cache policy.** [source] Nix 2.34.9 defaults `trusted-users` to root and treats added trust as equivalent to root access. `allowed-users` controls daemon access. Unprivileged clients can select additional caches from `trusted-substituters`. [Daemon trust](https://nix.dev/manual/nix/2.34/command-ref/conf-file.html#conf-trusted-users), [Daemon access](https://nix.dev/manual/nix/2.34/command-ref/conf-file.html#conf-allowed-users), [Cache selection](https://nix.dev/manual/nix/2.34/command-ref/conf-file.html#conf-trusted-substituters)

[inferred] Aim for root-only trust where deployment permits. Check the evaluated list after removing host entries because the SD-image installer profile also adds `nixos`. Put required signed caches in system configuration and verify deploy and store-copy operations as their real users. Workflows that rely on unsigned imports or arbitrary caches need migration before trust is removed.
