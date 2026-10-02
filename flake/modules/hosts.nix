{
  inputs,
  vars,
  systems,
  hostDefinitions,
  projectOutputs,
  ...
}: let
  lib = inputs.nixpkgs.lib;
  hostArgs = import ../lib/host-args.nix {inherit inputs vars systems projectOutputs;};
  mkHost = _hostName: hostConfig:
    lib.nixosSystem {
      system = hostConfig.system;
      specialArgs = hostArgs hostConfig;
      modules =
        (lib.optionals (hostConfig.useSdImageInstaller or false) [
          "${inputs.nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64-installer.nix"
        ])
        ++ hostConfig.nixosModules
        ++ (hostConfig.extraNixosModules or []);
    };
in {
  flake.nixosConfigurations = lib.mapAttrs mkHost hostDefinitions;
}
