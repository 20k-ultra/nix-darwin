{ config, pkgs, ... }:

{
  home.username = "mig";
  home.homeDirectory = "/Users/mig";

  # Let Home Manager manage itself
  programs.home-manager.enable = true;

  # Import configurations
  imports = [
    ./firefox
    ./nodejs
    ./zsh
    ./alacritty
    ./nvim
    ./amethyst
  ];

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "20k-ultra";
        email = "3946250+20k-ultra@users.noreply.github.com";
        signingkey = "~/.ssh/id_ed25519";
      };
      gpg.format = "ssh";
      commit.gpgsign = false;
    };
  };

  home.packages = with pkgs; [
    git
    gh
    google-cloud-sdk
    gnumake
    tree
    discord
    gnupg
    jq
    btop
    k9s
    ripgrep
    nghttp2
    websocat
    pkg-config
    opencv4
    nerd-fonts.jetbrains-mono
  ];

  # Copy Nix apps (Alacritty, Firefox, Discord) into ~/Applications/Home Manager Apps
  # as real app bundles. The default is symlinks, which Spotlight does not index.
  targets.darwin.linkApps.enable = false;
  targets.darwin.copyApps.enable = true;

  home.stateVersion = "23.05";
}
