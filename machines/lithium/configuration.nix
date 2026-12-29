# Lithium: the QNAP TVS-473 in the router closet (AMD RX-421BD, 11 GB,
# 10.97.80.2), formerly NAS3F26F7 running QTS. It runs hydrogen, the router,
# as a VM (hydrogen-vm.nix) and keeps the backups of helium (backups.nix).
# The QTS boot flash (the 512 MB USB DOM) is left alone.
{ pkgs, ... }:
{
  imports = [
    ./hydrogen-vm.nix
    ./backups.nix
  ];

  clan.core.deployment.requireExplicitUpdate = true;

  # facter.json (from `clan machines init-hardware-config` at install) sets
  # the rest of the hardware; this lets the config evaluate before that.
  nixpkgs.hostPlatform = "x86_64-linux";

  boot = {
    kernelPackages = pkgs.linuxPackages;
    supportedFilesystems = [ "zfs" ];
    loader.grub.configurationLimit = 10;
    kernelParams = [
      "console=tty0"
      "console=ttyS0,115200n8"
      # Hydrogen gets 4 GB; keep ZFS's cache from crowding it out.
      "zfs.zfs_arc_max=${toString (3 * 1024 * 1024 * 1024)}"
    ];
  };

  # The two cabled ports, named by MAC. Each becomes a bridge that hydrogen
  # plugs into: br-wan carries only hydrogen's WAN (lithium has no address
  # there, so the internet can't reach lithium), br-lan is the home network,
  # with lithium itself on 10.97.80.2.
  systemd.network = {
    links = {
      "10-wan" = {
        matchConfig.PermanentMACAddress = "24:5e:be:36:77:22";
        linkConfig.Name = "wan0";
      };
      "10-lan" = {
        matchConfig.PermanentMACAddress = "24:5e:be:36:77:23";
        linkConfig.Name = "lan0";
      };
    };
    netdevs = {
      "20-br-wan".netdevConfig = {
        Kind = "bridge";
        Name = "br-wan";
      };
      "20-br-lan".netdevConfig = {
        Kind = "bridge";
        Name = "br-lan";
      };
    };
    networks = {
      "30-wan0" = {
        matchConfig.Name = "wan0";
        networkConfig.Bridge = "br-wan";
        linkConfig.RequiredForOnline = "enslaved";
      };
      "30-lan0" = {
        matchConfig.Name = "lan0";
        networkConfig.Bridge = "br-lan";
        linkConfig.RequiredForOnline = "enslaved";
      };
      "40-br-wan" = {
        matchConfig.Name = "br-wan";
        networkConfig = {
          LinkLocalAddressing = "no";
          IPv6AcceptRA = false;
        };
        linkConfig.RequiredForOnline = "carrier";
      };
      "40-br-lan" = {
        matchConfig.Name = "br-lan";
        address = [ "10.97.80.2/24" ];
        gateway = [ "10.97.80.1" ];
        dns = [ "10.97.80.1" ];
        domains = [ "internal" ];
      };
    };
  };
  networking = {
    useNetworkd = true;
    useDHCP = false;
  };

  services.smartd = {
    enable = true;
    defaults.autodetected = "-a -o on -s (S/../.././02|L/../../7/04)";
  };
  environment.systemPackages = [ pkgs.smartmontools ];

  system.stateVersion = "26.11";
}
