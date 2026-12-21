{ lib, config, ... }:
let
  # Wallpapers in this repo, copied to the Nix store.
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
