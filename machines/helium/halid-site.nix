# gethalid.com: the Astro site from github:halid-app/halid-site, built by Nix
# (with the guides from github:halid-app/halid) and served by nginx on
# 127.0.0.1:8088, reached only through the Cloudflare Tunnel: nothing on the
# network can reach it directly. Replaces the halid-site Portainer stack
# (Caddy + cloudflared); the headers are the ones from its Caddyfile.
#
# A new version: `nix flake update halid-site halid`, then update helium.
# The tunnel's public hostname must point at http://127.0.0.1:8088 (it was
# http://site:8080, the container's name).
{
  config,
  pkgs,
  inputs,
  ...
}:
let
  site = pkgs.buildNpmPackage {
    pname = "halid-site";
    version = inputs.halid-site.shortRev or "dirty";
    src = inputs.halid-site;
    npmDepsHash = "sha256-2EAxOLMdSuDNx1iU0DgvO6beuqQybb9Q8TCNGlAxApk=";
    env = {
      HALID_REPO = "${inputs.halid}";
      SITE_URL = "https://gethalid.com";
      ASTRO_TELEMETRY_DISABLED = "1";
    };
    # The build asks GitHub for the latest release; without network it keeps
    # the one saved in src/data/release.json.
    installPhase = ''
      runHook preInstall
      cp -r dist $out
      runHook postInstall
    '';
  };

  # nginx drops every parent add_header in a location that sets its own, so
  # each location repeats these (the Caddyfile's headers).
  securityHeaders = ''
    add_header X-Content-Type-Options nosniff always;
    add_header Referrer-Policy strict-origin-when-cross-origin always;
    add_header Permissions-Policy "camera=(), microphone=(), geolocation=()" always;
    add_header Content-Security-Policy "default-src 'self'; script-src 'self' 'unsafe-inline' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self'; connect-src 'self'; frame-ancestors 'none'; base-uri 'self'; form-action 'none'" always;
  '';
in
{
  services.nginx.virtualHosts."gethalid.com" = {
    serverAliases = [ "www.gethalid.com" ];
    listen = [
      {
        addr = "127.0.0.1";
        port = 8088; # not 8080: UniFi's inform port
      }
    ];
    root = site;
    extraConfig = ''
      if ($host = www.gethalid.com) {
        return 301 https://gethalid.com$request_uri;
      }
      error_page 404 /404.html;
    '';
    locations = {
      "/".extraConfig = ''
        add_header Cache-Control "public, max-age=300";
        ${securityHeaders}
      '';
      "~ ^/(_astro|fonts)/".extraConfig = ''
        add_header Cache-Control "public, max-age=31536000, immutable";
        ${securityHeaders}
      '';
    };
  };

  # The tunnel, as the cloudflared container ran it (token from the stack's
  # TUNNEL_TOKEN). Outgoing only; Cloudflare sends gethalid.com through it.
  clan.core.vars.generators.halid-tunnel = {
    prompts.token = {
      description = "Cloudflare Tunnel token for gethalid.com (TUNNEL_TOKEN of the halid-site stack)";
      type = "hidden";
      persist = false;
    };
    files.env = { };
    script = ''
      echo "TUNNEL_TOKEN=$(cat "$prompts/token")" > "$out/env"
    '';
  };
  systemd.services.halid-tunnel = {
    description = "Cloudflare Tunnel for gethalid.com";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [
      "network-online.target"
      "nginx.service"
    ];
    serviceConfig = {
      ExecStart = "${pkgs.cloudflared}/bin/cloudflared tunnel --no-autoupdate run";
      EnvironmentFile = config.clan.core.vars.generators.halid-tunnel.files.env.path;
      DynamicUser = true;
      Restart = "always";
      RestartSec = 5;
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
      CapabilityBoundingSet = "";
    };
  };
}
