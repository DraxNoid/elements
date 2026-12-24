# Private metasearch for the clan, served only over ZeroTier at
# http://hydrogen.elements.internal (name resolved by AdGuard). nginx sits in
# front to add the rams look (./searxng-rams.css) on top of SearXNG's theme.
{ config, pkgs, ... }:
let
  # Changes with the stylesheet, so browsers fetch a new one despite the long cache.
  cssVersion = builtins.substring 0 12 (builtins.hashFile "sha256" ./searxng-rams.css);
  rams = pkgs.runCommand "searxng-rams" { } ''
    mkdir -p $out
    cp ${./searxng-rams.css} $out/searxng.css
    cp ${pkgs.inter}/share/fonts/truetype/InterVariable.ttf $out/inter.ttf
  '';
in
{
  clan.core.vars.generators.searxng = {
    files.env = { };
    runtimeInputs = [ pkgs.openssl ];
    script = ''
      echo "SEARXNG_SECRET=$(openssl rand -hex 32)" > "$out/env"
    '';
  };

  services.searx = {
    enable = true;
    environmentFile = config.clan.core.vars.generators.searxng.files.env.path;
    settings = {
      general.instance_name = "elements";
      server = {
        bind_address = "127.0.0.1";
        port = 8888;
        base_url = "http://hydrogen.elements.internal/";
        secret_key = "$SEARXNG_SECRET";
        # Only clan machines can reach it, so no bot limiter (and no Redis) is needed.
        limiter = false;
        # Fetch result images through hydrogen so sites never see your IP.
        image_proxy = true;
      };
      search = {
        safe_search = 0;
        autocomplete = "duckduckgo";
      };
      ui = {
        query_in_title = false;
        center_alignment = true;
        infinite_scroll = true;
        # j/k to move between results, o to open, / to search.
        hotkeys = "vim";
        theme_args.simple_style = "light";
      };
    };
  };

  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    virtualHosts."hydrogen.elements.internal" = {
      default = true;
      locations."/" = {
        proxyPass = "http://127.0.0.1:8888";
        extraConfig = ''
          # sub_filter can only rewrite uncompressed pages.
          proxy_set_header Accept-Encoding "";
          sub_filter '</head>' '<link rel="stylesheet" href="/rams/searxng.css?v=${cssVersion}"></head>';
          sub_filter_once on;
        '';
      };
      locations."/rams/" = {
        alias = "${rams}/";
        extraConfig = "expires 7d;";
      };
    };
  };

  # ZeroTier names its interface after the network id, so this is the same on every clan machine.
  networking.firewall.interfaces.ztz4gjzxkz.allowedTCPPorts = [ 80 ];
}
