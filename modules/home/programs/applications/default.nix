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
    ./webcord.nix
    ./jellyfin.nix
  ];

  config = {
    elements.zen-browser.enable = lib.mkDefault true;
    elements.vscode.enable = lib.mkDefault true;
    elements.rofi.enable = lib.mkDefault true;
    elements.hyprshot.enable = lib.mkDefault true;
    elements.spotify.enable = lib.mkDefault false;
    elements.orca-slicer.enable = lib.mkDefault true;
    elements.webcord.enable = lib.mkDefault true;
    elements.jellyfin.enable = lib.mkDefault true;

    # The zen-browser beta module installs the binary as `zen-beta`.
    elements.shared.browser = if config.elements.zen-browser.enable then "zen-beta" else "";
  };
}
