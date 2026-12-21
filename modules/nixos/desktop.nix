# Shared configuration for desktop and laptop machines.
# Applied to every machine tagged "desktop" through the `desktop` importer instance in clan.nix.
{ pkgs, ... }:
{
  # Networking
  networking = {
    networkmanager.enable = true;
    nameservers = [
      "1.1.1.1#one.one.one.one"
      "1.0.0.1#one.one.one.one"
    ];
    firewall.allowedTCPPorts = [ 5353 ];
  };

  # Encrypted, validated DNS to Cloudflare (the `#one.one.one.one` names above are the TLS server names).
  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSSEC = "true";
      DNSOverTLS = "true";
      Domains = [ "~." ];
      FallbackDNS = [
        "1.1.1.1#one.one.one.one"
        "1.0.0.1#one.one.one.one"
      ];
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
  # Run prebuilt dynamically linked binaries, e.g. language servers installed by Neovim's Mason.
  programs.nix-ld.enable = true;

  # Virtualization
  virtualisation.docker.enable = true;

  # Fonts
  fonts.fontDir.enable = true;
}
