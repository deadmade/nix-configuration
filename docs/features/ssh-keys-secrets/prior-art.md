# Prior art: SSH keys and credentials as encrypted secrets

**Source check** (2026-12-01, 4 opus checkers + critic, workflow `wf_5db44fcc-e63`): ~45 confirmed / 4 not supported or overstated (README for mode 0400; `sshKeyFile` passphrase; #952 is a PR closed by a collaborator; #478 dated) / 0 couldn't open; 2 inferences didn't hold (A2 "standalone HM" bad fit; A4 "age key"). All corrected below. Uncited but harmless: L3 search-method claims. Critic's gaps: none of the four approaches covers sshd host keys stored as secrets, or the GitHub-key bootstrap.

**Gaps:** web-mcp is down and this session has no WebFetch/WebSearch, so every page below was fetched with curl or `gh api` (weaker provenance, host fetch), except the context7 sops-nix snippets. Context7 serves master docs, so I re-read the Home Manager (HM) parts at the pinned rev (`P` = `https://raw.githubusercontent.com/Mic92/sops-nix/d5abe5e53200ad48254e8e6bd95e6cef94e66577`). EmergentMind links are `api.github.com` contents URLs (the form I opened); his private nix-secrets repo was unreadable and his bootstrap script is gone from the `dev` tree, so only the blog copy was read. No public config found that stores `~/.ssh` keys through agenix's or homeage's HM module.

## Approaches

### 1. HM-native sops-nix, age key on disk
- Shape: `sops.secrets."keys/ssh/x".path = ~/.ssh/id_x` in HM; `sops.age.keyFile` must already exist.
- Who: EmergentMind ([home sops.nix](https://api.github.com/repos/EmergentMind/nix-config/contents/home/common/optional/sops.nix?ref=dev), `keys/ssh/*` to `~/.ssh/id_*`; [blog](https://unmovedcentre.com/posts/secrets-management/), "Extracting user's private ssh-keys").
- Good: one store; works standalone if `home.homeDirectory` is set [source: [P/README.md](https://raw.githubusercontent.com/Mic92/sops-nix/d5abe5e53200ad48254e8e6bd95e6cef94e66577/README.md), "Use with home manager"].
- Costs: age key placed by hand [source: [HM module](https://raw.githubusercontent.com/Mic92/sops-nix/d5abe5e53200ad48254e8e6bd95e6cef94e66577/modules/home-manager/sops.nix) `generateKey` text; [main.go](https://raw.githubusercontent.com/Mic92/sops-nix/d5abe5e53200ad48254e8e6bd95e6cef94e66577/pkgs/sops-install-secrets/main.go) L1439 hard error]. No `owner`/`neededForUsers` in HM [source: context7 `/mic92/sops-nix`, HM options table].
- Bad fit: a first activation before any key exists: `sops-nix.service` fails, not the build [inferred]. `generateKey = true` creates a key, but it is not yet a recipient [source: HM module L262-269]. EM's own use is the NixOS-integrated HM module (`osConfig`), YubiKey-only names [source: home sops.nix L5, L21].

### 2. Host SSH key as root of trust (NixOS level)
- Shape: NixOS sops/agenix decrypts with `/etc/ssh/ssh_host_ed25519_key`; user material lands in home via `path` or `/etc`.
- Who: EmergentMind decrypts the HM age key this way ([host sops.nix](https://api.github.com/repos/EmergentMind/nix-config/contents/hosts/common/core/sops.nix?ref=dev), `keys/age` to `~/.config/sops/age/keys.txt`). ryan4yin ([secrets/nixos.nix](https://raw.githubusercontent.com/ryan4yin/nix-config/main/secrets/nixos.nix)): agenix, `ssh-key-romantic` copied to `/etc/agenix`, 0600, user-owned. Misterio77 ([sops.nix](https://raw.githubusercontent.com/Misterio77/nix-config/main/hosts/nixos/common/global/sops.nix)): host keys as recipients only, no user key.
- Good: only the host key needs placing; `nixos-anywhere --extra-files` injects a pre-generated one [source: [how-to](https://raw.githubusercontent.com/nix-community/nixos-anywhere/main/docs/howtos/extra-files.md)].
- Costs: root creates parent dirs, so `~/.ssh` can end up root-owned [source: [#381](https://github.com/Mic92/sops-nix/issues/381)]. `environment.etc` with `mode` copies, so set `user` too [source: [ryan4yin README](https://raw.githubusercontent.com/ryan4yin/nix-config/main/secrets/README.md), "Decrypted File Permissions"].
- Bad fit: none here. All four hosts are NixOS, so NixOS-level sops can write into `~` even with standalone HM; the cost is ordering between two separate activations [inferred; source-check correction: the original "standalone HM" bad fit does not follow].

### 3. SSH key as the age identity (agenix, homeage)
- Shape: HM module decrypts `.age` files with `identityPaths`, default `~/.ssh/id_ed25519` and `id_rsa` [source: [agenix-home.nix](https://raw.githubusercontent.com/ryantm/agenix/main/modules/age-home.nix)]. homeage can decrypt at HM activation and `copies` files ([README](https://raw.githubusercontent.com/jordanisaacs/homeage/master/README.md)).
- Who: library docs only.
- Good: no separate age key.
- Costs: age has no MAC, so ciphertext can be altered [source: [threat model](https://raw.githubusercontent.com/ryantm/agenix/main/doc/threat-model-warnings.md)]. Circular for the SSH key itself [inferred]. homeage last pushed 2023-11-11 [source: GitHub API].
- Bad fit: storing the key that is also the identity [inferred].

### 4. Key never leaves hardware
- Shape: repo holds public keys or handles only. ryan4yin: FIDO2 handles at `~/.ssh/canokey-*`, a touch per connection ([ssh.nix](https://raw.githubusercontent.com/ryan4yin/nix-config/main/home/base/tui/ssh.nix)). Misterio77: gpg-agent SSH support ([gpg.nix](https://raw.githubusercontent.com/Misterio77/nix-config/main/home/gabriel/features/cli/gpg.nix)).
- Good: nothing to bootstrap for SSH. Costs: other secrets still need a decryption identity, an age key or the host SSH key [inferred; corrected].
- Bad fit: unattended deploy-rs runs from the operator machine, since each connection needs a touch (FIDO2 variant only) [inferred, thin].

## sops-nix constraints (pinned rev)
- HM decrypts in user unit `sops-nix.service` (`WantedBy=default.target`), restarted by the HM activation hook if user systemd runs [source: [HM module](https://raw.githubusercontent.com/Mic92/sops-nix/d5abe5e53200ad48254e8e6bd95e6cef94e66577/modules/home-manager/sops.nix) L409-466]. Other units need `After=sops-nix.service` [source: README].
- Output: `$XDG_RUNTIME_DIR/secrets.d`, symlinked via `~/.config/sops-nix/secrets` and `path`; default mode 0400 [source: HM module L60-62; not in the README].
- `createSymlink` removes an existing regular file at `path` [source: main.go L225-253], so a hand-copied key is replaced on first run [inferred].
- OpenSSH opens the key, then `fstat`s it [source: [authfile.c](https://raw.githubusercontent.com/openssh/openssh-portable/master/authfile.c) L82-123], so a symlink to a 0400 user-owned file passes [inferred]. A target not owned by the user also passes (L89-91). StrictModes is sshd-side [unsourced]; no sops-nix issue found.
- No key: missing `keyFile` aborts; missing `sshKeyPaths` entries only warn, then decryption fails [source: main.go L894-900, L1439; second half inferred].
- Key options: `keyFile`, native `sshKeyFile`/`sshKeyCmd`, `sshKeyPaths` via ssh-to-age, passphrase-free only for `keyFile`, `sshKeyPaths`, `sshKeyCmd` [source: README L835-836; HM module L288], nothing cited says so for `sshKeyFile`. The NixOS module skips `/run/secrets` keys "to avoid a catch 22" [source: [module](https://raw.githubusercontent.com/Mic92/sops-nix/d5abe5e53200ad48254e8e6bd95e6cef94e66577/modules/sops/default.nix) L181].

## Pitfalls
- Bootstrap: building needs `git+ssh` access before any secret exists [source: [EM remote install](https://unmovedcentre.com/posts/remote-install-nixos-config/), blog]. His fix: minimal flake, then copy both repos from an existing host. Nix offers `--override-input` ([manual](https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-flake-lock.html)) and `access-tokens` for token-based inputs ([manual](https://nix.dev/manual/nix/latest/command-ref/conf-file.html), Nix 2.36 `latest`); not for this repo's `git+ssh` input without changing its type [inferred].
- HM secrets are absent until the service restarts; the maintainer does not use the HM module and invites fixes [source: [#478](https://api.github.com/repos/Mic92/sops-nix/issues/478), 2024]. At the pinned rev the activation hook restarts the unit when user systemd runs, so the gap is likely limited to sessions without it [inferred]. A failed unit degrades the session [source: [EM troubleshooting](https://api.github.com/repos/EmergentMind/nix-config/contents/docs/TROUBLESHOOTING.md?ref=dev)].
- Persistent on-disk HM secrets were declined as stale-secret risk: #952 is a PR, closed unmerged by a collaborator (2026-09-29): "just copy it to there in your config" [source: [#952](https://api.github.com/repos/Mic92/sops-nix/issues/952)].
- Reinstall: a new host key needs `sops updatekeys` ([P/README.md](https://raw.githubusercontent.com/Mic92/sops-nix/d5abe5e53200ad48254e8e6bd95e6cef94e66577/README.md), "Usage example"); EM pre-generates it and copies it to `/etc/ssh` ([install notes](https://api.github.com/repos/EmergentMind/nix-config/contents/docs/installnotes.md?ref=dev)). Impermanence needs the key persisted [source: README].
