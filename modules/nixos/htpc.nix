{ inputs, pkgs, ... }:
{
  imports = [ inputs.jovian.nixosModules.default ];

  # Boot straight into Steam Big Picture (gamescope, HDR capable).
  # "Switch to Desktop" in Steam drops into GNOME, which has an HDR toggle and
  # a couch-friendly UI with an on-screen keyboard.
  jovian.steam = {
    enable = true;
    autoStart = true;
    user = "deuterium";
    desktopSession = "gnome";
  };

  services.desktopManager.gnome.enable = true;

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
  };

  # Networking
  networking.networkmanager.enable = true;

  # Hardware
  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
    };
    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
    # Xbox wireless controllers over Bluetooth.
    xpadneo.enable = true;
  };

  # Audio
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa = {
      enable = true;
      support32Bit = true;
    };
    pulse.enable = true;
  };

  environment.systemPackages = with pkgs; [
    jellyfin-desktop
    firefox
    vim
    git
  ];
}
