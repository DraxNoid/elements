{ self, pkgs, ... }:
{
  imports = [
    self.inputs.minegrub-theme.nixosModules.default
    ./hardware-configuration.nix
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
    kernelPackages = pkgs.linuxPackages_latest;
  };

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
