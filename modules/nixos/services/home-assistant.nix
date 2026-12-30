# Home Assistant with Matter over Thread (the IKEA lamps), on the router.
# Web UI on port 8123: http://hydrogen.internal:8123 from the LAN, or
# http://hydrogen.elements.internal:8123 over ZeroTier.
#
# The Thread radio is a Sonoff Dongle-PMG24 flashed with OpenThread RCP
# firmware (460800 baud, no flow control), plugged into the QNAP and passed
# through to the VM. Home Assistant talks to the lamps through matter-server,
# which reaches them over the border router's wpan0 interface.
#
# After the first deploy, in the UI: add the Matter integration
# (ws://localhost:5580/ws) and the OpenThread Border Router integration
# (http://127.0.0.1:8081), then in the companion app on the phone sync the
# Thread credentials before pairing a lamp.
{ config, lib, pkgs, ... }:
let
  cfg = config.elements.homeAssistant;
  lan = config.elements.router.lan.interface;
  thread = config.services.openthread-border-router.interfaceName;
in
{
  options.elements.homeAssistant.threadRadio = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    example = "/dev/serial/by-id/usb-SONOFF_Dongle_Plus_MG24_xxxx-if00-port0";
    description = ''
      Serial port of the Thread radio (use the stable /dev/serial/by-id/ name).
      The border router only runs once this is set.
    '';
  };

  config = lib.mkMerge [
    {
      services.home-assistant = {
        enable = true;
        extraComponents = [
          # Onboarding and the defaults it expects.
          "default_config"
          "met"
          "esphome"
          "isal"
          # The lamps.
          "matter"
          "thread"
          "otbr"
          # The living room's LSC Smart Connect lights (Tuya, via Smart Life).
          "tuya"
        ];
        config = {
          default_config = { };
          # Let automations, scenes and scripts be edited in the UI.
          "automation ui" = "!include automations.yaml";
          "scene ui" = "!include scenes.yaml";
          "script ui" = "!include scripts.yaml";
        };
      };

      # The includes above fail if the files don't exist yet.
      systemd.tmpfiles.rules = map (f: "f ${config.services.home-assistant.configDir}/${f} 0644 hass hass") [
        "automations.yaml"
        "scenes.yaml"
        "scripts.yaml"
      ];

      # ha.draxcloud.xyz is proxied by nginx on helium (machines/helium/lan-hosts.nix).
      # Home Assistant has moved its http settings out of the YAML (which it
      # now ignores for them) into .storage/http, so trust the proxy there.
      systemd.services.home-assistant.preStart = lib.mkAfter ''
        f=${config.services.home-assistant.configDir}/.storage/http
        if [ -f "$f" ]; then
          ${lib.getExe pkgs.jq} '.data.stable += {use_x_forwarded_for: true, trusted_proxies: ["10.97.80.3", "10.97.80.4"]}' "$f" > "$f.tmp"
          mv "$f.tmp" "$f"
        fi
      '';

      # Speaks Matter to the lamps for Home Assistant; only reachable locally.
      services.matter-server = {
        enable = true;
        # It has no authentication and the LAN is trusted on the router, so
        # only Home Assistant (on this machine) may talk to it.
        extraArgs.listen-address = [
          "127.0.0.1"
          "::1"
        ];
        # One certificate in the CSA's list doesn't parse with this
        # cryptography version ("ParseError ... signature_alg"), and 8.1.2
        # aborts its whole startup over it, so port 5580 never opens. Skip
        # the bad one instead.
        package = pkgs.python-matter-server.overridePythonAttrs (old: {
          postPatch =
            let
              load = "cert = x509.load_pem_x509_certificate(pem_certificate.encode())";
              guarded = lib.concatStringsSep "\n" [
                "        try:"
                "            ${load}"
                "        except ValueError as err:"
                "            LOGGER.warning(\"Skipping unparsable PAA certificate %s: %s\", subject, err)"
                "            return False"
              ];
            in
            (old.postPatch or "")
            + ''
              substituteInPlace matter_server/server/helpers/paa_certificates.py \
                --replace-fail ${lib.escapeShellArg "        ${load}"} ${lib.escapeShellArg guarded}
            '';
        });
      };

      # Firmware updates for Matter devices: matter-server starts this OTA
      # provider (by name, from PATH) to serve the image to the device.
      systemd.services.matter-server.path = [
        (pkgs.callPackage ../../../pkgs/chip-ota-provider-app.nix { })
      ];

      # The LAN is trusted on the router; from away, over ZeroTier or
      # Tailscale (the phone: http://hydrogen.taile6540d.ts.net:8123).
      networking.firewall.interfaces.ztz4gjzxkz.allowedTCPPorts = [ 8123 ];
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 8123 ];
    }

    (lib.mkIf (cfg.threadRadio != null) {
      services.openthread-border-router = {
        enable = true;
        # Advertise the Thread network's route to the LAN, so the phone can
        # reach a lamp while pairing it.
        backboneInterfaces = [ lan ];
        radio = {
          device = cfg.threadRadio;
          baudRate = 460800;
          flowControl = false;
        };
      };

      # Thread devices are ours (the mesh is encrypted with the network key):
      # let them reach matter-server and the border router's SRP/DNS services.
      networking.firewall.trustedInterfaces = [ thread ];
      networking.firewall.extraForwardRules = ''
        iifname "${lan}" oifname "${thread}" accept
        iifname "${thread}" oifname "${lan}" accept
      '';
    })
  ];
}
