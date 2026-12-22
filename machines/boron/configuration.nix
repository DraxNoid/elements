{ pkgs, ... }:
{
  clan.core.deployment.requireExplicitUpdate = true;

  # Boot loader (GRUB, EFI) is set up in disko.nix.
  boot = {
    # Newest kernel for the latest amdgpu, HDR and controller drivers.
    kernelPackages = pkgs.linuxPackages_latest;
    loader.grub.configurationLimit = 10;
  };

  system.stateVersion = "26.11";
}
