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
  imports = map (m: "${inputs.jovian}/modules/${m}") [
    "decky-loader.nix"
    "devices"
    "jovian"
    "hardware"
    "steam"
    "steamos"
  ];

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
  # "Switch to Desktop" in Steam drops into GNOME, which has an HDR toggle and
  # a couch-friendly UI with an on-screen keyboard.
  jovian.steam = {
    enable = true;
    autoStart = true;
    user = "deuterium";
    desktopSession = "gnome";
  };

  services.desktopManager.gnome.enable = true;

  # GNOME restarts the user D-Bus when its session ends. steamos-manager keeps
  # running without a bus, and the way back to gaming mode then hangs on jobs
  # waiting for it. Restart it together with D-Bus.
  systemd.user.services.steamos-manager.unitConfig.PartOf = [ "dbus.service" ];

  # GNOME leaves window decorations to the app, and Qt's own fallback looks
  # out of place. Give Qt apps (jellyfin-desktop) GNOME-style title bars.
  environment.profileRelativeSessionVariables.QT_PLUGIN_PATH = [ "/lib/qt-6/plugins" ];
  environment.sessionVariables.QT_WAYLAND_DECORATION = "adwaita";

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
    qadwaitadecorations-qt6
    vim
    git
  ];
}
