# Shared configuration for every machine.
# Applied to every machine through the `base` importer instance in clan.nix.
# (Flakes / nix-command are already enabled by clan on every machine.)
{ inputs, ... }:
{
  # Time & locale: English, with Dutch formats (dates, numbers, money, paper).
  time.timeZone = "Europe/Amsterdam";

  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "nl_NL.UTF-8";
      LC_IDENTIFICATION = "nl_NL.UTF-8";
      LC_MEASUREMENT = "nl_NL.UTF-8";
      LC_MONETARY = "nl_NL.UTF-8";
      LC_NAME = "nl_NL.UTF-8";
      LC_NUMERIC = "nl_NL.UTF-8";
      LC_PAPER = "nl_NL.UTF-8";
      LC_TELEPHONE = "nl_NL.UTF-8";
      LC_TIME = "nl_NL.UTF-8";
    };
  };

  # nixpkgs: unfree allowed, plus `pkgs.unstable` for individual packages.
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
