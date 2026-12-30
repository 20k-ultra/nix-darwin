{ config, lib, pkgs, ... }:

# Sends the Studio Display microphone to the Linux desktop while Moonlight is
# running, because Moonlight has no mic passthrough. The desktop receives it
# with PipeWire (modules/nixos/mac-mic.nix in its config) as "Mac Mic".
#
# It is an app bundle because macOS grants microphone and local network access
# to an app's identity. The signature is ad-hoc, so the permissions belong to
# this exact build: plain rebuilds keep them, but a change to main.m or a
# nixpkgs update that rebuilds the app makes macOS ask again.
#
# Log: ~/Library/Logs/mac-mic.log

let
  microphone = "Studio Display Microphone";
  host = "ghost-desktop.local";

  infoPlist = pkgs.writeText "Info.plist" (lib.generators.toPlist { escape = true; } {
    CFBundleIdentifier = "io.github.20k-ultra.mac-mic";
    CFBundleName = "Mac Mic";
    CFBundleExecutable = "mac-mic";
    CFBundlePackageType = "APPL";
    CFBundleShortVersionString = "1.0";
    CFBundleVersion = "1";
    LSUIElement = true;
    NSMicrophoneUsageDescription = "Sends your voice to the game-stream desktop while Moonlight is open.";
    NSLocalNetworkUsageDescription = "Sends your voice to the game-stream desktop on this network.";
  });

  app = pkgs.stdenv.mkDerivation {
    name = "mac-mic";
    src = ./main.m;
    dontUnpack = true;
    nativeBuildInputs = [ pkgs.rcodesign ];
    buildInputs = [ pkgs.roc-toolkit ];
    buildPhase = ''
      $CC -fobjc-arc -O2 -Wall -Werror $src -o mac-mic -lroc \
        -framework AppKit -framework AVFoundation -framework CoreAudio
    '';
    installPhase = ''
      contents="$out/Applications/Mac Mic.app/Contents"
      mkdir -p "$contents/MacOS"
      cp mac-mic "$contents/MacOS/"
      cp ${infoPlist} "$contents/Info.plist"
    '';
    # After fixup, which strips the binary and would break the signature.
    # Signing the bundle ties Info.plist and its bundle ID to the binary.
    postFixup = ''
      rcodesign sign "$out/Applications/Mac Mic.app"
    '';
  };
in
{
  launchd.user.agents.mac-mic.serviceConfig = {
    ProgramArguments = [
      "${app}/Applications/Mac Mic.app/Contents/MacOS/mac-mic"
      microphone
      host
    ];
    RunAtLoad = true;
    KeepAlive = true;
    ProcessType = "Interactive";
    StandardErrorPath = "${config.users.users.mig.home}/Library/Logs/mac-mic.log";
  };
}
