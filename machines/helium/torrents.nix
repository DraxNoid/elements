# qBittorrent and slskd behind Proton VPN, in place of gluetun.
#
# Both run in the network namespace "vpn", whose only way out is the
# WireGuard tunnel: if the tunnel is down they have no internet at all, so
# nothing can leak. Their web UIs are reached from the LAN through a veth
# pair (helium 10.200.0.1 <-> namespace 10.200.0.2), proxied by nginx on the
# old ports (qBittorrent 8090, slskd 5030).
#
# Proton forwards one port (NAT-PMP, changes now and then); proton-natpmp
# keeps it open and tells qBittorrent, as the gluetun port manager did.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  ns = "vpn";
  hostIp = "10.200.0.1";
  nsIp = "10.200.0.2";
  qbtPort = 8090;
  slskdPort = 5030;
  inNamespace = {
    after = [ "proton-vpn.service" ];
    bindsTo = [ "proton-vpn.service" ];
    serviceConfig.NetworkNamespacePath = "/run/netns/${ns}";
    # `ip netns exec` swaps in /etc/netns/<ns>/resolv.conf, systemd's
    # NetworkNamespacePath doesn't: without this the apps ask 127.0.0.53,
    # which doesn't exist inside the namespace, and trackers fail with
    # "Host not found". Proton's DNS also keeps lookups inside the VPN.
    serviceConfig.BindReadOnlyPaths = [ "/etc/netns/${ns}/resolv.conf:/etc/resolv.conf" ];
  };
in
{
  # The Proton WireGuard config: account.protonvpn.com -> WireGuard, pick an
  # Amsterdam server, turn NAT-PMP (port forwarding) on, download the file.
  clan.core.vars.generators.proton-vpn = {
    prompts.config = {
      description = "Proton VPN WireGuard config file (with NAT-PMP / port forwarding on)";
      type = "multiline-hidden";
      persist = true;
    };
  };

  systemd.services.proton-vpn = {
    description = "Network namespace ${ns} with Proton VPN as its only way out";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = with pkgs; [
      iproute2
      wireguard-tools
      gnugrep
      gawk
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      conf=${config.clan.core.vars.generators.proton-vpn.files.config.path}
      ip netns del ${ns} 2>/dev/null || true
      ip link del veth-${ns} 2>/dev/null || true
      ip netns add ${ns}
      ip -n ${ns} link set lo up

      # Path for the web UIs, nothing else.
      ip link add veth-${ns} type veth peer name veth0 netns ${ns}
      ip addr add ${hostIp}/30 dev veth-${ns}
      ip link set veth-${ns} up
      ip -n ${ns} addr add ${nsIp}/30 dev veth0
      ip -n ${ns} link set veth0 up

      # The tunnel: created here so its UDP socket uses helium's network,
      # then moved into the namespace, where it is the default route.
      ip link add wg0 type wireguard
      # `wg setconf` takes only the WireGuard keys; drop the wg-quick ones.
      # (Not `wg-quick strip`: it insists on a file named <iface>.conf.)
      (umask 077; grep -viE '^ *(Address|DNS|MTU|Table|PreUp|PostUp|PreDown|PostDown|SaveConfig) *=' "$conf" > /run/proton-vpn.wg)
      wg setconf wg0 /run/proton-vpn.wg
      rm -f /run/proton-vpn.wg
      wg show wg0 peers | grep -q . || { echo "wg0 has no peer" >&2; exit 1; }
      ip link set wg0 netns ${ns}
      for a in $(grep -i '^ *Address' "$conf" | cut -d= -f2 | tr ',' ' '); do
        ip -n ${ns} addr add "$a" dev wg0
      done
      ip -n ${ns} link set wg0 up
      ip -n ${ns} route add default dev wg0

      mkdir -p /etc/netns/${ns}
      dns=$(grep -i '^ *DNS' "$conf" | cut -d= -f2 | tr -d ' ' | cut -d, -f1)
      echo "nameserver ''${dns:-10.2.0.1}" > /etc/netns/${ns}/resolv.conf
    '';
    preStop = ''
      ${pkgs.iproute2}/bin/ip netns del ${ns} || true
      ${pkgs.iproute2}/bin/ip link del veth-${ns} || true
    '';
  };

  services.qbittorrent = {
    enable = true;
    profileDir = "/srv/qbittorrent";
    webuiPort = qbtPort;
    group = "media";
  };
  systemd.services.qbittorrent = lib.recursiveUpdate inNamespace {
    serviceConfig.UMask = lib.mkForce "0002";
  };

  # Keep Proton's forwarded port open (the mapping lasts 60 s) and point
  # qBittorrent at it. Needs "Bypass authentication for clients on
  # localhost" in qBittorrent's Web UI settings, as with gluetun.
  systemd.services.proton-natpmp = lib.recursiveUpdate inNamespace {
    description = "Proton VPN port forwarding for qBittorrent";
    wantedBy = [ "multi-user.target" ];
    after = [ "qbittorrent.service" ];
    path = with pkgs; [
      libnatpmp
      curl
      gnugrep
      gawk
    ];
    serviceConfig.Restart = "always";
    serviceConfig.RestartSec = 10;
    script = ''
      last=""
      while true; do
        natpmpc -a 1 0 udp 60 -g 10.2.0.1 >/dev/null
        port=$(natpmpc -a 1 0 tcp 60 -g 10.2.0.1 | awk '/Mapped public port/ {print $4; exit}')
        if [ -z "$port" ]; then
          echo "no port from Proton"; exit 1
        fi
        if [ "$port" != "$last" ]; then
          curl -fsS --data-urlencode "json={\"listen_port\":$port}" \
            http://127.0.0.1:${toString qbtPort}/api/v2/app/setPreferences \
            && { echo "forwarded port $port"; last=$port; }
        fi
        sleep 45
      done
    '';
  };

  # Soulseek, for Lidarr. Its own listening port isn't forwarded (Proton
  # gives one port), as under gluetun.
  clan.core.vars.generators.slskd = {
    prompts = {
      slsk-username.description = "Soulseek username (as in the slskd container)";
      slsk-password = {
        description = "Soulseek password";
        type = "hidden";
      };
      web-username.description = "Username for the slskd web UI";
      web-password = {
        description = "Password for the slskd web UI";
        type = "hidden";
      };
    };
    files.env = { };
    script = ''
      {
        echo "SLSKD_SLSK_USERNAME=$(cat "$prompts/slsk-username")"
        echo "SLSKD_SLSK_PASSWORD=$(cat "$prompts/slsk-password")"
        echo "SLSKD_USERNAME=$(cat "$prompts/web-username")"
        echo "SLSKD_PASSWORD=$(cat "$prompts/web-password")"
      } > "$out/env"
    '';
  };
  services.slskd = {
    enable = true;
    group = "media";
    environmentFile = config.clan.core.vars.generators.slskd.files.env.path;
    domain = null;
    settings = {
      remote_configuration = true;
      soulseek.listen_port = 50300;
      web.port = slskdPort;
      directories = {
        downloads = "/data/torrents/slskd/complete";
        incomplete = "/data/torrents/slskd/incomplete";
      };
      shares.directories = [ "/data/media/music" ];
    };
  };
  systemd.tmpfiles.settings."10-slskd" =
    lib.genAttrs
      [ "/data/torrents/slskd" "/data/torrents/slskd/complete" "/data/torrents/slskd/incomplete" ]
      (_: {
        d = {
          mode = "2775";
          user = "slskd";
          group = "media";
        };
      });
  systemd.services.slskd = lib.recursiveUpdate inNamespace {
    serviceConfig.UMask = lib.mkForce "0002";
  };

  # The web UIs on the LAN, on their old ports.
  services.nginx.virtualHosts = {
    qbittorrent = {
      listen = [
        {
          addr = "0.0.0.0";
          port = qbtPort;
        }
      ];
      locations."/".proxyPass = "http://${nsIp}:${toString qbtPort}";
    };
    slskd = {
      listen = [
        {
          addr = "0.0.0.0";
          port = slskdPort;
        }
      ];
      locations."/" = {
        proxyPass = "http://${nsIp}:${toString slskdPort}";
        proxyWebsockets = true;
      };
    };
  };
  networking.firewall.interfaces.lan.allowedTCPPorts = [
    qbtPort
    slskdPort
  ];
}
