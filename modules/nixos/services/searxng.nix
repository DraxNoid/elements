# Private metasearch for the clan, served only over ZeroTier at
# http://hydrogen.elements.internal:8888 (name resolved by AdGuard).
{ config, pkgs, ... }:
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
      general.instance_name = "elements search";
      server = {
        bind_address = "::";
        port = 8888;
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
      ui.query_in_title = false;
    };
  };

  # ZeroTier names its interface after the network id, so this is the same on every clan machine.
  networking.firewall.interfaces.ztz4gjzxkz.allowedTCPPorts = [ 8888 ];
}
