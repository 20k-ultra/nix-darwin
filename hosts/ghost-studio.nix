{ ... }: {
  # Settings only the Mac Studio gets. Keep this to hardware differences;
  # apps, keybinds and everything else belong in darwin.nix and home.nix so
  # both machines stay the same.

  # Example, a different terminal font size for the 27" monitor:
  # home-manager.users.mig.programs.alacritty.settings.font.size = 18.0;
}
