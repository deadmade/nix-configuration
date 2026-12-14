{inputs, ...}: let
in {
  imports = [
    inputs.nixcord.homeModules.nixcord
  ];

  programs.nixcord = {
    enable = true;
    discord.enable = true;
    discord.phoenix.enable = false;
  };
}
