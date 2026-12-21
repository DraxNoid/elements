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
      # Provide additional configuration as needed
      # configFile = "${config.home.homeDirectory}/.config/zellij/config.kdl";
    };

    home.packages = with pkgs; [ zellij ];
  };
}
