{ config, lib, ... }: {
  imports = [
    ./desktop-environments
    ./programs
  ];

  options.elements.shared = lib.mkOption {
    type = lib.types.attrs;
    default = { };
    description = "Settings shared between modules: browser, terminal, repoPath.";
  };

  # Where this repo is checked out. Neovim's config and the fish
  # rebuild/flake-update functions use it.
  config.elements.shared.repoPath = "${config.home.homeDirectory}/elements";
}
