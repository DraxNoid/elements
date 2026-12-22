{ lib, config, ... }:
let
  wallpaper = "${../wallpapers/nix-black-4k.png}";
in
{
  options.elements = {
    hyprpaper.enable = lib.mkEnableOption "enables hyprpaper";
  };

  config = lib.mkIf config.elements.hyprpaper.enable {
    services.hyprpaper = {
      enable = true;
      settings = {
        preload = [
          wallpaper
        ];
        wallpaper = [
          {
            monitor = "";
            path = wallpaper;
          }
        ];
        ipc = "off";
      };
    };
  };
}
