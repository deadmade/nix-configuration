{
  pkgs,
  inputs,
  ...
}: let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  t3code-desktop =
    (agents.t3code.override {
      providerPackages = pkgs.lib.remove agents.claude-code agents.t3code.providerPackages;
    }).desktop;
in {
  environment.systemPackages =
    [t3code-desktop]
    ++ (with agents; [
      ccstatusline
      codex
      opencode2
    ]);
}
