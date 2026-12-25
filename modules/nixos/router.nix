# Home router on NixOS: WAN via DHCP, NAT and an nftables firewall, dnsmasq
# for DHCP on the LAN, and AdGuard Home as the LAN's DNS server. AdGuard sends
# names under the LAN domain (e.g. laptop.internal) to dnsmasq, which knows
# the DHCP clients, the same split OPNsense had between Unbound and dnsmasq.
{ config, lib, ... }:
let
  cfg = config.elements.router;
  inherit (lib) mkOption types;

  # "10.97.80.1/24" -> "10.97.80.1"
  lanAddress = builtins.head (lib.splitString "/" cfg.lan.address);
  # dnsmasq answers only AdGuard's questions about LAN names, on a side port.
  dnsmasqPort = 53053;
in
{
  options.elements.router = {
    enable = lib.mkEnableOption "the home router";

    wan.interface = mkOption {
      type = types.str;
      description = "Interface facing the ISP.";
    };

    lan = {
      interface = mkOption {
        type = types.str;
        description = "Interface facing the home network.";
      };
      address = mkOption {
        type = types.str;
        example = "10.97.80.1/24";
        description = "The router's LAN address with prefix.";
      };
      subnet = mkOption {
        type = types.str;
        example = "10.97.80.0/24";
        description = "The LAN as a network address with prefix.";
      };
      domain = mkOption {
        type = types.str;
        default = "internal";
        description = "Domain DHCP clients are registered under (laptop.internal).";
      };
      dhcpRange = mkOption {
        type = types.str;
        example = "10.97.80.100,10.97.80.245";
        description = "First and last address dnsmasq hands out.";
      };
      staticLeases = mkOption {
        type = types.listOf (
          types.submodule {
            options = {
              name = mkOption { type = types.str; };
              mac = mkOption {
                type = types.nullOr types.str;
                default = null;
                description = "Match by MAC; null matches the hostname the client sends.";
              };
              ip = mkOption { type = types.str; };
            };
          }
        );
        default = [ ];
        description = "Devices that always get the same address.";
      };
    };

    portForwards = mkOption {
      type = types.listOf (
        types.submodule {
          options = {
            proto = mkOption {
              type = types.enum [
                "tcp"
                "udp"
              ];
              default = "tcp";
            };
            port = mkOption { type = types.port; };
            to = mkOption {
              type = types.str;
              description = "LAN destination as \"ip:port\".";
            };
          };
        }
      );
      default = [ ];
      description = "WAN ports forwarded to machines on the LAN.";
    };

    sqm = {
      download = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "475M";
        description = ''
          CAKE limit for traffic towards the LAN, about 95% of the measured
          download speed, so the queue builds here instead of at the ISP.
          null leaves download unshaped.
        '';
      };
      upload = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "95M";
        description = "CAKE limit for traffic out of the WAN, about 95% of the measured upload speed.";
      };
      docsis = lib.mkEnableOption "cable (DOCSIS) framing overhead, e.g. Ziggo";
    };

    dnsOverrides = mkOption {
      type = types.attrsOf types.str;
      default = { };
      example = {
        "draxcloud.xyz" = "10.97.80.4";
      };
      description = ''
        Domains (and their subdomains) answered with a LAN address for every
        device, so traffic to your own servers stays inside the house. Served
        by dnsmasq, not AdGuard rewrites, which unfiltered devices would skip.
      '';
    };

    adblock = {
      onlyListed = lib.mkEnableOption ''
        ad blocking only for the devices in `adblock.devices`; every other LAN
        device gets unfiltered DNS (e.g. a housemate testing apps with ads)
      '';
      devices = mkOption {
        type = types.listOf (
          types.submodule {
            options = {
              name = mkOption { type = types.str; };
              ids = mkOption {
                type = types.listOf types.str;
                description = "Addresses AdGuard knows the device by (give LAN devices a static lease).";
              };
            };
          }
        );
        default = [ ];
        description = "Devices that get AdGuard's blocklists.";
      };
    };
  };

  config = lib.mkIf cfg.enable (
    let
      # Cable modems add 18 bytes of framing per packet, minimum 64.
      framing = lib.optionalAttrs cfg.sqm.docsis {
        OverheadBytes = 18;
        MPUBytes = 64;
        CompensationMode = "none";
      };
    in
    {
      networking = {
        useNetworkd = true;
        useDHCP = false;
        networkmanager.enable = lib.mkForce false;

        nftables.enable = true;
        firewall = {
          enable = true;
          # The LAN may reach everything on the router (DNS, DHCP, SSH, AdGuard UI);
          # the WAN only what other modules open explicitly.
          trustedInterfaces = [ cfg.lan.interface ];
          # Services open ports on every interface by default (SSH, clan's mDNS,
          # ...), which on a router includes the internet. Close them all; the LAN
          # is trusted, and the WAN or ZeroTier get only what is opened per
          # interface (networking.firewall.interfaces.<name>).
          allowedTCPPorts = lib.mkForce [ ];
          allowedUDPPorts = lib.mkForce [ ];
          allowedTCPPortRanges = lib.mkForce [ ];
          allowedUDPPortRanges = lib.mkForce [ ];
          filterForward = true;
          extraForwardRules = ''
            iifname "${cfg.lan.interface}" oifname "${cfg.wan.interface}" accept
          '';
        };

        nat = {
          enable = true;
          externalInterface = cfg.wan.interface;
          internalInterfaces = [ cfg.lan.interface ];
          forwardPorts = map (f: {
            inherit (f) proto;
            sourcePort = f.port;
            destination = f.to;
          }) cfg.portForwards;
        };
      };

      boot.kernel.sysctl = {
        "net.ipv4.conf.all.forwarding" = true;
        # AdGuard binds the LAN address before networkd has assigned it.
        "net.ipv4.ip_nonlocal_bind" = true;
      };

      systemd.network = {
        enable = true;
        networks = {
          "10-wan" = {
            matchConfig.Name = cfg.wan.interface;
            networkConfig.DHCP = "ipv4";
            # Use our own DNS, not the ISP's.
            dhcpV4Config.UseDNS = false;
            linkConfig.RequiredForOnline = "routable";
            # Upload shaping (bufferbloat). NAT lets CAKE see LAN hosts behind the
            # masquerade so each one gets a fair share; the ACK filter helps on
            # asymmetric lines.
            cakeConfig = lib.mkIf (cfg.sqm.upload != null) (
              framing
              // {
                Bandwidth = cfg.sqm.upload;
                NAT = true;
                FlowIsolationMode = "dual-src-host";
                # Splitting large packets apart cost ~10% of the upload rate on
                # hydrogen (QNAP VM) without lowering latency.
                SplitGSO = false;
                AckFilter = true;
              }
            );
          };
          "20-lan" = {
            matchConfig.Name = cfg.lan.interface;
            address = [ cfg.lan.address ];
            networkConfig.ConfigureWithoutCarrier = true;
            linkConfig.RequiredForOnline = "no";
            # Download shaping: traffic leaving towards the LAN, fair per LAN host.
            cakeConfig = lib.mkIf (cfg.sqm.download != null) (
              framing
              // {
                Bandwidth = cfg.sqm.download;
                FlowIsolationMode = "dual-dst-host";
                SplitGSO = false;
              }
            );
          };
        };
      };

      services.dnsmasq = {
        enable = true;
        resolveLocalQueries = false;
        settings = {
          interface = cfg.lan.interface;
          bind-dynamic = true;
          port = dnsmasqPort;
          # Only LAN names; everything else is AdGuard's job.
          no-resolv = true;
          # Answer these domains only from local data ("no IPv6 address" rather
          # than REFUSED, as there is no upstream to ask).
          local = map (d: "/${d}/") ([ cfg.lan.domain ] ++ lib.attrNames cfg.dnsOverrides);
          domain = cfg.lan.domain;
          expand-hosts = true;
          # /etc/hosts maps the router's own name to 127.0.0.2, which the LAN
          # mustn't see; publish its LAN address instead.
          no-hosts = true;
          address = lib.mapAttrsToList (domain: ip: "/${domain}/${ip}") cfg.dnsOverrides;
          host-record = "${config.networking.hostName}.${cfg.lan.domain},${config.networking.hostName},${lanAddress}";
          dhcp-authoritative = true;
          dhcp-range = "${cfg.lan.dhcpRange},24h";
          dhcp-option = [
            "option:router,${lanAddress}"
            "option:dns-server,${lanAddress}"
          ];
          dhcp-host = map (
            l:
            lib.concatStringsSep "," (
              lib.optional (l.mac != null) l.mac
              ++ [
                l.name
                l.ip
              ]
            )
          ) cfg.lan.staticLeases;
        };
      };

      services.adguardhome.settings = {
        dns = {
          # Answer the LAN as well as ZeroTier.
          bind_hosts = [ lanAddress ];
          upstream_dns = map (domain: "[/${domain}/]${lanAddress}:${toString dnsmasqPort}") (
            [ cfg.lan.domain ] ++ lib.attrNames cfg.dnsOverrides
          );
          # Reverse lookups for LAN addresses also come from dnsmasq.
          use_private_ptr_resolvers = true;
          local_ptr_upstreams = [ "${lanAddress}:${toString dnsmasqPort}" ];
        };
        # A device listed by its exact address beats the LAN-wide entry, so
        # only listed devices get the blocklists when onlyListed is set.
        clients.persistent =
          map (d: {
            inherit (d) name ids;
            use_global_settings = true;
            use_global_blocked_services = true;
          }) cfg.adblock.devices
          ++ lib.optional cfg.adblock.onlyListed {
            name = "rest of the LAN (unfiltered)";
            ids = [ cfg.lan.subnet ];
            use_global_settings = false;
            filtering_enabled = false;
            parental_enabled = false;
            safebrowsing_enabled = false;
            safe_search.enabled = false;
            use_global_blocked_services = true;
          };
      };
    }
  );
}
