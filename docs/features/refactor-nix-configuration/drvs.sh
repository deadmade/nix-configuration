#!/usr/bin/env bash
# Prints one "name value" line per flake output the cleanup must not change.
cd "${1:-.}" || exit 1

ev() {
  local out
  if out=$(nix eval "$@" 2>&1); then printf '%s' "$out" | tail -1; else printf 'FAIL %s' "$(printf '%s' "$out" | tail -1)"; fi
}

# Registries are <domain>.<module>, or a bare <module> when the domain dir is itself a module (a function).
# flake-parts wraps typed module outputs, possibly repeatedly, as {[_class _file] imports = [value]}.
names='a: let un = v: if builtins.isAttrs v && builtins.removeAttrs v ["_class" "_file" "imports"] == {} && v ? imports && builtins.length v.imports == 1 then un (builtins.head v.imports) else v; in builtins.concatMap (d: let u = un a.${d}; in if builtins.isFunction u then [d] else map (m: "${d}.${m}") (builtins.attrNames u)) (builtins.attrNames a)'

for h in deadPc deadConvertible deadPi deadT3 deadMon; do
  printf '%s %s\n' "$h" "$(ev --raw ".#nixosConfigurations.$h.config.system.build.toplevel.drvPath")"
done
for h in deadPc deadConvertible; do
  printf 'home@%s %s\n' "$h" "$(ev --raw ".#homeConfigurations.\"deadmade@$h\".activationPackage.drvPath")"
done
printf 'devShell %s\n' "$(ev --raw .#devShells.x86_64-linux.default.drvPath)"
printf 'nixosModules %s\n' "$(ev --json .#nixosModules --apply "$names")"
printf 'homeManagerModules %s\n' "$(ev --json .#homeManagerModules --apply "$names")"
printf 'deployNodes %s\n' "$(ev --json .#deploy.nodes --apply 'ns: builtins.mapAttrs (_: n: builtins.hashString "sha256" "${n.hostname}@${n.sshUser}") ns')"
printf 'deadT3.net0 %s\n' "$(ev --raw .#nixosConfigurations.deadT3.config.proxmox.qemuConf.net0 --apply 'builtins.hashString "sha256"')"
printf 'deadMon.net0 %s\n' "$(ev --raw .#nixosConfigurations.deadMon.config.proxmox.qemuConf.net0 --apply 'builtins.hashString "sha256"')"
