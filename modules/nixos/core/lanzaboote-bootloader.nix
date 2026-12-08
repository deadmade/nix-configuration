{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  pkiBundle = "/var/lib/sbctl";
  luksDevices = map (d: d.device) (lib.attrValues config.boot.initrd.luks.devices);

  enroll-tpm = pkgs.writeShellApplication {
    name = "enroll-tpm";
    runtimeInputs = with pkgs; [coreutils gnugrep jq openssl sbctl systemd];
    text = ''
      [ "$(id -u)" = 0 ] || exec sudo "$0" "$@"

      own=$(openssl x509 -in ${pkiBundle}/keys/PK/PK.pem -outform DER | base64 -w0)
      if ! sbctl list-enrolled-keys --json | jq -e --arg own "$own" 'any(.PK[]?; .Raw == $own)' >/dev/null; then
        echo "the firmware's PK is not this host's key, so its own keys are not enrolled: put the firmware in Setup Mode and reboot, systemd-boot enrolls them" >&2
        exit 1
      fi
      if ! bootctl status 2>/dev/null | grep -q 'Secure Boot: enabled (user)'; then
        echo "bootctl status does not show 'Secure Boot: enabled (user)': turn Secure Boot on in the firmware, boot, run enroll-tpm again" >&2
        exit 1
      fi

      devices=(${lib.escapeShellArgs luksDevices})
      for dev in "''${devices[@]}"; do
        systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes "$dev"
      done
      echo "reboot: the next boot asks for the PIN"
    '';
  };
in {
  imports = [inputs.lanzaboote.nixosModules.lanzaboote];

  boot.lanzaboote = {
    enable = true;
    inherit pkiBundle;
    configurationLimit = 10;
    autoGenerateKeys.enable = true;
    autoEnrollKeys = {
      enable = true;
      autoReboot = true;
    };
  };

  environment.systemPackages = [pkgs.sbctl enroll-tpm];
}
