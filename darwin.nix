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
      # Same result as cleanup = "zap". The pinned nix-darwin passes --cleanup,
      # which current Homebrew rejects, so the replacement flags go in by hand.
      # After a flake update that fixes it, go back to cleanup = "zap".
      cleanup = "none";
      extraFlags = [ "--zap" "--force-cleanup" ];
      upgrade = false;
    };
    global = {
      brewfile = true;
      lockfiles = false;
    };
    # Example: Install casks (GUI apps)
    casks = [
      "amethyst"
      "bitwarden"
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
  };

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

