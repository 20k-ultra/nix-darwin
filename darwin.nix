{ pkgs, ... }: {

  # List packages installed in system profile. To search by name, run:
  # $ nix-env -qaP | grep wget
  environment.systemPackages =
    [
      pkgs.vim
      pkgs.discord
      pkgs.go
    ];

  # allows Determinate to handle Nix insallation
  nix.enable = false;

  # Enable alternative shell support in nix-darwin.
  programs.zsh.enable = true;

  # Set primary user for system defaults
  system.primaryUser = "mig";

  system.build.applications = pkgs.lib.mkForce (pkgs.buildEnv {
    name = "applications";
    paths = [
      pkgs.discord
    ];
    pathsToLink = [ "/Applications" ];
  });

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false;
      # Same result as cleanup = "uninstall": a cask removed from the list is
      # uninstalled, but its data in ~/Library is left alone. Do not add --zap
      # (or cleanup = "zap"): it also trashes the app's data, which wiped five
      # apps' profiles when the wrong host was built.
      # The pinned nix-darwin passes --cleanup, which current Homebrew rejects,
      # so the replacement flag goes in by hand. After a flake update that fixes
      # it, go back to cleanup = "uninstall".
      cleanup = "none";
      extraFlags = [ "--force-cleanup" ];
      upgrade = false;
    };
    global = {
      brewfile = true;
      lockfiles = false;
    };
    # Example: Install casks (GUI apps)
    # Homebrew refuses to install a cask over an app that is already in
    # /Applications. On a machine where one of these was installed by hand,
    # trash that app before the first rebuild.
    casks = [
      "amethyst"
      "bitwarden"
      "google-chrome"
      "cleanshot"
      "stats"
      # raildev's installer would add OrbStack with brew, and the cleanup above
      # would then uninstall it on the next rebuild.
      "orbstack"
      # Mozilla-signed Firefox. See the package note in firefox/default.nix.
      "firefox@developer-edition"
      # Game-stream client. The Linux desktop runs Sunshine as the server.
      "moonlight"
    ];
    # Example: Install brews (CLI tools)
    brews = [
      "grip"
      # "wget"
      # "htop"
    ];
    # Example: Add taps
    taps = [
      # "homebrew/services"
    ];
  };

  # Dock and Mission Control settings
  system.defaults = {
    dock = {
      autohide = true; # Automatically hide the Dock
      mru-spaces = false; # Prevent automatic rearrangement of spaces
      persistent-apps = [ ]; # Keep no apps pinned in the Dock
    };
    NSGlobalDomain = {
      # Disable natural scrolling
      "com.apple.swipescrolldirection" = false;
      AppleInterfaceStyle = "Dark";
      _HIHideMenuBar = true; # Auto-hide the menu bar
    };
    trackpad = {
      # Enable tap-to-click
      Clicking = true;
    };
    finder = {
      AppleShowAllExtensions = true;
    };
    # Mission Control "Switch to Desktop N" on opt+1..5.
    # IDs 118-122 = Desktop 1-5; parameters = [ ascii keycode modifiers ],
    # keycodes 18/19/20/21/23 = 1/2/3/4/5, 524288 = option.
    # The desktops themselves must exist (created by hand in Mission Control).
    CustomUserPreferences."com.apple.symbolichotkeys".AppleSymbolicHotKeys =
      let
        optKey = keycode: {
          enabled = true;
          value = {
            type = "standard";
            parameters = [ 65535 keycode 524288 ];
          };
        };
      in
      {
        "118" = optKey 18;
        "119" = optKey 19;
        "120" = optKey 20;
        "121" = optKey 21;
        "122" = optKey 23;
      };
  };

  # Caps Lock as Control on every keyboard, same as ghost. nix-darwin applies
  # it with hidutil on each rebuild and again at boot.
  system.keyboard.enableKeyMapping = true;
  system.keyboard.remapCapsLockToControl = true;

  # Reload hotkeys without needing to log out
  system.activationScripts.postActivation.text = ''
    sudo -u mig /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u

    # CleanShot "Capture Area" on cmd+shift+S. CleanShot stores each shortcut
    # as JSON inside a binary (data) value, which system.defaults cannot write,
    # so it is written here. carbonKey 1 = S; carbonModifiers 768 = cmd (256) +
    # shift (512). Relaunch CleanShot to pick up a change.
    sudo -u mig /usr/bin/defaults write pl.maketheweb.cleanshotx LAVAtakeArea -data \
      "$(printf '%s' '{"carbonKey":1,"carbonModifiers":768}' | /usr/bin/xxd -p | /usr/bin/tr -d '\n')"
  '';

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 6;

  # The platform the configuration will be used on.
  nixpkgs.hostPlatform = "aarch64-darwin";

  users.users.mig = {
    name = "mig";
    home = "/Users/mig";
  };
}

