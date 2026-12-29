# Backups of helium: syncoid pulls helium's snapshots every hour into
# hdd/backup/helium-* (not mounted), and sanoid keeps them longer than
# helium does. Only data that can't be downloaded again (machines/helium/
# backups.nix); media and torrents aren't backed up.
#
# Restore a file: browse a snapshot after mounting the backup somewhere,
#   zfs set mountpoint=/mnt/restore hdd/backup/helium-photos
#   ls /mnt/restore/.zfs/snapshot/
# or send a whole dataset back to helium with syncoid.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  heliumHostKey = ../../vars/per-machine/helium/openssh/ssh.id_ed25519.pub/value;
  helium = "syncoid-pull@10.97.80.3";
  pull = source: target: {
    source = "${helium}:${source}";
    target = "hdd/backup/${target}";
    recursive = true;
    extraArgs = [
      # Use helium's sanoid snapshots; syncoid-pull may not take its own.
      "--no-sync-snap"
      "--no-privilege-elevation"
    ];
  };
in
{
  clan.core.vars.generators.syncoid = {
    files.key = {
      owner = "syncoid";
    };
    files."key.pub".secret = false;
    runtimeInputs = [ pkgs.openssh ];
    script = ''
      ssh-keygen -t ed25519 -N "" -C syncoid@lithium -f "$out/key"
    '';
  };

  services.syncoid = {
    enable = true;
    interval = "hourly";
    sshKey = config.clan.core.vars.generators.syncoid.files.key.path;
    commands = {
      helium-srv = pull "ssd/srv" "helium-srv";
      helium-var-lib = pull "ssd/var-lib" "helium-var-lib";
      helium-photos = pull "hdd/data/photos" "helium-photos";
      helium-documents = pull "hdd/data/documents" "helium-documents";
      helium-backup = pull "hdd/data/backup" "helium-backup";
    };
  };
  programs.ssh.knownHosts.helium = lib.mkIf (builtins.pathExists heliumHostKey) {
    hostNames = [ "10.97.80.3" ];
    publicKeyFile = heliumHostKey;
  };

  # Keep what arrives for longer than helium does; nothing new is taken here.
  services.zfs.autoSnapshot.enable = lib.mkForce false;
  services.sanoid = {
    enable = true;
    templates.backup = {
      autosnap = false;
      autoprune = true;
      hourly = 48;
      daily = 60;
      monthly = 12;
    };
    datasets."hdd/backup" = {
      useTemplate = [ "backup" ];
      recursive = true;
    };
  };
}
