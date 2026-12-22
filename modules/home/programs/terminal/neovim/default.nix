{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.elements.neovim;
in
{
  options.elements.neovim = {
    enable = lib.mkEnableOption "enables neovim";

    configPath = lib.mkOption {
      type = lib.types.str;
      default = "${config.elements.shared.repoPath}/modules/home/programs/terminal/neovim/config";
      description = "Neovim config directory inside a checkout of the elements repo.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      neovim

      git
      gcc
      gnumake
      tree-sitter
      ripgrep
      fd
      fzf
      unzip
      curl
      wget
      nodejs
      php
      php.packages.composer
    ];

    home.file.".config/nvim".source = config.lib.file.mkOutOfStoreSymlink cfg.configPath;
  };
}
