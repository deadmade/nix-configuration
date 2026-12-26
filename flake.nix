{
  description = "Deadmades's NixOS config";

  nixConfig = {
    extra-substituters = [
      "https://cache.nixos.org?priority=10"
      "https://noctalia.cachix.org"
      "https://cache.numtide.com"
    ];
    extra-trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  inputs = {
    flake-parts = {
      type = "github";
      owner = "hercules-ci";
      repo = "flake-parts";
    };

    nixpkgs = {
      type = "github";
      owner = "nixos";
      repo = "nixpkgs";
      ref = "nixos-26.11";
    };

    nixpkgs-unstable = {
      type = "github";
      owner = "nixos";
      repo = "nixpkgs";
      ref = "nixos-unstable";
    };

    home-manager = {
      type = "github";
      owner = "nix-community";
      repo = "home-manager";
      ref = "release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hardware = {
      type = "github";
      owner = "nixos";
      repo = "nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      type = "github";
      owner = "nix-community";
      repo = "stylix";
      ref = "release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    neovim-config = {
      type = "github";
      owner = "deadmade";
      repo = "neovim-configuration";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    git-hooks = {
      type = "github";
      owner = "cachix";
      repo = "git-hooks.nix";
      ref = "master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    llm-agents = {
      type = "github";
      owner = "numtide";
      repo = "llm-agents.nix";
      ref = "main";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia/cachix";
    };

    luciole = {
      url = "github:noctalia-dev/luciole/cachix";
    };

    hyprsplit = {
      url = "github:shezdy/hyprsplit";
      flake = false;
    };

    hyprexpo = {
      url = "github:sandwichfarm/hyprexpo";
      flake = false;
    };

    chiplang-nix = {
      type = "github";
      owner = "deadmade";
      repo = "chiplang-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    gitluxe = {
      url = "git+ssh://git@github.com/deadmade/gitluxe";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-private = {
      url = "git+ssh://git@github.com/deadmade/nix-private";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixcord = {
      url = "github:FlameFlag/nixcord";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-jetbrains-plugins = {
      url = "github:nix-community/nix-jetbrains-plugins";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixsecauditor = {
      url = "github:unnamed-systems/nixsecauditor";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-mineral = {
      type = "github";
      owner = "cynicsketch";
      repo = "nix-mineral";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    deploy-rs = {
      type = "github";
      owner = "serokell";
      repo = "deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix/d5abe5e53200ad48254e8e6bd95e6cef94e66577";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixarr = {
      type = "github";
      owner = "rasmus-kirk";
      repo = "nixarr";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {flake-parts, ...}:
    flake-parts.lib.mkFlake {inherit inputs;} {
      imports = [
        ./flake/modules/constants.nix
        ./flake/modules/exports.nix
        ./flake/modules/hosts.nix
        ./flake/modules/per-system.nix
        ./flake/modules/deploy.nix
        ./flake/modules/installer.nix
      ];
    };
}
