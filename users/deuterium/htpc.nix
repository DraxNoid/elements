# Minimal home-manager profile for the HTPC: shell basics only, no Hyprland or
# desktop applications.
{ lib, ... }:
{
  imports = [ ../../modules/nixos/home-manager.nix ];

  home-manager.users.deuterium = {
    imports = [ ./home.nix ];

    elements = {
      hyprland-de.enable = false;

      zen-browser.enable = false;
      vscode.enable = false;
      rofi.enable = false;
      hyprshot.enable = false;
      spotify.enable = false;
      orca-slicer.enable = false;
      discord.enable = false;
      # jellyfin-desktop is installed system-wide by the htpc module.
      jellyfin.enable = false;

      ghostty.enable = false;
      tmux.enable = false;
      gh.enable = false;
      yazi.enable = false;
      neovim.enable = false;
      lazygit.enable = false;
      zellij.enable = false;
      claude-code.enable = false;
    };
  };
}
