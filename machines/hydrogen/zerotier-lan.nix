# The home server, reachable from listed clan machines over ZeroTier when
# they're away from home.
#
# draxcloud.xyz resolves to 10.97.80.4 for clan machines everywhere (their
# DNS is AdGuard on hydrogen, over ZeroTier). Away from home that address only
# works through this route. The controller (hydrogen) gives each listed
# machine a fixed IPv4 on ZeroTier and pushes a route to the LAN via hydrogen.
# ZeroTier installs it with metric 5000, so at home the Wi-Fi/Ethernet route to
# the LAN still wins and nothing changes there.
#
# Every clan machine tagged server/desktop/htpc joins ZeroTier, so the route
# reaches them all. hydrogen only forwards traffic from the machines listed
# below, matched by ZeroTier MAC and IP (a non-bridge member can't send with
# another member's MAC), and only to the server's public ports. A new machine
# gets nothing behind hydrogen until it's added here.
{ pkgs, lib, ... }:
let
  zt = "ztz4gjzxkz";
  subnet = "10.97.81.0/24";
  gateway = "10.97.81.1";
  server = "10.97.80.4";
  # The same ports the WAN forwards to the server (network.nix).
  serverPorts = [
    80
    443
    25565
  ];

  # Machines allowed through, with their fixed ZeroTier IPv4.
  allowed = {
    beryllium = "10.97.81.2";
    boron = "10.97.81.3";
  };

  networkId = lib.fileContents ../../vars/shared/zerotier-network-zerotier/network-id/value;
  ztIp6 = m: lib.fileContents ../../vars/shared/zerotier-ip-${m}-zerotier/ip/value;

  # The 10-hex-digit node ID is the end of the machine's rfc4193 address.
  nodeId =
    m:
    let
      hex = lib.replaceStrings [ ":" ] [ "" ] (ztIp6 m);
    in
    lib.substring (lib.stringLength hex - 10) 10 hex;

  byte = s: i: lib.fromHexString (lib.substring (2 * i) 2 s);
  hex2 = n: lib.toLower (lib.fixedWidthString 2 "0" (lib.toHexString n));

  # ZeroTier's MAC for a node on this network (MAC::fromAddress in ZeroTier).
  ztMac =
    m:
    let
      node = nodeId m;
      first =
        let
          a = lib.bitOr (lib.bitAnd (byte networkId 7) 254) 2;
        in
        if a == 82 then 50 else a;
      # Node bytes 0..4, each XORed with network ID bytes 6..2.
      rest = map (i: hex2 (lib.bitXor (byte node i) (byte networkId (6 - i)))) [
        0
        1
        2
        3
        4
      ];
    in
    lib.concatStringsSep ":" ([ (hex2 first) ] ++ rest);

  # Members whose fixed IPv4 the controller hands out, hydrogen included.
  assignments = allowed // {
    hydrogen = gateway;
  };
in
{
  clan.core.zerotier.networks.zerotier.settings.routes = lib.mkForce [
    {
      target = subnet;
      via = null;
    }
    {
      target = "10.97.80.0/24";
      via = gateway;
    }
  ];

  # Fixed addresses through the controller's API (the clan module only
  # authorizes members). Re-run whenever ZeroTier restarts.
  systemd.services.zerotier-lan-addresses = {
    description = "Fixed ZeroTier IPv4 addresses for the LAN route";
    wantedBy = [ "multi-user.target" ];
    after = [ "zerotierone.service" ];
    requires = [ "zerotierone.service" ];
    partOf = [ "zerotierone.service" ];
    path = [ pkgs.curl ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      token=$(cat /var/lib/zerotier-one/authtoken.secret)
      assign() {
        # The controller takes a moment after ZeroTier starts.
        for _ in $(seq 30); do
          if curl -sf -X POST -H "X-ZT1-AUTH: $token" \
            -d "{\"authorized\": true, \"ipAssignments\": [\"$2\"]}" \
            "http://localhost:9993/controller/network/${networkId}/member/$1" >/dev/null; then
            return 0
          fi
          sleep 2
        done
        echo "could not assign $2 to member $1" >&2
        return 1
      }
      ${lib.concatStringsSep "\n" (
        lib.mapAttrsToList (m: ip: "assign ${nodeId m} ${ip}  # ${m}") assignments
      )}
    '';
  };

  networking.firewall.extraForwardRules = lib.concatStrings (
    lib.mapAttrsToList (m: ip: ''
      iifname "${zt}" ether saddr ${ztMac m} ip saddr ${ip} ip daddr ${server} tcp dport { ${
        lib.concatMapStringsSep ", " toString serverPorts
      } } accept comment "${m} over ZeroTier"
    '') allowed
  );
}
