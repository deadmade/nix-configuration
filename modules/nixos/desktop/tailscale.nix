{
  config,
  lib,
  vars,
  ...
}: {
  sops.secrets.tailscale-oauth-secret.sopsFile = vars.sopsFiles.${config.networking.hostName};

  services.tailscale = {
    enable = true;
    authKeyFile = config.sops.secrets.tailscale-oauth-secret.path;
    authKeyParameters = {
      ephemeral = false;
      preauthorized = true;
    };
    extraUpFlags = ["--reset" "--shields-up" "--advertise-tags=tag:pc"];
  };
  networking.firewall.checkReversePath = lib.mkForce "loose";
}
