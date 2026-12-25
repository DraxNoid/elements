# A desktop after Dieter Rams' Braun work: warm greys, black type, one orange
# signal colour, Inter in place of Akzidenz-Grotesk, nothing that moves or
# glows without a reason. "Less, but better."
{
  lib,
  config,
  pkgs,
  ...
}:

let
  palette = {
    paper = "EDEBE6"; # bar, launcher, notifications
    body = "E4E1DB"; # wallpaper, selected rows
    line = "CBC7BF"; # hairlines, inactive borders
    label = "8A8780"; # printed labels, focused border
    ink = "1E1E1E"; # text
    signal = "EF5B0C"; # Braun orange: active and attention
    alarm = "C62D1F"; # failures
  };

  wallpaper = pkgs.runCommandLocal "rams-wallpaper.png" { nativeBuildInputs = [ pkgs.librsvg ]; } ''
    rsvg-convert --width 3840 --height 2160 ${./wallpaper.svg} --output $out
  '';

  hydrogenIp = lib.fileContents ../../../../vars/shared/zerotier-ip-hydrogen-zerotier/ip/value;

  # Waybar's PRIVACY module: whether a VPN hides our IP, and whether DNS goes
  # through AdGuard on hydrogen or has fallen back to Quad9. Prints Waybar JSON.
  privacyStatus = pkgs.writeShellApplication {
    name = "waybar-privacy";
    runtimeInputs = with pkgs; [
      dnsutils
      networkmanager
      iproute2
      gawk
    ];
    text = ''
      lbl() { printf "<span foreground='#${palette.label}' letter_spacing='1200' size='small'>%s</span>" "$1"; }
      warn() { printf "<span foreground='#${palette.signal}'>%s</span>" "$1"; }

      # Proton (app or imported WireGuard/OpenVPN profile) shows up in NetworkManager.
      vpn=$(nmcli -t -f NAME,TYPE connection show --active 2>/dev/null \
        | awk -F: '$1 != "tailscale0" && $2 ~ /^(wireguard|vpn|tun)$/ { print $1; exit }')
      if [ -z "$vpn" ] && ip link show proton0 >/dev/null 2>&1; then vpn="Proton VPN"; fi

      # Ask AdGuard itself, so this checks the service and not just the route.
      if dig +short +time=1 +tries=1 @${hydrogenIp} hydrogen.elements.internal AAAA 2>/dev/null | grep -q .; then
        dns=adguard
      else
        dns=quad9
      fi

      if [ -n "$vpn" ]; then
        vpn_text="on"
        vpn_tip="VPN: on ($vpn)"
      else
        vpn_text=$(warn off)
        vpn_tip="VPN: off, sites see your real IP"
      fi

      if [ "$dns" = adguard ]; then
        dns_text="hydrogen"
        dns_tip="DNS: AdGuard on hydrogen, ads and trackers blocked"
      else
        dns_text="quad9"
        dns_tip="DNS: hydrogen unreachable, Quad9 over DoH (encrypted, no ad blocking)"
      fi

      if [ -n "$vpn" ] && [ "$dns" = adguard ]; then class=safe
      elif [ -n "$vpn" ]; then class=partial
      else class=exposed
      fi

      text="$(lbl VPN) $vpn_text   $(lbl DNS) $dns_text"
      printf '{"text":"%s","tooltip":"%s\\n%s","class":"%s"}\n' \
        "$text" "$vpn_tip" "$dns_tip" "$class"
    '';
  };
in
{
  options.elements.rams = {
    enable = lib.mkEnableOption "the Dieter Rams desktop theme";
  };

  config = lib.mkIf config.elements.rams.enable {
    home.packages = [
      pkgs.inter
      privacyStatus
    ];

    # These ports would layer catppuccin's colours over the ones set here.
    catppuccin = {
      hyprland.enable = false;
      hyprlock.enable = false;
      mako.enable = false;
      waybar.enable = false;
      rofi.enable = false;
      ghostty.enable = false;
      kvantum.enable = false;
      qt5ct.enable = false;
      gtk.icon.enable = false;
      fish.enable = false;
      starship.enable = false;
    };

    # The terminal programs catppuccin still themes (fish, starship, lazygit,
    # zellij, yazi) get its light flavour, to sit on the light terminal.
    catppuccin.flavor = lib.mkForce "latte";

    elements.waybar.configDir = ./waybar;

    xdg.configFile."rofi/config.rasi".source = ./rofi.rasi;

    # GTK apps (Thunar, pavucontrol, file pickers) in light Adwaita, recoloured.
    gtk = {
      enable = true;
      theme = {
        name = "adw-gtk3";
        package = pkgs.adw-gtk3;
      };
      font = {
        name = "Inter";
        size = 11;
      };
      gtk3.extraCss = builtins.readFile ./gtk.css;
      gtk4.extraCss = builtins.readFile ./gtk.css;
    };

    # Light mode and the orange accent for libadwaita apps, and for Zen,
    # Electron apps and websites that follow the system colour scheme.
    dconf.settings."org/gnome/desktop/interface" = {
      color-scheme = "prefer-light";
      accent-color = "orange";
    };

    # Qt apps take their colours and fonts from the GTK theme.
    qt = {
      enable = true;
      platformTheme.name = "gtk3";
    };

    # Starship's config names catppuccin colours (surface0, mauve, maroon,
    # peach); this palette gives those names Rams values: grey frame and
    # user, black directory, orange git branch.
    programs.starship.settings = {
      palette = lib.mkForce "rams";
      palettes.rams = {
        surface0 = "#${palette.label}";
        mauve = "#${palette.label}";
        maroon = "#${palette.ink}";
        peach = "#C24A08";
        red = "#B3261A";
        green = "#4A7136";
        yellow = "#9A5E00";
        blue = "#2D5A86";
      };
    };

    # Fish highlighting in the manner of yui: commands bold, arguments plain,
    # the few operators in orange, comments and suggestions in grey.
    programs.fish.interactiveShellInit = lib.mkAfter ''
      set -g fish_color_normal ${palette.ink}
      set -g fish_color_command ${palette.ink} --bold
      set -g fish_color_keyword ${palette.ink} --bold
      set -g fish_color_param ${palette.ink}
      set -g fish_color_option 6F6C66
      set -g fish_color_quote 4A7136
      set -g fish_color_escape 2B7270
      set -g fish_color_redirection C24A08
      set -g fish_color_end C24A08
      set -g fish_color_operator C24A08
      set -g fish_color_error B3261A
      set -g fish_color_cancel B3261A
      set -g fish_color_comment ${palette.label}
      set -g fish_color_autosuggestion A8A49C
      set -g fish_color_valid_path --underline
      set -g fish_color_cwd ${palette.ink}
      set -g fish_color_user ${palette.label}
      set -g fish_color_host ${palette.ink}
      set -g fish_color_selection --background=D6D2CA
      set -g fish_color_search_match --background=${palette.body}
      set -g fish_pager_color_prefix C24A08 --bold
      set -g fish_pager_color_completion ${palette.ink}
      set -g fish_pager_color_description ${palette.label}
      set -g fish_pager_color_progress ${palette.label}
      set -g fish_pager_color_selected_background --background=${palette.body}
    '';

    # The terminal as a printed panel: dark type on warm paper, orange cursor.
    # Background and text are yui_light's, so Neovim fills the window seamlessly.
    programs.ghostty = {
      settings = {
        theme = "rams";
        font-family = "JetBrainsMono Nerd Font";
        window-padding-x = 10;
        window-padding-y = 8;
        window-padding-balance = true;
        cursor-style = "block";
        cursor-style-blink = false;
      };
      themes.rams = {
        background = "F1EDED";
        foreground = "3D3C44";
        cursor-color = palette.signal;
        cursor-text = "FFFFFF";
        selection-background = "D6D2CA";
        selection-foreground = "3D3C44";
        palette = [
          "0=#1E1E1E"
          "1=#B3261A"
          "2=#4A7136"
          "3=#9A5E00"
          "4=#2D5A86"
          "5=#76457C"
          "6=#2B7270"
          "7=#8A8780"
          "8=#6F6C66"
          "9=#D2381F"
          "10=#5A8743"
          "11=#C94A06"
          "12=#3A6EA3"
          "13=#8E5895"
          "14=#348886"
          "15=#B5B1A9"
        ];
      };
    };

    wayland.windowManager.hyprland.settings = {
      config = {
        general = {
          gaps_in = lib.mkForce 3;
          gaps_out = lib.mkForce 6;
          border_size = lib.mkForce 1;
          col = lib.mkForce {
            active_border = "rgba(${palette.label}ff)";
            inactive_border = "rgba(${palette.line}ff)";
          };
        };

        decoration = {
          rounding = lib.mkForce 6;
          shadow = lib.mkForce {
            enabled = true;
            range = 14;
            render_power = 3;
            color = "rgba(1e1e1e1f)";
            color_inactive = "rgba(1e1e1e0f)";
          };
          blur.enabled = lib.mkForce false;
        };
      };

      # A plain ease-out: things arrive and stop, without overshoot.
      curve = lib.mkForce {
        _args = [
          "rams"
          {
            type = "bezier";
            points = [
              [
                0.2
                0.0
              ]
              [
                0.0
                1.0
              ]
            ];
          }
        ];
      };

      animation = lib.mkForce [
        {
          leaf = "windows";
          enabled = true;
          speed = 3;
          bezier = "rams";
          style = "popin 96%";
        }
        {
          leaf = "fade";
          enabled = true;
          speed = 3;
          bezier = "rams";
        }
        {
          leaf = "border";
          enabled = true;
          speed = 3;
          bezier = "rams";
        }
        # Switching workspace is instant: the new one is simply there, as a
        # switch on a Braun set changes its state without ceremony.
        {
          leaf = "workspaces";
          enabled = false;
        }
      ];
    };

    services.hyprpaper.settings = lib.mkForce {
      preload = [ "${wallpaper}" ];
      wallpaper = [
        {
          monitor = "";
          path = "${wallpaper}";
        }
      ];
      ipc = "off";
    };

    services.mako.settings = {
      font = "Inter 11";
      width = 340;
      padding = "12,14";
      margin = "12";
      border-size = 1;
      border-radius = 6;
      background-color = "#${palette.paper}";
      text-color = "#${palette.ink}";
      border-color = "#${palette.line}";
      progress-color = "over #${palette.body}";
      icon-border-radius = 4;
      max-icon-size = 40;
      "urgency=critical" = {
        border-color = "#${palette.signal}";
        border-size = 2;
        default-timeout = 0;
      };
    };

    # The lock screen as a clock face.
    programs.hyprlock.settings = lib.mkForce {
      general = {
        hide_cursor = true;
      };

      background = [
        {
          monitor = "";
          path = "${wallpaper}";
          color = "rgb(${palette.body})";
          blur_passes = 0;
        }
      ];

      label = [
        {
          monitor = "";
          text = ''cmd[update:1000] date +"%H:%M"'';
          color = "rgb(${palette.ink})";
          font_size = 132;
          font_family = "Inter Light";
          position = "0, 150";
          halign = "center";
          valign = "center";
        }
        {
          monitor = "";
          text = ''cmd[update:60000] date +"%A  %d %B" | tr a-z A-Z'';
          color = "rgb(${palette.label})";
          font_size = 13;
          font_family = "Inter SemiBold";
          position = "0, 40";
          halign = "center";
          valign = "center";
        }
      ];

      input-field = [
        {
          monitor = "";
          size = "300, 46";
          outline_thickness = 1;
          rounding = 6;
          dots_size = 0.22;
          dots_spacing = 0.4;
          dots_center = true;
          outer_color = "rgb(${palette.line})";
          inner_color = "rgb(${palette.paper})";
          font_color = "rgb(${palette.ink})";
          font_family = "Inter";
          placeholder_text = ''<span foreground="##${palette.label}">Password</span>'';
          fail_text = "Try again";
          check_color = "rgb(${palette.signal})";
          fail_color = "rgb(${palette.alarm})";
          capslock_color = "rgb(${palette.signal})";
          fade_on_empty = false;
          position = "0, -60";
          halign = "center";
          valign = "center";
        }
      ];
    };
  };
}
