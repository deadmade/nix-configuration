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
        8428
        9428
        6050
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
  users.users.root.openssh.authorizedKeys.keys = import ./ssh-keys.nix;

  sops.secrets = {
    push-password = secret;
    grafana-admin-password = secret;
    grafana-secret-key = secret;
    pve-token = secret;
    matrix-token = secret;
    matrix-room-id = secret;
    healthchecks-url = secret;
    healthchecks-cluster-url = secret;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  zramSwap.enable = true;

  system.stateVersion = "26.05";
}
