# Home-manager profile for the HTPC: the Hyprland desktop from beryllium with
# a few media apps, no development tools.
{ lib, ... }:
{
  imports = [ ../../modules/nixos/home-manager.nix ];

  home-manager.users.deuterium = {
    imports = [ ./home.nix ];

    # Keep the desktop in SDR, where colours look right, and switch the TV to
    # HDR only while a fullscreen app asks for it (HDR video in Jellyfin).
    wayland.windowManager.hyprland.settings.config.render.cm_auto_hdr = 1;

    # jellyfin-desktop renders video inside its Qt window as 8-bit SDR, so it
    # can't output HDR. This shim makes boron a cast target in Jellyfin and
    # plays in mpv's own fullscreen window, which tells Hyprland the video's
    # colour space so HDR video switches the TV to HDR.
    services.jellyfin-mpv-shim = {
      enable = true;
      settings = {
        player_name = "boron";
        fullscreen = true;
        # Sound goes out of the analog jack, which can't take bitstreamed
        # surround.
        audio_passthrough_ac3 = false;
        audio_passthrough_eac3 = false;
        audio_passthrough_dts = false;
        audio_passthrough_dts_hd = false;
        audio_passthrough_truehd = false;
      };
      mpvConfig = {
        vo = "gpu-next";
        gpu-api = "vulkan";
        hwdec = "vaapi";
        target-colorspace-hint = "yes";
        # Downmix surround tracks (including the dialogue in the centre
        # channel) for the stereo analog output.
        audio-channels = "stereo";
      };
    };

    # Only run it on the Hyprland desktop: in gaming mode its window would
    # cover Steam. Its browser lives on workspace 2.
    systemd.user.services.jellyfin-mpv-shim = {
      Unit.After = lib.mkForce [ "hyprland-session.target" ];
      Unit.PartOf = lib.mkForce [ "hyprland-session.target" ];
      Install.WantedBy = lib.mkForce [ "hyprland-session.target" ];
    };
    wayland.windowManager.hyprland.extraConfig = ''
      hl.window_rule({ name = "jellyfin-mpv-shim", match = { class = "^(com\\.github\\.iwalton3\\.jellyfin-mpv-shim)$" }, workspace = "2 silent" })
    '';

    elements = {
      # The TV has no backlight to control.
      brightnessctl.enable = false;

      hyprland = {
        monitor = {
          output = "HDMI-A-1";
          mode = "3840x2160@60";
          position = "0x0";
          scale = 2;
          bitdepth = 10;
        };
        autostartApps = [
          {
            exec = "browser";
            workspace = "1 silent";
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
      # Replaced by jellyfin-mpv-shim, which can play HDR.
      jellyfin.enable = false;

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
