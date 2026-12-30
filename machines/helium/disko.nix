# ---
# schema = "zfs-single-disk"
# [placeholders]
# mainDisk = "/dev/disk/by-id/ata-Samsung_SSD_870_EVO_500GB_S6PYNM0T906637B"
# ---
# Helium's system disk: the 870 EVO as the ZFS pool "ssd", which holds NixOS
# and the services that need fast disk access (game servers, databases, app
# state). Single drive for now; `zpool attach ssd <old> <new>` turns it into a
# mirror later, with no reinstall.
#
# helium's BIOS only boots USB devices (QNAP always booted its USB DOM), so
# GRUB and the kernels (/boot) live on a USB stick in a rear port. Linux then
# finds the SSD with its own drivers. The SSD keeps its own BIOS-boot and ESP
# partitions (unused for now) so it can boot by itself once the BIOS can be
# told to, e.g. with a graphics card.
#
# Only the stick and the SSD are listed here: `clan machines install` wipes
# every disk in this file. The hard drives (pool "hdd") are set up by hand,
# see hdd.nix.
# CHANGING this configuration requires wiping and reinstalling the machine
{
  boot.loader.grub.efiSupport = true;
  boot.loader.grub.efiInstallAsRemovable = true;
  boot.loader.grub.enable = true;

  disko.devices = {
    disk.usbboot = {
      name = "usbboot-helium";
      device = "/dev/disk/by-id/usb-ASolid_USB_14241120-0:0";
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
            size = "2G";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [ "umask=0077" ];
            };
          };
        };
      };
    };

    disk.main = {
      name = "main-helium";
      device = "/dev/disk/by-id/ata-Samsung_SSD_870_EVO_500GB_S6PYNM0T906637B";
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
              # not mounted: /boot is on the USB stick (see above)
            };
          };
          zfs = {
            size = "100%";
            content = {
              type = "zfs";
              pool = "ssd";
            };
          };
        };
      };
    };

    zpool.ssd = {
      type = "zpool";
      options = {
        ashift = "12";
        autotrim = "on";
      };
      rootFsOptions = {
        compression = "zstd";
        atime = "off";
        xattr = "sa";
        acltype = "posixacl";
        mountpoint = "none";
        # Only datasets that opt in get snapshots (clan's zfs-auto-snapshot).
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
        # State of the NixOS services (databases, app settings), snapshotted.
        var-lib = {
          type = "zfs_fs";
          mountpoint = "/var/lib";
          options = {
            mountpoint = "legacy";
            "com.sun:auto-snapshot" = "true";
          };
        };
        # Service state that needs SSD speed: one child dataset per service
        # (ssd/srv/minecraft, ssd/srv/jellyfin, ...), added with the services.
        # Not legacy, so children mount at /srv/<name> on their own.
        srv = {
          type = "zfs_fs";
          mountpoint = "/srv";
          options."com.sun:auto-snapshot" = "true";
        };
        # Keep some space free: ZFS slows down when a pool is nearly full.
        reserved = {
          type = "zfs_fs";
          options = {
            mountpoint = "none";
            reservation = "25G";
          };
        };
      };
    };
  };
}
