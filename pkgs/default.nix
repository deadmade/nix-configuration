{pkgs}: {
  ai-usagebar = pkgs.callPackage ./ai-usagebar {};
  helium = pkgs.callPackage ./helium {};
  lumo = pkgs.callPackage ./lumo {};
  claude-science = pkgs.callPackage ./claude-science {};
}
