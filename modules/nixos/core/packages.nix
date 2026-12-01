{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    curl
    git
    btop
    wl-clipboard
  ];

  programs.nix-ld.enable = true;
}
