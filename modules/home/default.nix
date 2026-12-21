{ config, lib, ...}: {
  imports = [
    ./desktop-environments
    ./programs
  ];

  options.shared = lib.mkOption {
    type = lib.types.attrs;
    default = {};
    description = "Shareds settings";
  };

  # Where this repo is checked out. Neovim's config and the fish
  # rebuild/flake-update functions use it.
  config.shared.repoPath = "${config.home.homeDirectory}/elements";
}