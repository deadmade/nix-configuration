{
  pkgs,
  inputs,
  ...
}: {
  imports = [
    inputs.home-manager.nixosModules.home-manager
  ];

  environment.systemPackages = with pkgs; [
    pkgs.unstable.protonmail-desktop
    pkgs.unstable.kdePackages.okular
    pkgs.unstable.spotify
    pkgs.unstable.libreoffice-stable
    pkgs.unstable.thunderbird
    pkgs.unstable.obsidian
    pkgs.unstable.signal-desktop
    pkgs.unstable.obs-studio
    pkgs.unstable.legcord
    pkgs.unstable.bubblewrap
    home-manager
    nautilus
  ];

  services.xserver.excludePackages = with pkgs; [xterm];

  programs.xfconf.enable = true;

  services.fwupd.enable = false;

  programs.nh = {
    enable = true;
    clean.enable = true;
    clean.extraArgs = "--keep-since 4d --keep 3";
    flake = "/home/deadmade/nix-configuration";
  };

  programs.nano.enable = false;

  services.gvfs.enable = true;
  services.tumbler.enable = false;
}
