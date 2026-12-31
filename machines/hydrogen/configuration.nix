{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ../../modules/nixos/services/adguardhome.nix
    ../../modules/nixos/services/home-assistant.nix
    ../../modules/nixos/services/netboot.nix
    ../../modules/nixos/services/searxng.nix
    ../../modules/nixos/router.nix
    ./home-assistant.nix
    ./network.nix
    ./zerotier-lan.nix
  ];

  config = lib.mkMerge [
    {
      # Hydrogen is the home router (QNAP VM: one card on the WAN virtual
      # switch, one on the LAN one). The settings in ./network.nix are tested
      # by `nix build .#checks.x86_64-linux.router -L`.
      elements.router = {
        enable = true;
        wan.interface = "wan";
        lan.interface = "lan";
      };

      # Name the cards by MAC, so changing the virtual card model (e1000 to
      # VirtIO) or slot in Virtualization Station can't swap WAN and LAN.
      # Sonoff Dongle-PMG24 with OpenThread RCP 2.7.2 (Nerivec build), plugged
      # into the QNAP and passed through to this VM.
      elements.homeAssistant.threadRadio = "/dev/serial/by-id/usb-SONOFF_SONOFF_Dongle_Plus_MG24_b80a41058f75f0119e85a32f1045c30f-if00-port0";

      # Stats for the dashboard on helium (machines/helium/dashboard.nix). The
      # LAN is trusted here, so only the LAN can reach it.
      services.glances = {
        enable = true;
        package = pkgs.callPackage ../../pkgs/glances4.nix { };
        extraArgs = [
          "--webserver"
          "--disable-webui"
          # Glances binds only localhost unless told; the LAN address, not the WAN.
          "--bind"
          "10.97.80.1"
        ];
      };

      systemd.network.links = {
        "10-wan" = {
          matchConfig.PermanentMACAddress = "52:54:00:bf:73:4a";
          linkConfig = {
            Name = "wan";
            # Faster Tailscale forwarding (exit node, subnet route); see
            # https://tailscale.com/s/ethtool-config-udp-gro
            GenericReceiveOffloadUDPForwarding = true;
            GenericReceiveOffloadList = false;
          };
        };
        "10-lan" = {
          matchConfig.PermanentMACAddress = "52:54:00:bc:2f:24";
          linkConfig.Name = "lan";
        };
      };

      # Start ZeroTier once the WAN is up; started earlier it came up OFFLINE
      # (no root servers) and peers couldn't reach hydrogen until a restart.
      systemd.services.zerotierone = {
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];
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
        wan.allowedUDPPorts = [
          9993
          41641
        ];
        # SSH for clan deploys over ZeroTier, from home or away.
        ztz4gjzxkz.allowedTCPPorts = [ 22 ];
      };

      # Remote access to the LAN and an exit node, as on OPNsense. hydrogen is
      # tagged tag:router (no key expiry; routes auto-approved by the tailnet
      # policy). The first time, log in once on hydrogen with:
      #   tailscale up --advertise-tags=tag:router --advertise-routes=10.97.80.0/24 --advertise-exit-node --accept-dns=false
      services.tailscale = {
        enable = true;
        useRoutingFeatures = "server";
        # Used if an auth key (authKeyFile) is ever added; `tailscale set`
        # can't change tags.
        extraUpFlags = [ "--advertise-tags=tag:router" ];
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
