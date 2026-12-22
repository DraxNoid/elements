{ ... }:
{
  imports = [ ../../modules/nixos/home-manager.nix ];

  home-manager.users.deuterium = {
    imports = [ ./home.nix ];

    elements.rams.enable = true;
    # beryllium's DNS goes through AdGuard on hydrogen; let Zen use it too.
    elements.zen-browser.systemDns = true;
  };
}
