{
  outputs,
  osConfig,
  pkgs,
  lib,
  ...
}: let
  openrgb-palette = pkgs.writeShellApplication {
    name = "openrgb-palette";
    runtimeInputs = [osConfig.services.hardware.openrgb.package pkgs.coreutils];
    text = ''
      until [[ "$(openrgb --nodetect -l)" == *Kraken* ]]; do sleep 1; done
      openrgb --nodetect \
        -d Suprim -m direct -c "$1,$2,$3" \
        -d MS-7C35 -m static -c "$1" \
        -d Kraken -m direct -c "$1,$1,$1,$2,$2,$3,$3,$3,$1"
    '';
  };
in {
  imports = [
    outputs.homeManagerModules.windowManager.hyprland
    outputs.homeManagerModules.desktop.gtk
    outputs.homeManagerModules.desktop.nixcord
    outputs.homeManagerModules.desktop.qt

    outputs.homeManagerModules.core.aliases
    outputs.homeManagerModules.core.btop
    outputs.homeManagerModules.core.git
    outputs.homeManagerModules.core.homeConfig
    outputs.homeManagerModules.core.jujutsu
    outputs.homeManagerModules.core.stylix

    outputs.homeManagerModules.terminal.fastfetch
    outputs.homeManagerModules.terminal.ghostty
    outputs.homeManagerModules.terminal.nix-index
    outputs.homeManagerModules.terminal.starship
    outputs.homeManagerModules.terminal.tmux
    outputs.homeManagerModules.terminal.zsh

    outputs.homeManagerModules.coding.direnv
    outputs.homeManagerModules.coding.platformio
    outputs.homeManagerModules.coding.zed
  ];

  wayland.windowManager.hyprland = {
    settings = {
      autostart._var = [
        "${lib.getExe pkgs.element-desktop} --hidden"
        "${lib.getExe pkgs.unstable.proton-vpn} --start-minimized"
      ];

      monitor = [
        {
          output = "HDMI-A-1";
          mode = "1920x1080@60";
          position = "3840x0";
          scale = 1;
        }
        {
          output = "DP-2";
          mode = "1920x1080@60";
          position = "0x0";
          scale = 1;
        }
        {
          output = "DP-3";
          mode = "1920x1080@240";
          position = "1920x0";
          scale = 1;
        }
        {
          output = "";
          mode = "preferred";
          position = "auto";
          scale = 1;
          mirror = "DP-3";
        }
      ];
    };
  };

  programs.noctalia.settings.theme.templates.user.openrgb = {
    input_path = "/dev/null";
    post_hook = let
      hex = color: "{{ colors.${color}.default.hex_stripped }}";
    in "${pkgs.systemd}/bin/systemctl --user stop openrgb-palette.service 2>/dev/null; ${pkgs.systemd}/bin/systemd-run --user --collect --unit=openrgb-palette --property=RuntimeMaxSec=60 ${lib.getExe openrgb-palette} ${hex "primary"} ${hex "secondary"} ${hex "tertiary"}";
  };

  home.shellAliases = {
  };
}
