{ pkgs, ... }:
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
    # Quad9: non-profit, no logging, blocks malware domains; queried over TLS.
    nameservers = [
      "9.9.9.9#dns.quad9.net"
      "149.112.112.112#dns.quad9.net"
      "2620:fe::fe#dns.quad9.net"
      "2620:fe::9#dns.quad9.net"
    ];
    firewall.allowedTCPPorts = [ 5353 ];
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSSEC = "true";
      DNSOverTLS = "true";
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
    ];
  };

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
