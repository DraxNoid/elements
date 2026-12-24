{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  jovianOverlay = import "${inputs.jovian}/overlay.nix";
in
{
  # Jovian only supports nixos-unstable and its top-level module asserts that.
  # Import its modules without that check, and build its packages from
  # nixpkgs-unstable while the rest of the system stays on the stable release.
  imports =
    map (m: "${inputs.jovian}/modules/${m}") [
      "decky-loader.nix"
      "devices"
      "jovian"
      "hardware"
      "steam"
      "steamos"
    ]
    # Ad blocking through AdGuard on hydrogen, like the other clan machines.
    ++ [ ./private-dns.nix ];

  nixpkgs.overlays = lib.mkAfter [
    (final: prev: {
      jovianPackages = (final.unstable.extend jovianOverlay).jovianPackages // {
        # The WSI layer is loaded into every Vulkan program, so it has to be
        # built against the system's own glibc and Mesa.
        inherit (prev.jovianPackages) gamescope-wsi;
      };
    })
  ];

  # Boot straight into Steam Big Picture (gamescope, HDR capable).
  # "Switch to Desktop" in Steam drops into Hyprland; leaving Hyprland returns
  # to Steam.
  jovian.steam = {
    enable = true;
    autoStart = true;
    user = "deuterium";
    desktopSession = "hyprland";
  };

  programs.hyprland.enable = true;
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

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

  # Bluetooth dongles (boron's CSR8510 clone in particular) often fail to wake
  # from USB autosuspend, which drops connected mice and controllers.
  boot.kernelParams = [ "btusb.enable_autosuspend=n" ];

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
    firefox
    lxqt.lxqt-policykit
    vim
    git
  ];
}
