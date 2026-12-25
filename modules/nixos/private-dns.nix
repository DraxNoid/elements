# Private DNS for clan machines: every lookup goes to AdGuard Home on hydrogen
# over the encrypted ZeroTier tunnel, so the machine gets ad blocking at home
# and away. If hydrogen doesn't answer in time, Quad9 over DoH takes over
# (decided per query, so ad blocking returns as soon as hydrogen is back).
{ lib, ... }:
{
  networking = {
    # Don't hand DHCP-provided DNS (the router, hotel Wi-Fi, ...) to resolved:
    # it would get a routing domain and a default route, so queries would leak
    # around dnsproxy in plaintext. Only 127.0.0.1:5335.
    networkmanager.dns = lib.mkForce "none";
    # dns=none only covers resolv.conf; this stops NetworkManager from also
    # pushing each connection's DNS to resolved over D-Bus.
    networkmanager.settings.main.systemd-resolved = false;
    # resolved hands everything to the local dnsproxy below.
    nameservers = [ "127.0.0.1:5335" ];
  };

  services.dnsproxy = {
    enable = true;
    settings = {
      listen-addrs = [ "127.0.0.1" ];
      listen-ports = [ 5335 ];
      upstream = [
        "[${lib.fileContents ../../vars/shared/zerotier-ip-hydrogen-zerotier/ip/value}]:53"
      ];
      fallback = [
        "https://dns.quad9.net/dns-query"
        "tls://dns.quad9.net"
      ];
      bootstrap = [
        "9.9.9.9:53"
        "149.112.112.112:53"
      ];
      timeout = "2s";
      # No cache here: answers cached during a fallback would keep bypassing
      # AdGuard after hydrogen is back. AdGuard and resolved cache anyway.
      cache = false;
    };
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      # Quad9 validates DNSSEC upstream; validating again here breaks on AdGuard's blocked answers.
      DNSSEC = "false";
      # Only talks to dnsproxy on localhost, which does the encrypting.
      DNSOverTLS = "false";
      Domains = [ "~." ];
      # Empty, so resolved never falls back to its built-in servers.
      FallbackDNS = [ ];
      LLMNR = "false";
    };
  };
}
