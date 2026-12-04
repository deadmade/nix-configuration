#!/usr/bin/env bash
# Prints one PASS/FAIL line per checked property of deadPi's evaluated config, prefixed with its finding (F1-F5); exits 1 on any FAIL.
cd "${1:-.}" || exit 1

expr=$(
  cat <<'EOF'
c: let
  inherit (builtins) all any attrValues concatStringsSep elem elemAt filter head isAttrs isList isString length match split;
  ok = name: cond: (if cond then "PASS " else "FAIL ") + name;
  last = l: elemAt l (length l - 1);
  ssh = c.services.openssh;
  admin = c.users.users.admin;
  rulesForAdmin = filter (r: elem "admin" r.users || any (g: elem g ([admin.group] ++ admin.extraGroups)) r.groups) c.security.sudo.extraRules;
  nopasswd = r: all (cmd: isAttrs cmd && elem "NOPASSWD" cmd.options) r.commands;
  rs = c.services.restic.server;
  htSecrets = filter (s: s.path == rs.htpasswd-file) (attrValues c.sops.secrets);
  fstab = filter isString (split "\n" c.environment.etc.fstab.text);
  fstabLines = mp: filter (l: match "[^ ]+ ${mp} .*" l != null) fstab;
  nofail = mp: let ls = fstabLines mp; in ls != [] && all (l: match ".*[ ,]nofail[, ].*" l != null) ls;
  disks = ["/mnt/disks/sda1" "/mnt/disks/sdb1" "/mnt/disks/sdc1"];
  storageRequires = d: let ls = fstabLines "/storage"; in ls != [] && all (l: match ".*x-systemd\\.requires-mounts-for=${d}[, ].*" l != null) ls;
  rmf = c.systemd.services.restic-rest-server.unitConfig.RequiresMountsFor or [];
in
  concatStringsSep "\n" [
    (ok "F1 no getty autologin" (c.services.getty.autologinUser == null))
    (ok "F1 wheel sudo needs a password" c.security.sudo.wheelNeedsPassword)
    (ok "F1 root has no initial password in the config" (c.users.users.root.initialHashedPassword == null))
    (ok "F1 sshd on port 22 and open in the firewall, key-only, no root login" (ssh.enable && ssh.openFirewall && elem 22 ssh.ports
      && ssh.settings.PermitRootLogin == "no" && !ssh.settings.PasswordAuthentication && !ssh.settings.KbdInteractiveAuthentication))
    (ok "F1 admin has an authorized key and is a trusted Nix user" (admin.openssh.authorizedKeys.keys != [] && elem "admin" c.nix.settings.trusted-users))
    (ok "F1 the last sudo rule that applies to admin is NOPASSWD" (rulesForAdmin != [] && nopasswd (last rulesForAdmin)))
    (ok "F1 console login refuses empty passwords" (!c.security.pam.services.login.allowNullPassword))
    (ok "F1 only admin may log in over SSH and is the only trusted Nix user besides root"
      (ssh.settings.AllowUsers == ["admin"] && filter (u: u != "root") c.nix.settings.trusted-users == ["admin"]))
    (ok "F1 installer defaults gone: docs off, NetworkManager off, variant not installer"
      (!c.documentation.nixos.enable && !c.networking.networkmanager.enable && c.system.nixos.variant_id != "installer"))
    (ok "F2 rest-server requires auth" (!(elem "--no-auth" rs.extraFlags) && rs.htpasswd-file != null))
    (ok "F2 htpasswd is a sops secret owned by restic that restarts rest-server"
      (length htSecrets == 1 && (head htSecrets).owner == "restic" && elem "restic-rest-server.service" (head htSecrets).restartUnits))
    (ok "F2 /metrics stays open for Alloy" (rs.prometheus && elem "--prometheus-no-auth" rs.extraFlags))
    (ok "F3 push-password restarts Alloy" (elem "alloy.service" c.sops.secrets.push-password.restartUnits))
    (ok "F4 automatic Nix GC deletes old generations" (c.nix.gc.automatic && match ".*--delete-older-than [0-9]+d.*" c.nix.gc.options != null))
    (ok "F5 the three disks and /storage are nofail" (all nofail (disks ++ ["/storage"])))
    (ok "F5 /storage requires all three disks" (all storageRequires disks))
    (ok "F5 rest-server requires /storage mounted" (elem "/storage" (if isList rmf then rmf else [rmf])))
  ]
EOF
)

out=$(nix eval --raw .#nixosConfigurations.deadPi.config --apply "$expr") || exit 1
printf '%s\n' "$out"
[[ $'\n'$out != *$'\n'FAIL* ]]
