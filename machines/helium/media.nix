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
{ lib, ... }:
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
      configDir = "/srv/jellyseerr";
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
      openFirewall = true;
    };
    flaresolverr = {
      enable = true;
      openFirewall = true;
    };
  };

  systemd.services = {
    jellyfin = mediaService;
    sonarr = mediaService;
    radarr = mediaService;
    lidarr = mediaService;
    bazarr = mediaService;
  };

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
