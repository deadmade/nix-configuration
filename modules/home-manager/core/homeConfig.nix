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

  programs.superfile = {
    enable = true;
    package = pkgs.unstable.superfile;
    settings = {
      metadata = true;
      zoxide_support = true;
    };
  };

  home.sessionPath = [
    "$HOME/.local/bin"
  ];
}
