# Minecraft servers and Core Keeper, as containers: the modpacks are
# Forge/NeoForge/CurseForge, which the itzg image installs and updates well
# (nixpkgs' Minecraft support is mostly vanilla/Paper/Fabric).
#
# None start at boot (several want 16-38 GB of RAM). Start one with
#   systemctl start podman-mc-stoneblock4
# Players join <name>.draxcloud.xyz: Gate takes port 25565 and routes by
# hostname to the container of that name on the "minecraft" network, or
# shows "Server is offline" if it isn't running.
#
# Worlds and server files live in /srv/minecraft/<name> on the SSD
# (snapshotted hourly); modpack zips in /srv/minecraft/modpacks.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  servers = {
    test = {
      image = "itzg/minecraft-server";
      env = {
        TYPE = "PAPER";
        MOTD = "Test";
        MEMORY = "3G";
      };
    };
    build = {
      image = "itzg/minecraft-server:java17-alpine";
      env = {
        TYPE = "PAPER";
        VERSION = "1.19.2";
        MOTD = "Build Routlette";
        MEMORY = "4G";
      };
    };
    skyfactory4 = {
      image = "itzg/minecraft-server:java8-openj9";
      env = {
        TYPE = "CURSEFORGE";
        MOTD = "Sky Factory 4";
        MEMORY = "8G";
        CF_SERVER_MOD = "/modpacks/SkyFactory-4_Server_4_2_4.zip";
      };
    };
    stoneblock3 = {
      image = "itzg/minecraft-server:java17-jdk";
      curseforge = true;
      env = {
        TYPE = "AUTO_CURSEFORGE";
        CF_SLUG = "ftb-stoneblock-3";
        MEMORY = "16G";
        USE_AIKAR_FLAGS = "true";
      };
    };
    vaulthunters3 = {
      image = "itzg/minecraft-server:java17";
      env = {
        TYPE = "FORGE";
        VERSION = "1.18.2";
        FORGE_VERSION = "40.1.93";
        MOTD = "VAULT HUNTER 3 LETS GOOOOOOOOO";
        MEMORY = "38G";
        GENERIC_PACK = "/modpacks/Vault+Hunters+3rd+Edition+-+0.0.1+-+Server.zip";
        USE_AIKAR_FLAGS = "true";
      };
    };
    dawncraft = {
      image = "itzg/minecraft-server:java17";
      env = {
        TYPE = "FORGE";
        VERSION = "1.18.2";
        FORGE_VERSION = "40.2.9";
        MOTD = "DawnCraft BABY";
        MEMORY = "16G";
        GENERIC_PACK = "/modpacks/DawnCraft+1.26+Serverpack.zip";
        USE_AIKAR_FLAGS = "true";
      };
    };
    prominence2 = {
      image = "itzg/minecraft-server:java17";
      curseforge = true;
      env = {
        TYPE = "AUTO_CURSEFORGE";
        CF_SLUG = "prominence-2-fabric";
        MOTD = "PROMINENCE II :)";
        MEMORY = "16G";
        USE_AIKAR_FLAGS = "true";
      };
    };
    stoneblock4 = {
      image = "itzg/minecraft-server:java21-graalvm";
      curseforge = true;
      env = {
        TYPE = "AUTO_CURSEFORGE";
        CF_SLUG = "ftb-stoneblock-4";
        MEMORY = "16G";
        USE_AIKAR_FLAGS = "true";
      };
    };
  };

  gateConfig = pkgs.writeText "gate.yml" (
    builtins.toJSON {
      config = {
        bind = "0.0.0.0:25565";
        lite = {
          enabled = true;
          routes = [
            {
              host = "*.draxcloud.xyz";
              backend = "$1:25565";
              fallback = {
                motd = "§cServer is offline.\n§eCheck back later!";
                version = {
                  name = "§cTry again later!";
                  protocol = -1;
                };
              };
            }
          ];
        };
      };
    }
  );
in
{
  virtualisation.podman = {
    enable = true;
    autoPrune.enable = true;
  };
  virtualisation.oci-containers.backend = "podman";

  # AUTO_CURSEFORGE packs download through the CurseForge API.
  clan.core.vars.generators.curseforge = {
    prompts.api-key = {
      description = "CurseForge API key (CF_API_KEY from the Minecraft stacks)";
      type = "hidden";
      persist = false;
    };
    files.env = { };
    script = ''
      printf 'CF_API_KEY=%s\n' "$(cat "$prompts/api-key")" > "$out/env"
    '';
  };

  virtualisation.oci-containers.containers =
    lib.mapAttrs' (
      name: s:
      lib.nameValuePair "mc-${name}" {
        image = s.image;
        autoStart = false;
        environment = {
          EULA = "TRUE";
          TZ = config.time.timeZone;
        }
        // s.env;
        environmentFiles = lib.optional (s.curseforge or false
        ) config.clan.core.vars.generators.curseforge.files.env.path;
        volumes = [
          "/srv/minecraft/${name}:/data"
          "/srv/minecraft/modpacks:/modpacks:ro"
        ];
        extraOptions = [
          "--network=minecraft"
          "--network-alias=${name}"
          "--stop-timeout=120"
        ];
      }
    ) servers
    // {
      gate = {
        image = "ghcr.io/minekube/gate:latest";
        ports = [ "25565:25565" ];
        volumes = [ "${gateConfig}:/config.yml:ro" ];
        extraOptions = [ "--network=minecraft" ];
      };

      core-keeper = {
        image = "escaping/core-keeper-dedicated:latest";
        autoStart = false;
        ports = [ "27015:27015/udp" ];
        volumes = [
          "/srv/core-keeper/files:/home/steam/core-keeper-dedicated"
          "/srv/core-keeper/data:/home/steam/core-keeper-data"
        ];
        extraOptions = [ "--stop-timeout=120" ];
      };
    };

  systemd.services =
    lib.mapAttrs' (
      name: _:
      lib.nameValuePair "podman-mc-${name}" {
        requires = [ "podman-network-minecraft.service" ];
        after = [ "podman-network-minecraft.service" ];
      }
    ) servers
    // {
      # The network Gate and the servers share, so Gate finds them by name.
      podman-network-minecraft = {
        wantedBy = [ "multi-user.target" ];
        after = [ "podman.service" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          ${pkgs.podman}/bin/podman network exists minecraft || \
            ${pkgs.podman}/bin/podman network create minecraft
        '';
      };
      podman-gate = {
        requires = [ "podman-network-minecraft.service" ];
        after = [ "podman-network-minecraft.service" ];
      };
    };

  networking.firewall = {
    allowedTCPPorts = [ 25565 ];
    allowedUDPPorts = [ 27015 ];
  };
}
