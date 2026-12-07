{lib, ...}: let
  caches = (import ../../flake.nix).nixConfig;
in {
  networking.firewall = {
    allowPing = false;
    allowedTCPPorts = lib.mkForce [];
    allowedUDPPorts = lib.mkForce [];
  };

  services.tailscale.extraSetFlags = ["--shields-up"];

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNS = [
        "9.9.9.9#dns.quad9.net"
        "149.112.112.112#dns.quad9.net"
        "2620:fe::fe#dns.quad9.net"
        "2620:fe::9#dns.quad9.net"
      ];
      DNSOverTLS = "true";
      Domains = ["~."];
      LLMNR = "false";
      MulticastDNS = "false";
    };
  };

  networking.networkmanager.wifi.macAddress = "stable-ssid";

  nix.settings = {
    trusted-users = lib.mkForce ["root"];
    substituters = caches.extra-substituters;
    trusted-public-keys = caches.extra-trusted-public-keys;
  };

  services.fwupd.enable = lib.mkForce true;

  services.logind.settings.Login.HandleLidSwitchDocked = "suspend";
}
