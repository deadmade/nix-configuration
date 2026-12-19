{inputs, ...}: let
in {
  imports = [
    inputs.nixcord.homeModules.nixcord
  ];

  programs.nixcord = {
    enable = true;
    discord.electron.enable = true;
    discord.phoenix.enable = false;
  };
}
