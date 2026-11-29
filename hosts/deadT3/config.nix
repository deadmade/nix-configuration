{
  pkgs,
  inputs,
  outputs,
  modulesPath,
  ...
}: let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  claude-code = pkgs.symlinkJoin {
    name = "claude-code-with-node";
    paths = [agents.claude-code];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/claude --suffix PATH : ${pkgs.lib.makeBinPath [pkgs.nodejs]}
    '';
  };
  sshKeys = import ./ssh-keys.nix;
in {
  imports = [
    (modulesPath + "/virtualisation/proxmox-image.nix")

    outputs.nixosModules.core.defaults
    outputs.nixosModules.core.localization
    outputs.nixosModules.core.optimize
  ];

  networking.hostName = "deadT3";

  proxmox = {
    qemuConf = {
      name = "deadT3";
      cores = 16;
      memory = 65536;
      net0 = "virtio=BC:24:11:D3:A7:13,bridge=vmbr0,tag=30,firewall=1";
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

  users.mutableUsers = false;
  users.users.root.openssh.authorizedKeys.keys = sshKeys;
  users.users.t3 = {
    isNormalUser = true;
    description = "T3 Code agents";
    shell = pkgs.bash;
    linger = true;
    openssh.authorizedKeys.keys = sshKeys;
  };

  programs.nix-ld.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  nix = {
    settings.trusted-users = ["root"];
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };

  zramSwap.enable = true;

  environment.systemPackages =
    [claude-code]
    ++ (with agents; [
      codex
    ])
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
    ]);

  environment.etc."claude-code/managed-settings.json".text = builtins.toJSON {
    extraKnownMarketplaces = {
      dead-claude-skills = {
        source = {
          source = "github";
          repo = "deadmade/dead-agent-skills";
          ref = "release";
        };
        autoUpdate = true;
      };
      claude-plugins-official = {
        source = {
          source = "github";
          repo = "anthropics/claude-plugins-official";
        };
      };
    };
    enabledPlugins = {
      "dead-skills@dead-claude-skills" = true;
      "flows@dead-claude-skills" = true;
      "web-mcp@dead-claude-skills" = true;
      "rust-skills@dead-claude-skills" = true;
      "headroom-trim@dead-claude-skills" = true;
      "agent-review@dead-claude-skills" = true;
      "serena@dead-claude-skills" = true;
      "skill-creator@claude-plugins-official" = true;
      "claude-md-management@claude-plugins-official" = true;
    };
  };

  environment.variables = {
    RUSTC_WRAPPER = "sccache";
    CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_RUSTFLAGS = "-C link-arg=-fuse-ld=mold";
  };

  system.stateVersion = "26.05";
}
