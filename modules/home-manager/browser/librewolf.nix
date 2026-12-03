{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
in {
  imports = [
  ];

  home.file.".librewolf/librewolf.overrides.cfg".text = ''
    pref("devtools.debugger.remote-enabled", true);
  '';

  programs.librewolf = {
    enable = true;
    package = pkgs.librewolf;
    languagePacks = ["de" "en-US"];

    policies = {
      AppAutoUpdate = false;
      Bookmarks = false;
      DisableFirefoxAccounts = false;
      DisableFirefoxStudies = true;
      DisablePocket = true;
      DisablePrivateBrowsing = true;
      DisableProfileImport = true;
      DisableSafeMode = true;
      DisableTelemetry = true;
      DisplayBookmarksToolbar = "never";
      EnableTrackingProtection = {
        Value = true;
        Locked = true;
        Cryptomining = true;
        Fingerprinting = true;
      };
      InstallAddonsPermission = "Allow";
      OfferToSaveLogins = false;

      "3rdparty".Extensions."uBlock0@raymondhill.net" = {
        userSettings = [
          ["uiTheme" "dark"]
          ["uiAccentCustom" "true"]
          ["uiAccentCustom0" config.lib.stylix.colors.withHashtag.base0E]
          ["webrtcIPAddressHidden" "true"]
        ];

        toOverwrite.filterLists = [
          "user-filters"
          "ublock-filters"
          "ublock-badware"
          "ublock-privacy"
          "ublock-unbreak"
          "ublock-quick-fixes"
          "easylist"
          "easyprivacy"
          "adguard-spyware-url"
          "block-lan"
          "urlhaus-1"
          "curben-phishing"
          "plowe-0"
          "DEU-0"
          "fanboy-cookiemonster"
          "ublock-cookies-easylist"
          "fanboy-social"
          "easylist-chat"
          "easylist-newsletters"
          "easylist-notifications"
          "easylist-annoyances"
          "fanboy-ai-suggestions"
          "ublock-annoyances"
        ];
      };
    };

    profiles.Default = {
      extensions.packages = with inputs.firefox-addons.packages.${system}; [
        ublock-origin
        darkreader

        proton-pass
        sponsorblock
      ];

      search.engines = {
        "Nix Packages" = {
          urls = [
            {
              template = "https://search.nixos.org/packages";
              params = [
                {
                  name = "type";
                  value = "packages";
                }
                {
                  name = "query";
                  value = "{searchTerms}";
                }
              ];
            }
          ];

          icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
          definedAliases = ["@np"];
        };

        "Home Manager" = {
          urls = [
            {
              template = "https://home-manager-options.extranix.com";
              params = [
                {
                  name = "query";
                  value = "{searchTerms}";
                }
              ];
            }
          ];

          icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
          definedAliases = ["@hm"];
        };

        "Searx" = {
          urls = [
            {
              template = "https://paulgo.io/search";
              params = [
                {
                  name = "q";
                  value = "{searchTerms}";
                }
              ];
            }
          ];

          icon = "https://paulgo.io/favicon.ico";
          definedAliases = ["@sx"];
        };

        "Amazon" = {
          urls = [
            {
              template = "https://www.amazon.de/s";
              params = [
                {
                  name = "k";
                  value = "{searchTerms}";
                }
              ];
            }
          ];

          icon = "https://amazon.de/favicon.ico";
          definedAliases = ["@a"];
        };

        "youtube" = {
          urls = [
            {
              template = "https://efy.piped.pages.dev/results";
              params = [
                {
                  name = "search_query";
                  value = "{searchTerms}";
                }
              ];
            }
          ];

          icon = "https://piped.video/favicon.ico";
          definedAliases = ["yt"];
        };
      };
      search = {
        force = true;
        default = "ddg";
        privateDefault = "ddg";
      };

      userChrome = with config.lib.stylix.colors.withHashtag; ''
        * {
          font-family: "${config.stylix.fonts.monospace.name}" !important;
          font-size: 12px !important;
        }

        :root {
          --lwt-accent-color: ${base00} !important;
          --lwt-text-color: ${base05} !important;
          --toolbar-bgcolor: ${base00} !important;
          --toolbar-color: ${base05} !important;
          --toolbar-field-background-color: ${base01} !important;
          --toolbar-field-focus-background-color: ${base01} !important;
          --toolbar-field-color: ${base05} !important;
          --toolbar-field-focus-color: ${base05} !important;
          --toolbar-field-border-color: transparent !important;
          --toolbar-field-focus-border-color: ${base0E} !important;
          --toolbarbutton-hover-background: ${base02} !important;
          --toolbarbutton-active-background: ${base02} !important;
          --tab-selected-bgcolor: ${base01} !important;
          --tab-selected-textcolor: ${base05} !important;
          --tab-hover-background-color: ${base02} !important;
          --sidebar-background-color: ${base00} !important;
          --sidebar-text-color: ${base05} !important;
          --sidebar-border-color: transparent !important;
          --arrowpanel-background: ${base00} !important;
          --arrowpanel-color: ${base05} !important;
          --arrowpanel-border-color: ${base02} !important;
          --focus-outline-color: ${base0E} !important;
          --chrome-content-separator-color: transparent !important;
          --tabpanel-background-color: ${base00} !important;
        }

        #navigator-toolbox,
        #TabsToolbar,
        #nav-bar {
          border: none !important;
          box-shadow: none !important;
          background: ${base00} !important;
        }

        #urlbar-background {
          border-radius: 8px !important;
          box-shadow: none !important;
        }

        #urlbar:not(:hover, [focused]) :is(#tracking-protection-icon-container, #page-action-buttons) {
          opacity: 0 !important;
        }

        .tabbrowser-tab .tab-background {
          border-radius: 6px !important;
          box-shadow: none !important;
          outline: none !important;
        }

        #tabs-newtab-button,
        #new-tab-button,
        #alltabs-button,
        .titlebar-spacer {
          display: none !important;
        }
      '';

      userContent = with config.lib.stylix.colors.withHashtag; ''
        @-moz-document url("about:newtab"), url("about:home"), url("about:blank") {
          html, body {
            background: ${base00} !important;
            color: ${base05} !important;
          }

          .logo-and-wordmark-wrapper, .logo-and-wordmark {
            display: none !important;
          }
        }
      '';

      settings = {
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
        "devtools.chrome.enabled" = true;
        "extensions.activeThemeID" = "firefox-compact-dark@mozilla.org";
        "ui.systemUsesDarkTheme" = 1;
        "layout.css.prefers-color-scheme.content-override" = 0;
        "privacy.clearOnShutdown_v2.cookiesAndStorage" = true;
        "browser.urlbar.keepPanelOpenDuringImeComposition" = true;
        "media.eme.enabled" = true;
        "privacy.resistFingerprinting.autoDeclineNoUserInputCanvasPrompts" = true;
        "dom.security.https_only_mode" = true;
        "browser.download.panel.shown" = false;
        "browser.toolbars.bookmarks.visibility" = "never";
        "signon.rememberSignons" = false;
        "browser.formfill.enable" = false;
        "signon.prefillForms" = false;
        "browser.shell.checkDefaultBrowser" = false;
        "identity.fxaccounts.enabled" = true;
        "privacy.resistFingerprinting.letterboxing" = false;
        "network.http.referer.XOriginPolicy" = 2;
        "webgl.disabled" = true;
        "sidebar.verticalTabs" = false;
        "browser.tabs.inTitlebar" = 1;
        "browser.compactmode.show" = true;
        "browser.uidensity" = 1;
        "browser.newtabpage.activity-stream.feeds.topsites" = false;
        "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
        "browser.newtabpage.activity-stream.showSponsored" = false;
        "browser.display.use_document_fonts" = 0;
        "browser.display.use_document_fonts.icon_font_allowlist" = lib.concatStringsSep ", " [
          "Material Icons"
          "Material Icons Outlined"
          "Material Icons Round"
          "Material Icons Sharp"
          "Material Symbols Outlined"
          "Material Symbols Rounded"
          "Material Symbols Sharp"
          "Google Material Icons"
          "Google Symbols"
          "Font Awesome 6 Free"
          "Font Awesome 6 Brands"
          "Font Awesome 5 Free"
          "Font Awesome 5 Brands"
          "FontAwesome"
          "bootstrap-icons"
          "codicon"
          "remixicon"
          "Material Design Icons"
          "materialdesignicons-webfont"
          "Font Awesome 6 Pro"
          "Font Awesome 6 Sharp"
          "Font Awesome 6 Duotone"
          "Font Awesome 5 Pro"
          "Font Awesome 5 Duotone"
          "Font Awesome Kit"
          "FontAwesome5Free"
          "Glyphicons Halflings"
          "Ionicons"
          "icomoon"
          "IcoFont"
          "feather"
          "tabler-icons"
          "lucide"
          "Phosphor"
          "Phosphor-Bold"
          "Phosphor-Fill"
          "boxicons"
          "Line Awesome Free"
          "Line Awesome Brands"
          "themify"
          "simple-line-icons"
          "Octicons"
          "dashicons"
          "fontello"
          "icons"
          "Icons"
          "iconfont"
          "Segoe Fluent Icons"
          "Segoe MDL2 Assets"
          "Fluent System Icons"
          "FluentSystemIcons-Regular"
          "FluentSystemIcons-Filled"
          "SF Pro Icons"
          "Carbon Icons"
          "anticon"
          "element-icons"
          "primeicons"
          "GitHub Icons"
          "Twemoji Mozilla"
          "Noto Color Emoji"
          "Anthropicons-Variable"
        ];
        "font.default.x-western" = "monospace";
        "font.name.sans-serif.x-western" = lib.mkForce config.stylix.fonts.monospace.name;
        "font.name.serif.x-western" = lib.mkForce config.stylix.fonts.monospace.name;
        "layout.css.font-visibility.resistFingerprinting" = 3;
      };
    };
  };
}
