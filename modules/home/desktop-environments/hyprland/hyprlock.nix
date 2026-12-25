{ lib, config, ... }:
let
  wallpaper = "${../wallpapers/nix-black-4k.png}";
in
{
  options.elements = {
    hyprlock.enable = lib.mkEnableOption "enables hyprlock";
  };

  config = lib.mkIf config.elements.hyprlock.enable {
    programs.hyprlock = {
      enable = true;
      settings = {
        background = {
          monitor = "";
          path = wallpaper; # supports png, jpg, webp (no animations, though)
          color = "rgba(25, 20, 20, 1.0)";
          # all these options are taken from hyprland, see https://wiki.hyprland.org/Configuring/Variables/#blur for explanations
          blur_passes = 0; # 0 disables blurring
          blur_size = 7;
          noise = 0.0117;
          contrast = 0.8916;
          brightness = 0.8172;
          vibrancy = 0.1696;
          vibrancy_darkness = 0.0;
        };
        # input-field = {
        # 	monitor = "";
        # 	size = "250, 50";
        # 	outline_thickness = 2;
        # 	dots_size = 0.33; # Scale of input-field height, 0.2 - 0.8
        # 	dots_spacing = 0.15; # Scale of dots' absolute size, 0.0 - 1.0
        # 	dots_center = true;
        # 	dots_rounding = -1; # -1 default circle, -2 follow input-field rounding
        # 	outer_color = "rgba(0, 0, 0, 0)";
        # 	inner_color = "rgba(0, 0, 0, 0.4)";
        # 	font_family = "JetBrainsMono Nerd Font";
        # 	font_color = "rgb(200, 200, 200)";
        # 	fade_on_empty = true;
        # 	fade_timeout = 1000; # Milliseconds before fade_on_empty is triggered.
        # 	placeholder_text = ""; # Text rendered in the input box when it's empty.
        # 	hide_input = false;
        # 	rounding = -1; # -1 means complete rounding (circle/oval)
        # 	check_color = "rgb(204, 136, 34)";
        # 	fail_color = "rgb(204, 34, 34)"; # if authentication failed, changes outer_color and fail message color
        # 	fail_text = ""; # can be set to empty
        # 	fail_timeout = 1000; # milliseconds before fail_text and fail_color disappears
        # 	fail_transition = 300; # transition time in ms between normal outer_color and fail_color
        # 	capslock_color = -1;
        # 	numlock_color = -1;
        # 	bothlock_color = -1; # when both locks are active. -1 means don't change outer color (same for above)
        # 	invert_numlock = false; # change color if numlock is off
        # 	swap_font_color = false; # see below

        # 	position = "0, 0";
        # 	halign = "center";
        # 	valign = "center";
        # };
        # label = [
        # 	# DATE	@s
        # 	{
        # 		monitor = "";
        # 		text = ''cmd[update:1000] echo "$(date +"%A, %B %d")"'';
        # 		color = "rgba(242, 243, 244, 0.75)";
        # 		font_size = 22;
        # 		font_family = "JetBrainsMono Nerd Font";
        # 		position = "0, 300";
        # 		halign = "center";
        # 		valign = "center";
        # 	}
        # 	# Time
        # 	{
        # 		monitor = "";
        # 		text = ''cmd[update:1000] echo "$(date +"%-I:%M")"'';
        # 		color = "rgba(242, 243, 244, 0.75)";
        # 		font_size = 95;
        # 		font_family = "JetBrainsMono Nerd Font";
        # 		position = "0, 200";
        # 		halign = "center";
        # 		valign = "center";
        # 	}
        # ];
      };
    };

    # Lock before every suspend, so closing the lid locks the screen. hypridle
    # holds a sleep delay lock until hyprlock is up, so the screen is never
    # shown unlocked on wake. No idle timeouts.
    services.hypridle = {
      enable = true;
      settings.general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
      };
    };
  };
}
