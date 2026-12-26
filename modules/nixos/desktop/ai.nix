{
  pkgs,
  inputs,
  ...
}: let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  claude-code-with-node = pkgs.symlinkJoin {
    name = "claude-code-with-node";
    paths = [agents.claude-code];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/claude --suffix PATH : ${pkgs.lib.makeBinPath [pkgs.nodejs]} \
        --set-default WEB_MCP_CHROME ${pkgs.lib.getExe pkgs.chromium}
    '';
  };
  t3code-desktop =
    (agents.t3code.override {
      providerPackages = pkgs.lib.remove agents.claude-code agents.t3code.providerPackages;
    }).desktop;
  loadDirenv = [
    {
      hooks = [
        {
          type = "command";
          command = "direnv export bash >> \"$CLAUDE_ENV_FILE\"";
        }
      ];
    }
  ];
in {
  environment.systemPackages = [claude-code-with-node t3code-desktop];

  environment.etc."claude-code/managed-settings.json".text = builtins.toJSON {
    extraKnownMarketplaces = {
      dead-claude-skills = {
        source = {
          source = "github";
          repo = "deadmade/dead-agent-skills";
          ref = "release";
        };
        autoUpdate = true;
      };
    };
    hooks = {
      SessionStart = loadDirenv;
      CwdChanged = loadDirenv;
    };
    enabledPlugins = {
      "dead-skills@dead-claude-skills" = true;
      "flows@dead-claude-skills" = true;
      "web-mcp@dead-claude-skills" = true;
      "rust-skills@dead-claude-skills" = true;
      "skill-creator@claude-plugins-official" = true;
      "claude-md-management@claude-plugins-official" = true;
    };
  };
}
