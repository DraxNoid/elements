# Helium's hard drives: the ZFS pool "hdd" (media, torrents, photos,
# documents). Not in disko.nix, because `clan machines install` would wipe
# these drives, and during the move from QTS they still hold the data.
#
# Drives (by-id, as on 29 Dec 2026):
#   ata-ST4000NE0025-2EW107_ZC17AEW5   \
#   ata-ST4000NE0025-2EW107_ZC17AF21    |  the old QTS RAID 5 (md1 -> vg1/lv1,
#   ata-ST4000NE0025-2EW107_ZC17A36R    |  ext4), wiped once its data is copied
#   ata-WDC_WD4003FFBX-68MU3N0_VBGJNL5F /
#
# Created 31 Dec 2026 as raidz2 over these four (6.9 TiB usable, any two may
# fail); a spare 4 TB drive can join later with raidz expansion:
#   zpool create -o ashift=12 \
#     -O compression=zstd -O atime=off -O xattr=sa -O acltype=posixacl \
#     -O mountpoint=none -O com.sun:auto-snapshot=false \
#     hdd raidz2 <the four drives above>
#   zpool attach hdd raidz2-0 <new drive>    # raidz expansion, OpenZFS 2.3+
#
# Layout (snapshots only where the data can't be downloaded again):
#   /data                  hdd/data            recordsize=1M, no snapshots
#     media/{shows,anime,movies,music}         Jellyfin, Sonarr, Radarr, ...
#     torrents/{complete,incomplete}           qBittorrent
#   /data/photos           hdd/data/photos     recordsize=128K, snapshots
#   /data/documents        hdd/data/documents  recordsize=128K, snapshots
#   /data/backup           hdd/data/backup     recordsize=128K, snapshots
#
# media/ and torrents/ are plain folders in ONE dataset on purpose: hardlinks
# can't cross datasets, and the *arr apps hardlink finished torrents into the
# library, so a file is stored once and keeps seeding.
#
#   zfs create -o mountpoint=/data -o recordsize=1M hdd/data
#   zfs create -o recordsize=128K -o com.sun:auto-snapshot=true hdd/data/photos
#   (same for documents and backup)
#
# The 19 seedpool torrents come back from the Windows PC into
# /data/torrents/complete, with their save paths rewritten; the public ones
# were dropped.
{ lib, ... }:
let
  # Flip to true once the pool exists, so boot imports it.
  poolExists = true;
in
{
  boot.zfs.extraPools = lib.mkIf poolExists [ "hdd" ];
}
