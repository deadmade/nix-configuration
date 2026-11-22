{
  pkgs,
  inputs,
  ...
}: let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  claude-code = pkgs.symlinkJoin {
    name = "claude-code-with-node";
    paths = [agents.claude-code];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/claude --suffix PATH : ${pkgs.lib.makeBinPath [pkgs.nodejs]}
    '';
  };
in {
  environment.systemPackages =
    [claude-code]
    ++ (with agents; [
      ccstatusline
      codex
      opencode2
      t3code-desktop
    ]);
}
