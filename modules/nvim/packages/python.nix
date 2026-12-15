{ pkgs, ... }:
let
  jupytext-nvim = pkgs.vimUtils.buildVimPlugin {
    pname = "goerz-jupytext.nvim";
    version = "0.2.0";
    src = pkgs.fetchFromGitHub {
      owner = "goerz";
      repo = "jupytext.nvim";
      rev = "v0.2.0";
      hash = "sha256-nAnZxmno9CTKs+fWnJQqCItmrHpHmm4ecjf3XklloxI=";
    };
  };
in {
  programs.neovim = {
    plugins = with pkgs.vimPlugins; [
      nvim-lspconfig
      nvim-dap
      nvim-dap-python
      {
        plugin = jupytext-nvim;
        type = "lua";
        config = ''
          require("jupytext").setup({
            format = "auto:percent",
            async_write = false,
          })
        '';
      }
    ];
    extraPackages = [ pkgs.python3Packages.jupytext ];
  };

  home.packages = with pkgs; [
    pyright
    ruff
    python3Packages.debugpy
  ];
}

