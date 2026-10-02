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
      "nixsecauditor"
      "llm-agents"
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
      "nixsecauditor"
      "llm-agents"
      "solaar"
    ];
    nixosModules = [
      ./deadPc/config.nix
    ];
    homeModule = ./deadPc/home.nix;
    enableHome = true;
  };

  deadWsl = {
    system = "x86_64-linux";
    inputs = [
      "nixos-wsl"
      "nix-index-database"
      "llm-agents"
    ];
    nixosModules = [
      ./deadWsl/config.nix
    ];
    homeModule = ./deadWsl/home.nix;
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

  deadServer = {
    system = "x86_64-linux";
    inputs = [
      "hardware"
      "nixsecauditor"
    ];
    nixosModules = [
      ./deadServer/config.nix
    ];
    enableHome = false;
  };
}
