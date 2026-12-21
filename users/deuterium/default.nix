# deuterium's home-manager config, added to every machine that has the user
# (through `roles.default.extraModules` of the deuterium-user instance in clan.nix).
{ ... }:
{
  imports = [ ../../modules/nixos/home-manager.nix ];

  home-manager.users.deuterium = {
    imports = [ ./home.nix ];
  };
}
