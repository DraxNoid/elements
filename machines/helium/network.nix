# Helium's addresses and the public entry point for draxcloud.xyz.
#
# Under QTS several containers had their own LAN address (macvlan). Helium
# now answers on the two that other things still point at:
#   .3  helium itself
#   .4  draxcloud.xyz: the router forwards 80/443/25565 here and its DNS
#       override sends draxcloud.xyz here (machines/hydrogen/network.nix)
#   .9  UniFi: the access points were adopted with this inform address
# Traefik (.5) and netboot.xyz (.7) are gone; nginx does Traefik's job.
{ config, pkgs, ... }:
{
  systemd.network.links."10-lan" = {
    matchConfig.PermanentMACAddress = "24:5e:be:51:fb:ea";
    linkConfig.Name = "lan";
  };
  networking = {
    useNetworkd = true;
    useDHCP = false;
  };
  systemd.network.networks."10-lan" = {
    matchConfig.Name = "lan";
    address = [
      "10.97.80.3/24"
      "10.97.80.4/24"
      "10.97.80.9/24"
    ];
    gateway = [ "10.97.80.1" ];
    dns = [ "10.97.80.1" ];
    domains = [ "internal" ];
  };

  # One wildcard certificate for *.draxcloud.xyz, by DNS challenge through
  # Cloudflare (as Traefik did), so no port has to be open for it.
  clan.core.vars.generators.cloudflare-dns = {
    prompts.token = {
      description = "Cloudflare API token with Zone:DNS:Edit on draxcloud.xyz (the one Traefik used)";
      type = "hidden";
      persist = false;
    };
    files.env = { };
    script = ''
      echo "CF_DNS_API_TOKEN=$(cat "$prompts/token")" > "$out/env"
    '';
  };
  security.acme = {
    acceptTerms = true;
    defaults.email = "admin@draxcloud.xyz";
    certs."draxcloud.xyz" = {
      domain = "draxcloud.xyz";
      extraDomainNames = [ "*.draxcloud.xyz" ];
      dnsProvider = "cloudflare";
      # hydrogen answers draxcloud.xyz itself (LAN address), so lego would
      # find no SOA there and look for a zone "xyz.". Ask a public resolver.
      dnsResolver = "1.1.1.1:53";
      environmentFile = config.clan.core.vars.generators.cloudflare-dns.files.env.path;
      group = "nginx";
    };
  };

  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;
    recommendedOptimisation = true;
    recommendedGzipSettings = true;
    # Large uploads (Immich videos, Vaultwarden attachments).
    clientMaxBodySize = "0";
    # Anything not listed below gets nothing.
    virtualHosts."_" = {
      default = true;
      useACMEHost = "draxcloud.xyz";
      addSSL = true;
      locations."/".return = "404";
    };
  };

  networking.firewall = {
    allowedTCPPorts = [
      80
      443
    ];
  };

  environment.systemPackages = [ pkgs.ethtool ];
}
