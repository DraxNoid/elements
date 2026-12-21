# Shared nixpkgs settings for every machine.
# Applied to every machine through the `base` importer instance in clan.nix.
{ inputs, ... }:
{
  nixpkgs.config.allowUnfree = true;

  nixpkgs.overlays = [
    # The system is built from stable nixpkgs (nixos-26.11).
    # Use `pkgs.unstable.<name>` to take a single package from nixos-unstable.
    (final: prev: {
      unstable = import inputs.nixpkgs-unstable {
        inherit (final.stdenv.hostPlatform) system;
        config.allowUnfree = true;
      };
    })
  ];
}
