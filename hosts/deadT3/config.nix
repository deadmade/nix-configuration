{
  pkgs,
  config,
  inputs,
  outputs,
  vars,
  modulesPath,
  options,
  ...
}: let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  sshKeys = [vars.ownerSshKey];
in {
  imports = [
    (modulesPath + "/virtualisation/proxmox-image.nix")

    outputs.nixosModules.core.defaults
    outputs.nixosModules.core.localization
    outputs.nixosModules.core.optimize
    outputs.nixosModules.core.sops
    outputs.nixosModules.desktop.ai
    outputs.nixosModules.virtualization.podman
  ];

  networking.hostName = "deadT3";

  proxmox = {
    qemuConf = {
      name = "deadT3";
      cores = 16;
      memory = 65536;
      net0 = vars.deadT3.net0;
    };
    qemuExtraConf.cpu = "host";
    cloudInit.enable = false;
  };

  services.qemuGuest.enable = true;

  networking = {
    useDHCP = true;
    nameservers = ["9.9.9.9" "149.112.112.112"];
    dhcpcd.extraConfig = "nohook resolv.conf";
    firewall = {
      enable = true;
      allowedTCPPorts = [22];
    };
  };

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "prohibit-password";
      AllowUsers = ["root" "t3"];
    };
  };

  sops.defaultSopsFile = vars.sopsFiles.deadT3;
  sops.secrets.tailscale-oauth-secret = {};

  services.tailscale = {
    enable = true;
    authKeyFile = config.sops.secrets.tailscale-oauth-secret.path;
    authKeyParameters = {
      ephemeral = false;
      preauthorized = true;
    };
    extraUpFlags = ["--advertise-tags=tag:t3"];
  };

  systemd.services.t3-tailscale-serve = {
    description = "Publish the T3 Code server on the tailnet";
    after = ["tailscaled-autoconnect.service"];
    requires = ["tailscaled-autoconnect.service"];
    wantedBy = ["multi-user.target"];
    path = [config.services.tailscale.package];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      TimeoutStartSec = "1min";
    };
    script = "tailscale serve --bg --https=443 http://127.0.0.1:3773";
  };

  users.mutableUsers = false;
  users.users.root.openssh.authorizedKeys.keys = sshKeys;
  users.users.t3 = {
    isNormalUser = true;
    description = "T3 Code agents";
    shell = pkgs.bash;
    linger = true;
    openssh.authorizedKeys.keys = sshKeys;
  };

  programs.nix-ld = {
    enable = true;
    libraries =
      options.programs.nix-ld.libraries.default
      ++ (with pkgs; [
        glib
        nspr
        nss
        at-spi2-core
        dbus
        libx11
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxrandr
        libxcb
        libxkbcommon
        libgbm
        expat
        alsa-lib
      ]);
  };

  fonts.packages = [pkgs.liberation_ttf];

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  nix = {
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };

  zramSwap.enable = true;

  environment.systemPackages =
    [agents.codex]
    ++ (with pkgs; [
      git
      gh
      curl
      jq
      ripgrep
      fd
      tmux
      btop
      nodejs
      python3
      uv
      gnumake
      gcc
      pkg-config
      rustup
      mold
      sccache
      xvfb
    ]);

  environment.sessionVariables = {
    RUSTC_WRAPPER = "sccache";
    CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_RUSTFLAGS = "-C link-arg=-fuse-ld=mold";
  };

  system.stateVersion = "26.05";
}
