# A whole home network in VMs: a fake ISP, hydrogen as the router (with the
# real settings from machines/hydrogen/network.nix), and a server on the LAN.
# Checks DHCP, DNS through AdGuard (blocking, LAN names, draxcloud.xyz), NAT
# to the "internet", the port forwards, and that the WAN can't get in.
#
#   nix build .#checks.x86_64-linux.router -L
#   nix run .#checks.x86_64-linux.router.driverInteractive   # poke around by hand
{ lib, ... }:
{
  name = "router";

  nodes = {
    # Hands the router a WAN address by DHCP, answers DNS as "the internet",
    # and serves a web page there.
    isp =
      { pkgs, ... }:
      {
        virtualisation.vlans = [ 1 ];
        networking = {
          interfaces = lib.mkForce {
            eth1.ipv4.addresses = [
              {
                address = "10.0.0.1";
                prefixLength = 24;
              }
            ];
          };
          firewall.enable = false;
        };
        services.dnsmasq = {
          enable = true;
          resolveLocalQueries = false;
          settings = {
            interface = "eth1";
            dhcp-range = "10.0.0.100,10.0.0.200,1h";
            address = [
              "/example.test/10.0.0.1"
              "/ads.test/10.0.0.1"
            ];
          };
        };
        services.nginx = {
          enable = true;
          virtualHosts.default.locations."/".return = "200 'hello from the internet'";
        };
        environment.systemPackages = [
          pkgs.curl
          pkgs.dnsutils
        ];
      };

    router = {
      imports = [
        ../modules/nixos/router.nix
        ../modules/nixos/services/adguardhome.nix
        ../machines/hydrogen/network.nix
      ];
      virtualisation.vlans = [
        1
        2
      ];
      networking.interfaces = lib.mkForce { };
      # SSH opens its port on every interface by default; the router must keep it LAN-only.
      services.openssh.enable = true;

      elements.router = {
        enable = true;
        wan.interface = "eth1";
        lan.interface = "eth2";
        # Upload and DOCSIS come from network.nix; also shape download here.
        sqm.download = "200M";
        # Like your phone: listed, so it gets ad blocking; the server is not.
        adblock.devices = [
          {
            name = "phone";
            ids = [ "10.97.80.30" ];
          }
        ];
        # Stand-in for the real server at .4, matched by the hostname it sends.
        lan.staticLeases = [
          {
            name = "server";
            ip = "10.97.80.4";
          }
          {
            name = "phone";
            ip = "10.97.80.30";
          }
        ];
      };

      # No real internet in the sandbox: forward to the fake ISP and skip blocklist downloads.
      # (The router's own per-domain routes to dnsmasq still apply.)
      elements.adguard.upstreams = [ "10.0.0.1" ];
      services.adguardhome.settings = {
        dns.bootstrap_dns = lib.mkForce [ "10.0.0.1" ];
        filters = lib.mkForce [ ];
        user_rules = [ "||ads.test^" ];
      };
    };

    # A listed device (ad blocking on), next to the unlisted server.
    phone =
      { pkgs, ... }:
      {
        virtualisation.vlans = [ 2 ];
        networking = {
          interfaces = lib.mkForce { };
          useNetworkd = true;
          useDHCP = false;
        };
        systemd.network.networks."10-lan" = {
          matchConfig.Name = "eth1";
          networkConfig.DHCP = "ipv4";
        };
        environment.systemPackages = [ pkgs.dnsutils ];
      };

    server =
      { pkgs, ... }:
      {
        virtualisation.vlans = [ 2 ];
        networking = {
          interfaces = lib.mkForce { };
          useNetworkd = true;
          useDHCP = false;
        };
        systemd.network.networks."10-lan" = {
          matchConfig.Name = "eth1";
          networkConfig.DHCP = "ipv4";
        };
        services.nginx = {
          enable = true;
          virtualHosts.default.locations."/".return = "200 'draxcloud server'";
        };
        networking.firewall.allowedTCPPorts = [ 80 ];
        environment.systemPackages = [
          pkgs.curl
          pkgs.dnsutils
        ];
      };
  };

  testScript = ''
    start_all()

    isp.wait_for_unit("dnsmasq.service")
    isp.wait_for_unit("nginx.service")

    router.wait_for_unit("dnsmasq.service")
    router.wait_for_unit("adguardhome.service")
    router.wait_until_succeeds("ip -4 addr show eth1 | grep -q 'inet 10.0.0.'")
    wan = router.succeed("ip -4 -o addr show eth1 | awk '{print $4}' | cut -d/ -f1").strip()

    with subtest("the server gets its static lease"):
        server.wait_until_succeeds("ip -4 addr show eth1 | grep -q 'inet 10.97.80.4/24'", timeout=90)

    with subtest("DNS goes through AdGuard on the router"):
        server.wait_until_succeeds("resolvectl dns eth1 | grep -q 10.97.80.1")
        server.wait_until_succeeds("dig +short example.test | grep -qx 10.0.0.1", timeout=60)

    with subtest("only listed devices get ad blocking"):
        phone.wait_until_succeeds("ip -4 addr show eth1 | grep -q 'inet 10.97.80.30/24'", timeout=90)
        phone.succeed("dig +short ads.test @10.97.80.1 | grep -qx 0.0.0.0")
        # The unlisted server (e.g. a housemate testing ads) gets the real answer.
        server.succeed("dig +short ads.test @10.97.80.1 | grep -qx 10.0.0.1")

    with subtest("LAN names and draxcloud.xyz resolve inside the house"):
        server.wait_until_succeeds("dig +short server.internal @10.97.80.1 | grep -qx 10.97.80.4", timeout=30)
        server.succeed("dig +short router.internal @10.97.80.1 | grep -qx 10.97.80.1")
        server.succeed("dig +short draxcloud.xyz @10.97.80.1 | grep -qx 10.97.80.4")
        server.succeed("dig +short cloud.draxcloud.xyz @10.97.80.1 | grep -qx 10.97.80.4")
        # No IPv6 override: "exists, no AAAA" (NOERROR), not REFUSED.
        server.succeed("dig AAAA draxcloud.xyz @10.97.80.1 | grep -q 'status: NOERROR'")

    with subtest("the LAN reaches the internet through NAT"):
        server.succeed("curl -sf --max-time 5 http://example.test | grep -q 'hello from the internet'")
        # The ISP saw the router's WAN address, not the LAN one.
        isp.succeed(f"grep -q '^{wan} ' /var/log/nginx/access.log")

    with subtest("port 80 is forwarded to the server"):
        isp.succeed(f"curl -sf --max-time 5 http://{wan} | grep -q 'draxcloud server'")

    with subtest("the WAN can't reach into the LAN or the router's services"):
        isp.succeed(f"ip route add 10.97.80.0/24 via {wan}")
        isp.fail("curl -sf --max-time 3 http://10.97.80.4")
        isp.fail(f"dig +time=2 +tries=1 example.test @{wan}")
        isp.fail("dig +time=2 +tries=1 example.test @10.97.80.1")
        isp.fail("dig +time=2 +tries=1 -p 53053 server.internal @10.97.80.1")
        isp.fail(f"timeout 3 bash -c '</dev/tcp/{wan}/22'")
        server.succeed("timeout 3 bash -c '</dev/tcp/10.97.80.1/22'")
        isp.fail(f"timeout 3 bash -c '</dev/tcp/{wan}/22'")
        server.succeed("timeout 3 bash -c '</dev/tcp/10.97.80.1/22'")

    with subtest("CAKE shapes both directions"):
        router.succeed("tc qdisc show dev eth1 | grep -E 'cake .*bandwidth 92Mbit.*dual-srchost.*nat.*ack-filter.*no-split-gso'")
        router.succeed("tc qdisc show dev eth1 | grep -E 'overhead 18 .*mpu 64'")
        router.succeed("tc qdisc show dev eth2 | grep -E 'cake .*bandwidth 200Mbit.*dual-dsthost'")
  '';
}
