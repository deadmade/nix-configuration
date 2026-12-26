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
      "hyprexpo"
      "noctalia"
      "luciole"
      "nixcord"
      "nix-mineral"
      "llm-agents"
      "nixsecauditor"
      "disko"
      "lanzaboote"
      "sops-nix"
    ];
    nixosModules = [
      ./deadConvertible/config.nix
    ];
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
      "hyprexpo"
      "noctalia"
      "luciole"
      "nixcord"
      "nix-mineral"
      "llm-agents"
      "nixsecauditor"
      "nix-jetbrains-plugins"
      "sops-nix"
      "nixarr"
    ];
    nixosModules = [
      ./deadPc/config.nix
    ];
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
  };

  deadT3 = {
    system = "x86_64-linux";
    inputs = [
      "llm-agents"
      "sops-nix"
    ];
    nixosModules = [
      ./deadT3/config.nix
    ];
  };
}
