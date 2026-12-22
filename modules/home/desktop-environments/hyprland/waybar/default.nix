{ lib, config, ... }:
{
  options.elements = {
    waybar = {
      enable = lib.mkEnableOption "enables waybar";

      configDir = lib.mkOption {
        type = lib.types.path;
        default = ./config;
        description = "Directory linked to ~/.config/waybar, holding config.jsonc and style.css.";
      };
    };
  };

  config = lib.mkIf config.elements.waybar.enable {
    xdg.configFile = {
      "waybar" = {
        source = config.elements.waybar.configDir;
        recursive = true;
      };
    };

    programs.waybar.enable = true;
  };
}
