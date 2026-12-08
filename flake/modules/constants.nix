{inputs, ...}: {
  systems = [
    "x86_64-linux"
    "aarch64-linux"
  ];

  _module.args = {
    vars =
      {
        gitUsername = "deadmade";
        username = "deadmade";

        browser = "brave-origin";
        terminal = "ghostty";
        keyboardLayout = "de";
        consoleKeyMap = "de";
      }
      // inputs.nix-private.settings
      // {inherit (inputs.nix-private) sopsFiles;};
    hostDefinitions = import ../../hosts/hosts.nix;
  };
}
