# The fans. The QNAP's embedded controller (IT8528) drives them, but in its
# automatic mode it only watches its own sensors (system ~60 °C, disks
# ~36 °C) and keeps them at ~30% (pwm 76) while the CPU, which QTS used to
# report to it, sat at 90-95 °C. qnap8528 exposes the fans through hwmon
# (fanN_input, pwmN, pwmN_enable: 1 = host sets pwmN, 2 = EC automatic), and
# helium-fans sets the speed from the CPU and disk temperatures instead.
# Measured idle (Tccd): pwm 90 (35%, fan1 ~2950 rpm) ~61 °C, pwm 120 (47%)
# ~62 °C; the 90-95 °C under QTS's 30% was heat built up over hours.
#
# The fans form one group (pwm1). If helium-fans stops, it hands them back
# to the EC.
#
# https://fans.draxcloud.xyz (fans-web.py) switches between the curve and a
# fixed speed: it writes "auto" or a percentage to /var/lib/helium-fans/mode,
# and helium-fans reports in /run/helium-fans/status.json. A fixed speed
# still gives way to full speed when a sensor reaches its full-speed point.
{ config, pkgs, ... }:
let
  webPort = 8097;

  fansWeb = pkgs.writers.writePython3Bin "helium-fans-web" {
    flakeIgnore = [ "E501" ];
  } (builtins.readFile ./fans-web.py);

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
  # No boost clock (3.6 GHz instead of up to 4.2). Boost is where the heat
  # is: with Jellyfin's trickplay and Immich's integrity check running
  # (about 2.5 threads busy), Tccd dropped from 79 °C to 60 °C within two
  # minutes of turning it off, and the fans from 77% to their 35% floor.
  systemd.tmpfiles.rules = [ "w /sys/devices/system/cpu/cpufreq/boost - - - - 0" ];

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
      RuntimeDirectory = "helium-fans";
      RuntimeDirectoryMode = "0755";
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

      pwm=128
      auto=128
      # Follow Tccd1 (temp3, the die itself), not Tctl (temp1): Tctl reads
      # 10-20 °C above the die and jumps with every short burst. Averaged
      # over 30 s so the fans follow the trend.
      recent=()
      while true; do
        recent+=( "$(cat "$cpu/temp3_input")" )
        # Keep the last 6. (Not "''${recent[@]: -6}": that is empty while the
        # list is shorter than 6, so it would never grow.)
        while [ "''${#recent[@]}" -gt 6 ]; do recent=( "''${recent[@]:1}" ); done
        sum=0
        for t in "''${recent[@]}"; do sum=$(( sum + t )); done
        # CPU die: quiet up to 68 °C, full speed from 85 °C. At pwm 90 (~35%,
        # fan1 ~2950 rpm) it sits around 60 °C with the copies running.
        want=$(curve $(( sum / ''${#recent[@]} )) 68 85 90)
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
        if [ "$want" -ge "$auto" ]; then auto=$want
        else auto=$(( auto - 5 > want ? auto - 5 : want ))
        fi

        # The mode from the web page: "auto", or a fixed percentage that
        # still gives way to full speed when a sensor is past its limit.
        mode=$(cat /var/lib/helium-fans/mode 2>/dev/null || true)
        case "$mode" in
          "" | *[!0-9]*) mode=auto; pwm=$auto ;;
          *)
            mode=$(( 10#$mode < 20 ? 20 : 10#$mode > 100 ? 100 : 10#$mode ))
            pwm=$(( mode * 255 / 100 ))
            [ "$want" -ge 255 ] && pwm=255
            ;;
        esac
        echo "$pwm" > "$ec/pwm1"

        disk=0
        for t in "$ec"/temp*_input; do
          [ "$t" = "$ec/temp1_input" ] && continue
          v=$(( $(cat "$t") / 1000 ))
          [ "$v" -gt "$disk" ] && disk=$v
        done
        printf '{"mode":"%s","pwm":%d,"curve":%d,"cpu":%d,"system":%d,"disk":%d,"fan1":%d,"fan4":%d}\n' \
          "$mode" "$pwm" "$auto" $(( sum / ''${#recent[@]} / 1000 )) \
          $(( $(cat "$ec/temp1_input") / 1000 )) "$disk" \
          "$(cat "$ec/fan1_input")" "$(cat "$ec/fan4_input")" \
          > /run/helium-fans/status.json.tmp
        mv /run/helium-fans/status.json.tmp /run/helium-fans/status.json
        sleep 5
      done
    '';
  };

  systemd.services.helium-fans-web = {
    description = "Web page to set helium's fan mode";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = "${fansWeb}/bin/helium-fans-web ${toString webPort} /var/lib/helium-fans/mode /run/helium-fans/status.json";
      DynamicUser = true;
      StateDirectory = "helium-fans";
      Restart = "always";
    };
  };

  services.nginx.virtualHosts."fans.draxcloud.xyz" = {
    useACMEHost = "draxcloud.xyz";
    forceSSL = true;
    extraConfig = ''
      allow 10.97.80.0/24;
      allow 10.97.81.0/24;
      deny all;
    '';
    locations."/".proxyPass = "http://127.0.0.1:${toString webPort}";
  };
}
