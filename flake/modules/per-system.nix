{inputs, ...}: {
  perSystem = {
    pkgs,
    system,
    ...
  }: let
    pre-commit-check = inputs.git-hooks.lib.${system}.run {
      src = ../..;
      hooks = {
        alejandra.enable = true;
        deadnix.enable = true;
        check-merge-conflicts.enable = true;
        convco.enable = true;
        check-added-large-files = {
          enable = true;

          args = ["--maxkb=20000"];
        };
        end-of-file-fixer.enable = true;
        trufflehog.enable = true;
      };
    };

    helium-update = pkgs.writeShellScriptBin "helium-update" ''
      exec "$(${pkgs.git}/bin/git rev-parse --show-toplevel)/pkgs/helium/update.sh" "$@"
    '';

    lumo-update = pkgs.writeShellScriptBin "lumo-update" ''
      exec "$(${pkgs.git}/bin/git rev-parse --show-toplevel)/pkgs/lumo/update.sh" "$@"
    '';
  in {
    formatter = pkgs.alejandra;

    packages.helium = pkgs.callPackage ../../pkgs/helium {};
    packages.lumo = pkgs.callPackage ../../pkgs/lumo {};

    packages.claude-science =
      (import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      })
      .callPackage
      ../../pkgs/claude-science {};

    devShells.default = pkgs.mkShell {
      shellHook =
        pre-commit-check.shellHook
        + ''
          "$(${pkgs.git}/bin/git rev-parse --show-toplevel)/pkgs/helium/check.sh" || true
          "$(${pkgs.git}/bin/git rev-parse --show-toplevel)/pkgs/lumo/check.sh" || true
        '';
      buildInputs = pre-commit-check.enabledPackages;
      packages = with pkgs; [
        lazygit
        ripgrep
        curl
        helium-update
        lumo-update
      ];
    };
  };
}
