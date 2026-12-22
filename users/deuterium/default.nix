{ ... }:
{
  imports = [ ../../modules/nixos/home-manager.nix ];

  home-manager.users.deuterium = {
    imports = [ ./home.nix ];
  };
}
