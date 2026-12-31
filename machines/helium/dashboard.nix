# Homepage: a start page for the web UIs, with live numbers from the apps
# and the servers. LAN only, at https://home.draxcloud.xyz (as lan-hosts.nix).
#
# Server stats come from Glances: on helium (local only) and on hydrogen
# (machines/hydrogen/configuration.nix). lithium joins once it runs NixOS.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  port = config.services.homepage-dashboard.listenPort;
  glancesPort = config.services.glances.port;
  url = name: "https://${name}.draxcloud.xyz";

  glances = host: metric: {
    type = "glances";
    url = "http://${host}:${toString glancesPort}";
    version = 4;
    inherit metric;
    chart = false;
  };
in
{
  # Homepage runs as a dynamic user, so it can't read the apps' configs; this
  # gathers their API keys into an environment file systemd hands it.
  systemd.services.homepage-api-keys = {
    description = "API keys of the apps for Homepage's widgets";
    before = [ "homepage-dashboard.service" ];
    requiredBy = [ "homepage-dashboard.service" ];
    after = [
      "sonarr.service"
      "radarr.service"
      "prowlarr.service"
      "seerr.service"
    ];
    serviceConfig = {
      Type = "oneshot";
      RuntimeDirectory = "homepage-api-keys";
      RuntimeDirectoryPreserve = true;
      UMask = "0077";
    };
    path = [
      pkgs.gnused
      pkgs.jq
    ];
    script = ''
      key() { sed -n 's:.*<ApiKey>\(.*\)</ApiKey>.*:\1:p' "$1"; }
      {
        echo "HOMEPAGE_VAR_SONARR=$(key /srv/sonarr/config.xml)"
        echo "HOMEPAGE_VAR_RADARR=$(key /srv/radarr/config.xml)"
        echo "HOMEPAGE_VAR_PROWLARR=$(key /var/lib/prowlarr/config.xml)"
        # Seerr can still be rewriting its settings when this runs; wait for it.
        for _ in $(seq 30); do
          seerr=$(jq -r ".main.apiKey // empty" /var/lib/seerr/settings.json 2>/dev/null) && [ -n "$seerr" ] && break
          sleep 1
        done
        echo "HOMEPAGE_VAR_SEERR=$seerr"
      } > /run/homepage-api-keys/env
    '';
  };

  # Homepage keeps its config in memory; restart it when a deploy changes it.
  systemd.services.homepage-dashboard.restartTriggers =
    map (f: config.environment.etc."homepage-dashboard/${f}".source)
      [
        "services.yaml"
        "settings.yaml"
        "widgets.yaml"
        "bookmarks.yaml"
      ];

  services.homepage-dashboard = {
    enable = true;
    allowedHosts = "home.draxcloud.xyz";
    environmentFiles = [ "/run/homepage-api-keys/env" ];

    settings = {
      title = "elements";
      theme = "dark";
      color = "slate";
      headerStyle = "clean";
      layout = {
        Servers = {
          style = "row";
          columns = 4;
        };
        Media.style = "column";
        Downloads.style = "column";
        Home.style = "column";
      };
    };

    widgets = [
      # One summary per server, with uptime, in the top bar.
      {
        glances = {
          label = "helium";
          url = "http://127.0.0.1:${toString glancesPort}";
          version = 4;
          cpu = true;
          mem = true;
          cputemp = true;
          uptime = true;
          disk = "/srv";
        };
      }
      {
        glances = {
          label = "hydrogen";
          url = "http://10.97.80.1:${toString glancesPort}";
          version = 4;
          cpu = true;
          mem = true;
          uptime = true;
          disk = "/";
        };
      }
      {
        datetime = {
          text_size = "xl";
          format = {
            dateStyle = "long";
            timeStyle = "short";
          };
        };
      }
      {
        search = {
          provider = "custom";
          url = "http://hydrogen.internal/search?q=";
          target = "_blank";
        };
      }
    ];

    services = [
      {
        Servers = [
          {
            "helium" = {
              description = "Server (10.97.80.3)";
              icon = "nixos.svg";
              widget = glances "127.0.0.1" "info";
            };
          }
          {
            "helium CPU" = {
              icon = "mdi-cpu-64-bit";
              widget = glances "127.0.0.1" "cpu";
            };
          }
          {
            "helium memory" = {
              icon = "mdi-memory";
              widget = glances "127.0.0.1" "memory";
            };
          }
          {
            "helium SSD" = {
              icon = "mdi-harddisk";
              widget = glances "127.0.0.1" "fs:/srv";
            };
          }
          {
            # The fan page (fans.nix): the curve or a fixed speed.
            "helium fans" = {
              href = url "fans";
              icon = "mdi-fan";
              widget = {
                type = "customapi";
                url = "http://127.0.0.1:8097/status.json";
                refreshInterval = 5000;
                mappings = [
                  {
                    field = "mode";
                    label = "Mode";
                    remap = [
                      {
                        value = "auto";
                        to = "Curve";
                      }
                      {
                        any = true;
                        to = "Manual";
                      }
                    ];
                  }
                  {
                    field = "fan1";
                    label = "Fan";
                    format = "number";
                    suffix = "rpm";
                  }
                  {
                    field = "cpu";
                    label = "CPU";
                    format = "number";
                    suffix = "°C";
                  }
                  {
                    field = "disk";
                    label = "Disks";
                    format = "number";
                    suffix = "°C";
                  }
                ];
              };
            };
          }
          {
            "hydrogen" = {
              description = "Router (10.97.80.1)";
              icon = "nixos.svg";
              widget = glances "10.97.80.1" "info";
            };
          }
          {
            "hydrogen CPU" = {
              icon = "mdi-cpu-64-bit";
              widget = glances "10.97.80.1" "cpu";
            };
          }
          {
            "hydrogen memory" = {
              icon = "mdi-memory";
              widget = glances "10.97.80.1" "memory";
            };
          }
          {
            "hydrogen disk" = {
              icon = "mdi-harddisk";
              widget = glances "10.97.80.1" "fs:/";
            };
          }
        ];
      }
      {
        Media = [
          {
            Jellyfin = {
              href = url "jellyfin";
              icon = "jellyfin.svg";
              description = "Films and shows";
            };
          }
          {
            Seerr = {
              href = url "seerr";
              icon = "jellyseerr.svg";
              description = "Requests";
              widget = {
                type = "seerr";
                url = "http://127.0.0.1:${toString config.services.seerr.port}";
                key = "{{HOMEPAGE_VAR_SEERR}}";
              };
            };
          }
          {
            Immich = {
              href = url "photos";
              icon = "immich.svg";
              description = "Photos";
            };
          }
        ];
      }
      {
        Downloads = [
          {
            Sonarr = {
              href = url "sonarr";
              icon = "sonarr.svg";
              widget = {
                type = "sonarr";
                url = "http://127.0.0.1:${toString config.services.sonarr.settings.server.port}";
                key = "{{HOMEPAGE_VAR_SONARR}}";
              };
            };
          }
          {
            Radarr = {
              href = url "radarr";
              icon = "radarr.svg";
              widget = {
                type = "radarr";
                url = "http://127.0.0.1:${toString config.services.radarr.settings.server.port}";
                key = "{{HOMEPAGE_VAR_RADARR}}";
              };
            };
          }
          {
            Prowlarr = {
              href = url "prowlarr";
              icon = "prowlarr.svg";
              widget = {
                type = "prowlarr";
                url = "http://127.0.0.1:${toString config.services.prowlarr.settings.server.port}";
                key = "{{HOMEPAGE_VAR_PROWLARR}}";
              };
            };
          }
          {
            qui = {
              href = url "qui";
              icon = "qbittorrent.svg";
              description = "qBittorrent, behind Proton VPN";
            };
          }
          {
            slskd = {
              href = url "slskd";
              icon = "slskd.svg";
              description = "Soulseek, behind Proton VPN";
            };
          }
        ];
      }
      {
        Home = [
          {
            "Home Assistant" = {
              href = url "ha";
              icon = "home-assistant.svg";
            };
          }
          {
            AdGuard = {
              href = url "adguard";
              icon = "adguard-home.svg";
              description = "DNS filtering";
            };
          }
          {
            UniFi = {
              href = url "unifi";
              icon = "unifi.svg";
              description = "Access points";
            };
          }
          {
            Vaultwarden = {
              href = url "vaultwarden";
              icon = "vaultwarden.svg";
              description = "Passwords";
            };
          }
        ];
      }
    ];
  };

  # Stats for the Servers row; only Homepage, on this machine, asks.
  services.glances = {
    enable = true;
    package = pkgs.callPackage ../../pkgs/glances4.nix { };
    extraArgs = [
      "--webserver"
      "--disable-webui"
      "--bind"
      "127.0.0.1"
    ];
  };

  services.nginx.virtualHosts."home.draxcloud.xyz" = {
    useACMEHost = "draxcloud.xyz";
    forceSSL = true;
    extraConfig = ''
      allow 10.97.80.0/24;
      allow 10.97.81.0/24;
      deny all;
    '';
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString port}";
      proxyWebsockets = true;
    };
  };
}
