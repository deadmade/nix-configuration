{
  lib,
  pkgs,
  ...
}: let
  install-host = pkgs.writeShellApplication {
    name = "install-host";
    runtimeInputs = with pkgs; [git openssh coreutils networkmanager];
    text = ''
      host=''${1:?usage: install-host <host> [key, default /stick-secrets/github-key]}
      key=''${2:-/stick-secrets/github-key}
      repo=$HOME/nix-configuration

      nm-online -q -t 60 || {
        echo 'no network: run nmtui, then install-host again' >&2
        exit 1
      }

      eval "$(ssh-agent -s)"
      trap 'ssh-agent -k >/dev/null' EXIT
      sudo cat "$key" | ssh-add -

      if [ -d "$repo" ]; then
        git -C "$repo" pull --ff-only
      else
        git clone git@github.com:deadmade/nix-configuration.git "$repo"
      fi

      echo "installing $host from $(git -C "$repo" log -1 --oneline); Enter to go on, Ctrl-C to stop"
      read -r _

      "$repo/hosts/install.sh" "$host"

      if [ -e /stick-secrets/wifi.nmconnection ]; then
        sudo install -D -m600 /stick-secrets/wifi.nmconnection /mnt/etc/NetworkManager/system-connections/wifi.nmconnection
      fi
    '';
  };
in {
  console.keyMap = "de";
  services.openssh.enable = lib.mkForce false;

  nix.settings = {
    experimental-features = ["nix-command" "flakes"];
    accept-flake-config = true;
  };

  programs.ssh.knownHosts.github = {
    hostNames = ["github.com"];
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
  };

  # x-systemd.device-timeout is ignored in a unit file; without the job timeout a missing partition stalls NetworkManager for minutes.
  systemd.mounts = [
    {
      what = "/dev/disk/by-label/STICK-SECRETS";
      where = "/stick-secrets";
      type = "ext4";
      options = "ro,nofail";
      unitConfig.JobTimeoutSec = "15s";
    }
  ];

  systemd.services.stick-wifi-profile = {
    serviceConfig.Type = "oneshot";
    wants = ["stick\\x2dsecrets.mount"];
    after = ["stick\\x2dsecrets.mount"];
    before = ["NetworkManager.service"];
    wantedBy = ["NetworkManager.service"];
    unitConfig.ConditionPathExists = "/stick-secrets/wifi.nmconnection";
    script = "install -m600 /stick-secrets/wifi.nmconnection /etc/NetworkManager/system-connections/wifi.nmconnection";
  };

  environment.systemPackages = [install-host];
}
