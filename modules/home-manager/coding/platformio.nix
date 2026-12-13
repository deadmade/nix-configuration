{
  config,
  pkgs,
  ...
}: let
  pioTask = label: args: {
    inherit label args;
    command = "pio";
    cwd = "$ZED_WORKTREE_ROOT";
  };
in {
  programs.zed-editor = {
    extensions = ["platformio"];

    userSettings.lsp.clangd.binary = {
      path = "${pkgs.clang-tools}/bin/clangd";
      arguments = ["--query-driver=${config.home.homeDirectory}/.platformio/packages/toolchain-*/bin/*"];
    };

    userTasks = [
      (pioTask "pio: build" ["run"])
      (pioTask "pio: upload" ["run" "-t" "upload"])
      (pioTask "pio: monitor" ["device" "monitor"])
      (pioTask "pio: compiledb" ["run" "-t" "compiledb"])
    ];
  };

  xdg.configFile."clangd/config.yaml".text = ''
    CompileFlags:
      Remove:
        - -mlongcalls
        - -mtext-section-literals
        - -mdisable-hardware-atomics
        - -mfix-esp32-psram-cache-*
        - -mno-target-align
        - -fstrict-volatile-bitfields
        - -fno-tree-switch-conversion
  '';
}
