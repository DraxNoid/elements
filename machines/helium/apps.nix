# Vaultwarden, Immich, UniFi and the WebDAV folder for Joplin.
{ config, pkgs, ... }:
{
  # --- Vaultwarden: vaultwarden.draxcloud.xyz, as under Traefik ------------
  clan.core.vars.generators.vaultwarden = {
    files.env = { };
    runtimeInputs = [ pkgs.openssl ];
    script = ''
      echo "ADMIN_TOKEN=$(openssl rand -base64 48 | tr -d '\n')" > "$out/env"
    '';
  };
  services.vaultwarden = {
    enable = true;
    package = pkgs.unstable.vaultwarden; # newer than 26.11's
    webVaultPackage = pkgs.unstable.vaultwarden.webvault;
    # The old /share/Container/vaultwarden goes here (db.sqlite3,
    # attachments, rsa_key*).
    backupDir = null;
    environmentFile = config.clan.core.vars.generators.vaultwarden.files.env.path;
    config = {
      DOMAIN = "https://vaultwarden.draxcloud.xyz";
      ROCKET_ADDRESS = "127.0.0.1";
      ROCKET_PORT = 8222;
      SIGNUPS_ALLOWED = false;
    };
  };
  services.nginx.virtualHosts."vaultwarden.draxcloud.xyz" = {
    useACMEHost = "draxcloud.xyz";
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:8222";
      proxyWebsockets = true;
    };
  };

  # --- Immich: photos.draxcloud.xyz ----------------------------------------
  # Uploads in /data/photos/immich (snapshotted, backed up). The old
  # external library (/photos in the container, the drive's Photos folder)
  # is /data/photos; it excludes **/immich/** so uploads aren't imported
  # twice. Old paths in the database are rewritten during the move with
  # `immich-admin change-media-location`.
  services.immich = {
    enable = true;
    package = pkgs.unstable.immich; # 4.x; 26.11 has 3.4
    mediaLocation = "/data/photos/immich";
    host = "127.0.0.1";
    accelerationDevices = null;
  };
  users.users.immich.extraGroups = [ "media" ];
  services.nginx.virtualHosts."photos.draxcloud.xyz" = {
    useACMEHost = "draxcloud.xyz";
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString config.services.immich.port}";
      proxyWebsockets = true;
      extraConfig = ''
        proxy_read_timeout 600s;
        proxy_send_timeout 600s;
      '';
    };
  };

  # --- UniFi Network: https://10.97.80.9:8443 ------------------------------
  # The access points know the controller as 10.97.80.9 (network.nix).
  services.unifi = {
    enable = true;
    unifiPackage = pkgs.unifi;
    mongodbPackage = pkgs.mongodb-ce;
    openFirewall = true;
  };

  # --- WebDAV for Joplin: http://10.97.80.3:8384 ----------------------------
  # Joplin -> Synchronisation -> WebDAV, URL http://helium.internal:8384/
  # (helium.internal does not resolve yet: use http://10.97.80.3:8384/).
  # Notes land in /data/documents/joplin.
  clan.core.vars.generators.joplin-webdav = {
    prompts.password = {
      description = "Password for Joplin's WebDAV sync (user: joplin)";
      type = "hidden";
    };
    files.env = { };
    script = ''
      echo "JOPLIN_PASSWORD=$(cat "$prompts/password")" > "$out/env"
    '';
  };
  services.webdav = {
    enable = true;
    environmentFile = config.clan.core.vars.generators.joplin-webdav.files.env.path;
    settings = {
      address = "0.0.0.0";
      port = 8384;
      directory = "/data/documents/joplin";
      permissions = "CRUD";
      users = [
        {
          username = "joplin";
          password = "{env}JOPLIN_PASSWORD";
        }
      ];
    };
  };
  systemd.tmpfiles.settings."10-joplin"."/data/documents/joplin".d = {
    user = config.services.webdav.user;
    group = config.services.webdav.group;
    mode = "0750";
  };
  # UniFi web UI (8443) and WebDAV (8384), LAN only.
  networking.firewall.interfaces.lan.allowedTCPPorts = [
    8443
    8384
  ];
}
