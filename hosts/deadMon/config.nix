{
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
        6050
        8080
      ];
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
  # restarted when a secret appears or changes. The htpasswd oneshot otherwise
  # stays dead after a first boot without the age key.
  sops.secrets = let
    for = unit: secret // {restartUnits = ["${unit}.service"];};
  in {
    push-password = for "deadmon-push-htpasswd";
    grafana-admin-password = for "grafana";
    grafana-secret-key = for "grafana";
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
