# Prior art: keeping a public flake free of private data

Source check (workflow `wf_094b990a-ca3`, 3 opus checkers + fable critic, 2026-12-03): 34 confirmed, 11 follow as inference, 7 partly supported (reworded below), 6 not supported or misattributed (retagged or dropped below), 2 not checkable, 0 couldn't open.

Gaps: tools were web-mcp fetch/search plus `curl`. EmergentMind's real `nix-secrets` is private: read his public reference repo (`simple` branch) and a blog article from March 2024, last updated Dec 2024, both older than his current `flake.nix`. Misterio77/nix-config now redirects to Foundry; where it keeps IPs or domains was not found, only sops. Nothing comparable for `--impure`/untracked files (mitchellh copies `~/.ssh` and `~/.gnupg` into VMs by rsync, [Makefile](https://github.com/mitchellh/nixos-config/blob/main/Makefile) target `vm/secrets`). Not read: GitHub custom secret-scanning patterns, any Nix issue about lock files leaking a private URL, this repo's fork and `refs/pull` count. Nix docs are 2.34/2.36, not the pinned Nix.

## A. The split going forward

**A1. Private flake input: plain "soft" values plus sops/age ciphertext** (this repo's shape)
- EmergentMind's reference repo (`simple` branch): soft secrets (domain, emails, subnets, IPs, MACs) are a plain attrset in the private flake, hard secrets sit in sops ([reference flake](https://raw.githubusercontent.com/EmergentMind/nix-secrets-reference/simple/flake.nix), [README](https://raw.githubusercontent.com/EmergentMind/nix-secrets-reference/simple/README.md)). His current `flake.nix` takes `nix-secrets` over `git+ssh` from a self-hosted forge and calls `nix-secrets.mkSecrets` ([source](https://raw.githubusercontent.com/EmergentMind/nix-config/dev/flake.nix)); his [README](https://raw.githubusercontent.com/EmergentMind/nix-config/dev/README.md) advertises automated bootstrap of both repos; the [article](https://unmovedcentre.com/posts/secrets-management/) (blog) covers key setup.
- ryan4yin: agenix `.age` files in a private repo, `flake = false`, `?shallow=1` ([secrets/README](https://raw.githubusercontent.com/ryan4yin/nix-config/main/secrets/README.md)).
- Good: public repo holds zero values; eval-time values work [source: EmergentMind reference README, "evaluation-time variables"].
- Cost: the public flake cannot deploy without the repo [inferred]; every edit to a value Nix reads needs a lock bump [source: ryan4yin README; it keeps a second, non-Nix flow without one]; the Nix store is readable by all users and may reach external caches [source: [Nix manual 2.34](https://nix.dev/manual/nix/2.34/store/secrets)], so soft values interpolated into store paths are exposed there [inferred]; `flake.lock` stores the fetchTree arguments (for a git input, the URL), rev and narHash ([manual, Lock files](https://nix.dev/manual/nix/2.36/command-ref/new-cli/nix3-flake.html)); the private repo's URL is public anyway in `flake.nix` inputs [inferred].
- Bad fit: CI or contributors who must evaluate without the key [inferred]. The [Discourse thread](https://discourse.nixos.org/t/nix-flake-update-with-private-flake-inputs-in-github-action/56597) is unresolved: an `insteadOf` URL rewrite works for `nix flake check`, fails for `nix flake update`; access tokens are only suggested.

**A2. Encrypted files in the public repo (sops-nix, agenix; git-crypt)**
- Misterio77: age host keys plus a PGP fingerprint in a public [`.sops.yaml`](https://raw.githubusercontent.com/Misterio77/Foundry/main/.sops.yaml) (host names visible in plaintext); [README](https://raw.githubusercontent.com/Misterio77/Foundry/main/README.md) Secrets section.
- Good: CI-friendly, since sops files enter the store without leaking [source: [sops-nix README](https://raw.githubusercontent.com/Mic92/sops-nix/master/README.md)].
- Cost: no secrets at evaluation time [source: sops-nix README, Known limitations], so deploy hostnames cannot live there [inferred]. Ciphertext stays public: "encrypt only secrets that you can rotate" (age is not post-quantum safe) [source: [agenix threat model](https://ryantm.github.io/agenix/threat-model-warnings/)]. YAML key names stay visible [source: EmergentMind article].
- git-crypt: gvolpe no longer needs it in the public repo yet finds it hard to remove [source: [blog](https://gvolpe.com/blog/private-flake/)].
- Bad fit: IPs, emails and topology, which would sit in public history as ciphertext and are needed at evaluation anyway [inferred].

**A3. Whole config private, public part is a subset or a base**
- gvolpe inverts the dependency: the private flake imports the public one and overrides defaults (`OVERRIDE_ME`), so the public one still builds ([blog](https://gvolpe.com/blog/private-flake/)). Cost: commit publicly, then `nix flake update` in the private flake [source: same].
- yelite keeps both in one private repo and publishes via `git subtree` ([blog](https://greenfield.blog/posts/private-nix-flake-with-public-subtree/)). Cost: pushing the public subtree is manual work, and the private flake cannot have inputs the public one lacks [source: same]; the public repo stops being the real config [inferred].
- Good: public flake evaluates alone, no key needed.
- Bad fit: the public repo should remain the working repo [inferred].

**Preventing new leaks** (any shape)
- Gitleaks takes custom regex `[[rules]]` ([README](https://raw.githubusercontent.com/gitleaks/gitleaks/master/README.md)); trufflehog has custom regex detectors, alpha ([README](https://raw.githubusercontent.com/trufflesecurity/trufflehog/main/README.md)). Built-in detectors target credentials, so IPs, MACs and emails need custom rules [inferred].
- Commit emails: GitHub noreply address; old commits keep the old email [source: [GitHub docs](https://docs.github.com/en/account-and-profile/how-tos/email-preferences/setting-your-commit-email-address)].

## B. The history

**B1. Leave it, rotate, stop the bleeding**
- GitHub: once a secret is rotated "you generally don't need to rewrite"; rewrite only for what can't be rotated, such as personal data ([docs](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository)).
- Good: no side effects. Cost: emails, topology and key comments stay public [inferred].
- Bad fit: the leaked item is the privacy problem.

**B2. Rewrite in place, `git filter-repo`**
- `--sensitive-data-removal --replace-text`, `git push --force --mirror`, then GitHub Support ([GitHub docs](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository)). `--mailmap` rewrites author/committer emails, `--replace-message` commit text ([filter-repo manual](https://raw.githubusercontent.com/newren/git-filter-repo/main/Documentation/git-filter-repo.txt)).
- Cost [source: GitHub docs]: new hashes, signatures dropped, closed-PR diff views break, branch protection must be lifted, and stale clones recontaminate on `git pull && git push`.
- Cannot remove yourself [source: GitHub docs]: forks, clones, cached commit-SHA views. `refs/pull/*` cannot be pushed; Support removes them given the affected PR numbers. Support "won't remove non-sensitive data"; the page does not say how it classifies IPs or emails. The fork network shares objects even after a fork is deleted ([forks docs](https://docs.github.com/en/pull-requests/reference/forks)). GH Archive logs force-pushed-away SHAs, which Truffle used to recover such commits ([Truffle, blog](https://trufflesecurity.com/blog/guest-post-how-i-scanned-all-of-github-s-oops-commits-for-leaked-secrets)).
- Bad fit: forks exist, or the data has been public a long time [inferred].

**B3. Fresh repo (new root), delete the old**
- The filter-repo manual (Discussion) recommends a new repo for non-sensitive rewrites so old clones cannot push back, but advises pushing back to origin for sensitive data [source]. B3 meets its concern only if the old repo is deleted; archiving leaves the whole old history public [inferred].
- Good: no recontamination, no `refs/pull` in the new repo. Cost: losing PRs, issues, stars and links [inferred]; a deleted repo may be restorable for 90 days, and deleting a public repo leaves its forks ([docs](https://docs.github.com/en/repositories/creating-and-managing-repositories/deleting-a-repository)).
- Bad fit: forks exist, since old data lives on there [source: forks docs]. GH Archive keeps the old SHAs [inferred].
