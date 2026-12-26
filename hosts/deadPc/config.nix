{
  config,
  lib,
  pkgs,
  outputs,
  inputs,
  vars,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ./mainboard.nix

    inputs.hardware.nixosModules.common-cpu-amd-pstate
    inputs.hardware.nixosModules.common-gpu-nvidia-nonprime
    inputs.hardware.nixosModules.common-pc-ssd

    outputs.nixosModules.core.defaults
    outputs.nixosModules.core.home-manager
    outputs.nixosModules.core.grub2-bootloader
    outputs.nixosModules.core.localization
    outputs.nixosModules.core.network
    outputs.nixosModules.core.nixsecauditor
    outputs.nixosModules.core.nix-mineral
    outputs.nixosModules.core.optimize
    outputs.nixosModules.core.packages
    outputs.nixosModules.core.security
    outputs.nixosModules.core.sops
    outputs.nixosModules.core.user

    outputs.nixosModules.desktop.ai
    outputs.nixosModules.desktop.base
    outputs.nixosModules.desktop.bluetooth
    outputs.nixosModules.desktop.brave-origin
    outputs.nixosModules.desktop.logitech
    outputs.nixosModules.desktop.platformio
    outputs.nixosModules.desktop.packages
    outputs.nixosModules.desktop.stylix
    outputs.nixosModules.desktop.tailscale
    outputs.nixosModules.desktop.vpn

    outputs.nixosModules.virtualization.podman
  ];

  home-manager.users.${vars.username} = ./home.nix;

  boot.binfmt.emulatedSystems = [
    "aarch64-linux"
    "riscv64-linux"
  ];

  nix.settings.extra-platforms = config.boot.binfmt.emulatedSystems;

  networking.hostName = "deadPc";

  services.xserver.enable = true;

  boot.kernelPackages = pkgs.linuxPackages_7_4;

  services.displayManager.sddm.enable = false;
  services.desktopManager.plasma6.enable = false;

  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  environment.systemPackages = with pkgs; [
    tuigreet
    inputs.neovim-config.packages.${pkgs.stdenv.hostPlatform.system}.nvim
    inputs.chiplang-nix.packages.${pkgs.stdenv.hostPlatform.system}.depthfinder
    inputs.chiplang-nix.packages.${pkgs.stdenv.hostPlatform.system}.dfn-mounter
    inputs.gitluxe.packages.${pkgs.stdenv.hostPlatform.system}.default
    pkgs.unstable.vlc
    pkgs.unstable.element-desktop
    pkgs.lumo
  ];

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        user = "deadmade";
        command = "${pkgs.tuigreet}/bin/tuigreet --issue --cmd start-hyprland";
      };
    };
  };

  hardware = {
    graphics.enable = true;

    graphics.enable32Bit = true;
    nvidia-container-toolkit.enable = true;
    nvidia = {
      open = false;
      powerManagement.enable = true;
    };
    logitech.wireless = {
      enable = true;
    };
  };

  # Shields up would drop the phone's connections to T3 Code below.
  services.tailscale.extraUpFlags = lib.mkForce ["--reset" "--advertise-tags=tag:pc"];

  systemd.services.t3-tailscale-serve = {
    description = "Publish the T3 Code desktop server on the tailnet";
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

  system.stateVersion = "24.11";
}
