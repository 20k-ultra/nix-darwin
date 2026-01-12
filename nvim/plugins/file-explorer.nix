{ ... }: {
  plugins = {
    # Web devicons for file icons
    web-devicons.enable = true;

    # File explorer configuration
    nvim-tree = {
      enable = true;
      settings = {
        filters.dotfiles = false;
        view = {
          width = 30;
          side = "left";
        };
        git.enable = true;

        # Enable diagnostics to show only LSP errors
        diagnostics = {
          enable = true;
          show_on_dirs = true;
          show_on_open_dirs = true;
          debounce_delay = 50;
          severity = {
            min = 1;  # ERROR
            max = 1;  # ERROR
          };
          icons = {
            error = "●";
          };
        };

        renderer = {
          highlight_git = true;
          indent_markers.enable = true;
          icons = {
            show = {
              file = true;
              folder = true;
              git = true;
            };
          };
          indent_width = 2;
          special_files = [ "README.md" "Makefile" "MAKEFILE" "go.mod" "cargo.toml" ];
        };
        on_attach = "default";
        update_focused_file = {
          enable = true;
          update_root = false;
          ignore_list = [ ];
        };
      };
    };
  };

  extraConfigLua = ''
    -- Define diagnostic error sign for nvim-tree BEFORE loading nvim-tree
    vim.fn.sign_define("NvimTreeDiagnosticErrorIcon", {
      text = "●",
      texthl = "DiagnosticError",
      numhl = "DiagnosticError"
    })

    -- Web devicons setup
    require('nvim-web-devicons').setup {
      default = true
    }

    -- Auto open NvimTree with directories
    vim.api.nvim_create_autocmd("VimEnter", {
      callback = function()
        if vim.fn.isdirectory(vim.fn.argv(0)) ~= 0 then
          require("nvim-tree.api").tree.open()
        end
      end
    })
  '';
}
