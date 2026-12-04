{ lib, ... }: {
  # Settings only the Mac Studio gets.

  # Apps the MacBook has from manual installs. Homebrew refuses to install a
  # cask over an app that is already in /Applications, so they are listed here
  # and not in darwin.nix.
  homebrew.casks = [
    "google-chrome"
    "cleanshot"
    "stats"
    # raildev's installer would add OrbStack with brew, and the "zap" cleanup in
    # darwin.nix would then uninstall it and its data on the next rebuild.
    "orbstack"
    # Mozilla-signed Firefox. See the programs.firefox.package note below.
    "firefox@developer-edition"
  ];

  # macOS 27 only lets apps signed by Mozilla touch
  # ~/Library/Application Support/Firefox. The nixpkgs build is unsigned, so it
  # cannot lock its profile and fails with "A copy of Firefox is already open".
  # Home Manager still writes the profile, settings and extensions; the app
  # itself comes from the Homebrew cask above.
  home-manager.users.mig.programs.firefox.package = lib.mkForce null;

  # Example, a different terminal font size for the 27" monitor:
  # home-manager.users.mig.programs.alacritty.settings.font.size = 18.0;
}
