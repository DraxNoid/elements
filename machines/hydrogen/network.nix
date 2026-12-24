# Hydrogen's home network, carried over from the OPNsense config (Dec 2026).
# Shared by hydrogen itself and the router VM test, so the test checks these
# exact values. Interfaces and `enable` are set where the hardware is known.
{
  elements.router = {
    lan = {
      address = "10.97.80.1/24";
      domain = "internal";
      dhcpRange = "10.97.80.100,10.97.80.245";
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
  services.adguardhome.settings.filtering.rewrites = [
    {
      domain = "draxcloud.xyz";
      answer = "10.97.80.4";
      enabled = true;
    }
    {
      domain = "*.draxcloud.xyz";
      answer = "10.97.80.4";
      enabled = true;
    }
  ];
}
