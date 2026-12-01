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
  t3code-desktop =
    (agents.t3code.override {
      providerPackages = agents.t3code.providerPackages ++ [pkgs.nodejs];
    }).desktop;
in {
  environment.systemPackages =
    [claude-code t3code-desktop]
    ++ (with agents; [
      ccstatusline
      codex
      opencode2
    ]);
}
