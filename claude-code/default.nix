{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    # Claude Code CLI
    claude-code

    # LSP binaries required by Claude Code plugins
    # Go
    gopls

    # Lua
    lua-language-server

    # Rust
    rust-analyzer

    # Java
    jdt-language-server

    # TypeScript is already in nodejs/default.nix
    # nodePackages_latest.typescript-language-server
  ];
}
