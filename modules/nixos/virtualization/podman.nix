{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    lazydocker
    docker-compose
  ];

  virtualisation = {
    podman = {
      enable = true;

      dockerCompat = true;

      defaultNetwork.settings.dns_enabled = true;
      autoPrune = {
        enable = true;
        dates = "weekly";
      };
    };
    containers.enable = true;
  };

  environment.variables.DOCKER_HOST = "unix://$XDG_RUNTIME_DIR/podman/podman.sock";
  environment.etc."environment.d/50-podman.conf".text = ''
    DOCKER_HOST=unix://''${XDG_RUNTIME_DIR}/podman/podman.sock
  '';
}
