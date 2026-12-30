{ self, pkgs, ... }:
{
  imports = [
    self.inputs.minegrub-theme.nixosModules.default
    ./hardware-configuration.nix
    ./nas.nix
    ./winapps.nix
  ];

  clan.core.deployment.requireExplicitUpdate = true;

  boot = {
    loader = {
      systemd-boot.enable = false;
      efi.canTouchEfiVariables = true;
      efi.efiSysMountPoint = "/boot";
      grub = {
        minegrub-theme = {
          enable = true;
          splash = "100% Flakes!";
          background = "background_options/1.8  - [Classic Minecraft].png";
          boot-options-count = 4;
        };
        enable = true;
        efiSupport = true;
        device = "nodev";
        configurationLimit = 25;
      };
    };
    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-x86_64-v3;
    # The SSD (PNY CS3030) doesn't come back from D3cold after s2idle: every
    # resume it hung ~30 s ("Device not ready; aborting reset, CSTS=0x3") and
    # apps froze on disk I/O. Don't let ACPI power it off during sleep.
    kernelParams = [ "nvme.noacpi=1" ];
  };

  nixpkgs.overlays = [ self.inputs.nix-cachyos-kernel.overlays.pinned ];

  nix.settings = {
    extra-substituters = [ "https://cache.lantian.pub/lantian" ];
    extra-trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
  };

  # Tailscale client. Log in once with `sudo tailscale up`.
  services.tailscale = {
    enable = true;
    # Loose reverse-path filtering, so hydrogen works as an exit node.
    useRoutingFeatures = "client";
    # Direct (unrelayed) connections.
    openFirewall = true;
    extraSetFlags = [
      # Keep DNS on AdGuard through private-dns.nix.
      "--accept-dns=false"
      # No subnet routes: Tailscale's routing table comes before the main one,
      # so hydrogen's 10.97.80.0/24 would take over the LAN at home too. Away
      # from home ZeroTier reaches the server (machines/hydrogen/zerotier-lan.nix).
      "--accept-routes=false"
    ];
  };
  # Not a privacy VPN: keep it out of NetworkManager (and the bar's VPN status).
  networking.networkmanager.unmanaged = [ "tailscale0" ];

  # Closing the lid locks the screen but keeps everything running (e.g. work
  # carries on in the bag). hypridle runs hyprlock on lock.
  services.logind.settings.Login = {
    HandleLidSwitch = "lock";
    HandleLidSwitchExternalPower = "lock";
    HandleLidSwitchDocked = "ignore";
  };
  # With the lid closed nobody sees the low-battery notification, so suspend
  # at 5% instead of dying at 0% (state stays in RAM; plug in and open to
  # carry on). No hibernate: the swapfile has no resume setup.
  services.upower = {
    enable = true;
    percentageLow = 15;
    percentageCritical = 8;
    percentageAction = 5;
    criticalPowerAction = "Suspend";
    # upower only allows Suspend as the critical action with this set.
    allowRiskyCriticalPowerAction = true;
  };

  # miniDSP control (volume, presets, PEQ/crossover, REW filter import) with
  # minidsp-rs: the official Device Console has no Linux build. The package
  # ships no udev rules; uaccess gives the logged-in user the device. It has to
  # sort before 73-seat-late.rules, so not services.udev.extraRules (99-local).
  environment.systemPackages = [ pkgs.minidsp ];
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/70-minidsp.rules" ''
      SUBSYSTEM=="usb", ATTR{idVendor}=="2752", TAG+="uaccess"
      SUBSYSTEM=="hidraw", ATTRS{idVendor}=="2752", TAG+="uaccess"
    '')
  ];

  services.displayManager.autoLogin = {
    enable = true;
    user = "deuterium";
  };
  systemd.services = {
    "getty@tty1".enable = false;
    "autovt@tty1".enable = false;
  };

  system.stateVersion = "26.11";
}
