# Helium: the main home server, on the QNAP TS-877XU-RP (Ryzen 5 3600,
# 48 GB, 10.97.80.3), formerly NAS51FBE9 running QTS. NixOS and fast service
# state on the SSD (disko.nix), bulk data on the hard drives (hdd.nix).
# The QTS boot flash (the 4 GB USB DOM) is left alone, so QTS can still boot.
{ pkgs, ... }:
{
  imports = [ ./hdd.nix ];

  clan.core.deployment.requireExplicitUpdate = true;

  # facter.json (from `clan machines init-hardware-config` at install) sets
  # the rest of the hardware; this lets the config evaluate before that.
  nixpkgs.hostPlatform = "x86_64-linux";

  boot = {
    # The default (LTS) kernel, which ZFS always supports.
    kernelPackages = pkgs.linuxPackages;
    supportedFilesystems = [ "zfs" ];
    loader.grub.configurationLimit = 10;
    # QTS logs to the serial port too; keep a console there for the BIOS
    # and for rescue without a screen.
    kernelParams = [
      "console=tty0"
      "console=ttyS0,115200n8"
    ];
  };

  # Fixed address, as under QTS (outside the router's DHCP range). The card
  # is named by MAC so slot order can't change it.
  systemd.network.links."10-lan" = {
    matchConfig.PermanentMACAddress = "24:5e:be:51:fb:ea";
    linkConfig.Name = "lan";
  };
  networking = {
    useNetworkd = true;
    useDHCP = false;
  };
  systemd.network.networks."10-lan" = {
    matchConfig.Name = "lan";
    address = [ "10.97.80.3/24" ];
    gateway = [ "10.97.80.1" ];
    dns = [ "10.97.80.1" ];
    domains = [ "internal" ];
  };

  # Disk health: warn on failing drives, test them regularly.
  services.smartd = {
    enable = true;
    defaults.autodetected = "-a -o on -s (S/../.././02|L/../../7/04)";
  };
  environment.systemPackages = with pkgs; [
    smartmontools
    mdadm # to read the old QTS RAID during the move
    lvm2
  ];

  system.stateVersion = "26.11";
}
