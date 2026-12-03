{
  nix = {
    settings = {
      auto-optimise-store = true;
      warn-dirty = false;
    };
  };

  documentation.nixos.enable = false;
}
