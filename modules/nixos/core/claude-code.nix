{
  pkgs,
  inputs,
  ...
}: {
  environment.systemPackages = [
    (pkgs.symlinkJoin {
      name = "claude-code-with-node";
      paths = [inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        wrapProgram $out/bin/claude --suffix PATH : ${pkgs.lib.makeBinPath [pkgs.nodejs]}
      '';
    })
  ];
}
