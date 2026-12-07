{
  outputs,
  pkgs,
  lib,
  ...
}: {
  imports = [
    outputs.homeManagerModules.windowManager.hyprland
    outputs.homeManagerModules.browser.librewolf
    outputs.homeManagerModules.desktop.gtk
    outputs.homeManagerModules.desktop.qt

    outputs.homeManagerModules.core.aliases
    outputs.homeManagerModules.core.btop
    outputs.homeManagerModules.core.git
    outputs.homeManagerModules.core.homeConfig
    outputs.homeManagerModules.core.nixConfig
    outputs.homeManagerModules.core.stylix

    outputs.homeManagerModules.terminal.fastfetch
    outputs.homeManagerModules.terminal.ghostty
    outputs.homeManagerModules.terminal.kitty
    outputs.homeManagerModules.terminal.nix-index
    outputs.homeManagerModules.terminal.starship
    outputs.homeManagerModules.terminal.tmux
    outputs.homeManagerModules.terminal.yazi
    outputs.homeManagerModules.terminal.zsh

    outputs.homeManagerModules.coding.direnv
    outputs.homeManagerModules.coding.vscodium
    outputs.homeManagerModules.coding.zed
  ];

  home.packages = with pkgs; [
  ];

  wayland.windowManager.hyprland = {
    settings = {
      config.input.touchpad.clickfinger_behavior = true;

      monitor = [
        {
          output = "eDP-1";
          mode = "1920x1200@60";
          position = "0x0";
          scale = 1;
        }
        {
          output = "";
          mode = "preferred";
          position = "auto";
          scale = 1;
          mirror = "eDP-1";
        }
      ];
    };

    extraConfig = ''
      -- 14. Laptop keys
      hl.bind("SUPER + F5", hl.dsp.exec_cmd("noctalia msg brightness-down"), { repeating = true, description = "Brightness down (F5)" })
      hl.bind("SUPER + F6", hl.dsp.exec_cmd("noctalia msg brightness-up"), { repeating = true, description = "Brightness up (F6)" })
    '';
  };

  programs.noctalia.settings.idle = {
    pre_action_fade_seconds = lib.mkForce 2.0;
    behavior = {
      lock.timeout = lib.mkForce 120.0;
      screen-off = {
        enabled = lib.mkForce true;
        timeout = lib.mkForce 150.0;
      };
      lock-and-suspend = {
        enabled = lib.mkForce true;
        timeout = 600.0;
      };
    };
  };

  programs.noctalia.settings.lockscreen.monitors = lib.mkForce ["eDP-1"];

  programs.noctalia.settings.lockscreen_widgets.widget = let
    onEdp = attrs:
      {
        output = "eDP-1";
        enabled = true;
        cx = 960.0;
        box_width = 560.0;
        placement_width = 1920.0;
        placement_height = 1200.0;
      }
      // attrs;
    clock = {
      clock_style = "digital";
      center_text = true;
      background = false;
      shadow = true;
    };
  in {
    "lock-backdrop-eDP-1" = onEdp {
      type = "label";
      cy = 580.0;
      box_width = 640.0;
      box_height = 408.0;
      settings = {
        title = "";
        description = "";
        background = true;
        background_color = "surface";
        background_opacity = 0.55;
        background_radius = 32.0;
        shadow = false;
      };
    };

    "lock-clock-eDP-1" = onEdp {
      type = "clock";
      cy = 496.0;
      box_height = 145.0;
      settings =
        clock
        // {
          format = "{:%H:%M}";
          color = "on_surface";
        };
    };

    "lock-date-eDP-1" = onEdp {
      type = "clock";
      cy = 587.0;
      box_height = 24.0;
      settings =
        clock
        // {
          format = "{:%A, %d %B}";
          color = "on_surface_variant";
        };
    };

    "lockscreen-login-box@eDP-1" = onEdp {
      type = "login_box";
      cy = 700.0;
      box_height = 70.0;
      settings = {
        layout = "compact";
        background_opacity = 0.0;
        background_color = "surface";
        background_radius = 20.0;
        input_opacity = 1.0;
        input_radius = 12.0;
        center_password_text = true;
        show_login_button = true;
        show_caps_lock = true;
        show_unlock_hint = false;
        show_session_buttons = false;
        show_media = false;
        show_weather = false;
        show_keyboard_layout = false;
      };
    };
  };

  programs.noctalia.settings.plugin_settings."noctalia/mpvpaper" = {
    auto_pause = "max";
  };

  home.file.".librewolf/librewolf.overrides.cfg".text = lib.mkForce ''
    pref("devtools.debugger.remote-enabled", false);
  '';
}
