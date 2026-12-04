{ ... }: {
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
  ];

  # Example, a different terminal font size for the 27" monitor:
  # home-manager.users.mig.programs.alacritty.settings.font.size = 18.0;
}
