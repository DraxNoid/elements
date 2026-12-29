# Snapshots on helium, and access for lithium to pull them as backups
# (machines/lithium/backups.nix). Lithium pulls, so nothing on helium can
# delete or overwrite the backups.
#
# Sanoid snapshots (instead of clan's zfs-auto-snapshot, so lithium can
# prune what it receives with its own, longer retention):
#   ssd/srv, ssd/var-lib       hourly 48, daily 14, monthly 3
#   hdd/data/{photos,documents,backup}   same, once the pool exists (hdd.nix)
{ config, lib, ... }:
let
  hddExists = lib.elem "hdd" config.boot.zfs.extraPools;
  datasets = [
    "ssd/srv"
    "ssd/var-lib"
  ]
  ++ lib.optionals hddExists [
    "hdd/data/photos"
    "hdd/data/documents"
    "hdd/data/backup"
  ];
  lithiumKey = ../../vars/per-machine/lithium/syncoid/key.pub/value;
in
{
  services.zfs.autoSnapshot.enable = lib.mkForce false;

  services.sanoid = {
    enable = true;
    templates.helium = {
      autosnap = true;
      autoprune = true;
      frequently = 0;
      hourly = 48;
      daily = 14;
      monthly = 3;
    };
    datasets = lib.genAttrs datasets (_: {
      useTemplate = [ "helium" ];
      recursive = true;
    });
  };

  # The account lithium's syncoid logs in with: may only send snapshots.
  users.users.syncoid-pull = {
    isSystemUser = true;
    group = "syncoid-pull";
    useDefaultShell = true;
    openssh.authorizedKeys.keys = lib.optional (builtins.pathExists lithiumKey) (
      ''from="10.97.80.2",no-port-forwarding,no-agent-forwarding,no-X11-forwarding,no-pty ''
      + lib.fileContents lithiumKey
    );
  };
  users.groups.syncoid-pull = { };

  systemd.services.syncoid-pull-allow = {
    description = "Let lithium's syncoid send helium's snapshots";
    wantedBy = [ "multi-user.target" ];
    after = [ "zfs-import.target" ];
    path = [ config.boot.zfs.package ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = lib.concatMapStrings (d: ''
      zfs allow -u syncoid-pull send,hold ${d}
    '') datasets;
  };
}
