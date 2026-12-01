{
  vars,
  pkgs,
  ...
}: {
  programs.git = {
    enable = true;
    lfs.enable = true;
    settings = {
      user = {
        name = vars.gitUsername;
        email = vars.gitEmail;
      };
    };
  };

  programs.gh.enable = true;

  home.packages = [pkgs.forgejo-cli];
  home.sessionVariables.FJ_FALLBACK_HOST = "https://git.deadmade.de";
}
