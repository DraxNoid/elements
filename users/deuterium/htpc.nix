# Home-manager profile for the HTPC: the Hyprland desktop from beryllium with
# a few media apps, no development tools.
{ lib, ... }:
{
  imports = [ ../../modules/nixos/home-manager.nix ];

  home-manager.users.deuterium = {
    imports = [ ./home.nix ];

    elements = {
      # The TV has no backlight to control.
      brightnessctl.enable = false;

      hyprland = {
        monitor = {
          output = "HDMI-A-1";
          mode = "3840x2160@60";
          position = "0x0";
          scale = 2;
          cm = "hdr";
          bitdepth = 10;
        };
        autostartApps = [
          {
            exec = "browser";
            workspace = "1 silent";
          }
          {
            exec = "\"jellyfin-desktop\"";
            workspace = "2 silent";
          }
          {
            exec = "\"spotify\"";
            workspace = "3 silent";
          }
        ];
      };

      zen-browser.enable = true;
      vscode.enable = false;
      spotify.enable = true;
      orca-slicer.enable = false;
      discord.enable = false;
      jellyfin.enable = true;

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
