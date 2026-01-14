{ pkgs, ... }: {
  plugins = {
    # Treesitter configuration
    # Note: nvim-treesitter 1.0+ removed the configs module
    # Parsers are installed via nix grammars, not ensure_installed
    treesitter = {
      enable = true;
      folding = true;
      highlight.enable = true;
      # Install grammars via Nix packages
      grammarPackages = with pkgs.vimPlugins.nvim-treesitter.builtGrammars; [
        go
        bash
        nix
        rust
        proto
        lua
        vim
        vimdoc
        query
        markdown
        json
        yaml
        toml
      ];
    };
  };

  extraConfigLua = ''
    -- Folding configuration using new treesitter API
    vim.opt.foldmethod = "expr"
    vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
    vim.opt.foldlevelstart = 99  -- Start with all folds open

    -- Fix folding issues with LSP
    vim.api.nvim_create_autocmd("BufEnter", {
      pattern = "*",
      callback = function()
        if vim.bo.filetype == "go" then
          -- Ensure folding is properly set for Go files
          vim.opt_local.foldmethod = "expr"
          vim.opt_local.foldexpr = "v:lua.vim.treesitter.foldexpr()"
        end
      end
    })
  '';
}

