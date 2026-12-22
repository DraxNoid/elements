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
    };
    # All DNS goes to AdGuard Home on hydrogen over ZeroTier (encrypted tunnel);
    # hydrogen forwards to Quad9 over DoH/DoT.
    nameservers = [
      (lib.fileContents ../../vars/shared/zerotier-ip-hydrogen-zerotier/ip/value)
    ];
    firewall.allowedTCPPorts = [ 5353 ];
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      # Quad9 validates DNSSEC upstream; validating again here breaks on AdGuard's blocked answers.
      DNSSEC = "false";
      # The ZeroTier hop is already encrypted, and AdGuard has no TLS certificate.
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
