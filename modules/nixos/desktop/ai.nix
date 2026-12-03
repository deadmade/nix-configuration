{
  pkgs,
  inputs,
  ...
}: let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  t3code-desktop-with-node =
    (agents.t3code.override {
      providerPackages = agents.t3code.providerPackages ++ [pkgs.nodejs];
    }).desktop;
in {
  environment.systemPackages =
    [t3code-desktop-with-node]
    ++ (with agents; [
      ccstatusline
      codex
      opencode2
    ]);
}
