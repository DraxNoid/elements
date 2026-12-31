{ self, pkgs, ... }:
# WinApps: Windows 11 runs hidden in a Docker container (dockur/windows) and
# its apps open as plain windows over RDP RemoteApp. For miniDSP Device
# Console, which has no Linux build.
#
# First run (once):
#   docker compose --file ~/.config/winapps/compose.yaml up -d
#   follow the install at http://127.0.0.1:8006 (takes a while), install
#   Device Console in Windows, then run `winapps-setup --user` to get a
#   launcher entry for it.
#
# Once the install is done, run `docker exec WinApps touch /storage/windows.boot`.
# dockur only writes that marker on a clean container stop; without it, a hard
# power-off (2026-12-30: the laptop died in suspend) makes the next start
# reinstall Windows over a fresh, empty disk.
let
  winapps = self.inputs.winapps.packages.${pkgs.stdenv.hostPlatform.system};
  user = "deuterium";
  home = "/home/${user}";
  # RDP only listens on 127.0.0.1, so this is not a real secret.
  rdpUser = "winapps";
  rdpPass = "winapps";

  compose = (pkgs.formats.yaml { }).generate "compose.yaml" {
    name = "winapps";
    volumes.data = { };
    services.windows = {
      image = "ghcr.io/dockur/windows:latest";
      container_name = "WinApps";
      environment = {
        VERSION = "11";
        RAM_SIZE = "4G";
        CPU_CORES = "4";
        DISK_SIZE = "64G";
        USERNAME = rdpUser;
        PASSWORD = rdpPass;
        HOME = home;
        # USB devices for Windows; QEMU also attaches them when plugged in
        # later. Linux can't use them while Windows runs.
        ARGUMENTS = builtins.concatStringsSep " " [
          # Any miniDSP: a missing product id matches every product.
          "-device usb-host,vendorid=0x2752"
          # The USB Ethernet adapter (ASIX AX88179B) for PRO DJ LINK: Windows
          # drives it itself, so the CDJs' discovery broadcasts reach
          # rekordbox without any Docker networking in between.
          "-device usb-host,vendorid=0x0b95,productid=0x1790"
        ];
      };
      ports = [
        "127.0.0.1:8006:8006" # VNC web console, for the install
        "127.0.0.1:3389:3389/tcp"
        "127.0.0.1:3389:3389/udp"
      ];
      cap_add = [
        "NET_ADMIN"
        "NET_RAW"
      ];
      stop_grace_period = "120s";
      restart = "on-failure";
      volumes = [
        "data:/storage" # C:
        "${home}:/shared" # \\host.lan\Data
        # Applies WinApps' registry tweaks (RemoteApp etc.) after the install.
        "${self.inputs.winapps}/oem:/oem:ro"
        # Bind /dev/bus/usb instead of listing it under devices, so a device
        # plugged in after start shows up too (189 = USB device major).
        "/dev/bus/usb:/dev/bus/usb"
      ];
      device_cgroup_rules = [ "c 189:* rmw" ];
      devices = [
        "/dev/kvm"
        "/dev/net/tun"
      ];
    };
  };

  # QEMU's vendorid match only takes a miniDSP that is there when Windows
  # starts: the container has no udev, so libusb never sees a later plug-in,
  # and a replug gets a new device number. This hands the miniDSP to the
  # running Windows by device node through the QEMU monitor, replacing a stale
  # entry from an earlier plug-in. Linux loses it (audio, HID) meanwhile.
  # Runs on every plug-in (udev) and on each Device Console launch.
  minidspToWindows = pkgs.writeShellScriptBin "minidsp-to-windows" ''
    docker=${pkgs.docker}/bin/docker
    [ "$($docker inspect -f '{{.State.Running}} {{.State.Paused}}' WinApps 2>/dev/null)" = "true false" ] || exit 0
    for dev in /sys/bus/usb/devices/*; do
      [ "$(cat "$dev/idVendor" 2>/dev/null)" = 2752 ] || continue
      node=$(printf '/dev/bus/usb/%03d/%03d' "$(cat "$dev/busnum")" "$(cat "$dev/devnum")")
      exec $docker exec WinApps sh -c '
        mon() { (echo "$1"; sleep 2) | nc -U -q2 /run/shm/monitor.sock; }
        # Attached: listed with a real address, not the empty "Device 0.0".
        mon "info usb" | grep "Product miniDSP" | grep -qv "Device 0\.0" && exit
        mon "device_del minidsp" >/dev/null
        sleep 1
        mon "device_add usb-host,id=minidsp,hostdevice='"$node"'" >/dev/null
      '
    done
  '';
in
{
  environment.systemPackages = [
    winapps.winapps
    winapps.winapps-launcher
    minidspToWindows
  ];

  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="2752", TAG+="systemd", ENV{SYSTEMD_WANTS}+="minidsp-to-windows.service"
  '';
  systemd.services.minidsp-to-windows = {
    description = "Hand a plugged-in miniDSP to the WinApps Windows VM";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${minidspToWindows}/bin/minidsp-to-windows";
    };
  };

  # Freeze Windows while the laptop sleeps. 2026-12-30 the first suspend with
  # it running never woke up (the power button had to be held); every suspend
  # without it resumed fine. Pausing is instant, unlike a 2-minute clean stop.
  # The marker leaves a pause by WinApps' own AUTOPAUSE alone on resume.
  powerManagement = {
    powerDownCommands = ''
      if [ "$(${pkgs.docker}/bin/docker inspect -f '{{.State.Running}} {{.State.Paused}}' WinApps 2>/dev/null)" = "true false" ]; then
        ${pkgs.docker}/bin/docker pause WinApps && touch /run/winapps-paused-for-sleep
      fi
    '';
    resumeCommands = ''
      if [ -e /run/winapps-paused-for-sleep ]; then
        rm -f /run/winapps-paused-for-sleep
        ${pkgs.docker}/bin/docker unpause WinApps || true
      fi
    '';
  };

  nix.settings = {
    extra-substituters = [ "https://winapps.cachix.org/" ];
    extra-trusted-public-keys = [ "winapps.cachix.org-1:HI82jWrXZsQRar/PChgIx1unmuEsiQMQq+zt05CD36g=" ];
  };

  # Launchers for the Windows apps. `winapps-setup` doesn't find them: both
  # install for the Windows user only. Paths from `dir /s /b` in Windows.
  home-manager.users.${user} = {
    home.packages = [
      (pkgs.writeShellScriptBin "minidsp-console" ''
        # Windows may only now be starting or unpausing: hand it the miniDSP
        # once it runs. See minidsp-to-windows.
        (
          for _ in $(seq 60); do
            [ "$(${pkgs.docker}/bin/docker inspect -f '{{.State.Running}} {{.State.Paused}}' WinApps 2>/dev/null)" = "true false" ] && break
            sleep 2
          done
          ${minidspToWindows}/bin/minidsp-to-windows
        ) >/dev/null 2>&1 &
        exec ${winapps.winapps}/bin/winapps manual 'C:\Users\${rdpUser}\AppData\Local\Programs\minidsp-device-console\MiniDSP Device Console.exe' "$@"
      '')
      # rekordbox installs every version into its own folder: update the
      # path after a rekordbox update.
      (pkgs.writeShellScriptBin "rekordbox" ''
        exec ${winapps.winapps}/bin/winapps manual 'C:\Program Files\rekordbox\rekordbox 7.3.0\rekordbox.exe' "$@"
      '')
    ];
    xdg.desktopEntries = {
      minidsp-console = {
        name = "miniDSP Device Console";
        comment = "miniDSP setup and EQ (Windows, via WinApps)";
        exec = "minidsp-console";
        icon = "audio-card";
        categories = [
          "AudioVideo"
          "Audio"
        ];
      };
      rekordbox = {
        name = "rekordbox";
        comment = "DJ library and PRO DJ LINK (Windows, via WinApps)";
        exec = "rekordbox";
        icon = "multimedia-audio-player";
        categories = [
          "AudioVideo"
          "Audio"
        ];
      };
    };

    xdg.configFile = {
      "winapps/compose.yaml".source = compose;
      "winapps/winapps.conf".text = ''
        RDP_USER="${rdpUser}"
        RDP_PASS="${rdpPass}"
        RDP_DOMAIN=""
        RDP_IP="127.0.0.1"
        RDP_PORT="3389"
        WAFLAVOR="docker"
        RDP_SCALE="100"
        RDP_DESKTOP_SCALE="inherit"
        REMOVABLE_MEDIA="/run/media"
        RDP_FLAGS="/cert:tofu /sound /microphone +home-drive"
        DEBUG="true"
        # Pause Windows after 5 idle minutes; it resumes on the next launch.
        AUTOPAUSE="on"
        AUTOPAUSE_TIME="300"
        FREERDP_COMMAND=""
        BOOT_TIMEOUT="120"
        HIDEF="on"
      '';
    };
  };
}
