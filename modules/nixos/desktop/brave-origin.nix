{pkgs, ...}: {
  environment.systemPackages = [pkgs.brave-origin];

  programs.chromium = {
    enable = true;

    extensions = [
      "eimadpbcbfnmbkopoojfekhnkhdbieeh" # Dark Reader
      "ghmbeldphafepmbegfdlkpapadhbakde" # Proton Pass
      "jplgfhpmjnbigmhklmmbgecoobifkmpa" # Proton VPN
      "mnjggcdmjocbbbhaepdhchncahnbgone" # SponsorBlock
    ];

    extraOpts = {
      PasswordManagerEnabled = false;
      IncognitoModeAvailability = 1;
      HttpsOnlyMode = "force_enabled";
      Disable3DAPIs = true;
      ClearBrowsingDataOnExitList = ["cookies_and_other_site_data"];
      MetricsReportingEnabled = false;
      DefaultBrowserSettingEnabled = false;
      BookmarkBarEnabled = false;

      DefaultSearchProviderEnabled = true;
      DefaultSearchProviderName = "DuckDuckGo";
      DefaultSearchProviderSearchURL = "https://duckduckgo.com/?q={searchTerms}";

      SiteSearchSettings = [
        {
          name = "Nix Packages";
          shortcut = "np";
          url = "https://search.nixos.org/packages?type=packages&query={searchTerms}";
        }
        {
          name = "Home Manager";
          shortcut = "hm";
          url = "https://home-manager-options.extranix.com?query={searchTerms}";
        }
        {
          name = "Searx";
          shortcut = "sx";
          url = "https://paulgo.io/search?q={searchTerms}";
        }
        {
          name = "Amazon";
          shortcut = "amz";
          url = "https://www.amazon.de/s?k={searchTerms}";
        }
        {
          name = "YouTube (Piped)";
          shortcut = "yt";
          url = "https://efy.piped.pages.dev/results?search_query={searchTerms}";
        }
      ];
    };
  };
}
