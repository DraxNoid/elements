{ self, pkgs, ... }:
{
  clan.core.deployment.requireExplicitUpdate = true;

  # Boot loader (GRUB, EFI) is set up in disko.nix.
  boot = {
    # CachyOS kernel, as on beryllium. The i5-4460 (Haswell) supports x86-64-v3.
    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-x86_64-v3;
    loader.grub.configurationLimit = 10;
  };

  nixpkgs.overlays = [ self.inputs.nix-cachyos-kernel.overlays.pinned ];

  nix.settings = {
    extra-substituters = [ "https://cache.lantian.pub/lantian" ];
    extra-trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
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
