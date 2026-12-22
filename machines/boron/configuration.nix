{ pkgs, ... }:
{
  clan.core.deployment.requireExplicitUpdate = true;

  # Boot loader (GRUB, EFI) is set up in disko.nix.
  boot = {
    # Newest kernel for the latest amdgpu, HDR and controller drivers.
    kernelPackages = pkgs.linuxPackages_latest;
    loader.grub.configurationLimit = 10;
  };

  # The onboard analog output picks up electrical noise from inside the case,
  # so send sound over HDMI to the TV, which passes it on to the speakers.
  services.pipewire.wireplumber.extraConfig."51-hdmi-default" = {
    "monitor.alsa.rules" = [
      {
        matches = [ { "node.name" = "~alsa_output.pci-0000_01_00.1.*"; } ];
        actions.update-props = {
          "priority.session" = 2000;
          "priority.driver" = 2000;
        };
      }
    ];
  };

  system.stateVersion = "26.11";
}
