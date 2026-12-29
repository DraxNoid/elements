# Network boot (PXE) for the LAN, from the router: pick "Network boot" in a
# machine's boot menu and get a menu with
#   - the clan installer (machines/installer, built as a netboot image), so a
#     new machine can be installed without a USB stick
#   - netboot.xyz, for any other OS or tool
#   - boot from the local disk
# dnsmasq hands out iPXE over TFTP; iPXE then loads the menu, kernel and
# initrd over HTTP from nginx (much faster than TFTP for the ~1 GB initrd).
# Replaces the netboot.xyz container on the old QNAP (10.97.80.7).
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.elements.router;
  lanAddress = lib.head (lib.splitString "/" cfg.lan.address);
  port = 8070;
  url = "http://${lanAddress}:${toString port}";

  installer = inputs.self.nixosConfigurations.installer.extendModules {
    modules = [ "${inputs.nixpkgs}/nixos/modules/installer/netboot/netboot.nix" ];
  };
  build = installer.config.system.build;

  menu = pkgs.writeText "boot.ipxe" ''
    #!ipxe
    menu elements: network boot
    item installer   Clan installer (NixOS ${installer.config.system.nixos.release})
    item netbootxyz  netboot.xyz (other systems and tools)
    item local       Boot from the local disk
    choose --default installer --timeout 15000 target && goto ''${target} || goto local

    :installer
    kernel ${url}/bzImage init=${build.toplevel}/init initrd=initrd ${toString installer.config.boot.kernelParams}
    initrd ${url}/initrd
    boot

    :netbootxyz
    iseq ''${platform} efi && chain --autofree ${url}/netboot.xyz.efi || chain --autofree https://boot.netboot.xyz

    :local
    exit
  '';

  root = pkgs.linkFarm "netboot" [
    {
      name = "boot.ipxe";
      path = menu;
    }
    {
      name = "bzImage";
      path = "${build.kernel}/${installer.config.system.boot.loader.kernelFile}";
    }
    {
      name = "initrd";
      path = "${build.netbootRamdisk}/initrd";
    }
    {
      name = "ipxe.efi";
      path = "${pkgs.ipxe}/ipxe.efi";
    }
    {
      name = "undionly.kpxe";
      path = "${pkgs.ipxe}/undionly.kpxe";
    }
    {
      name = "netboot.xyz.efi";
      path = pkgs.netbootxyz-efi;
    }
  ];
in
{
  services.dnsmasq.settings = {
    enable-tftp = true;
    tftp-root = "${root}";
    # Firmware asks for iPXE (UEFI or BIOS build); iPXE, once running, says
    # so in its user class and gets the menu instead.
    dhcp-match = [
      "set:efi64,option:client-arch,7"
      "set:efi64,option:client-arch,9"
    ];
    dhcp-userclass = "set:ipxe,iPXE";
    dhcp-boot = [
      "tag:!ipxe,tag:efi64,ipxe.efi"
      "tag:!ipxe,tag:!efi64,undionly.kpxe"
      "tag:ipxe,${url}/boot.ipxe"
    ];
  };

  # The LAN is trusted on the router (router.nix), so TFTP and this port are
  # open to it and to nothing else.
  services.nginx = {
    enable = true;
    virtualHosts.netboot = {
      listen = [
        {
          addr = lanAddress;
          inherit port;
        }
      ];
      inherit root;
    };
  };
}
