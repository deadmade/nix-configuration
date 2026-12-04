{
  config,
  pkgs,
  lib,
  inputs,
  outputs,
  vars,
  ...
}: {
  imports = [
    inputs.hardware.nixosModules.raspberry-pi-4

    outputs.nixosModules.core.defaults
    outputs.nixosModules.core.localization
    outputs.nixosModules.core.optimize
    outputs.nixosModules.core.sops

    ./monitoring.nix
  ];

  boot.kernelPackages = pkgs.linuxPackages_6_12;

  boot.supportedFilesystems = lib.mkForce ["vfat" "ext4"];
  boot.initrd = {
    includeDefaultModules = false;
    kernelModules = [
      "ext4"
      "mmc_block"

      "bcm2835_dma"
      "i2c_bcm2835"
      "vc4"
    ];
    availableKernelModules = lib.mkForce [
      "mmc_block"
      "usbhid"
      "hid_generic"
      "xhci_pci"
    ];
  };

  environment.systemPackages = with pkgs; [
    vim
    curl
    wget
    mergerfs
    superfile
    git
  ];

  fileSystems."/mnt/disks/sda1" = {
    device = "/dev/disk/by-uuid/05fd1e96-119c-4481-a1b8-99c0952f066d";
    fsType = "xfs";
    options = ["nofail"];
  };

  fileSystems."/mnt/disks/sdb1" = {
    device = "/dev/disk/by-uuid/014319f9-46d9-4941-b06b-8277ff4988a0";
    fsType = "xfs";
    options = ["nofail"];
  };

  fileSystems."/mnt/disks/sdc1" = {
    device = "/dev/disk/by-uuid/846c7e5b-a1a0-4053-b753-f2ccbdd36f93";
    fsType = "xfs";
    options = ["nofail"];
  };

  fileSystems."/storage" = {
    fsType = "fuse.mergerfs";
    device = "/mnt/disks/*";
    options = ["nofail" "cache.files=partial" "dropcacheonclose=true" "category.create=mfs"];
    depends = [
      "/mnt/disks/sda1"
      "/mnt/disks/sdb1"
      "/mnt/disks/sdc1"
    ];
  };

  services = {
    samba = {
      package = pkgs.samba4Full;
      enable = false;
      openFirewall = true;

      settings = {
        testshare = {
          path = "/storage";
          "read only" = "no";
          comment = "Hello World!";
        };
      };
    };

    samba-wsdd = {
      enable = false;
      discovery = true;
      openFirewall = true;
    };

    openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
        AllowUsers = ["admin"];
      };
    };

    restic.server = {
      enable = true;
      listenAddress = "${vars.deadPi.ip}:8000";
      dataDir = "/storage";
      htpasswd-file = config.sops.secrets.restic-htpasswd.path;
    };
  };

  systemd.services.restic-rest-server.unitConfig.RequiresMountsFor = "/storage";

  networking.firewall.enable = true;
  networking.firewall.allowedTCPPorts = [8000];

  networking.hostName = "deadpi";

  boot.kernel.sysctl = {
    "net.ipv4.conf.all.forwarding" = true;
    "net.ipv6.conf.all.forwarding" = true;
    "net.ipv4.tcp_ecn" = true;
  };

  sops.secrets.login-password-hash = {
    sopsFile = vars.sopsFiles.deadPi;
    neededForUsers = true;
  };

  sops.secrets.restic-htpasswd = {
    sopsFile = vars.sopsFiles.deadPi;
    owner = "restic";
    restartUnits = ["restic-rest-server.service"];
  };

  users.mutableUsers = true;
  users.users.nixos = {
    isNormalUser = true;
    initialHashedPassword = lib.mkForce null;
    hashedPasswordFile = config.sops.secrets.login-password-hash.path;
    extraGroups = ["wheel" "docker"];
  };

  users.users.admin = {
    isNormalUser = true;
    extraGroups = ["wheel"];
    openssh.authorizedKeys.keys = [
      vars.ownerSshKey
    ];
    hashedPasswordFile = config.sops.secrets.login-password-hash.path;
  };

  security.pam.services.login.allowNullPassword = lib.mkForce false;

  security.sudo.extraRules = [
    {
      users = ["admin"];
      commands = [
        {
          command = "ALL";
          options = ["NOPASSWD"];
        }
      ];
    }
  ];

  nix.settings.trusted-users = ["admin"];

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  nixpkgs.hostPlatform = "aarch64-linux";

  system.stateVersion = "25.05";
}
