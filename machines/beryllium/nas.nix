# The home servers' file shares.
#
# - lithium (QNAP, still QTS until phase 3): NFS v4. Mounting the export root
#   ("/") brings in every shared folder that grants NFS access to this host.
# - helium (NixOS): its Samba share \\10.97.80.3\data (all of /data), as
#   protium with the Samba password. NFS would need no login at all, so any
#   device on the LAN could write; this needs the password. Files show up as
#   deuterium here; on helium they are written as protium, group media.
#
# IPs, not names: they sit outside the DHCP range and don't depend on DNS
# being up at mount time. Mounted on first access and dropped after 10 idle
# minutes, so neither boot nor a suspended laptop hangs when a server is off
# or we're away from home.
{ config, ... }:
let
  automount = [
    "noauto"
    "x-systemd.automount"
    "x-systemd.idle-timeout=600"
    "x-systemd.mount-timeout=10"
    "_netdev"
  ];
in
{
  boot.supportedFilesystems = [
    "nfs"
    "cifs"
  ];

  # Same password as helium's samba-protium var (typed once more here).
  clan.core.vars.generators.helium-smb = {
    prompts.password = {
      description = "Samba password for protium on helium (\\\\10.97.80.3\\data)";
      type = "hidden";
    };
    files.credentials.secret = true;
    script = ''
      printf 'username=protium\npassword=%s\n' "$(cat "$prompts/password")" > "$out/credentials"
    '';
  };

  fileSystems = {
    # lithium (NAS3F26F7)
    "/mnt/nas1" = {
      device = "10.97.80.2:/";
      fsType = "nfs";
      options = automount ++ [
        "nfsvers=4"
        "soft"
        "timeo=50"
      ];
    };
    # helium
    "/mnt/helium" = {
      device = "//10.97.80.3/data";
      fsType = "cifs";
      options = automount ++ [
        "credentials=${config.clan.core.vars.generators.helium-smb.files.credentials.path}"
        "vers=3.1.1"
        "uid=1000"
        "gid=100"
        "file_mode=0664"
        "dir_mode=0775"
        "soft"
      ];
    };
  };
}
