{
  lib,
  config,
  pkgs,
  ...
}:

let
  cfg = config.elements.hyprland;

  # The airplane key: let NetworkManager switch the radios, so it reconnects
  # Wi-Fi by itself afterwards. (The kernel's own handling of the key is turned
  # off in modules/nixos/desktop.nix; it blocked the radios behind
  # NetworkManager's back.)
  airplaneMode = pkgs.writeShellApplication {
    name = "airplane-mode";
    runtimeInputs = with pkgs; [
      networkmanager
      bluez
      libnotify
    ];
    text = ''
      if [ "$(nmcli radio wifi)" = enabled ]; then
        nmcli radio all off
        bluetoothctl power off >/dev/null || true
        notify-send -t 2000 -h string:x-canonical-private-synchronous:airplane "Airplane mode on"
      else
        nmcli radio all on
        bluetoothctl power on >/dev/null || true
        notify-send -t 2000 -h string:x-canonical-private-synchronous:airplane "Airplane mode off"
      fi
    '';
  };

  autostartApp =
    app:
    if app.workspace == null then
      "hl.exec_cmd(${app.exec})"
    else
      "hl.exec_cmd(${app.exec}, { workspace = \"${app.workspace}\" })";
in
{
  options.elements.hyprland = {
    enable = lib.mkEnableOption "enables hyprland";

    monitor = lib.mkOption {
      type = lib.types.attrs;
      default = {
        output = "eDP-1";
        mode = "1920x1080@60";
        position = "0x0";
        scale = 1;
      };
      description = "The hl.monitor rule for the machine's display.";
    };

    autostartApps = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            exec = lib.mkOption {
              type = lib.types.str;
              description = "Lua expression for the command: a quoted string or a variable such as browser.";
            };
            workspace = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Workspace to open it on, e.g. \"1 silent\".";
            };
          };
        }
      );
      default = [
        {
          exec = "browser";
          workspace = "1 silent";
        }
        {
          # Reopen the last Zellij session, if Zellij is the terminal's shell.
          exec = if config.elements.zellij.enable then ''terminal .. " -e zellij-resume"'' else "terminal";
          workspace = "2";
        }
        {
          exec = "\"spotify\"";
          workspace = "3 silent";
        }
        { exec = "\"discord\""; }
      ];
      description = "Applications started with Hyprland, after the session daemons.";
    };

    startupCommands = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      internal = true;
      description = ''
        Background commands other modules start with Hyprland. Kept apart from
        autostartApps so that setting one doesn't drop the other's defaults.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    wayland.windowManager.hyprland = {
      enable = true;

      configType = "lua";

      importantPrefixes = [ "curve" ];

      settings = {
        mainMod = {
          _var = "SUPER";
        };
        browser = {
          _var = config.elements.shared.browser;
        };
        terminal = {
          _var = config.elements.shared.terminal;
        };
        fileManager = {
          _var = "thunar";
        };
        menu = {
          _var = "rofi -show drun";
        };

        monitor = cfg.monitor;

        env = [
          {
            _args = [
              "XCURSOR_SIZE"
              "24"
            ];
          }
          {
            _args = [
              "HYPRCURSOR_SIZE"
              "24"
            ];
          }
        ];

        workspace_rule =
          map
            (ws: {
              workspace = toString ws;
              persistent = true;
            })
            [
              1
              2
              3
            ];

        config = {
          general = {
            gaps_in = 5;
            gaps_out = 5;

            border_size = 1;

            col = {
              active_border = {
                colors = [
                  "rgba(33ccffee)"
                  "rgba(00ff99ee)"
                ];
                angle = 45;
              };
              inactive_border = "rgba(595959aa)";
            };

            # Set to true enable resizing windows by clicking and dragging on borders and gaps
            resize_on_border = true;

            # Please see https://wiki.hyprland.org/Configuring/Tearing/ before you turn this on
            allow_tearing = false;

            # Niri-style: windows sit in columns on a tape that scrolls sideways.
            layout = "scrolling";
          };

          decoration = {
            rounding = 5;

            # Change transparency of focused and unfocused windows
            active_opacity = 1.0;
            inactive_opacity = 1.0;

            shadow = {
              enabled = true;
              range = 4;
              render_power = 3;
              color = "rgba(1a1a1aee)";
            };

            blur = {
              enabled = true;
              size = 3;
              passes = 1;
              vibrancy = 0.1696;
            };
          };

          animations = {
            enabled = true;
          };

          # See https://wiki.hyprland.org/Configuring/Dwindle-Layout/ for more
          dwindle = {
            preserve_split = true;
          };

          scrolling = {
            # A lone window fills the screen; new ones open at half width.
            fullscreen_on_one_column = true;
            column_width = 0.5;
          };

          master = {
            new_status = "master";
          };

          misc = {
            force_default_wallpaper = 0; # Set to 0 or 1 to disable the anime mascot wallpapers
            disable_hyprland_logo = true; # If true disables the random hyprland logo / anime girl background. :(
          };

          input = {
            kb_layout = "us";
            follow_mouse = 1;
            sensitivity = 0;
            accel_profile = "flat";
            touchpad = {
              natural_scroll = true;
            };
          };
        };

        # Default animations, see https://wiki.hyprland.org/Configuring/Animations/ for more
        curve = {
          _args = [
            "myBezier"
            {
              type = "bezier";
              points = [
                [
                  0.05
                  0.9
                ]
                [
                  0.1
                  1.05
                ]
              ];
            }
          ];
        };

        animation = [
          {
            leaf = "windows";
            enabled = true;
            speed = 7;
            bezier = "myBezier";
          }
          {
            leaf = "windowsOut";
            enabled = true;
            speed = 7;
            bezier = "default";
            style = "popin 80%";
          }
          {
            leaf = "border";
            enabled = true;
            speed = 10;
            bezier = "default";
          }
          {
            leaf = "borderangle";
            enabled = true;
            speed = 8;
            bezier = "default";
          }
          {
            leaf = "fade";
            enabled = true;
            speed = 7;
            bezier = "default";
          }
          {
            leaf = "workspaces";
            enabled = true;
            speed = 6;
            bezier = "default";
          }
        ];
      };

      extraConfig = ''

        hl.on("hyprland.start", function()
            hl.exec_cmd("lxqt-policykit-agent")
            hl.exec_cmd("waybar")
            hl.exec_cmd("hyprpaper")
            hl.exec_cmd("mako")
            ${lib.concatMapStringsSep "\n    " (c: "hl.exec_cmd(${builtins.toJSON c})") cfg.startupCommands}
            ${lib.concatMapStringsSep "\n    " autostartApp cfg.autostartApps}
            hl.exec_cmd("wl-clip-persist --clipboard regular")
            hl.exec_cmd("clipse -listen")
        end)

        -- ####################
        -- ### KEYBINDINGSS ###
        -- ####################

        -- Example binds, see https://wiki.hyprland.org/Configuring/Binds/ for more
        hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal))
        hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser))
        hl.bind(mainMod .. " + Q", hl.dsp.window.close())
        hl.bind(mainMod .. " + M", hl.dsp.exit())
        hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
        hl.bind(mainMod .. " + F", hl.dsp.window.float({ action = "toggle" }))
        hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd(menu))
        hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock"))
        hl.bind(mainMod .. " + V", hl.dsp.exec_cmd(terminal .. " -e 'clipse'", { float = true }))
        ${lib.optionalString config.elements.mission-center.enable ''hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("missioncenter"))''}

        -- screenshot
        hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd("hyprshot --clipboard-only -m window"))
        hl.bind("Print", hl.dsp.exec_cmd("hyprshot --clipboard-only -m output -m active"))
        hl.bind(mainMod .. " + SHIFT + Print", hl.dsp.exec_cmd("hyprshot --clipboard-only -m region"))

        -- focus with mainMod + arrow keys
        hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
        hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
        hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
        hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

        -- scrolling layout
        hl.bind(mainMod .. " + SHIFT + left", hl.dsp.layout("swapcol l")) -- move column left
        hl.bind(mainMod .. " + SHIFT + right", hl.dsp.layout("swapcol r")) -- move column right
        hl.bind(mainMod .. " + R", hl.dsp.layout("colresize +conf")) -- cycle column width
        hl.bind(mainMod .. " + SHIFT + R", hl.dsp.layout("colresize -conf"))
        hl.bind(mainMod .. " + C", hl.dsp.layout("center"))
        hl.bind(mainMod .. " + bracketleft", hl.dsp.layout("consume_or_expel prev")) -- into/out of column on the left
        hl.bind(mainMod .. " + bracketright", hl.dsp.layout("consume_or_expel next"))

        hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
        hl.bind(mainMod .. " + S", hl.dsp.group.toggle())

        -- h workspaces with mainMod + [0-9]
        -- active window to a workspace with mainMod + SHIFT + [0-9]
        for i = 1, 10 do
            local key = i % 10 -- 10 maps to key 0
            hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
            hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
        end

        -- le special workspace (scratchpad)
        hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
        hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

        -- l through existing workspaces with mainMod + scroll"
        hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
        hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

        hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_SINK@ 5%+ -l 1"), { repeating = true })
        hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_SINK@ 5%-"), { repeating = true })
        hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SINK@ toggle"), { repeating = true })
        hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { repeating = true })
        hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 10%+"), { repeating = true })
        hl.bind("XF86RFKill", hl.dsp.exec_cmd("${lib.getExe airplaneMode}"))
        hl.bind("XF86WLAN", hl.dsp.exec_cmd("${lib.getExe airplaneMode}"))
        hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 10%-"), { repeating = true })

        -- Move/resize windows with mainMod + LMB/RMB and dragging
        hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
        hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

        -- ##############################
        -- ### WINDOWS AND WORKSPACES ###
        -- ##############################

        -- See https://wiki.hyprland.org/Configuring/Window-Rules/ for more
        -- See https://wiki.hyprland.org/Configuring/Workspace-Rules/ for workspace rules
        -- hl.window_rule({ name = "pip-float", match = { title = "^(Picture-in-Picture)$" }, float = true })
        -- yazi opened as a file picker (class set in the yazi home module)
        hl.window_rule({ name = "file-picker", match = { class = "^(org.elements.filepicker)$" }, float = true, size = "1100 700", center = true })
        hl.window_rule({ name = "discord", match = { class = "^(discord)$" }, workspace = "3 silent" })
      '';
    };
  };
}
