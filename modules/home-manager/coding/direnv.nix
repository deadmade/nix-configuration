{
  config,
  pkgs,
  ...
}: {
  programs = {
    direnv = {
      enable = true;
      enableZshIntegration = true;
      package = pkgs.unstable.direnv;
      config.whitelist.prefix = ["${config.home.homeDirectory}/.t3/worktrees/nix-configuration/"];
      nix-direnv.enable = true;
      nix-direnv.package = pkgs.unstable.nix-direnv;
    };
  };

  services.lorri.enable = true;
}
