{ lib, config, pkgs, ... }:
let
    cfg = config.elements.neovim;
in {
    options.elements.neovim = {
        enable = lib.mkEnableOption "enables neovim";

        configPath = lib.mkOption {
            type = lib.types.str;
            # LazyVim writes lazy-lock.json and lazyvim.json into its config
            # directory, so ~/.config/nvim links to a checkout of this repo
            # (editable) instead of a read-only copy in the Nix store.
            default = "${config.elements.shared.repoPath}/modules/home/programs/terminal/neovim/config";
            description = "Neovim config directory inside a checkout of the elements repo.";
        };
    };

    config = lib.mkIf cfg.enable {
        home.packages = with pkgs; [
            neovim

            # Runtime dependencies of LazyVim and the plugins in ./config
            git
            gcc # nvim-treesitter compiles parsers
            gnumake
            tree-sitter # nvim-treesitter's parser builds
            ripgrep # pickers / grep
            fd
            unzip # Mason
            curl
            wget
            nodejs # copilot.vim, npm-based language servers (json, yaml, docker, tailwind, vue)
            php # phpactor and pint (lazyvim lang.php extra)
            php.packages.composer
        ];

        # Mason downloads prebuilt binaries; they need programs.nix-ld on the NixOS side.
        home.file.".config/nvim".source = config.lib.file.mkOutOfStoreSymlink cfg.configPath;
    };
}
