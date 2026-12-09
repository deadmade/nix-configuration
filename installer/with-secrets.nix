{
  flake,
  secrets,
}:
(flake.nixosConfigurations.installer.extendModules {
  modules = [
    (import ./iso-secrets.nix (builtins.path {
      path = /. + secrets;
      name = "stick-secrets";
    }))
  ];
})
.config
.system
.build
.image
