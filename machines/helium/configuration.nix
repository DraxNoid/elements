# helium: Lenovo laptop (desktop role, see modules/nixos/desktop.nix).
{ self, pkgs, ... }:
{
  imports = [
    self.inputs.minegrub-theme.nixosModules.default
    ./hardware-configuration.nix
  ];

  clan.core.deployment.requireExplicitUpdate = true;

  # Boot (GRUB with os-prober: this laptop dual-boots)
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
        useOSProber = true;
        configurationLimit = 25;
      };
    };
    kernelPackages = pkgs.linuxPackages_latest;
  };

  # Log straight into the desktop as deuterium.
  services.displayManager.autoLogin = {
    enable = true;
    user = "deuterium";
  };
  systemd.services = {
    "getty@tty1".enable = false;
    "autovt@tty1".enable = false;
  };

  # This laptop was first installed with NixOS 24.05.
  system.stateVersion = "24.05";
}
