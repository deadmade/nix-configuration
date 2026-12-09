#!/usr/bin/env bash
# Prints one PASS/FAIL line per checked goal (G1-G5) of deadConvertible's and the installer's evaluated configs; exits 1 on any FAIL.
cd "${1:-.}" || exit 1

expr=$(
  cat <<'EOF'
let
  f = builtins.getFlake (toString ./.);
  inherit (builtins) elem any attrValues concatStringsSep;
  inherit (f.inputs.nixpkgs.lib) splitString;
  ok = name: cond: (if cond then "PASS " else "FAIL ") + name;
  c = f.nixosConfigurations.deadConvertible.config;
  s = c.specialisation.safe-display.configuration or {};
  inst = f.nixosConfigurations.installer or null;
  has = inst != null;
  i = inst.config or {};
  githubKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
in
  concatStringsSep "\n" [
    (ok "G4 deadConvertible initrd has no amdgpu" (!elem "amdgpu" (c.boot.initrd.kernelModules ++ c.boot.initrd.availableKernelModules)))
    (ok "G5 safe-display adds nomodeset" (elem "nomodeset" (s.boot.kernelParams or [])))
    (ok "G5 safe-display has no greetd" ((s.services.greetd.enable or true) == false))
    (ok "G5 nos from safe-display stays in it" ((s.environment.etc.specialisation.text or null) == "safe-display"))
    (ok "G2 installer runs NixOS's default kernel, like the stock ISO" (has && (i.boot.kernelPackages.kernel.version or null) == inst.pkgs.linuxPackages.kernel.version))
    (ok "G2 keymap de, no sshd, flakes on, accept-flake-config" (has
      && (i.console.keyMap or null) == "de"
      && !(i.services.openssh.enable or true)
      && elem "flakes" (i.nix.settings.experimental-features or [])
      && (i.nix.settings.accept-flake-config or false)))
    (ok "G2 GitHub ed25519 host key pinned" (has && any (k: elem "github.com" (k.hostNames or []) && (k.publicKey or null) == githubKey) (attrValues (i.programs.ssh.knownHosts or {}))))
    (ok "G1 install-host on PATH" (has && any (p: (p.name or "") == "install-host") (i.environment.systemPackages or [])))
    (ok "G1 /stick-secrets mounted by label, ro, nofail, 15 s job timeout" (has && any (m:
      (m.where or "") == "/stick-secrets"
      && (m.what or "") == "/dev/disk/by-label/STICK-SECRETS"
      && elem "ro" (splitString "," (m.options or ""))
      && elem "nofail" (splitString "," (m.options or ""))
      && (m.unitConfig.JobTimeoutSec or null) == "15s") (i.systemd.mounts or [])))
    (ok "G1 ISO mounts intact" (has && (i.fileSystems or {}) ? "/iso" && (i.fileSystems or {}) ? "/nix/.ro-store"))
    (ok "G3 installer gets no vars, inputs or outputs" (has && !(any (n: inst._module.specialArgs ? ${n}) ["vars" "inputs" "outputs"])))
  ]
EOF
)

out=$(nix eval --impure --raw --expr "$expr") || exit 1
printf '%s\n' "$out"
[[ $'\n'$out != *$'\n'FAIL* ]]
