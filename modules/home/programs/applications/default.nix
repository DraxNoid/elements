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
    ./imv.nix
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
    elements.imv.enable = lib.mkDefault true;

    # Manage ~/.config/mimeapps.list so default apps (Zen, imv) are declared here.
    xdg.mimeApps = {
      enable = true;
      # Registered by Claude Code for its login links.
      defaultApplications."x-scheme-handler/claude-cli" = [ "claude-code-url-handler.desktop" ];
    };

    elements.shared.browser = if config.elements.zen-browser.enable then "zen-beta" else "";
  };
}
