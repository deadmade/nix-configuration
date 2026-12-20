{
  lib,
  pkgs,
  inputs,
  ...
}:
with lib; {
  imports = [
    ./config.nix
    ./noctalia.nix
  ];

  home.packages = with pkgs; [
    hyprpicker

    unstable.mpvpaper
    mpv
    socat

    ffmpeg-headless
    matugen

    sqlite

    ai-usagebar

    playerctl
  ];

  services.network-manager-applet.enable = false;

  home.file.".config/hypr/hyprsplit/init.lua".source = "${inputs.hyprsplit}/init.lua";

  wayland.windowManager.hyprland = {
    package = pkgs.unstable.hyprland;
    plugins = [(pkgs.unstable.callPackage "${inputs.hyprexpo}/default.nix" {})];
    enable = true;
    configType = "lua";
    xwayland.enable = true;
    systemd.enable = true;
  };
}
