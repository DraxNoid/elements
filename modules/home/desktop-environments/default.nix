{ lib, ... }: {
  imports = [
    ./hyprland
  ];

  elements.hyprland-de.enable = lib.mkDefault true;
}
