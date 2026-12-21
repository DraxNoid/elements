# home-manager as a NixOS module, with the settings shared by every user.
# Imported by each user under users/ that has a home-manager config.
{ self, inputs, ... }:
{
  imports = [ inputs.home-manager.nixosModules.default ];

  home-manager = {
    extraSpecialArgs = { inherit self inputs; };
    useGlobalPkgs = true;
    useUserPackages = true;
    # Rename existing files instead of failing activation when home-manager takes them over.
    backupFileExtension = "hm-backup";
  };
}
