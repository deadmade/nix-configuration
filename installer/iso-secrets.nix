secrets: {lib, ...}: {
  systemd.units."stick\\x2dsecrets.mount".enable = lib.mkForce false;

  systemd.services.stick-secrets-from-iso = {
    serviceConfig.Type = "oneshot";
    wantedBy = ["multi-user.target"];
    script = ''
      install -d -m755 /stick-secrets
      install -m600 ${secrets}/github-key /stick-secrets/github-key
      if [ -e ${secrets}/wifi.nmconnection ]; then
        install -m600 ${secrets}/wifi.nmconnection /stick-secrets/wifi.nmconnection
      fi
    '';
  };

  systemd.services.stick-wifi-profile = {
    wants = ["stick-secrets-from-iso.service"];
    after = ["stick-secrets-from-iso.service"];
  };
}
