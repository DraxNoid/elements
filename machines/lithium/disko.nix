# ---
# schema = "zfs-mirror"
# [placeholders]
# diskA = "/dev/disk/by-id/ata-ST2000VN000-1HJ164_W521GCRN"
# diskB = "/dev/disk/by-id/ata-ST2000VN000-1HJ164_W521GDQW"
# ---
# Lithium's two 2 TB drives as one ZFS mirror, "hdd": NixOS, hydrogen's VM
# disk and the backups of helium. Each drive has its own boot partition, so
# lithium still boots with either drive dead.
# More room later: two more drives as a second mirror (`zpool add hdd mirror
# <a> <b>`), no reinstall.
# CHANGING this configuration requires wiping and reinstalling the machine
{ lib, ... }:
let
  drive = name: id: esp: {
    inherit name;
    device = "/dev/disk/by-id/${id}";
    type = "disk";
    content = {
      type = "gpt";
      partitions = {
        boot = {
          size = "1M";
          type = "EF02"; # for grub MBR
          priority = 1;
        };
        ESP = {
          type = "EF00";
          size = "1G";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = esp;
            mountOptions = [
              "umask=0077"
              "nofail"
            ];
          };
        };
        zfs = {
          size = "100%";
          content = {
            type = "zfs";
            pool = "hdd";
          };
        };
      };
    };
  };
in
{
  boot.loader.grub = {
    enable = true;
    efiSupport = true;
    efiInstallAsRemovable = true;
    # GRUB on both drives' boot partitions.
    mirroredBoots = lib.mkForce [
      {
        devices = [ "nodev" ];
        path = "/boot";
      }
      {
        devices = [ "nodev" ];
        path = "/boot-fallback";
      }
    ];
  };

  disko.devices = {
    disk = {
      a = drive "lithium-a" "ata-ST2000VN000-1HJ164_W521GCRN" "/boot";
      b = drive "lithium-b" "ata-ST2000VN000-1HJ164_W521GDQW" "/boot-fallback";
    };

    zpool.hdd = {
      type = "zpool";
      mode = "mirror";
      options.ashift = "12";
      rootFsOptions = {
        compression = "zstd";
        atime = "off";
        xattr = "sa";
        acltype = "posixacl";
        mountpoint = "none";
        "com.sun:auto-snapshot" = "false";
      };
      datasets = {
        root = {
          type = "zfs_fs";
          mountpoint = "/";
          options.mountpoint = "legacy";
        };
        nix = {
          type = "zfs_fs";
          mountpoint = "/nix";
          options.mountpoint = "legacy";
        };
        var-lib = {
          type = "zfs_fs";
          mountpoint = "/var/lib";
          options.mountpoint = "legacy";
        };
        # Hydrogen's disk image (qcow2).
        vm = {
          type = "zfs_fs";
          mountpoint = "/var/lib/libvirt/images";
          options = {
            mountpoint = "legacy";
            recordsize = "64K";
          };
        };
        # Received from helium by syncoid (backups.nix); not mounted.
        backup = {
          type = "zfs_fs";
          options = {
            mountpoint = "none";
            canmount = "off";
          };
        };
        reserved = {
          type = "zfs_fs";
          options = {
            mountpoint = "none";
            reservation = "100G";
          };
        };
      };
    };
  };
}
