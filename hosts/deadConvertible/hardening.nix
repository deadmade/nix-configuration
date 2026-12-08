{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  caches = (import ../../flake.nix).nixConfig;
  home = "/home/deadmade";
  execDirs = ["${home}/projects" "${home}/.t3" "${home}/.claude" "${home}/.local/share/zed"];
in {
  imports = [inputs.nix-mineral.nixosModules.nix-mineral];

  nix-mineral = {
    enable = true;
    preset = "default";
    settings = {
      system.proc-mem-force = "never";
      kernel = {
        sysrq = "sak";
        oops-panic = false;
        strict-iommu = false;
        amd-iommu-force-isolation = false;
        busmaster-bit = true;
      };
      debug = {
        panic-reboot = false;
        quiet-boot = false;
      };
      etc.harden-gitconfig = false;
    };
    kernel-modules.disable = {
      bluetooth-related = true;
      intelme-related = true;
      algif-related = false;
    };
    extras.system = {
      lock-root = true;
      minimize-swapping = true;
    };
    filesystems.normal =
      lib.genAttrs execDirs (_: {
        enable = true;
        options = {
          noexec = false;
          exec = true;
          nofail = true;
        };
      })
      // {"/home".options.bind = false;};
  };

  systemd.tmpfiles.rules =
    map (p: "d ${p} :0755 deadmade ${config.users.users.deadmade.group} -")
    (execDirs ++ ["${home}/.local" "${home}/.local/share"]);

  system.activationScripts.lockRoot = {
    deps = ["users"];
    text = "${pkgs.shadow}/bin/usermod -p '!' root";
  };

  assertions = [
    {
      assertion = lib.all (f: !lib.elem "bind" f.options || f.device == f.mountPoint) (lib.attrValues config.fileSystems);
      message = "A bind mount in fileSystems binds a different path than its own mount point; nix-mineral's bind mounts of /home, /tmp, /var and the exec folders collide with the disk layout. Set nix-mineral.filesystems.normal.\"<path>\".options.bind = false for the colliding path.";
    }
    {
      assertion = !config.boot.tmp.useTmpfs;
      message = "boot.tmp.useTmpfs mounts /tmp without noexec and replaces nix-mineral's noexec /tmp bind; keep it off on deadConvertible.";
    }
  ];

  networking.firewall = {
    allowPing = false;
    allowedTCPPorts = lib.mkForce [];
    allowedUDPPorts = lib.mkForce [];
  };

  services.tailscale.extraSetFlags = ["--shields-up"];

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNS = [
        "9.9.9.9#dns.quad9.net"
        "149.112.112.112#dns.quad9.net"
        "2620:fe::fe#dns.quad9.net"
        "2620:fe::9#dns.quad9.net"
      ];
      DNSOverTLS = "true";
      Domains = ["~."];
      LLMNR = "false";
      MulticastDNS = "false";
    };
  };

  networking.networkmanager = {
    dns = lib.mkForce "none";
    settings.main.systemd-resolved = false;
    wifi.macAddress = "stable-ssid";
    connectionConfig = {
      "ipv4.dhcp-send-hostname" = false;
      "ipv6.dhcp-send-hostname" = false;
      "ipv6.dhcp-duid" = "stable-uuid";
    };
  };

  nix.settings = {
    trusted-users = lib.mkForce ["root"];
    substituters = caches.extra-substituters;
    trusted-public-keys = caches.extra-trusted-public-keys;
  };

  services.fwupd.enable = lib.mkForce true;

  services.logind.settings.Login.HandleLidSwitchDocked = "suspend";

  programs.chromium.extraOpts.RemoteDebuggingAllowed = false;
}
