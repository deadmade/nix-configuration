#!/usr/bin/env bash
# Prints one PASS/FAIL line per checked property of deadConvertible's evaluated NixOS and Home Manager config, prefixed with its goal (G1-G9); exits 1 on any FAIL.
cd "${1:-.}" || exit 1

nixos=$(
  cat <<'EOF'
caches: c: let
  inherit (builtins) all attrValues concatStringsSep elem match;
  ok = name: cond: (if cond then "PASS " else "FAIL ") + name;
  fw = c.networking.firewall;
  noPorts = f: (f.allowedTCPPorts or []) == [] && (f.allowedUDPPorts or []) == []
    && (f.allowedTCPPortRanges or []) == [] && (f.allowedUDPPortRanges or []) == [];
  nm = c.networking.networkmanager;
  resolve = c.services.resolved.settings.Resolve or {};
  dns = resolve.DNS or [];
in
  concatStringsSep "\n" [
    (ok "G1 sshd off" (!c.services.openssh.enable))
    (ok "G4 Bluetooth off" (!c.hardware.bluetooth.enable && !c.services.blueman.enable))
    (ok "G5 Podman off" (!c.virtualisation.podman.enable))
    (ok "G5 no 32-bit graphics" (!c.hardware.graphics.enable32Bit))
    (ok "G1 firewall on, only lo trusted, no inbound ports"
      (fw.enable && fw.trustedInterfaces == ["lo"] && noPorts fw && all noPorts (attrValues fw.interfaces)))
    (ok "G1 firewall allowPing off" (!fw.allowPing))
    (ok "G1 Tailscale shields-up" (elem "--shields-up" c.services.tailscale.extraSetFlags))
    (ok "G2 Wi-Fi MAC per network" ((nm.wifi.macAddress or null) == "stable-ssid"))
    (ok "G3 resolved: strict DNS over TLS to Quad9 for all lookups"
      (c.services.resolved.enable && (resolve.DNSOverTLS or null) == "true"
        && dns != [] && all (d: match ".*#dns\\.quad9\\.net" d != null) dns
        && elem "~." (resolve.Domains or []) && nm.dns == "systemd-resolved"))
    (ok "G3 no LLMNR or multicast DNS" ((resolve.LLMNR or null) == "false" && (resolve.MulticastDNS or null) == "false"))
    (ok "G7 only root is a trusted Nix user" (c.nix.settings.trusted-users == ["root"]))
    (ok "G7 flake caches are system settings"
      (all (s: elem s (c.nix.settings.substituters or [])) caches.extra-substituters
        && all (k: elem k (c.nix.settings.trusted-public-keys or [])) caches.extra-trusted-public-keys))
    (ok "G8 fwupd on" c.services.fwupd.enable)
    (ok "G6 lid close suspends when docked" ((c.services.logind.settings.Login.HandleLidSwitchDocked or null) == "suspend"))
  ]
EOF
)

home=$(
  cat <<'EOF'
h: let
  inherit (builtins) concatStringsSep;
  ok = name: cond: (if cond then "PASS " else "FAIL ") + name;
in
  concatStringsSep "\n" [
  ]
EOF
)

caches=$(nix eval --json --file flake.nix nixConfig) || exit 1
out=$(nix eval --raw .#nixosConfigurations.deadConvertible.config --apply "($nixos) (builtins.fromJSON ''$caches'')") || exit 1
hout=$(nix eval --raw '.#homeConfigurations."deadmade@deadConvertible".config' --apply "$home") || exit 1
out=$(printf '%s\n%s' "$out" "$hout")
printf '%s\n' "$out" | grep -v '^$'
[[ $'\n'$out != *$'\n'FAIL* ]]
