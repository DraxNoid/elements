{
  lib,
  config,
  pkgs,
  ...
}:

{
  options.elements = {
    zellij.enable = lib.mkEnableOption "enables zellij";
  };

  config = lib.mkIf config.elements.zellij.enable {
    programs.zellij = {
      enable = true;
      settings = {
        default_shell = lib.mkIf config.elements.fish.enable "fish";
        on_force_close = "quit";
      };
      # Provide additional configuration as needed
      # configFile = "${config.home.homeDirectory}/.config/zellij/config.kdl";
    };

    home.packages = with pkgs; [ zellij ];
  };
}
