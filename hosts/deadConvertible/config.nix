{
  lib,
  pkgs,
  outputs,
  inputs,
  vars,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ./disko.nix

    inputs.disko.nixosModules.disko

    inputs.hardware.nixosModules.common-cpu-amd
    inputs.hardware.nixosModules.common-gpu-amd
    inputs.hardware.nixosModules.common-pc-laptop
    inputs.hardware.nixosModules.common-pc-ssd

    outputs.nixosModules.core.defaults
    outputs.nixosModules.core.home-manager
    outputs.nixosModules.core.lanzaboote-bootloader
    outputs.nixosModules.core.localization
    outputs.nixosModules.core.network
    outputs.nixosModules.core.nixsecauditor
    outputs.nixosModules.core.optimize
    outputs.nixosModules.core.packages
    outputs.nixosModules.core.security
    outputs.nixosModules.core.sops
    outputs.nixosModules.core.user

    outputs.nixosModules.desktop.base
    outputs.nixosModules.desktop.brave-origin
    outputs.nixosModules.desktop.packages
    outputs.nixosModules.desktop.stylix
    outputs.nixosModules.desktop.vpn
    outputs.nixosModules.desktop.ai
    outputs.nixosModules.desktop.tailscale

    #./hardening.nix
  ];

  home-manager.users.${vars.username} = ./home.nix;

  networking.hostName = "deadConvertible";
  networking.networkmanager.enable = true;

  services.xserver.enable = false;

  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.kernelModules = ["wacom"];

  hardware.enableRedistributableFirmware = true;
  hardware.cpu.amd.updateMicrocode = true;

  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  services.libinput.enable = true;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = [vars.username];
    };
  };
  users.users.${vars.username}.openssh.authorizedKeys.keys = [vars.ownerSshKey];

  environment.systemPackages = with pkgs; [
    tuigreet
    inputs.neovim-config.packages.${pkgs.stdenv.hostPlatform.system}.nvim

    brightnessctl
    glab
  ];

  services.greetd = {
    enable = true;

    settings = {
      default_session = {
        user = "deadmade";
        command = "${pkgs.tuigreet}/bin/tuigreet --time --issue --asterisks --cmd start-hyprland";
      };
    };
  };

  hardware = {
    graphics.enable = true;
    graphics.enable32Bit = false;
    amdgpu.initrd.enable = false;
  };

  specialisation.safe-display.configuration = {
    boot.kernelParams = ["nomodeset"];
    services.greetd.enable = lib.mkForce false;
    environment.etc.specialisation.text = "safe-display";
  };

  system.stateVersion = "24.11";
}
