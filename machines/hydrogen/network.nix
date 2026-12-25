# Hydrogen's home network, carried over from the OPNsense config (Dec 2026).
# Shared by hydrogen itself and the router VM test, so the test checks these
# exact values. Interfaces and `enable` are set where the hardware is known.
{ lib, ... }:
let
  ztIp = m: lib.fileContents ../../vars/shared/zerotier-ip-${m}-zerotier/ip/value;
in
{
  elements.router = {
    lan = {
      address = "10.97.80.1/24";
      subnet = "10.97.80.0/24";
      domain = "internal";
      dhcpRange = "10.97.80.100,10.97.80.245";
      # Devices with ad blocking (see adblock below) need a fixed address.
      staticLeases = [
        {
          name = "pixel";
          mac = "64:9d:38:c6:6f:a2";
          ip = "10.97.80.20";
        }
      ];
    };
    # Ziggo cable (gigabit plan). Measured on hydrogen, 25 Dec 2026:
    # - upload: 96 Mbit/s unshaped, ping up to 48 ms under load; CAKE at 92M
    #   gives 78 Mbit/s with ping 13 ms average, 18 ms max.
    # - download: 709 Mbit/s on hydrogen (QNAP VM, VirtIO). Shaping it at
    #   650M made things worse (CPU steal on the QNAP; the remaining lag on
    #   the laptop comes from Wi-Fi, which router-side CAKE can't fix), so
    #   download stays unshaped.
    sqm = {
      docsis = true;
      upload = "92M";
    };

    # Ad blocking only for clan machines (by their ZeroTier address, home or
    # away) and these devices; the rest of the LAN, e.g. a housemate testing
    # apps with ads, gets unfiltered DNS.
    adblock = {
      onlyListed = true;
      devices = [
        {
          name = "clan machines";
          ids = map ztIp [
            "beryllium"
            "boron"
          ];
        }
        {
          name = "pixel";
          ids = [ "10.97.80.20" ];
        }
        # TV and MacBook: give each a static lease above (by MAC), then list
        # it here the same way.
      ];
    };

    # nginx (draxcloud.xyz) and the Minecraft server on 10.97.80.4.
    portForwards = [
      {
        port = 80;
        to = "10.97.80.4:80";
      }
      {
        port = 443;
        to = "10.97.80.4:443";
      }
      {
        port = 25565;
        to = "10.97.80.4:25565";
      }
    ];
  };

  # Inside the house draxcloud.xyz goes straight to the server, not out and
  # back through the WAN address (OPNsense had this as an Unbound override).
  elements.router.dnsOverrides."draxcloud.xyz" = "10.97.80.4";
}
