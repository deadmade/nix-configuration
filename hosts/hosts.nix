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
      "nix-mineral"
      "llm-agents"
      "nixsecauditor"
      "disko"
      "lanzaboote"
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
      "nix-jetbrains-plugins"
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
      "sops-nix"
    ];
    nixosModules = [
      ./deadPi
    ];
    enableHome = false;
    useSdImage = true;
    extraNixosModules = [
      {
        sdImage.compressImage = false;
      }
    ];
  };

  deadMon = {
    system = "x86_64-linux";
    inputs = [
      "sops-nix"
    ];
    nixosModules = [
      ./deadMon/config.nix
    ];
    enableHome = false;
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
