#!/usr/bin/env bash
# Prints PASS or FAIL per deadConvertible finding (1-6) and exits non-zero on any FAIL.
cd "${1:-.}" || exit 1

nixos='c: let
  ssh = c.services.openssh.settings;
  fw = c.networking.firewall;
in {
  "1 ssh key-only" = ssh.PasswordAuthentication == false && ssh.KbdInteractiveAuthentication == false
    && c.users.users.deadmade.openssh.authorizedKeys.keys != [];
  "3 no dead libinput touchpad options" = c.services.libinput.touchpad.clickMethod == null;
  "5 evdi not loaded without a module" = !(builtins.elem "evdi" c.boot.kernelModules)
    || builtins.any (p: builtins.match "evdi.*" p.name != null) c.boot.extraModulePackages;
  "6 wayvnc only on tailscale0" = !(builtins.elem 5900 fw.allowedTCPPorts)
    && builtins.elem 5900 (fw.interfaces.tailscale0.allowedTCPPorts or []);
}'

home='h: let
  n = h.programs.noctalia.settings;
  edp = builtins.filter (w: w.output == "eDP-1") (builtins.attrValues n.lockscreen_widgets.widget);
  boxes = builtins.filter (w: w.type == "login_box") edp;
  box = builtins.head boxes;
in {
  "2 eDP-1 lock screen" = builtins.length boxes == 1 && box.enabled && box.box_height == 70.0
    && box.settings.layout == "compact" && box.settings.show_session_buttons == false
    && builtins.length (builtins.filter (w: w.type == "clock" && w.enabled) edp) == 2
    && builtins.all (w: w.placement_width == 1920.0 && w.placement_height == 1200.0) edp;
  "3 hyprland clickfinger" = (h.wayland.windowManager.hyprland.settings.config.input.touchpad.clickfinger_behavior or false) == true;
  "4 screen-off enabled" = n.idle.behavior.screen-off.enabled == true;
}'

render='r: builtins.concatStringsSep "\n" (map (k: (if r.${k} then "PASS " else "FAIL ") + k) (builtins.attrNames r))'

nixos_out=$(nix eval --raw .#nixosConfigurations.deadConvertible.config --apply "c: ($render) (($nixos) c)") &&
  home_out=$(nix eval --raw '.#homeConfigurations."deadmade@deadConvertible".config' --apply "h: ($render) (($home) h)") ||
  { echo "FAIL eval"; exit 1; }
out=$(printf '%s\n%s\n' "$nixos_out" "$home_out")
printf '%s\n' "$out" | sort
! printf '%s\n' "$out" | grep -q '^FAIL'
