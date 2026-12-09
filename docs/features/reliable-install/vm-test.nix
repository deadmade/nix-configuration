{flake}: let
  pkgs = flake.inputs.nixpkgs.legacyPackages.x86_64-linux;
  installerNode = {
    imports = [../../../installer/config.nix];
    networking.networkmanager.enable = true;
    users.users.nixos = {
      isNormalUser = true;
      extraGroups = ["wheel"];
    };
    security.sudo.wheelNeedsPassword = false;
  };
  testSecrets = pkgs.runCommand "test-stick-secrets" {nativeBuildInputs = [pkgs.openssh pkgs.networkmanager];} ''
    mkdir $out
    ssh-keygen -q -t ed25519 -N "" -f $out/github-key
    rm $out/github-key.pub
    nmcli --offline connection add type wifi con-name test-wifi ssid test-ssid wifi-sec.key-mgmt wpa-psk wifi-sec.psk test-pass > $out/wifi.nmconnection
  '';
in
  pkgs.testers.runNixOSTest {
    name = "reliable-install-installer";

    nodes = {
      withSecrets = {
        imports = [installerNode];
        virtualisation.emptyDiskImages = [64];
      };
      bare = installerNode;
      fromIso.imports = [installerNode (import ../../../installer/iso-secrets.nix testSecrets)];
    };

    testScript = ''
      withSecrets.start()
      withSecrets.wait_for_unit("multi-user.target")
      withSecrets.succeed("mkfs.ext4 -q -L STICK-SECRETS /dev/vdb")
      withSecrets.succeed("mkdir /tmp/stick && mount /dev/vdb /tmp/stick")
      withSecrets.succeed("nmcli --offline connection add type wifi con-name test-wifi ssid test-ssid wifi-sec.key-mgmt wpa-psk wifi-sec.psk test-pass > /tmp/stick/wifi.nmconnection")
      withSecrets.succeed("ssh-keygen -q -t ed25519 -N ''' -f /tmp/stick/github-key")
      withSecrets.succeed("chown root:root /tmp/stick/github-key /tmp/stick/wifi.nmconnection && chmod 600 /tmp/stick/github-key /tmp/stick/wifi.nmconnection")
      withSecrets.succeed("umount /tmp/stick")
      withSecrets.shutdown()

      withSecrets.start()
      withSecrets.wait_for_unit("multi-user.target")
      withSecrets.succeed("findmnt -n -o OPTIONS /stick-secrets | grep -Eq '(^|,)ro(,|$)'")
      assert withSecrets.succeed("stat -c %a /etc/NetworkManager/system-connections/wifi.nmconnection").strip() == "600"
      withSecrets.succeed("nmcli -t -f NAME connection show | grep -qx test-wifi")
      status, out = withSecrets.execute("su - nixos -c 'install-host test 2>&1'")
      print(out)
      assert status != 0, "install-host reached GitHub without a route"
      assert "Identity added" in out, "install-host did not load the key"

      bare.start()
      bare.wait_for_unit("NetworkManager.service", timeout=60)
      bare.succeed("journalctl -u stick-wifi-profile | grep -q 'unmet condition'")

      fromIso.start()
      fromIso.wait_for_unit("multi-user.target")
      assert fromIso.succeed("stat -c '%a %U' /stick-secrets/github-key").strip() == "600 root"
      fromIso.succeed("nmcli -t -f NAME connection show | grep -qx test-wifi")
      status, out = fromIso.execute("su - nixos -c 'install-host test 2>&1'")
      print(out)
      assert "Identity added" in out, "install-host did not load the key from the ISO"
    '';
  }
