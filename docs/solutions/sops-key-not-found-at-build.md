# Host build fails: `secret <name> in …yaml is not valid: the key '<name>' cannot be found`

- **Seen:** 2026-12-04, `nix build .#nixosConfigurations.deadPi.config.system.build.toplevel` after declaring
  `sops.secrets.restic-htpasswd`; the error comes from `…-manifest.json.drv`. `nix eval` of the same config passes.
- **Cause:** sops-nix's `sops.validateSopsFiles` (default `true`) runs `sops-install-secrets -check-mode=sopsfile` at
  build time, which looks up every declared secret's key in its sops file without decrypting it (pinned sops-nix
  `pkgs/sops-install-secrets/main.go:560-571`). The key was declared here but not yet added to nix-private's
  `secrets/<host>.yaml`.
- **Fix:** add the key in nix-private (`sops secrets/<host>.yaml`), commit, build here with
  `--override-input nix-private git+file:///home/deadmade/projects/nix-private`, then push and
  `nix flake update nix-private` (`docs/decisions.md` Private repo). Branch `fix/deadpi-hardening`.
- **Spot it next time:** only the build fails, on `manifest.json`. To prove the rest of the build before the key exists,
  copy the locked nix-private source (`(builtins.getFlake "git+file://$PWD").inputs.nix-private.outPath`) to a scratch
  directory, add a line `<name>: ENC[AES256_GCM,data:AAAA,iv:AAAA,tag:AAAA,type:str]` to the host's sops file (the
  check reads key names only), build with `--override-input nix-private path:<scratch>`, and delete the copy.
