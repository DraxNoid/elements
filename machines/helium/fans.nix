# The fans. The QNAP's embedded controller (IT8528) drives them, but in its
# automatic mode it only watches its own sensors (system ~60 °C, disks
# ~36 °C) and keeps them at ~30% (pwm 76) while the CPU, which QTS used to
# report to it, sat at 90-95 °C. qnap8528 exposes the fans through hwmon
# (fanN_input, pwmN, pwmN_enable: 1 = host sets pwmN, 2 = EC automatic), and
# helium-fans sets the speed from the CPU and disk temperatures instead.
# At pwm 178 (70%) fan1 runs ~6150 rpm and the CPU drops to ~80 °C.
#
# The fans form one group (pwm1). If helium-fans stops, it hands them back
# to the EC.
{ config, pkgs, ... }:
let
  qnap8528 = config.boot.kernelPackages.callPackage ../../pkgs/qnap8528.nix { };

  # pwm (0-255) for a temperature: `min` at or below `low`, 255 at or above
  # `high`, linear in between.
  curve = ''
    curve() { # temp_milli_c low high min
      local t=$(( $1 / 1000 ))
      if [ "$t" -le "$2" ]; then echo "$4"
      elif [ "$t" -ge "$3" ]; then echo 255
      else echo $(( $4 + (255 - $4) * (t - $2) / ($3 - $2) ))
      fi
    }
  '';
in
{
  boot.extraModulePackages = [ qnap8528 ];
  boot.kernelModules = [ "qnap8528" ];
  # Leave the front panel LEDs as the EC has them.
  boot.extraModprobeConfig = ''
    options qnap8528 preserve_leds=1
  '';

  systemd.services.helium-fans = {
    description = "Fan speed from the CPU and disk temperatures";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" ];
    path = [ pkgs.coreutils ];
    serviceConfig = {
      Restart = "always";
      RestartSec = 5;
    };
    script = ''
      hwmon() {
        for h in /sys/class/hwmon/hwmon*; do
          [ "$(cat "$h/name")" = "$1" ] && echo "$h" && return
        done
        echo "no hwmon device $1" >&2
        exit 1
      }
      ec=$(hwmon qnap8528)
      cpu=$(hwmon k10temp)
      ${curve}

      # Whatever happens to this service, the EC takes the fans back.
      trap 'echo 2 > "$ec/pwm1_enable"' EXIT
      echo 1 > "$ec/pwm1_enable"

      pwm=255
      while true; do
        # CPU (Tctl): quiet up to 55 °C, full speed from 85 °C.
        want=$(curve "$(cat "$cpu/temp1_input")" 55 85 90)
        # The EC's own sensors: temp1 (system, ~60 °C while the CPU is hot)
        # full speed from 80 °C; the rest (disks, ~36 °C) from 50 °C.
        for t in "$ec"/temp*_input; do
          if [ "$t" = "$ec/temp1_input" ]; then
            w=$(curve "$(cat "$t")" 65 80 90)
          else
            w=$(curve "$(cat "$t")" 40 50 90)
          fi
          [ "$w" -gt "$want" ] && want=$w
        done
        # Up at once, down slowly: Tctl jumps by 15 °C with short bursts.
        if [ "$want" -ge "$pwm" ]; then pwm=$want
        else pwm=$(( pwm - 5 > want ? pwm - 5 : want ))
        fi
        echo "$pwm" > "$ec/pwm1"
        sleep 5
      done
    '';
  };
}
