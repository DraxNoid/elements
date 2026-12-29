# Helium's hard drives: the ZFS pool "hdd" (media, torrents, photos,
# documents). Not in disko.nix, because `clan machines install` would wipe
# these drives, and during the move from QTS they still hold the data.
#
# Drives (by-id, as on 29 Dec 2026):
#   ata-ST4000NE0025-2EW107_ZC17AEW5   \
#   ata-ST4000NE0025-2EW107_ZC17AF21    |  the old QTS RAID 5 (md1 -> vg1/lv1,
#   ata-ST4000NE0025-2EW107_ZC17A36R    |  ext4), wiped once its data is copied
#   ata-WDC_WD4003FFBX-68MU3N0_VBGJNL5F /
#   + one spare 4 TB drive (temporary copy, then the 5th raidz2 member)
#
# Target: raidz2 over all five (about 12 TB usable, any two may fail):
#   zpool create -o ashift=12 \
#     -O compression=zstd -O atime=off -O xattr=sa -O acltype=posixacl \
#     -O mountpoint=none -O com.sun:auto-snapshot=false \
#     hdd raidz2 <four old drives>
#   zpool attach hdd raidz2-0 <spare>    # raidz expansion, OpenZFS 2.3+
#
# Datasets (snapshots only where the data can't be downloaded again):
#   hdd/media      mountpoint=/data/media      recordsize=1M
#   hdd/torrents   mountpoint=/data/torrents   recordsize=1M
#   hdd/photos     mountpoint=/data/photos     com.sun:auto-snapshot=true
#   hdd/documents  mountpoint=/data/documents  com.sun:auto-snapshot=true
#   hdd/backup     mountpoint=/data/backup     com.sun:auto-snapshot=true
{ lib, ... }:
let
  # Flip to true once the pool exists, so boot imports it.
  poolExists = false;
in
{
  boot.zfs.extraPools = lib.mkIf poolExists [ "hdd" ];
}
