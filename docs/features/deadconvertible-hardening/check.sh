#!/usr/bin/env bash
# Prints one PASS/FAIL line per checked property of deadConvertible's evaluated NixOS and Home Manager config, prefixed with its goal (G1-G9); exits 1 on any FAIL.
cd "${1:-.}" || exit 1

nixos=$(
  cat <<'EOF'
caches: c: let
  inherit (builtins) all any attrValues concatStringsSep elem match;
  ok = name: cond: (if cond then "PASS " else "FAIL ") + name;
  has = re: s: match ".*${re}.*" s != null;
  fw = c.networking.firewall;
  sysctl = c.boot.kernel.sysctl;
  params = c.boot.kernelParams;
  kmods = c.environment.etc."modprobe.d/nix-mineral_disable-kmodules.conf".text or "";
  fsOpts = p: c.fileSystems.${p}.options or [];
  execDirs = ["/home/deadmade/projects" "/home/deadmade/.t3" "/home/deadmade/.claude" "/home/deadmade/.local/share/zed"];
  ownedDirs = execDirs ++ ["/home/deadmade/.local" "/home/deadmade/.local/share"];
  gitText = c.environment.etc.gitconfig.text or null;
  lockRoot = c.system.activationScripts.lockRoot or {};
  noPorts = f: (f.allowedTCPPorts or []) == [] && (f.allowedUDPPorts or []) == []
    && (f.allowedTCPPortRanges or []) == [] && (f.allowedUDPPortRanges or []) == [];
  nm = c.networking.networkmanager;
  resolve = c.services.resolved.settings.Resolve or {};
  dns = resolve.DNS or [];
in
  concatStringsSep "\n" [
    (ok "G1 sshd off" (!c.services.openssh.enable))
    (ok "G4 Bluetooth off" (!c.hardware.bluetooth.enable && !c.services.blueman.enable))
    (ok "G5 Podman off" (!c.virtualisation.podman.enable))
    (ok "G5 no 32-bit graphics" (!c.hardware.graphics.enable32Bit))
    (ok "G1 firewall on, only lo trusted, no inbound ports"
      (fw.enable && fw.trustedInterfaces == ["lo"] && noPorts fw && all noPorts (attrValues fw.interfaces)))
    (ok "G1 firewall allowPing off" (!fw.allowPing))
    (ok "G1 Tailscale shields-up" (elem "--shields-up" c.services.tailscale.extraSetFlags))
    (ok "G2 Wi-Fi MAC per network" ((nm.wifi.macAddress or null) == "stable-ssid"))
    (ok "G2 DHCP sends no hostname and no machine-wide DUID"
      ((nm.connectionConfig."ipv4.dhcp-send-hostname" or true) == false
        && (nm.connectionConfig."ipv6.dhcp-send-hostname" or true) == false
        && (nm.connectionConfig."ipv6.dhcp-duid" or null) == "stable-uuid"))
    (ok "G3 resolved: strict DNS over TLS to Quad9 for all lookups"
      (c.services.resolved.enable && (resolve.DNSOverTLS or null) == "true"
        && dns != [] && all (d: match ".*#dns\\.quad9\\.net" d != null) dns
        && elem "~." (resolve.Domains or []) && nm.dns == "none" && (nm.settings.main.systemd-resolved or true) == false))
    (ok "G3 no LLMNR or multicast DNS" ((resolve.LLMNR or null) == "false" && (resolve.MulticastDNS or null) == "false"))
    (ok "G7 only root is a trusted Nix user" (c.nix.settings.trusted-users == ["root"]))
    (ok "G7 flake caches are system settings"
      (all (s: elem s (c.nix.settings.substituters or [])) caches.extra-substituters
        && all (k: elem k (c.nix.settings.trusted-public-keys or [])) caches.extra-trusted-public-keys))
    (ok "G8 fwupd on" c.services.fwupd.enable)
    (ok "G6 lid close suspends when docked" ((c.services.logind.settings.Login.HandleLidSwitchDocked or null) == "suspend"))
    (ok "G2 Ethernet MAC random" ((nm.ethernet.macAddress or null) == "random"))
    (ok "G3 DNSSEC on" ((resolve.DNSSEC or null) == "true"))
    (ok "G5 ptrace off" ((sysctl."kernel.yama.ptrace_scope" or null) == "3"))
    (ok "G5 SysRq SAK only" ((sysctl."kernel.sysrq" or null) == "4"))
    (ok "G5 /proc/<pid>/mem forced writes never" (elem "proc_mem.force_override=never" params))
    (ok "G4 Bluetooth kernel modules disabled" (has "install btusb " kmods && has "install bluetooth " kmods))
    (ok "G5 Intel ME kernel modules disabled" (has "install mei " kmods))
    (ok "G4 Thunderbolt and FireWire modules disabled" (has "install thunderbolt " kmods && has "install firewire_core " kmods))
    (ok "G4 IOMMU and early PCI DMA parameters off" (!any (p: elem p ["iommu=force" "iommu.strict=1" "amd_iommu=force_isolation" "efi=disable_early_pci_dma"]) params))
    (ok "G5 SMT off" (elem "mitigations=auto,nosmt" params))
    (ok "G5 no panic parameters" (!any (p: elem p ["panic_on_warn=1" "oops=panic" "panic=-1"]) params))
    (ok "G5 git keeps symlinks"
      (all (g: (g.core.symlinks or true) != false) c.programs.git.config && (gitText == null || !has "symlinks = false" gitText)))
    (ok "G5 home, tmp, var noexec" (all (p: elem "noexec" (fsOpts p)) ["/home" "/tmp" "/var"] && !c.boot.tmp.useTmpfs))
    (ok "G5 four exec folders, nofail"
      (all (p: let o = fsOpts p; in all (x: elem x o) ["bind" "exec" "nosuid" "nodev" "nofail"] && !elem "noexec" o) execDirs))
    (ok "G5 exec folders owned by deadmade"
      (all (p: any (r: match "d ${p} :0755 deadmade [^ ]+ -" r != null) c.systemd.tmpfiles.rules) ownedDirs))
    (ok "G5 bind-mount assertion present" (any (a: has "nix-mineral\\.filesystems\\.normal" a.message) c.assertions))
    (ok "G5 swappiness minimal" ((sysctl."vm.swappiness" or null) == "1"))
    (ok "G5 bind mounts only bind their own path"
      (all (f: !elem "bind" f.options || f.device == f.mountPoint) (attrValues c.fileSystems)))
    (ok "G5 Brave remote debugging off" (((builtins.fromJSON (c.environment.etc."brave/policies/managed/extra.json".text or "{}")).RemoteDebuggingAllowed or true) == false))
    (ok "G1 kernel ignores ping (IPv4 and IPv6)"
      ((sysctl."net.ipv4.icmp_echo_ignore_all" or null) == "1" && (sysctl."net.ipv6.icmp.echo_ignore_all" or null) == "1"))
    (ok "G7 root locked"
      (c.users.users.root.hashedPassword == "!" && elem "users" (lockRoot.deps or [])
        && has "usermod -p '!' root" (lockRoot.text or "")))
    (ok "G7 TPM enrollment keeps af_alg and algif_skcipher" (!has "install af_alg " kmods && !has "install algif_skcipher " kmods))
    (ok "G7 Nix limited to wheel" (c.nix.settings.allowed-users == ["@wheel"]))
  ]
EOF
)

home=$(
  cat <<'EOF'
h: let
  inherit (builtins) concatStringsSep match;
  ok = name: cond: (if cond then "PASS " else "FAIL ") + name;
  n = h.programs.noctalia.settings;
  idle = n.idle.behavior;
  lwOverrides = h.home.file.".librewolf/librewolf.overrides.cfg".text or "";
in
  concatStringsSep "\n" [
    (ok "G6 idle lock 120 s, screen off 150 s, lock-and-suspend 600 s"
      (idle.lock.enabled && idle.lock.action == "lock" && idle.lock-and-suspend.action == "lock_and_suspend"
        && idle.lock.timeout == 120.0 && idle.screen-off.enabled && idle.screen-off.timeout == 150.0
        && idle.lock-and-suspend.enabled && idle.lock-and-suspend.timeout == 600.0))
    (ok "G6 lock screen on eDP-1" (n.lockscreen.monitors == ["eDP-1"]))
    (ok "G5 Librewolf remote debugging off"
      (match ".*pref\\(\"devtools\\.debugger\\.remote-enabled\", false\\);.*" lwOverrides != null
        && match ".*remote-enabled\", true\\).*" lwOverrides == null))
  ]
EOF
)

caches=$(nix eval --json --file flake.nix nixConfig) || exit 1
out=$(nix eval --raw .#nixosConfigurations.deadConvertible.config --apply "($nixos) (builtins.fromJSON ''$caches'')") || exit 1
hout=$(nix eval --raw '.#nixosConfigurations.deadConvertible.config.home-manager.users.deadmade' --apply "$home") || exit 1
out=$(printf '%s\n%s' "$out" "$hout")
printf '%s\n' "$out" | grep -v '^$'
[[ $'\n'$out != *$'\n'FAIL* ]]
