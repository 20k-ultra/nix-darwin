{ pkgs, ... }:

{
  programs.firefox = {
    enable = true;
    package = pkgs.firefox-devedition; # Use the standard Firefox Developer Edition package

    profiles.default = {
      id = 0;
      name = "default";
      isDefault = true;

      settings = {
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
        "browser.startup.homepage" = "about:blank";
        "browser.ctrlTab.sortByRecentlyUsed" = true;
        "browser.startup.page" = 0;
        "dom.security.https_only_mode" = true;
        # Trust the root CAs the macOS keychain trusts, which includes raildev's
        # dev CA (~/.railway-dev/certs/rootCA.pem, added by `raildev tls setup`).
        "security.enterprise_roots.enabled" = true;
      };

      extensions = {
        packages = with pkgs.nur.repos.rycee.firefox-addons; [
          vimium
          darkreader
          ublock-origin
          tree-style-tab
          decentraleyes
          facebook-container
          onepassword-password-manager
        ];
      };

      userChrome = builtins.readFile ./userChrome.css;
    };
  };
}

