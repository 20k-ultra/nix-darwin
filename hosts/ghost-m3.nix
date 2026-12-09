{ ... }: {
  # Settings only the MacBook Pro gets. Keep this to hardware differences;
  # apps, keybinds and everything else belong in darwin.nix and home.nix so
  # both machines stay the same.

  # Without this, macOS takes its name from whichever network the laptop is
  # on, so the prompt can change between Wi-Fi networks.
  networking.hostName = "m3-mbp";

  # Keep the existing Bonjour name, so the laptop stays ghost-m3.local.
  # Left unset, it would follow hostName and become m3-mbp.local.
  networking.localHostName = "ghost-m3";

  # Caps Lock as Control, like the Mac Studio and ghost. The Studio sets this
  # by hand in System Settings for its PC keyboard (which also swaps
  # Command/Option); the built-in keyboard here only needs Caps Lock.
  # Applies to every keyboard plugged into the laptop.
  system.keyboard.enableKeyMapping = true;
  system.keyboard.remapCapsLockToControl = true;
}
