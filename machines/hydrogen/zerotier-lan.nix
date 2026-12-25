# Home services, reachable from listed clan machines over ZeroTier when
# they're away from home.
#
# draxcloud.xyz resolves to 10.97.80.4 for clan machines everywhere (their
# DNS is AdGuard on hydrogen, over ZeroTier), and the NAS mounts use LAN IPs.
# Away from home those addresses only work through this route. The controller
# (hydrogen) gives each listed machine a fixed IPv4 on ZeroTier and pushes a
# route to the LAN via hydrogen. ZeroTier installs it with metric 5000, so at
# home the Wi-Fi/Ethernet route to the LAN still wins and nothing changes there.
#
# Every clan machine tagged server/desktop/htpc joins ZeroTier, so the route
# reaches them all. hydrogen only forwards traffic from the machines listed
# below, matched by ZeroTier MAC and IP (a non-bridge member can't send with
# another member's MAC), and only to the services listed for each. A new
# machine gets nothing behind hydrogen until it's added here.
{
  config,
  pkgs,
  lib,
  ...
}:
let
  zt = "ztz4gjzxkz";
  subnet = "10.97.81.0/24";
  gateway = "10.97.81.1";
  lanAddress = lib.head (lib.splitString "/" config.elements.router.lan.address);

  # Services behind hydrogen: an address and its TCP ports.
  server = {
    name = "server";
    addr = "10.97.80.4";
    # The same ports the WAN forwards to the server (network.nix).
    ports = [
      80
      443
      25565
    ];
  };
  # The QNAPs over NFS v4 (TCP 2049 only). They allow mounts by client IP and
  # trust the home LAN (10.97.80.*), so this traffic leaves hydrogen from its
  # LAN address (snat). The QNAPs need no ZeroTier entries; they see these
  # mounts as hydrogen.
  nas = [
    {
      name = "NAS3F26F7";
      addr = "10.97.80.2";
      ports = [ 2049 ];
      snat = true;
    }
    {
      name = "NAS51FBE9";
      addr = "10.97.80.3";
      ports = [ 2049 ];
      snat = true;
    }
  ];

  # Machines allowed through: their fixed ZeroTier IPv4 and what they reach.
  allowed = {
    beryllium = {
      ip = "10.97.81.2";
      reach = [ server ] ++ nas;
    };
    boron = {
      ip = "10.97.81.3";
      reach = [ server ];
    };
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
  assignments = lib.mapAttrs (_: a: a.ip) allowed // {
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
    lib.concatLists (
      lib.mapAttrsToList (
        m: a:
        map (t: ''
          iifname "${zt}" ether saddr ${ztMac m} ip saddr ${a.ip} ip daddr ${t.addr} tcp dport { ${
            lib.concatMapStringsSep ", " toString t.ports
          } } accept comment "${m} to ${t.name} over ZeroTier"
        '') a.reach
      ) allowed
    )
  );

  # Rewrite the source of traffic to `snat` services to hydrogen's LAN address.
  networking.nftables.tables.zerotier-lan-snat = {
    family = "ip";
    content = ''
      chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;
        ${lib.concatStrings (
          lib.concatLists (
            lib.mapAttrsToList (
              m: a:
              map (t: ''
                oifname "${config.elements.router.lan.interface}" ip saddr ${a.ip} ip daddr ${t.addr} tcp dport { ${
                  lib.concatMapStringsSep ", " toString t.ports
                } } snat to ${lanAddress} comment "${m} to ${t.name}"
              '') (lib.filter (t: t.snat or false) a.reach)
            ) allowed
          )
        )}
      }
    '';
  };
}
