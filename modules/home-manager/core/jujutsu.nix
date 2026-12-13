{
  config,
  pkgs,
  vars,
  ...
}: let
  jj-push = pkgs.writeShellApplication {
    name = "jj-push";
    runtimeInputs = [config.programs.jujutsu.package pkgs.coreutils pkgs.git pkgs.gnused];
    text = ''
      cd "$(jj root)"
      hook="$(git rev-parse --git-common-dir 2>/dev/null || true)/hooks/pre-commit"
      if [ -e .pre-commit-config.yaml ] || [ -e "$hook" ]; then
        if [ ! -e .pre-commit-config.yaml ] || ! command -v pre-commit >/dev/null; then
          echo "jj push: .pre-commit-config.yaml or pre-commit is missing; load the dev shell first" >&2
          exit 1
        fi
        if [ "$(jj log --no-graph -r @ -T empty)" != true ]; then
          echo "jj push: the hooks check the working copy, so it must be empty; run jj commit or jj squash first" >&2
          exit 1
        fi
        if ! plan=$(jj git push --dry-run "$@" 2>&1); then
          printf '%s\n' "$plan" >&2
          exit 1
        fi
        tips=$(printf '%s\n' "$plan" | sed -nE 's/^ *bookmark: .* to ([0-9a-f]+)\]$/\1/p' | paste -sd '|')
        if [ -n "$tips" ]; then
          if [ -n "$(jj log --no-graph -r "($tips) ~ ::@" -T commit_id)" ]; then
            echo "jj push: the hooks only see @ and its ancestors; run jj new <revision> to push another line" >&2
            exit 1
          fi
          pre-commit run \
            --from-ref "$(jj log --no-graph -r 'trunk()' -T commit_id)" \
            --to-ref "$(jj log --no-graph -r @ -T commit_id)"
          ids=$(jj log --no-graph -r "trunk()..($tips)" -T 'commit_id ++ "\n"')
          msg=$(mktemp)
          trap 'rm -f "$msg"' EXIT
          for id in $ids; do
            jj log --no-graph -r "$id" -T description >"$msg"
            pre-commit run --stage commit-msg --commit-msg-filename "$msg"
          done
        fi
      fi
      jj git push "$@"
    '';
  };
in {
  programs.jujutsu = {
    enable = true;
    settings = {
      user = {
        name = vars.gitUsername;
        email = vars.gitEmail;
      };
      aliases.push = ["util" "exec" "--" "${jj-push}/bin/jj-push"];
      fix.tools.alejandra = {
        command = ["${pkgs.alejandra}/bin/alejandra" "--quiet"];
        patterns = ["glob:'**/*.nix'"];
      };
    };
  };
}
