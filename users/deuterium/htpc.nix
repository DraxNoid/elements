# Minimal home-manager profile for the HTPC: shell basics and a few media
# apps, no Hyprland or development tools.
{ lib, ... }:
{
  imports = [ ../../modules/nixos/home-manager.nix ];

  home-manager.users.deuterium = {
    imports = [ ./home.nix ];

    elements = {
      hyprland-de.enable = false;

      zen-browser.enable = true;
      vscode.enable = false;
      rofi.enable = false;
      hyprshot.enable = false;
      spotify.enable = true;
      orca-slicer.enable = false;
      discord.enable = false;
      jellyfin.enable = true;

      ghostty.enable = false;
      tmux.enable = false;
      gh.enable = false;
      yazi.enable = false;
      neovim.enable = false;
      lazygit.enable = false;
      zellij.enable = false;
      claude-code.enable = false;
    };

    # Pin the media apps to the GNOME dock.
    dconf.settings."org/gnome/shell".favorite-apps = [
      "zen-beta.desktop"
      "org.jellyfin.JellyfinDesktop.desktop"
      "spotify.desktop"
    ];
  };
}
