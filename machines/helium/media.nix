# Jellyfin and the *arr apps. Library in /data/media, torrents in
# /data/torrents: both in the dataset hdd/data, so Sonarr, Radarr and Lidarr
# hardlink finished downloads into the library (stored once, still seeding).
# App state lives in /srv/<app> on the SSD.
#
# Every app that writes media is in the group "media", with umask 002, so
# they can all read and move each other's files.
#
# Old paths inside the containers, for the move:
#   /tvshows /anime /movies /music  ->  /data/media/{shows,anime,movies,music}
#   /downloads                      ->  /data/torrents
{
  config,
  lib,
  pkgs,
  ...
}:
let
  mediaService = {
    serviceConfig.UMask = lib.mkForce "0002";
  };
in
{
  users.groups.media = { };

  systemd.tmpfiles.settings."10-media" =
    lib.genAttrs
      [
        "/data/media"
        "/data/media/shows"
        "/data/media/anime"
        "/data/media/movies"
        "/data/media/music"
        "/data/torrents"
      ]
      (_: {
        d = {
          mode = "2775";
          group = "media";
        };
      });

  services = {
    jellyfin = {
      enable = true;
      group = "media";
      dataDir = "/srv/jellyfin";
      cacheDir = "/srv/jellyfin/cache";
      openFirewall = true;
    };
    seerr = {
      enable = true;
      openFirewall = true;
    };
    sonarr = {
      enable = true;
      group = "media";
      dataDir = "/srv/sonarr";
      openFirewall = true;
    };
    radarr = {
      enable = true;
      package = pkgs.unstable.radarr; # newer than 26.11's
      group = "media";
      dataDir = "/srv/radarr";
      openFirewall = true;
    };
    lidarr = {
      enable = true;
      group = "media";
      dataDir = "/srv/lidarr";
      openFirewall = true;
    };
    bazarr = {
      enable = true;
      group = "media";
      openFirewall = true;
    };
    prowlarr = {
      enable = true;
      package = pkgs.unstable.prowlarr; # newer than 26.11's
      openFirewall = true;
    };
    flaresolverr = {
      enable = true;
      openFirewall = true;
    };
  };

  systemd.services.jellyfin = mediaService;
  systemd.services.sonarr = mediaService;
  systemd.services.radarr = mediaService;
  systemd.services.lidarr = mediaService;
  systemd.services.bazarr = mediaService;

  # --- Recyclarr: TRaSH quality profiles into Sonarr and Radarr, daily -----
  # The API keys are read from the apps' own config.xml (carried over from
  # QTS), so they aren't stored twice.
  systemd.services.arr-api-keys = {
    description = "Sonarr and Radarr API keys for Recyclarr";
    before = [ "recyclarr.service" ];
    requiredBy = [ "recyclarr.service" ];
    serviceConfig = {
      Type = "oneshot";
      RuntimeDirectory = "arr-api-keys";
      RuntimeDirectoryPreserve = true;
      UMask = "0077";
    };
    script = ''
      for app in sonarr radarr; do
        ${lib.getExe pkgs.gnused} -n 's:.*<ApiKey>\(.*\)</ApiKey>.*:\1:p' \
          /srv/$app/config.xml > /run/arr-api-keys/$app
      done
    '';
  };
  services.recyclarr = {
    enable = true;
    configuration = {
      sonarr.sonarr-main = {
        base_url = "http://127.0.0.1:8989";
        api_key._secret = "/run/arr-api-keys/sonarr";
        delete_old_custom_formats = true;
        replace_existing_custom_formats = true;
        include = map (template: { inherit template; }) [
          "sonarr-quality-definition-series"
          "sonarr-v4-quality-profile-web-1080p"
          "sonarr-v4-custom-formats-web-1080p"
          "sonarr-v4-quality-profile-web-2160p"
          "sonarr-v4-custom-formats-web-2160p"
          "sonarr-quality-definition-anime"
          "sonarr-v4-quality-profile-anime"
          "sonarr-v4-custom-formats-anime"
        ];
        quality_profiles = [
          {
            name = "WEB-1080p";
            qualities = [
              {
                name = "WEB 1080p";
                qualities = [
                  "WEBDL-1080p"
                  "WEBRip-1080p"
                ];
              }
              { name = "Bluray-1080p"; }
              { name = "Bluray-720p"; }
            ];
          }
        ];
        custom_formats = [
          {
            trash_ids = [ "2016d1676f5ee13a5b7257ff86ac9a93" ]; # SDR
            assign_scores_to = [ { name = "WEB-2160p"; } ];
          }
          {
            trash_ids = [ "47435ece6b99a0b477caf360e79ba0bb" ]; # x265
            assign_scores_to = [
              {
                name = "WEB-1080p";
                score = 0;
              }
            ];
          }
          {
            trash_ids = [ "026d5aadd1a6b4e550b134cb6c72b3ca" ]; # Uncensored
            assign_scores_to = [
              {
                name = "Remux-1080p - Anime";
                score = 1000;
              }
            ];
          }
          {
            trash_ids = [ "b2550eb333d27b75833e25b8c2557b38" ]; # 10bit
            assign_scores_to = [
              {
                name = "Remux-1080p - Anime";
                score = 0;
              }
            ];
          }
          {
            trash_ids = [ "418f50b10f1907201b6cfdf881f467b7" ]; # Anime Dual Audio
            assign_scores_to = [
              {
                name = "Remux-1080p - Anime";
                score = 0;
              }
            ];
          }
        ];
      };
      radarr.radarr-main = {
        base_url = "http://127.0.0.1:7878";
        api_key._secret = "/run/arr-api-keys/radarr";
        delete_old_custom_formats = true;
        replace_existing_custom_formats = true;
        include = map (template: { inherit template; }) [
          "radarr-quality-definition-movie"
          "radarr-quality-profile-remux-web-1080p"
          "radarr-custom-formats-remux-web-1080p"
          "radarr-quality-profile-remux-web-2160p"
          "radarr-custom-formats-remux-web-2160p"
          "radarr-quality-profile-anime"
          "radarr-custom-formats-anime"
        ];
        custom_formats = [
          {
            trash_ids = [ "9c38ebb7384dada637be8899efa68e6f" ]; # SDR
            assign_scores_to = [ { name = "Remux + WEB 2160p"; } ];
          }
          {
            trash_ids = [ "064af5f084a0a24458cc8ecd3220f93f" ]; # Uncensored
            assign_scores_to = [
              {
                name = "Remux-1080p - Anime";
                score = 0;
              }
            ];
          }
        ];
      };
    };
  };

  # --- qui: web UI for qBittorrent, http://helium.internal:7476 -------------
  # Talks to qBittorrent at http://10.200.0.2:8090 (torrents.nix).
  clan.core.vars.generators.qui = {
    files.secret = { };
    runtimeInputs = [ pkgs.openssl ];
    script = ''
      openssl rand -hex 32 > "$out/secret"
    '';
  };
  services.qui = {
    enable = true;
    secretFile = config.clan.core.vars.generators.qui.files.secret.path;
    settings.host = "0.0.0.0";
    openFirewall = true;
  };

  # --- Cleanuparr: removes stalled and unwanted downloads -------------------
  # A container: nixpkgs has the program but no service, and outside a
  # container it wants to write its config next to itself (read-only here).
  virtualisation.oci-containers.containers.cleanuparr = {
    image = "ghcr.io/cleanuparr/cleanuparr:latest";
    environment = {
      PORT = "11011";
      PUID = "0";
      PGID = "0";
      TZ = config.time.timeZone;
    };
    volumes = [ "/var/lib/cleanuparr:/config" ];
    # Reaches Sonarr, Radarr and qBittorrent the way helium does.
    extraOptions = [ "--network=host" ];
  };
  systemd.tmpfiles.settings."10-cleanuparr"."/var/lib/cleanuparr".d.mode = "0700";
  networking.firewall.interfaces.lan.allowedTCPPorts = [ 11011 ];

  # Jellyfin from outside, as under Traefik.
  services.nginx.virtualHosts."jellyfin.draxcloud.xyz" = {
    useACMEHost = "draxcloud.xyz";
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:8096";
      proxyWebsockets = true;
    };
  };
}
