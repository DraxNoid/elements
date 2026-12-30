# helium's BIOS only boots USB devices (QNAP always booted its USB DOM): the
# SSD is never offered, in any bay. So GRUB and the kernels (/boot) live on a
# USB stick in a rear port; Linux then finds the SSD with its own drivers.
#
# The stick was flashed as the clan installer; helium took over its boot
# partition (the installer's root partition is left unused). Not in disko.nix,
# so `clan machines install` doesn't wipe it.
#
# Replacing the stick: give the new one a 1M BIOS-boot partition (EF02) and a
# FAT32 ESP, mount it at /boot, put its ids below and run nixos-rebuild with
# --install-bootloader.
{
  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/98CC-8851";
    fsType = "vfat";
    options = [ "umask=0077" ];
  };

  # GRUB's boot code goes on the stick (and on the SSD, from disko.nix).
  boot.loader.grub.devices = [ "/dev/disk/by-id/usb-ASolid_USB_14241120-0:0" ];

  # The stick's ESP is 512 MB and each generation's kernel + initrd is ~45 MB.
  boot.loader.grub.configurationLimit = 5;
}
