{pkgs, ...}: {
  home.stateVersion = "24.11";

  programs.zoxide = {
    enable = true;
    package = pkgs.unstable.zoxide;
    enableZshIntegration = true;
    options = [
      "--cmd z"
    ];
  };

  home.sessionPath = [
    "$HOME/.local/bin"
  ];
}
