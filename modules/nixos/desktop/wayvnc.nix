{
  config,
  pkgs,
  ...
}: {
  environment.systemPackages = [pkgs.wayvnc];
  networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [5900];
}
