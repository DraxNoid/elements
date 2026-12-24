{
  pkgs,
  lib,
  config,
  ...
}:
{
  imports = [
    ./hyprland.nix
    ./waybar
    ./hyprpaper.nix
    ./hyprlock.nix
    ./brightnessctl.nix
    ./pavucontrol.nix
    ./hyprshot.nix
    ./clipse.nix
    ./mako.nix
    ./battery-warning.nix
    ./easyeffects.nix
  ];
  options.elements = {
    hyprland-de.enable = lib.mkEnableOption "enables hyprland-de";
  };

  config = lib.mkIf config.elements.hyprland-de.enable {
    elements.hyprland.enable = lib.mkDefault true;
    elements.waybar.enable = lib.mkDefault true;
    elements.hyprpaper.enable = lib.mkDefault true;
    elements.hyprlock.enable = lib.mkDefault true;
    elements.brightnessctl.enable = lib.mkDefault true;
    elements.pavucontrol.enable = lib.mkDefault true;
    elements.hyprshot.enable = lib.mkDefault true;
    elements.clipse.enable = lib.mkDefault true;
    elements.mako.enable = lib.mkDefault true;
    elements.battery-warning.enable = lib.mkDefault true;
    elements.easyeffects.enable = lib.mkDefault true;
  };
}
