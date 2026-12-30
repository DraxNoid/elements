# Windows share: \\10.97.80.3\data, all of /data (media, documents,
# torrents), read-write for protium with its own Samba password.
#
# Files are created with group media and group-writable, like everything the
# media apps write, so protium and the apps can change each other's files.
{ config, ... }:
let
  password = config.clan.core.vars.generators.samba-protium.files.password.path;
in
{
  clan.core.vars.generators.samba-protium = {
    prompts.password = {
      description = "Samba password for protium (the \\\\10.97.80.3\\data share)";
      type = "hidden";
    };
    files.password.secret = true;
    script = ''cp "$prompts/password" "$out/password"'';
  };

  users.users.protium.extraGroups = [ "media" ];

  # protium needs write access to /data and documents themselves, not only to
  # the media folders below them.
  systemd.tmpfiles.settings."10-samba" = builtins.listToAttrs (
    map
      (p: {
        name = p;
        value.d = {
          mode = "2775";
          group = "media";
        };
      })
      [
        "/data"
        "/data/documents"
      ]
  );

  services.samba = {
    enable = true;
    openFirewall = true;
    settings = {
      global = {
        "server string" = "helium";
        "hosts allow" = "10.97.80.0/24 127.0.0.1";
        "map to guest" = "never";
        "server min protocol" = "SMB3";
      };
      data = {
        path = "/data";
        browseable = "yes";
        "read only" = "no";
        "valid users" = "protium";
        "force group" = "media";
        "create mask" = "0664";
        "directory mask" = "2775";
      };
    };
  };

  # Samba keeps its own password database: set protium's from the clan var.
  systemd.services.samba-protium-password = {
    description = "Set protium's Samba password";
    wantedBy = [ "samba-smbd.service" ];
    before = [ "samba-smbd.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      pw=$(cat ${password})
      printf '%s\n%s\n' "$pw" "$pw" | ${config.services.samba.package}/bin/smbpasswd -s -a protium
    '';
  };

  # Lets Windows find helium under Network.
  services.samba-wsdd = {
    enable = true;
    openFirewall = true;
  };
}
