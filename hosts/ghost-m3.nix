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
}
