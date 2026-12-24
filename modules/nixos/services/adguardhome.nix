# Network-wide DNS filtering for the clan, served only over ZeroTier.
# Clients send plain DNS through the (already encrypted) ZeroTier tunnel;
# AdGuard forwards upstream to Quad9 over DoH/DoT.
{ config, lib, ... }:
let
  ip = lib.fileContents ../../../vars/shared/zerotier-ip-hydrogen-zerotier/ip/value;
in
{
  options.elements.adguard.upstreams = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [
      "https://dns.quad9.net/dns-query"
      "tls://dns.quad9.net"
    ];
    description = "Where AdGuard sends lookups it doesn't answer itself (other modules add per-domain routes).";
  };

  config = {
    # The ZeroTier address only appears once zerotierone is up; let AdGuard bind it before then.
    boot.kernel.sysctl."net.ipv6.ip_nonlocal_bind" = 1;

    services.adguardhome = {
      enable = true;
      mutableSettings = false;
      settings = {
        http.address = "[${ip}]:3000";
        dns = {
          bind_hosts = [ ip ];
          port = 53;
          upstream_dns = config.elements.adguard.upstreams;
          bootstrap_dns = [
            "9.9.9.9"
            "149.112.112.112"
            "2620:fe::fe"
          ];
          upstream_mode = "load_balance";
          enable_dnssec = true;
          cache_optimistic = true;
          # Every client arrives over ZeroTier, so per-IP rate limiting only gets in the way.
          ratelimit = 0;
        };
        filtering = {
          protection_enabled = true;
          filtering_enabled = true;
          rewrites = [
            {
              domain = "hydrogen.elements.internal";
              answer = ip;
              enabled = true;
            }
          ];
        };
        filters = [
          {
            enabled = true;
            id = 1;
            name = "AdGuard DNS filter";
            url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt";
          }
          {
            enabled = true;
            id = 27;
            name = "OISD Blocklist Big";
            url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_27.txt";
          }
        ];
        # Keep a day of queries for debugging blocked sites, nothing longer.
        querylog = {
          enabled = true;
          interval = "24h";
        };
        statistics.interval = "24h";
      };
    };

    # ZeroTier names its interface after the network id, so this is the same on every clan machine.
    networking.firewall.interfaces.ztz4gjzxkz = {
      allowedTCPPorts = [
        53
        3000
      ];
      allowedUDPPorts = [ 53 ];
    };
  };
}
