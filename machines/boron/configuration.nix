{ lib, pkgs, ... }:
{
  clan.core.deployment.requireExplicitUpdate = true;

  # Overridden by facter.json once the hardware has been scanned.
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  boot = {
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
    # Newest kernel for the latest GPU, HDR and controller drivers.
    kernelPackages = pkgs.linuxPackages_latest;
  };

  system.stateVersion = "26.11";
}
