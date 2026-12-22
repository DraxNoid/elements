{
  lib,
  config,
  options,
  ...
}:
{
  imports = [
    ./zen-browser.nix
    ./vscode.nix
    ./rofi.nix
    ./spotify.nix
    ./orca-slicer.nix
    ./discord.nix
    ./jellyfin.nix
    ./mission-center.nix
  ];

  config = {
    elements.zen-browser.enable = lib.mkDefault true;
    elements.vscode.enable = lib.mkDefault true;
    elements.rofi.enable = lib.mkDefault true;
    elements.hyprshot.enable = lib.mkDefault true;
    elements.spotify.enable = lib.mkDefault true;
    elements.orca-slicer.enable = lib.mkDefault true;
    elements.discord.enable = lib.mkDefault true;
    elements.jellyfin.enable = lib.mkDefault true;
    elements.mission-center.enable = lib.mkDefault true;

    elements.shared.browser = if config.elements.zen-browser.enable then "zen-beta" else "";
  };
}
