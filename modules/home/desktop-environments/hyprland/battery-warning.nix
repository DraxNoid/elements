{
  lib,
  config,
  pkgs,
  ...
}:

let
  cfg = config.elements.battery-warning;

  # Polls the battery and sends one notification per threshold crossed while
  # discharging; plugging in re-arms them. Exits quietly on machines without
  # a battery.
  batteryWarning = pkgs.writeShellApplication {
    name = "battery-warning";
    runtimeInputs = [ pkgs.libnotify ];
    text = ''
      bat=""
      for supply in /sys/class/power_supply/*; do
        if [ "$(cat "$supply/type" 2>/dev/null)" = "Battery" ]; then
          bat="$supply"
          break
        fi
      done
      [ -n "$bat" ] || exit 0

      warned=0
      while true; do
        status=$(cat "$bat/status" 2>/dev/null || echo Unknown)
        capacity=$(cat "$bat/capacity" 2>/dev/null || echo 100)

        if [ "$status" != "Discharging" ]; then
          warned=0
        elif [ "$capacity" -le ${toString cfg.critical} ] && [ "$warned" -lt 2 ]; then
          notify-send -u critical -a battery -i battery-caution \
            "Battery critical" "''${capacity}% left. Plug in now."
          warned=2
        elif [ "$capacity" -le ${toString cfg.low} ] && [ "$warned" -lt 1 ]; then
          notify-send -u normal -a battery -i battery-low \
            "Battery low" "''${capacity}% left."
          warned=1
        fi

        sleep 60
      done
    '';
  };
in
{
  options.elements.battery-warning = {
    enable = lib.mkEnableOption "enables a low battery notification";

    low = lib.mkOption {
      type = lib.types.ints.between 1 100;
      default = 20;
      description = "Battery percentage at which to send a low warning.";
    };

    critical = lib.mkOption {
      type = lib.types.ints.between 1 100;
      default = 10;
      description = "Battery percentage at which to send a critical warning that stays until dismissed.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ batteryWarning ];

    elements.hyprland.autostartApps = [ { exec = ''"battery-warning"''; } ];
  };
}
