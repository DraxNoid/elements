# Friendly names for the web UIs, LAN only: https://<name>.draxcloud.xyz.
#
# Inside the house (and for clan machines over ZeroTier) every
# *.draxcloud.xyz name resolves to 10.97.80.4 (hydrogen's dnsOverrides), and
# the wildcard certificate covers them, so these need no Cloudflare record.
# They have none on purpose: the WAN forwards 443 here too, so nginx turns
# away everything that isn't from the LAN or the ZeroTier route (the port
# forward keeps the real source address; Cloudflare's proxy is refused too).
{ config, lib, ... }:
let
  hydrogenZt = lib.fileContents ../../vars/shared/zerotier-ip-hydrogen-zerotier/ip/value;

  lanOnly = ''
    allow 10.97.80.0/24;
    allow 10.97.81.0/24;
    deny all;
  '';

  host = target: extra: {
    useACMEHost = "draxcloud.xyz";
    forceSSL = true;
    extraConfig = lanOnly;
    locations."/" = {
      proxyPass = target;
      proxyWebsockets = true;
    }
    // extra;
  };
  local = port: host "http://127.0.0.1:${toString port}" { };
in
{
  services.nginx.virtualHosts = {
    "seerr.draxcloud.xyz" = local config.services.seerr.port;
    "sonarr.draxcloud.xyz" = local config.services.sonarr.settings.server.port;
    "radarr.draxcloud.xyz" = local config.services.radarr.settings.server.port;
    "prowlarr.draxcloud.xyz" = local config.services.prowlarr.settings.server.port;
    "qui.draxcloud.xyz" = local config.services.qui.settings.port;
    # In the VPN namespace (torrents.nix).
    "slskd.draxcloud.xyz" = host "http://10.200.0.2:5030" { };
    # UniFi serves only HTTPS, with its own self-signed certificate.
    "unifi.draxcloud.xyz" = host "https://127.0.0.1:8443" {
      extraConfig = "proxy_ssl_verify off;";
    };
    # On hydrogen. Home Assistant trusts helium as a proxy
    # (modules/nixos/services/home-assistant.nix).
    "ha.draxcloud.xyz" = host "http://10.97.80.1:8123" { };
    # AdGuard's web UI listens only on hydrogen's ZeroTier address.
    "adguard.draxcloud.xyz" = host "http://[${hydrogenZt}]:3000" { };
  };
}
