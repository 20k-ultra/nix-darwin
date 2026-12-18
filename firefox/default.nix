{ pkgs, lib, ... }:

{
  # Firefox records which profile an install uses in installs.ini and in an
  # [Install<hash>] section of profiles.ini. Home Manager makes profiles.ini a
  # read-only link, so without installs.ini Firefox can't save the choice and
  # shows "Choose a profile" on every launch. The hash comes from the app's
  # path, /Applications/Firefox Developer Edition.app, so it is the same on
  # every Mac. Written as a real file so Firefox can still update it.
  home.activation.firefoxInstallsIni = lib.mkIf pkgs.stdenv.isDarwin
    (lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      ini="$HOME/Library/Application Support/Firefox/installs.ini"
      # Also rewrite it when Firefox has pointed it at another profile. It does
      # that when the app is older than the version that last opened
      # Profiles/default: it refuses the profile and makes an empty one.
      if ! grep -A1 '^\[1F42C145FFDD4120\]' "$ini" 2>/dev/null \
          | grep -qx 'Default=Profiles/default'; then
        run mkdir -p "$(dirname "$ini")"
        run rm -f "$ini"
        printf '[1F42C145FFDD4120]\nDefault=Profiles/default\nLocked=1\n\n' \
          | run tee "$ini" > /dev/null
      fi
    '');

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

