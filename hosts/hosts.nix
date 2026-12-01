{
  deadConvertible = {
    system = "x86_64-linux";
    inputs = [
      "hardware"
      "neovim-config"
      "firefox-addons"
      "stylix"
      "nix-index-database"
      "hyprsplit"
      "noctalia"
      "llm-agents"
      "nixsecauditor"
      "nix-jetbrains-plugins"
    ];
    nixosModules = [
      ./deadConvertible/config.nix
    ];
    homeModule = ./deadConvertible/home.nix;
    enableHome = true;
  };

  deadPc = {
    system = "x86_64-linux";
    inputs = [
      "hardware"
      "neovim-config"
      "chiplang-nix"
      "gitluxe"
      "firefox-addons"
      "stylix"
      "nix-index-database"
      "hyprsplit"
      "noctalia"
      "nix-mineral"
      "llm-agents"
      "nixsecauditor"
    ];
    nixosModules = [
      ./deadPc/config.nix
    ];
    homeModule = ./deadPc/home.nix;
    enableHome = true;
  };

  deadPi = {
    system = "aarch64-linux";
    inputs = [
      "hardware"
    ];
    nixosModules = [
      ./deadPi
    ];
    enableHome = false;
    useSdImageInstaller = true;
    extraNixosModules = [
      {
        sdImage.compressImage = false;
      }
    ];
  };

  deadT3 = {
    system = "x86_64-linux";
    inputs = [
      "llm-agents"
    ];
    nixosModules = [
      ./deadT3/config.nix
    ];
    enableHome = false;
  };
}
