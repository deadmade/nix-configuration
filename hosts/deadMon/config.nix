{
  lib,
  vars,
  outputs,
  modulesPath,
  ...
}: let
  secret = {sopsFile = vars.sopsFiles.deadMon;};
in {
  imports = [
    (modulesPath + "/virtualisation/proxmox-image.nix")

    outputs.nixosModules.core.defaults
    outputs.nixosModules.core.localization
    outputs.nixosModules.core.optimize
    outputs.nixosModules.core.sops

    ./backend.nix
    ./alerting.nix
  ];

  networking.hostName = "deadMon";

  proxmox = {
    qemuConf = {
      name = "deadMon";
      cores = 4;
      memory = 8192;
      net0 = vars.deadMon.net0;
    };
    qemuExtraConf.cpu = "host";
    cloudInit.enable = false;
  };

  services.qemuGuest.enable = true;

  networking = {
    useDHCP = true;
    firewall = {
      enable = true;
      allowedTCPPorts = [
        22
        3000
        8080
      ];
      # Talos can't authenticate its log stream on 6050, so only the cluster nodes may reach it.
      extraCommands = let
        octet = "(25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])";
      in
        lib.concatMapStrings (node:
          # A rule iptables rejects aborts the firewall script before INPUT is hooked up.
            assert lib.assertMsg (builtins.match "${octet}(\\.${octet}){3}(/(3[0-2]|[12]?[0-9]))?" node != null)
            "vars.homelab.clusterNodeIps: every entry must be an IPv4 address or CIDR"; ''
              iptables -A nixos-fw -p tcp --dport 6050 -s ${node} -j nixos-fw-accept
            '')
        vars.homelab.clusterNodeIps;
    };
  };

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "prohibit-password";
      AllowUsers = ["root"];
    };
  };

  users.mutableUsers = false;
  users.users.root.openssh.authorizedKeys.keys = [vars.ownerSshKey];

  # The units read their secrets once (LoadCredential) at start, so they are
  # restarted when a secret appears or changes (Grafana re-applies its admin
  # password on start). The htpasswd oneshot otherwise stays dead after a first
  # boot without the age key.
  sops.secrets = let
    for = unit: secret // {restartUnits = ["${unit}.service"];};
  in {
    push-password = for "deadmon-push-htpasswd";
    grafana-admin-password = for "grafana";
    grafana-secret-key = for "grafana";
    grafana-harald-password = for "grafana-users";
    unraid-api-key = for "json-exporter";
    irmc-password = for "ipmi-exporter";
    varta-password = for "varta-exporter";
    matrix-token = for "matrix-alertmanager-receiver";
    matrix-room-id = for "matrix-alertmanager-receiver";
    healthchecks-url = for "alertmanager";
    healthchecks-cluster-url = for "alertmanager";
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  zramSwap.enable = true;

  system.stateVersion = "26.05";
}
