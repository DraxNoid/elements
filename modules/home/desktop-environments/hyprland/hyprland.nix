{ lib, config, ... }:

{
    options.elements = {
        hyprland.enable = lib.mkEnableOption "enables hyprland";
    };

    config = lib.mkIf config.elements.hyprland.enable {
        wayland.windowManager.hyprland = {
            enable = true;

            # Hyprland 0.57+ (NixOS 26.11) only reads hyprland.lua.
            # Each `settings` attribute becomes an `hl.<name>(...)` call; keybinds and
            # autostart are plain Lua in `extraConfig` below.
            # Lua API: https://wiki.hypr.land/configuring/
            configType = "lua";

            # Define the bezier curve before the animations that use it.
            importantPrefixes = [ "curve" ];

            settings = {
                # Lua locals, used by the keybinds and autostart in extraConfig.
                mainMod = { _var = "SUPER"; };
                browser = { _var = config.elements.shared.browser; };
                terminal = { _var = config.elements.shared.terminal; };
                fileManager = { _var = "thunar"; };
                menu = { _var = "rofi -show drun"; };

                monitor = {
                    output = "eDP-1";
                    mode = "1920x1080@60";
                    position = "0x0";
                    scale = 1.2;
                };

                env = [
                    { _args = [ "XCURSOR_SIZE" "24" ]; }
                    { _args = [ "HYPRCURSOR_SIZE" "24" ]; }
                ];

                workspace_rule = map (ws: { workspace = toString ws; persistent = true; }) [ 1 2 3 ];

                config = {
                    general = {
                        gaps_in = 5;
                        gaps_out = 5;

                        border_size = 1;

                        col = {
                            active_border = {
                                colors = [ "rgba(33ccffee)" "rgba(00ff99ee)" ];
                                angle = 45;
                            };
                            inactive_border = "rgba(595959aa)";
                        };

                        # Set to true enable resizing windows by clicking and dragging on borders and gaps
                        resize_on_border = false;

                        # Please see https://wiki.hypr.land/configuring/extra/tearing/ before you turn this on
                        allow_tearing = false;

                        layout = "dwindle";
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

                    # See https://wiki.hypr.land/configuring/layouts/dwindle-layout/
                    # (`pseudotile` no longer exists; pseudotiling is the mainMod + P bind.)
                    dwindle = {
                        preserve_split = true;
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

                # See https://wiki.hypr.land/configuring/core/animations/
                curve = {
                    _args = [
                        "myBezier"
                        { type = "bezier"; points = [ [ 0.05 0.9 ] [ 0.1 1.05 ] ]; }
                    ];
                };

                animation = [
                    { leaf = "windows"; enabled = true; speed = 7; bezier = "myBezier"; }
                    { leaf = "windowsOut"; enabled = true; speed = 7; bezier = "default"; style = "popin 80%"; }
                    { leaf = "border"; enabled = true; speed = 10; bezier = "default"; }
                    { leaf = "borderangle"; enabled = true; speed = 8; bezier = "default"; }
                    { leaf = "fade"; enabled = true; speed = 7; bezier = "default"; }
                    { leaf = "workspaces"; enabled = true; speed = 6; bezier = "default"; }
                ];
            };

            extraConfig = ''
                -------------------
                ---- AUTOSTART ----
                -------------------

                hl.on("hyprland.start", function()
                    hl.exec_cmd("lxqt-policykit-agent")
                    hl.exec_cmd("waybar")
                    hl.exec_cmd("hyprpaper")
                    hl.exec_cmd("hyprlock")
                    hl.exec_cmd("mako")
                    hl.exec_cmd(browser, { workspace = "1 silent" })
                    hl.exec_cmd("code", { workspace = "2" })
                    hl.exec_cmd(terminal, { workspace = "3 silent" })
                    hl.exec_cmd("wl-clip-persist --clipboard regular")
                    hl.exec_cmd("clipse -listen")
                end)

                ---------------------
                ---- KEYBINDINGS ----
                ---------------------

                -- See https://wiki.hypr.land/configuring/core/binds/
                hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal))
                hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser))
                hl.bind(mainMod .. " + Q", hl.dsp.window.close())
                hl.bind(mainMod .. " + M", hl.dsp.exit())
                hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
                hl.bind(mainMod .. " + F", hl.dsp.window.float({ action = "toggle" }))
                hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd(menu))
                hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock"))
                hl.bind(mainMod .. " + P", hl.dsp.window.pseudo()) -- dwindle
                hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit")) -- dwindle
                hl.bind(mainMod .. " + V", hl.dsp.exec_cmd(terminal .. " -e 'clipse'", { float = true }))

                -- Screenshots
                hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd("hyprshot --clipboard-only -m window"))
                hl.bind("Print", hl.dsp.exec_cmd("hyprshot --clipboard-only -m output"))
                hl.bind(mainMod .. " + SHIFT + Print", hl.dsp.exec_cmd("hyprshot --clipboard-only -m region"))

                -- Move focus with mainMod + arrow keys
                hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
                hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
                hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
                hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

                -- Note: these share a key with the float toggle (F) and the scratchpad (S) binds,
                -- so both actions run on the same key press, as in the old hyprland.conf.
                hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
                hl.bind(mainMod .. " + S", hl.dsp.group.toggle())

                -- Switch workspaces with mainMod + [0-9]
                -- Move active window to a workspace with mainMod + SHIFT + [0-9]
                for i = 1, 10 do
                    local key = i % 10 -- 10 maps to key 0
                    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
                    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
                end

                -- Special workspace (scratchpad)
                hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
                hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

                -- Scroll through existing workspaces with mainMod + scroll
                hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
                hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

                -- Volume and brightness keys (repeat while held)
                hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_SINK@ 5%+ -l 1"), { repeating = true })
                hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_SINK@ 5%-"), { repeating = true })
                hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SINK@ toggle"), { repeating = true })
                hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { repeating = true })
                hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 10%+"), { repeating = true })
                hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 10%-"), { repeating = true })

                -- Move/resize windows with mainMod + LMB/RMB and dragging
                hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
                hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

                --------------------------------
                ---- WINDOWS AND WORKSPACES ----
                --------------------------------

                -- See https://wiki.hypr.land/configuring/core/rules/
                -- hl.window_rule({ name = "pip-float", match = { title = "^(Picture-in-Picture)$" }, float = true })
            '';
        };
    };
}
