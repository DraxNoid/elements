{ config, lib, ... }: {
  imports = [
    ./desktop-environments
    ./programs
    ./themes/rams
  ];

  options.elements.shared = lib.mkOption {
    type = lib.types.attrs;
    default = { };
    description = "Settings shared between modules: browser, terminal, repoPath.";
  };

  config.elements.shared.repoPath = "${config.home.homeDirectory}/elements";
}
