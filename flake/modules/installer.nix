{inputs, ...}: let
  lib = inputs.nixpkgs.lib;
  installer = lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal-new-kernel-no-zfs.nix"
      ../../installer/config.nix
    ];
  };
in {
  flake.nixosConfigurations.installer = installer;

  perSystem = {
    system,
    pkgs,
    ...
  }:
    lib.optionalAttrs (system == "x86_64-linux") {
      packages.installer-iso = installer.config.system.build.image;
      packages.make-stick = pkgs.writeShellApplication {
        name = "make-stick";
        runtimeInputs = with pkgs; [util-linux e2fsprogs networkmanager coreutils openssh];
        text = "iso=${installer.config.system.build.image}/${installer.config.image.filePath}\n" + builtins.readFile ../../installer/make-stick.sh;
      };
      packages.make-iso = pkgs.writeShellApplication {
        name = "make-iso";
        runtimeInputs = with pkgs; [coreutils networkmanager openssh];
        text = "flake=${inputs.self}\ninstaller=${../../installer}\nimageFile=${installer.config.image.filePath}\n" + builtins.readFile ../../installer/make-iso.sh;
      };
    };
}
