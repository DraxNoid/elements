{ lib, config, ... }:
{
  options.elements = {
    waybar.enable = lib.mkEnableOption "enables waybar";
  };

  config = lib.mkIf config.elements.waybar.enable {
    xdg.configFile = {
      "waybar" = {
        source = ./config;
        recursive = true;
      };
    };

    programs.waybar.enable = true;
  };
}
