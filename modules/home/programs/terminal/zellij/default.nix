{
  lib,
  config,
  pkgs,
  ...
}:

{
  options.elements = {
    zellij.enable = lib.mkEnableOption "enables zellij";
  };

  config = lib.mkIf config.elements.zellij.enable {
    programs.zellij = {
      enable = true;
      settings = {
        default_mode = "normal";
        default_shell = lib.mkIf config.elements.fish.enable "fish";
        default_layout = "compact";
        pane_frames = false;
        copy_on_select = true;
        scrollback_editor = lib.mkIf config.elements.neovim.enable (lib.getExe pkgs.neovim);
        styled_underlines = false;
        show_startup_tips = false;
        show_release_notes = false;
        on_force_close = "quit";
      };
      extraConfig = builtins.readFile ./config.kdl;
      # Provide additional configuration as needed
      # configFile = "${config.home.homeDirectory}/.config/zellij/config.kdl";
    };

    home.packages = with pkgs; [
      zellij
      # Resurrect the newest Zellij session if it's no longer running (as after
      # a reboot), otherwise start a fresh one. Hyprland's autostarted terminal
      # runs it.
      (writeShellApplication {
        name = "zellij-resume";
        runtimeInputs = [ zellij ];
        text = ''
          newest=$(zellij list-sessions --no-formatting 2>/dev/null | tail -n 1 || true)
          if [[ $newest == *EXITED* ]]; then
            exec zellij attach "''${newest%% *}"
          fi
          exec zellij
        '';
      })
    ];
  };
}
