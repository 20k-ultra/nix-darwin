{ ... }: {
  # Voice chat in games streamed from the Linux desktop.
  imports = [ ../mac-mic ];

  # Settings only the Mac Studio gets. Keep this to hardware differences;
  # apps, keybinds and everything else belong in darwin.nix and home.nix so
  # both machines stay the same.

  # Without this, macOS takes its name from the network's reverse DNS, which
  # here answers with a MAC address. Also makes the Mac reachable as
  # studio.local.
  networking.hostName = "studio";

  # The Studio's keyboard is a PC keyboard: Alt sits next to Space, where
  # Command is on a Mac keyboard. Swap them so Alt acts as Command and the
  # Windows key as Option. Caps Lock to Control is in darwin.nix. Leave
  # System Settings > Keyboard > Modifier Keys at its defaults, or the two
  # swaps cancel out.
  system.keyboard.swapLeftCommandAndLeftAlt = true;

  # Example, a different terminal font size for the 27" monitor:
  # home-manager.users.mig.programs.alacritty.settings.font.size = 18.0;
}
