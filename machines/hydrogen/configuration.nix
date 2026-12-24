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
      # Hydrogen is the home router (QNAP VM: ens4 on the WAN virtual switch,
      # ens3 on the LAN one). The settings in ./network.nix are tested by
      # `nix build .#checks.x86_64-linux.router -L`.
      elements.router = {
        enable = true;
        wan.interface = "ens4";
        lan.interface = "ens3";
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
      # The router closes global ports; open what hydrogen needs per interface.
      networking.firewall.interfaces = {
        # Direct (unrelayed) ZeroTier and Tailscale connections.
        ens4.allowedUDPPorts = [
          9993
          41641
        ];
        # SSH for clan deploys over ZeroTier, from home or away.
        ztz4gjzxkz.allowedTCPPorts = [ 22 ];
      };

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
