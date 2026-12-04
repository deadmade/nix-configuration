{
  inputs,
  vars,
  hostDefinitions,
  projectOutputs,
  ...
}: let
  lib = inputs.nixpkgs.lib;
  hostArgs = import ../lib/host-args.nix {inherit inputs vars projectOutputs;};
  mkHost = _hostName: hostConfig:
    lib.nixosSystem {
      inherit (hostConfig) system;
      specialArgs = hostArgs hostConfig;
      modules =
        (lib.optionals (hostConfig.useSdImage or false) [
          "${inputs.nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64.nix"
        ])
        ++ hostConfig.nixosModules
        ++ (hostConfig.extraNixosModules or []);
    };
in {
  flake.nixosConfigurations = lib.mapAttrs mkHost hostDefinitions;
}
