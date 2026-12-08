{ pkgs, ... }:

{
  programs.firefox = {
    enable = true;
    # macOS 27 only lets apps signed by Mozilla touch
    # ~/Library/Application Support/Firefox. The nixpkgs build is unsigned, so it
    # cannot lock its profile and fails with "A copy of Firefox is already open".
    # Home Manager still writes the profile, settings and extensions; the app
    # itself comes from the "firefox@developer-edition" cask in darwin.nix.
    package = null;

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
        # Typing `go/foo` in the URL bar opens the Tailscale go link instead of
        # searching for it.
        "browser.fixup.domainwhitelist.go" = true;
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

