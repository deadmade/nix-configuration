#!/usr/bin/env bash
# Prints one PASS/FAIL line per required fact of deadConvertible's disko, LUKS and lanzaboote config; exits 1 on any FAIL.
cd "${1:-.}" || exit 1

expr=$(
  cat <<'EOF'
c: let
  inherit (builtins) all any concatStringsSep elem substring stringLength;
  ok = name: cond: (if cond then "PASS " else "FAIL ") + name;
  hasPrefix = p: s: substring 0 (stringLength p) s == p;
  disk = c.disko.devices.disk.main or {};
  parts = disk.content.partitions or {};
  esp = parts.ESP or {};
  subvols = parts.luks.content.content.subvolumes or {};
  luks = c.boot.initrd.luks.devices.crypted or {};
  lz = c.boot.lanzaboote or {};
  enroll = lz.autoEnrollKeys or {};
  fs = mp: c.fileSystems.${mp} or {};
  btrfsSubvol = mp: sv: let f = fs mp; o = f.options or []; in
    f.device or null == "/dev/mapper/crypted" && f.fsType or null == "btrfs"
    && elem "subvol=${sv}" o && elem "compress=zstd" o && elem "noatime" o;
  devices = map (f: f.device or "") (builtins.attrValues c.fileSystems) ++ map (s: s.device or "") c.swapDevices;
in
  concatStringsSep "\n" [
    (ok "disk is /dev/nvme0n1" (disk.device or null == "/dev/nvme0n1"))
    (ok "ESP is a 2G EF00 vfat partition on /boot" (esp.size or null == "2G" && esp.type or null == "EF00"
      && esp.content.format or null == "vfat" && esp.content.mountpoint or null == "/boot"))
    (ok "ESP is mounted root-only" (elem "umask=0077" ((fs "/boot").options or [])))
    (ok "root is btrfs subvol /root on /dev/mapper/crypted" (btrfsSubvol "/" "/root"))
    (ok "home and nix are btrfs subvolumes" (btrfsSubvol "/home" "/home" && btrfsSubvol "/nix" "/nix"))
    (ok "swapfile of 8G inside the LUKS volume" ((subvols."/swap".swap.swapfile.size or null) == "8G"
      && any (s: hasPrefix "/.swapvol/" (s.device or "")) c.swapDevices))
    (ok "LUKS allows discards and tries the TPM" ((luks.allowDiscards or false) && elem "tpm2-device=auto" (luks.crypttabExtraOpts or [])))
    (ok "initrd TPM2 support on" c.boot.initrd.systemd.tpm2.enable)
    (ok "lanzaboote on with own keys auto-provisioned" ((lz.enable or false) && lz.pkiBundle or null == "/var/lib/sbctl"
      && (lz.autoGenerateKeys.enable or false) && (enroll.enable or false) && (enroll.autoReboot or false)
      && (enroll.includeMicrosoftKeys or false)))
    (ok "ESP keeps 10 generations" (lz.configurationLimit or null == 10))
    (ok "systemd-boot enrolls the prepared keys" (lz.settings.secure-boot-enroll or null == "force"))
    (ok "GRUB and systemd-boot off" (!c.boot.loader.grub.enable && !c.boot.loader.systemd-boot.enable))
    (ok "sbctl installed" (any (p: (p.pname or "") == "sbctl") c.environment.systemPackages))
    (ok "enroll-tpm installed" (any (p: (p.name or "") == "enroll-tpm") c.environment.systemPackages))
    (ok "no by-uuid mounts left from hardware-configuration" (all (d: !hasPrefix "/dev/disk/by-uuid/" d) devices))
    (ok "switch refused without the LUKS partition" (hasPrefix "[ -e /dev/disk/by-partlabel/disk-main-luks ]"
      (c.system.preSwitchChecks.diskoLayout or "")))
    (ok "stateVersion is 24.11" (c.system.stateVersion == "24.11"))
  ]
EOF
)

out=$(nix eval --raw .#nixosConfigurations.deadConvertible.config --apply "$expr") || exit 1
printf '%s\n' "$out"
[[ $'\n'$out != *$'\n'FAIL* ]]
