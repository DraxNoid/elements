# Helium: the main home server, on the QNAP TS-877XU-RP (Ryzen 5 3600,
# 48 GB, 10.97.80.3), formerly NAS51FBE9 running QTS. NixOS and fast service
# state on the SSD (disko.nix), bulk data on the hard drives (hdd.nix).
# The QTS boot flash (the 4 GB USB DOM) is left alone, so QTS can still boot.
{ pkgs, ... }:
{
  imports = [
    ./boot-stick.nix
    ./hdd.nix
    ./network.nix
    ./torrents.nix
    ./media.nix
    ./apps.nix
    ./games.nix
    ./halid-site.nix
    ./backups.nix
    ./samba.nix
    ./lan-hosts.nix
    ./dashboard.nix
    ./fans.nix
  ];

  clan.core.deployment.requireExplicitUpdate = true;

  # facter.json (from `clan machines init-hardware-config` at install) sets
  # the rest of the hardware; this lets the config evaluate before that.
  nixpkgs.hostPlatform = "x86_64-linux";

  boot = {
    # The default (LTS) kernel, which ZFS always supports.
    kernelPackages = pkgs.linuxPackages;
    supportedFilesystems = [ "zfs" ];
    # QTS logs to the serial port too; keep a console there for the BIOS
    # and for rescue without a screen.
    kernelParams = [
      "console=tty0"
      "console=ttyS0,115200n8"
    ];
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
    cifs-utils # to fetch the torrents back from the Windows PC during the move
  ];

  system.stateVersion = "26.11";
}
