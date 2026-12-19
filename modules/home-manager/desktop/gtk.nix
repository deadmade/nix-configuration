{
  config,
  osConfig,
  lib,
  pkgs,
  ...
}: let
  simpleIcons = pkgs.fetchFromGitHub {
    owner = "simple-icons";
    repo = "simple-icons";
    rev = "16.41.0";
    sparseCheckout = ["icons"];
    hash = "sha256-l+DJHmXdg+JUXE4Qw/zH8VTLBXAGO2zRcQNHcaHts3M=";
  };

  brandIcons = {
    "brave-origin" = "brave";
    "com.mitchellh.ghostty" = "ghostty";
    "com.obsproject.Studio" = "obsstudio";
    "blueman" = "bluetooth";
    "discord" = "discord";
    "element" = "element";
    "mpv" = "mpv";
    "nvidia-settings" = "nvidia";
    "org.telegram.desktop" = "telegram";
    "proton-mail" = "protonmail";
    "proton-vpn-logo" = "protonvpn";
    "spotify-client" = "spotify";
    "vlc" = "vlcmediaplayer";
    "zed" = "zedindustries";
  };

  silhouettes = {
    "t3code" = {
      style = "dark";
      source = "t3code.png";
    };
    "lumo-desktop" = {
      style = "dark";
      source = "hicolor/256x256@2/apps/lumo-desktop.png";
    };
    "org.ladybird.Ladybird" = {
      style = "dark";
      source = "hicolor/scalable/apps/org.ladybird.Ladybird.svg";
    };
    "noctalia" = {
      style = "dark";
      source = "hicolor/scalable/apps/noctalia.svg";
    };
    "dev.noctalia.luciole" = {
      style = "outline";
      source = "hicolor/scalable/apps/dev.noctalia.luciole.svg";
    };
    "org.openrgb.OpenRGB" = {
      style = "outline";
      source = "Papirus-Dark/64x64/apps/openrgb.svg";
    };
    "okular" = {
      style = "bright";
      source = "Papirus-Dark/64x64/apps/okular.svg";
    };
    "solaar" = {
      style = "bright";
      source = "Papirus-Dark/64x64/apps/solaar.svg";
    };
    "org.coolercontrol.CoolerControl" = {
      style = "shape";
      source = "hicolor/symbolic/apps/org.coolercontrol.CoolerControl-symbolic.svg";
    };
  };

  silhouetteRoots =
    [osConfig.system.path pkgs.catppuccin-papirus-folders]
    ++ lib.optional (config.programs ? noctalia) config.programs.noctalia.package
    ++ lib.optional (config.programs ? luciole) config.programs.luciole.package;

  iconThemeName = "Papirus-Dark-Brands";

  colorScheme = ''<style id="current-color-scheme" type="text/css">.ColorScheme-Highlight { color:#${config.lib.stylix.colors.base05}; }</style>'';

  brandIconTheme = pkgs.runCommand "papirus-dark-brands" {nativeBuildInputs = [pkgs.librsvg pkgs.imagemagick pkgs.potrace];} ''
    dir=$out/share/icons/${iconThemeName}
    mkdir -p $dir/scalable/apps
    cat >$dir/index.theme <<EOF
    [Icon Theme]
    Name=${iconThemeName}
    Comment=Papirus-Dark with single-colour app icons
    Inherits=Papirus-Dark,breeze-dark,hicolor
    Directories=scalable/apps
    FollowsColorScheme=true

    [scalable/apps]
    Context=Applications
    Size=64
    MinSize=16
    MaxSize=512
    Type=Scalable
    EOF
    ${lib.concatStrings (lib.mapAttrsToList (icon: slug: ''
        sed -e 's|viewBox="0 0 24 24"|viewBox="-3 -3 30 30"|' \
          -e 's|<path |${colorScheme}<path class="ColorScheme-Highlight" fill="currentColor" |' \
          ${simpleIcons}/icons/${slug}.svg >$dir/scalable/apps/${icon}.svg
        grep -q 'viewBox="-3 -3 30 30"' $dir/scalable/apps/${icon}.svg
        grep -q 'class="ColorScheme-Highlight" fill="currentColor"' $dir/scalable/apps/${icon}.svg
      '')
      brandIcons)}

    silhouette() {
      local icon=$1 style=$2 rel=$3 src= root
      for root in ${lib.concatMapStringsSep " " (p: "${p}/share/icons") silhouetteRoots}; do
        [ -e "$root/$rel" ] && { src=$(readlink -f "$root/$rel"); break; }
      done
      [ -n "$src" ] || { echo "silhouette: $icon not installed, skipped"; return 0; }
      case $src in
        *.svg) rsvg-convert -w 256 -h 256 -a "$src" -o src.png ;;
        *) magick "$src" -resize 256x256 src.png ;;
      esac
      magick src.png -alpha extract alpha.png
      magick src.png -colorspace gray -alpha off -threshold 60% bright.png
      magick src.png -colorspace gray -alpha off -negate -threshold 60% dark.png
      case $style in
        shape) cp alpha.png mask.png ;;
        bright) magick bright.png alpha.png -compose multiply -composite mask.png ;;
        dark) magick dark.png alpha.png -compose multiply -composite mask.png ;;
        outline)
          magick bright.png alpha.png -compose multiply -composite features.png
          magick alpha.png -morphology EdgeIn Disk:6 features.png -compose lighten -composite mask.png
          ;;
      esac
      magick mask.png -negate -threshold 50% pbm:- | potrace -s --turdsize 8 -o traced.svg -
      sed -e 's|fill="#000000"|class="ColorScheme-Highlight" fill="currentColor"|' \
        -e 's|<metadata>|${colorScheme}<metadata>|' traced.svg >$dir/scalable/apps/$icon.svg
      grep -q 'class="ColorScheme-Highlight" fill="currentColor"' $dir/scalable/apps/$icon.svg
      grep -q 'id="current-color-scheme"' $dir/scalable/apps/$icon.svg
    }
    ${lib.concatStrings (lib.mapAttrsToList (icon: s: ''
        silhouette ${lib.escapeShellArgs [icon s.style s.source]}
      '')
      silhouettes)}
  '';
in {
  gtk = {
    enable = true;

    theme = {
      package = pkgs.adw-gtk3;
      name = "adw-gtk3-dark";
    };

    iconTheme = {
      package = pkgs.symlinkJoin {
        name = "papirus-dark-brands-with-papirus";
        paths = [brandIconTheme pkgs.catppuccin-papirus-folders];
      };
      name = iconThemeName;
    };

    font = {
      inherit (config.stylix.fonts.sansSerif) package name;
      size = config.stylix.fonts.sizes.applications;
    };

    gtk4.theme = null;
  };
}
