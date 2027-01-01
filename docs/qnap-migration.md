# Moving the QNAPs from QTS to NixOS

helium = 10.97.80.3 (TS-877XU-RP, main server), lithium = 10.97.80.2
(TVS-473, router closet, runs hydrogen). Configs: `machines/helium`,
`machines/lithium`. Tick boxes as you go.

The QTS boot flash (USB DOM) is never touched: QTS can boot again until its
data drives are wiped.

## 0. Preparation (both still on QTS)

- [ ] **seedpool torrents to the Windows PC**: only the 19 from seedpool
      (279 GB; seedpool counts downloads, so these must not be downloaded
      again). The 139 public ones (594 GB) aren't kept: after the move they
      are removed from qBittorrent, and the *arr apps fetch what is still
      wanted. Run the PowerShell script (robocopy per torrent, into
      `D:\torrents`) with qBittorrent still seeding; Failed = 0 everywhere.
- [ ] **Secrets** at hand for `clan vars generate helium` (asked once, stored
      encrypted in `vars/`):
  - Cloudflare API token with DNS edit on draxcloud.xyz (Traefik used one)
  - Proton VPN WireGuard config with NAT-PMP on (account.protonvpn.com,
    Amsterdam)
  - Soulseek username and password, and a password for slskd's web UI
  - CurseForge API key (the Minecraft stacks' `CF_API_KEY`)
  - Cloudflare Tunnel token for gethalid.com (halid-site stack, `TUNNEL_TOKEN`)
  - a password for Joplin's WebDAV
- [x] **Hardware test on helium** (30 Dec): all 4 ports, all 6 disks, 46 GB,
      SMART fine on all drives (no reallocated/pending sectors; WD 39k h,
      Seagates 9-20k h). No fan sensors (QNAP EC, needs `qnap8528`); the EC
      keeps running the fans. `facter.json` committed.
- [ ] **UniFi backup**: UniFi web UI → Settings → System → Backup → download.
- [ ] **Immich database dump**:
      `docker exec immich_postgres pg_dump -U postgres -Fc immich > /share/Container/immich/immich.dump`
- [ ] **SSD contents to the HDD RAID** (the install wipes the SSD), into
      `/share/CACHEDEV1_DATA/ssd-move/`: `minecraft-servers`, the newer
      `jellyfin08122025`, `core_keeper`. (`openwebui` goes.)

## 1. Install NixOS on helium

- [ ] Stop all containers in Container Station (databases consistent, files
      no longer change).
- [ ] **seedpool torrents, top-up**: run the script from step 0 once more
      (copies only what changed; Failed = 0). After this the QTS share is gone.
- [ ] `clan vars generate helium` (the secrets above).
- [ ] **kexec into the installer by hand** (nixos-anywhere's own kexec fails on
      QTS: its `setsid` has no `--wait`, and `/root` is a 400 MB RAM disk).
      The installer is unpacked in `/share/CACHEDEV1_DATA/.kexec/kexec`, with
      `run-load` = its `run` script without the final switch. As admin on QTS:
      stop all containers, `sh run-load`, then in ONE command:
      `cp kexec /tmp/kexec-bin; sync; fsfreeze -f /share/CACHEDEV1_DATA;
      sleep 3; cat /sys/block/md1/md/array_state` (must say clean), then
      `/tmp/kexec-bin -e; fsfreeze -u /share/CACHEDEV1_DATA` (the unfreeze only
      runs if the switch fails). Never run the switch in the background: a
      frozen QTS hangs every login, and only the power button helps.
      The installer gets a DHCP address (10.97.80.126 last time; see the
      router's dnsmasq log), not .3.
- [ ] `clan machines install helium --target-host root@<installer-ip>`: only
      the 870 EVO is formatted (disko.nix). helium boots BIOS-style, not UEFI.
- [ ] Back in QTS after a test or failure: containers with `unless-stopped`
      stay off after a manual stop; start them with `docker start`.
- [x] Installed 30 Dec (SSD formatted, GRUB on the SSD), but **the BIOS does not boot
      it**: with the DOM in it boots QTS, which now shows the Smart Installation
      wizard (never click Start: it initializes the disks), even with the SSD out.
      With the DOM out nothing appears on the network, and a USB stick with the
      installer did not boot either. **Bay 1 is bottom-left** (bottom row 1-4,
      top row 5-8); the SSD sat in bay 5 (top-left). Next try: DOM out, SSD
      swapped into bay 1, installer stick in a rear port, power on.
- [x] **Solved 30 Dec: the BIOS only boots USB devices**, never the SSD (any
      bay). The installer stick (same GRUB layout as the SSD) booted. helium now
      boots from that stick in a rear port: GRUB + kernels on its 512 MB ESP
      (boot-stick.nix, 5 generations), everything else on the SSD. The stick
      must stay in. kexec from the stick's NixOS hangs on this machine (tried
      the 25.11 and unstable images), so the install ran from the stick itself:
      `--phases disko`, mount the stick ESP at /mnt/boot, `--phases install`.
      The DOM is out, untouched, in a drawer (QTS recovery: QNAP x86 recovery
      guide, dom.img via dd from the installer). Later: a nano stick or an
      internal USB-header adapter in place of the rear stick.
- [x] First boot fixes: Seerr state in /var/lib/seerr, slskd folders, VPN
      peer (wg-quick strip), Cloudflare token from Portainer stack 31, ACME
      via 1.1.1.1. Deploy with `--target-host root@10.97.80.3` until ZeroTier
      is set up. qBittorrent port forwarding needs the restored qBittorrent
      profile (localhost auth bypass).
- [x] Samba share `\\10.97.80.3\data` for protium (samba.nix). Notifications: skipped for now.
- [x] Mount the old QTS RAID read-only (done 30 Dec; add `blockdev --setro /dev/vg1/lv1` and mount with `ro,noload` so the journal is not replayed; after a reboot run it again):
      ```
      mdadm --assemble --readonly /dev/md1 /dev/disk/by-id/ata-ST4000NE0025-2EW107_ZC17AEW5-part3 \
        /dev/disk/by-id/ata-ST4000NE0025-2EW107_ZC17AF21-part3 \
        /dev/disk/by-id/ata-ST4000NE0025-2EW107_ZC17A36R-part3 \
        /dev/disk/by-id/ata-WDC_WD4003FFBX-68MU3N0_VBGJNL5F-part3
      vgchange -ay vg1
      mkdir -p /mnt/qts && mount -o ro /dev/vg1/lv1 /mnt/qts
      ```
- [x] **Game servers** to the SSD: `ssd-move/minecraft-servers/<name>` and
      `Container/MinecraftServers/<name>` → `/srv/minecraft/<name>` (names as
      in games.nix), `modpacks` → `/srv/minecraft/modpacks`, `core_keeper` →
      `/srv/core-keeper`.
- [x] **App state** (stop the service first, copy, fix ownership, start):
  - `Container/sonarr`, `radarr`, `lidarr` → `/srv/<app>`
  - `ssd-move/jellyfin08122025/{config,cache}` → `/srv/jellyfin`
  - `Container/jellyseerr` → `/var/lib/private/seerr` (Seerr runs with DynamicUser; its state can only live under /var/lib)
  - `Container/bazarr`, `prowlarr`, `qui`, `cleanuparr` → `/var/lib/<app>`
  - `Container/vaultwarden` → `/var/lib/vaultwarden`
  - `Container/slskd` → `/var/lib/slskd`
  - `Container/qbittorrent/appdata` → `/srv/qbittorrent`; rewrite the save
    path `/downloads` → `/data/torrents` in the `.fastresume` files. Keep
    qBittorrent **stopped** until step 2.
  - UniFi: restore the backup from step 0 in the new web UI.
  - Immich: restore `immich.dump`, then
    `immich-admin change-media-location` (old `/data` → `/data/photos/immich`),
    external library path `/data/photos`, exclusion `**/immich/**`.
- [x] **Paths in the apps**: root folders → `/data/media/{shows,anime,movies,music}`;
      download client qBittorrent → `10.200.0.2:8090`; Seerr, Prowlarr,
      Bazarr → Sonarr/Radarr on `127.0.0.1`; qBittorrent → "Bypass
      authentication for clients on localhost" on (port forwarding).
- [x] **gethalid.com**: point the tunnel's public hostname at
      `http://127.0.0.1:8088` (was `http://site:8080`; 8080 is UniFi's inform port). Done 30 Dec.
- [x] Phase 1 notes (30 Dec): game servers in /srv/minecraft/<name>, unused
      worlds and copies (73 GB) kept in /srv/minecraft/old. qui got its old
      session secret (clan var qui/secret) so its stored qBittorrent login
      still decrypts. Jellyfin: encoding.xml transcode path and the
      library .mblink files rewritten. Cleanuparr had only Transmission as a
      download client (removed): add qBittorrent (10.200.0.2:8090) there in
      phase 2. qBittorrent is masked (runtime) until its files are back;
      ZFS snapshots @before-paths on ssd/srv and ssd/var-lib.
- [x] UniFi: backup restored by the user (30 Dec); the U7-Pro-XG (10.97.80.104) reports in.
- [x] Everything unmonitored in Sonarr (92), Radarr (48) and Lidarr (350) so
      nothing re-downloads by itself once qBittorrent is back (the media is
      gone). The monitored lists before: /root/monitored-before/*.json on helium.
- [ ] Check: draxcloud.xyz sites, Jellyfin, Immich, Vaultwarden, UniFi APs,
      gethalid.com, a Minecraft server via `<name>.draxcloud.xyz`.

## 2. Old drives → ZFS raidz2

- [x] **Own data to the Windows PC** (not lithium: receiving at full speed
      starved the router VM on lithium and cut the internet to ~100 Mbit/s).
      Share `helium-backup` on 10.97.80.158 (PC name lithium), local account
      `helium`; mount on helium as `/mnt/pc` (cifs, user types the password),
      `/root/copy-to-pc.sh`, log `/root/copy-to-pc.log`. 1.0 TB, from
      `/mnt/qts`: `Download/{Photos,Documents,backup,Minecraft}`, `Container/immich`,
      the unique Nextcloud files (`Container/nextcloud2/data/data/draxnoid/files`:
      Photos/2023, Photos/2022, Videos/E1 Racing, InstantUpload/Screenshots,
      JoplinSync + JoplinSync Backup). Verify with `rsync --checksum --dry-run`.
      Done 31 Dec 04:41, verified by checksum 10:04: all identical except
      `Documents/POPOS BACKUP/1.38/mine_ae.sh` (a lolMiner script Windows
      Defender refuses), kept on helium in `/root/kept-from-old-raid/`.
      `node_modules` folders and Dynmap tiles went as tars in `archives/`
      (`node_modules.tar`, `dynmap-tiles.tar`, compared with `tar -d`: identical);
      unpack those when copying back.
- [x] Unmount and stop the old RAID: `umount /mnt/qts; vgchange -an vg1; mdadm --stop /dev/md1`.
- [x] Create the pool and datasets (commands in `machines/helium/hdd.nix`),
      set `poolExists = true` there, update helium. Done 31 Dec ~11:50: old
      drives wiped, raidz2 `hdd` (6.9 TiB), /data + photos/documents/backup.
      The small SSD /data contents were moved over; the SSD copy is in
      `/data.ssd-old` (delete later). Note: a deploy starts qBittorrent even
      when masked; stop it again after each deploy until the torrents are back.
- [x] **Own data back** from the PC (`/mnt/pc`): photos → `/data/photos`, documents →
      `/data/documents` (Joplin → `/data/documents/joplin`), backup →
      `/data/backup`.
      Running since 12:06 (`/root/copy-back.sh`, log `/root/copy-back.log`):
      Photos → /data/photos, Immich library → /data/photos/immich, Nextcloud
      photos/videos → /data/photos/nextcloud, JoplinSync → /data/documents/joplin-old,
      Minecraft → /data/backup/minecraft, immich.dump + postgres → /data/backup/immich-db,
      archives unpacked in place.
      Done 31 Dec 16:44, all streams exit 0, both tars unpacked. Permissions fixed
      16:58: documents/backup/photos group media (dirs 2775, files ug+rw),
      /data/photos 2770, /data/photos/immich immich:media (2750/640).
- [x] **Immich restored** 31 Dec 17:01 (2.5.2 dump → 3.4.3): restored with
      `pg_restore --no-owner --role=immich` (extensions created first), then
      paths rewritten in SQL: `/data/` → `/data/photos/immich/` (uploads, thumbs,
      faces) and `/photos/` → `/data/photos/` (external library, import path
      `/data/photos`, exclusion `**/immich/**` added). **Careful**: on first
      start Immich saw MediaLocation `/data` in system_metadata and rewrote
      `/data` → `/data/photos/immich` again on top; undone with the inverse
      replace. Doing it again: rewrite only `/photos/`, let Immich move `/data`.
      All 24,738 originals and 50,914 files checked to exist.
- [x] **Torrents back** from the PC: share `D:\torrents` on the PC, then on
      helium `mount -t cifs //<pc>/torrents /mnt/pc -o ro,username=<user>`
      and `rsync -a --info=progress2 /mnt/pc/ /data/torrents/`.
- [x] Start qBittorrent, remove the 139 public torrents (without their
      files: they are gone), let it recheck the 19 seedpool ones; they seed again.
      Done 31 Dec 14:15: copied to /data/torrents/complete (mounted at
      /mnt/pc-torrents), fastresume save paths rewritten offline (old list in
      /root/BT_backup.before-phase2), default paths /data/torrents/{complete,incomplete}.
      All 19 at 100 %, 0 bytes downloaded; the 6 that were paused before stay paused.
      Proton forwards port 49307 to qBittorrent.
- [x] Cleanuparr: user adds qBittorrent in its web UI (host http://10.200.0.2:8090,
      user admin; the password is only stored encrypted in qui).
      Done 31 Dec 14:57 (the new version also needed a login account, created by the user).
- [ ] Switch Joplin's sync to WebDAV: `http://helium.internal:8384/`, user `joplin`.

## 3. Lithium

The router is down from shutting hydrogen down until its VM runs on NixOS
(about 30–60 minutes). No DHCP meanwhile: give the installer a fixed address.

- [ ] Copy `/share/VM/hydrogen/hydrogen_00.img` to helium (`/data/backup/`)
      right after shutting hydrogen down in Virtualization Station.
- [ ] `clan vars generate lithium`.
- [ ] Boot the installer on lithium (HDMI), give it an address:
      `ip addr add 10.97.80.50/24 dev <port>`; install as for helium
      (`--target-host root@10.97.80.50`). Formats both 2 TB drives.
- [ ] Copy the image to `/var/lib/libvirt/images/hydrogen.qcow2`, then
      `systemctl restart hydrogen-vm`.
- [ ] Check: internet, DNS, ad blocking, ZeroTier, Home Assistant and Thread.
- [ ] Update helium once more (it learns lithium's backup key), then check
      `systemctl start syncoid-helium-srv` on lithium.

## 4. Finishing

- [ ] helium and lithium in the ZeroTier allowlist (`machines/hydrogen/zerotier-lan.nix`)
      and the ad-blocking list (`machines/hydrogen/network.nix`).
- [ ] helium as build host (`clan.core.networking.buildHost`).
- [ ] Delete the robocopy copy on the PC once qBittorrent seeds everything.
- [x] **Sonarr/Radarr/Lidarr rescanned** 31 Dec 17:05: keep-folder.txt in each /data/media root (an empty root folder blocks rescans); files now 0/0/0, nothing monitored.
- [x] beryllium mounts helium's Samba share at /mnt/helium (4f9575d; /mnt/nas2 NFS gone).
- [x] Cleanup 31 Dec: PC shares unmounted on helium, helium-temp-migration key removed from lithium. /data.ssd-old (helium) and helium-own (lithium) deleted after user confirmed Immich. Left: PC copy + shares + helium Windows account (keep the PC copy until helium is backed up to lithium in phase 3).

- [x] Jellyfin (1 Jan): the database still had 5 Docker-era paths
      (`/config/root/default/...`), so the shows didn't appear in any library.
      Rewrote them to `/srv/jellyfin/...` with Jellyfin stopped and rescanned.
      Backup: /srv/jellyfin/data/jellyfin.db.before-pathfix-20270101-1704.
