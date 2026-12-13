{
  outputs,
  pkgs,
  lib,
  ...
}: {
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
      autostart._var = ["${lib.getExe pkgs.element-desktop} --hidden"];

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

  home.shellAliases = {
  };
}
