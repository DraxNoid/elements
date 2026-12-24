{ lib, pkgs, ... }:
{
  # Networking
  networking = {
    networkmanager = {
      enable = true;
      # A different MAC per network (stable on each, so captive portals still work).
      wifi.macAddress = "stable";
      wifi.scanRandMacAddress = true;
      ethernet.macAddress = "stable";
      # Don't hand DHCP-provided DNS (OPNsense, hotel Wi-Fi, ...) to resolved:
      # it would get the "internal" routing domain and a default route, so
      # queries would leak around dnsproxy in plaintext. Only 127.0.0.1:5335.
      dns = lib.mkForce "none";
    };
    # resolved hands everything to the local dnsproxy below.
    nameservers = [ "127.0.0.1:5335" ];
    firewall.allowedTCPPorts = [ 5353 ];
  };

  # Local forwarder: ask AdGuard Home on hydrogen (over the encrypted ZeroTier
  # tunnel) first; if it doesn't answer in time, ask Quad9 over DoH instead.
  # Decided per query, so ad blocking returns as soon as hydrogen is back.
  services.dnsproxy = {
    enable = true;
    settings = {
      listen-addrs = [ "127.0.0.1" ];
      listen-ports = [ 5335 ];
      upstream = [
        "[${lib.fileContents ../../vars/shared/zerotier-ip-hydrogen-zerotier/ip/value}]:53"
      ];
      fallback = [
        "https://dns.quad9.net/dns-query"
        "tls://dns.quad9.net"
      ];
      bootstrap = [
        "9.9.9.9:53"
        "149.112.112.112:53"
      ];
      timeout = "2s";
      # No cache here: answers cached during a fallback would keep bypassing
      # AdGuard after hydrogen is back. AdGuard and resolved cache anyway.
      cache = false;
    };
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      # Quad9 validates DNSSEC upstream; validating again here breaks on AdGuard's blocked answers.
      DNSSEC = "false";
      # Only talks to dnsproxy on localhost, which does the encrypting.
      DNSOverTLS = "false";
      Domains = [ "~." ];
      # Empty, so resolved never falls back to its built-in servers.
      FallbackDNS = [ ];
      LLMNR = "false";
    };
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

      # `burner`: a throwaway Mullvad Browser in a firejail sandbox. Its home is a
      # tmpfs, so it can't see your files and nothing it stores survives closing it.
      (writeShellApplication {
        name = "burner";
        text = ''
          exec /run/wrappers/bin/firejail \
            --private \
            --private-tmp \
            ${lib.getExe mullvad-browser} --new-instance "$@"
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
  };

  # Security
  security = {
    rtkit.enable = true;
    polkit.enable = true;
    pam.services.sddm.enableGnomeKeyring = true;
  };

  systemd.user.services.dbus.enable = true;

  # Programs
  programs.hyprland.enable = true;
  programs.nix-ld.enable = true;

  # Virtualization
  virtualisation.docker.enable = true;

  # Fonts
  fonts.fontDir.enable = true;
}
