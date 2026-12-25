{ lib, pkgs, ... }:
{
  imports = [ ./private-dns.nix ];

  # Networking
  networking = {
    networkmanager = {
      enable = true;
      # A different MAC per network (stable on each, so captive portals still work).
      wifi.macAddress = "stable";
      wifi.scanRandMacAddress = true;
      ethernet.macAddress = "stable";
    };
    firewall.allowedTCPPorts = [ 5353 ];
  };

  # Hardware
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings.General = {
      Experimental = true;
    };
  };

  # Environment
  environment = {
    sessionVariables.NIXOS_OZONE_WL = "1";
    systemPackages = with pkgs; [
      vim
      git
      lxqt.lxqt-policykit
      gvfs
      samba
      xdg-desktop-portal
      xdg-desktop-portal-gtk

      # Proton VPN (official app). It keeps your login in the keyring below.
      protonvpn-gui

      # `burner`: a throwaway Mullvad Browser in a firejail sandbox. Its home is a
      # tmpfs, so it can't see your files and nothing it stores survives closing it.
      # Unless a VPN is already up, it first brings up the "proton" WireGuard
      # connection (a Proton config imported into NetworkManager once, kept out
      # of the repo) and takes it down again on exit if it started it. Without
      # that connection it refuses to start, unless run as `burner --no-vpn`.
      (writeShellApplication {
        name = "burner";
        runtimeInputs = [
          networkmanager
          libnotify
        ];
        text = ''
          vpn=proton
          started=""
          fail() {
            echo "burner: $1" >&2
            notify-send -u critical "burner" "$1" || true
            exit 1
          }

          if [ "''${1:-}" = "--no-vpn" ]; then
            shift
          elif nmcli -t -f TYPE connection show --active | grep -qxE "wireguard|vpn"; then
            : # a VPN is already up (this one, or the Proton app's)
          elif nmcli -t -f NAME connection show | grep -qx "$vpn"; then
            nmcli connection up id "$vpn" >/dev/null || fail "couldn't connect to Proton VPN"
            started=1
          else
            fail "no \"$vpn\" VPN connection; import a Proton WireGuard config, or run burner --no-vpn"
          fi

          status=0
          /run/wrappers/bin/firejail \
            --private \
            --private-tmp \
            ${
              lib.getExe (
                mullvad-browser.override {
                  # Its profile is new every time, so it would show the
                  # "display language set to English" bar on every start.
                  # Letterboxing (page area rounded to 200x100 steps against
                  # fingerprinting) stays on; the page just sits at the top
                  # with a plain margin instead of centred in a gradient.
                  extraPrefs = ''
                    pref("intl.language_notification.shown", true);
                    pref("privacy.resistFingerprinting.letterboxing.vcenter", false);
                    pref("privacy.resistFingerprinting.letterboxing.gradient", false);
                  '';
                }
              )
            } --new-instance "$@" || status=$?

          if [ -n "$started" ]; then
            nmcli connection down id "$vpn" >/dev/null || true
          fi
          exit "$status"
        '';
      })
    ];
  };

  programs.firejail.enable = true;

  # Services
  services = {
    blueman.enable = true;

    displayManager.sddm = {
      enable = true;
      wayland.enable = true;
    };

    xserver = {
      xkb.layout = "us";
      xkb.variant = "";
    };

    printing.enable = true;

    pulseaudio.enable = false;

    pipewire = {
      enable = true;
      alsa = {
        enable = true;
        support32Bit = true;
      };
      pulse.enable = true;
    };

    dbus.enable = true;
    gvfs.enable = true;

    # Secret Service keyring for apps that store logins (Proton VPN, gvfs
    # mount passwords). With autologin it asks for a keyring password once.
    gnome.gnome-keyring.enable = true;
  };

  # Security
  security = {
    rtkit.enable = true;
    polkit.enable = true;
    pam.services.sddm.enableGnomeKeyring = true;
  };

  systemd.user.services.dbus.enable = true;

  # Stop the kernel from acting on the airplane key itself: it soft-blocked
  # every radio behind NetworkManager's back, and Wi-Fi didn't come back. The
  # key goes to Hyprland instead (airplane-mode in the hyprland module). The
  # kernel ignores the key for as long as /dev/rfkill is held open with the
  # NOINPUT ioctl, which is what this service does.
  systemd.services.rfkill-noinput = {
    description = "Leave the airplane key to the desktop";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.python3}/bin/python3 -c 'import fcntl, os, signal; fd = os.open(\"/dev/rfkill\", os.O_RDWR); fcntl.ioctl(fd, 0x5201); signal.pause()'";
      Restart = "always";
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateNetwork = true;
      NoNewPrivileges = true;
    };
  };

  # Programs
  programs.hyprland.enable = true;
  # hyprlock comes from home-manager, which can't add a PAM service; without
  # one hyprlock falls back to su's, which rejects the right password.
  security.pam.services.hyprlock = { };
  programs.nix-ld.enable = true;

  # File pickers ("Open file", "Save as") open yazi in a terminal instead of
  # the GTK dialog. Which terminal and wrapper is set in the yazi home module.
  xdg.portal = {
    extraPortals = [ pkgs.xdg-desktop-portal-termfilechooser ];
    config.hyprland = {
      default = [
        "hyprland"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = "termfilechooser";
    };
  };

  # Virtualization
  virtualisation.docker.enable = true;

  # Fonts
  fonts.fontDir.enable = true;
}
