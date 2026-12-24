{ config, lib, ... }:
{
  imports = [
    ../../modules/nixos/services/adguardhome.nix
    ../../modules/nixos/services/searxng.nix
    ../../modules/nixos/router.nix
    ./network.nix
  ];

  config = lib.mkMerge [
    {
      # Off until the router box arrives. Then set the real port names
      # (`ip link`) and enable it; the settings in ./network.nix are tested by
      # `nix build .#checks.x86_64-linux.router -L`.
      elements.router = {
        # enable = true;
        # wan.interface = "enp1s0";
        # lan.interface = "enp2s0";
      };
    }

    (lib.mkIf (!config.elements.router.enable) {
      # While OPNsense still routes, it knows the LAN's *.internal names.
      services.adguardhome.settings.dns.upstream_dns = [ "[/internal/]10.97.80.1" ];
      # Until hydrogen runs dnsmasq, serve the overrides to clan machines as
      # AdGuard rewrites (OPNsense's Unbound has them for the rest of the LAN).
      services.adguardhome.settings.filtering.rewrites = lib.concatLists (
        lib.mapAttrsToList (domain: ip: [
          {
            inherit domain;
            answer = ip;
            enabled = true;
          }
          {
            domain = "*.${domain}";
            answer = ip;
            enabled = true;
          }
        ]) config.elements.router.dnsOverrides
      );
    })

    (lib.mkIf config.elements.router.enable {
      # Remote access to the LAN and an exit node, as on OPNsense. The first
      # time, run `sudo tailscale up` once on hydrogen to log in.
      services.tailscale = {
        enable = true;
        useRoutingFeatures = "server";
        extraSetFlags = [
          "--advertise-routes=10.97.80.0/24"
          "--advertise-exit-node"
          # hydrogen is the DNS server; don't let Tailscale replace it.
          "--accept-dns=false"
        ];
      };

      # Keeps draxcloud.xyz pointing at the WAN address. The token is asked
      # for once by `clan vars generate hydrogen` and stored encrypted.
      clan.core.vars.generators.cloudflare-dyndns.prompts.token = {
        description = "Cloudflare API token with DNS edit rights for draxcloud.xyz";
        type = "hidden";
        persist = true;
      };
      services.cloudflare-dyndns = {
        enable = true;
        domains = [ "draxcloud.xyz" ];
        apiTokenFile = config.clan.core.vars.generators.cloudflare-dyndns.files.token.path;
      };
    })
  ];
}
