{
  pkgs,
  inputs,
  ...
}: let
  upkgs = pkgs.unstable;

  dotnet = with upkgs.dotnetCorePackages;
    combinePackages [
      sdk_8_0
      sdk_9_0
      sdk_10_0
    ];

  plugins = inputs.nix-jetbrains-plugins.plugins.${pkgs.stdenv.hostPlatform.system}.rider.${upkgs.rider.version};

  riderWithPlugins = upkgs.jetbrains.plugins.addPlugins upkgs.rider [
    plugins."IdeaVIM"
    plugins."com.github.catppuccin.jetbrains"
    plugins."com.github.catppuccin.jetbrains_icons"
    plugins."nix-idea"
  ];

  rider = pkgs.symlinkJoin {
    name = "rider-with-dotnet-${upkgs.rider.version}";
    paths = [riderWithPlugins];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/rider \
        --set DOTNET_ROOT "${dotnet}/share/dotnet" \
        --prefix PATH : "${dotnet}/bin"
    '';
    meta.mainProgram = "rider";
  };
in {
  home.packages = [rider];

  home.file.".ideavimrc".text = ''
    set number
    set relativenumber
    set ideajoin
    set clipboard+=unnamedplus
    set scrolloff=5
    set incsearch
    set ignorecase
    set smartcase
  '';
}
