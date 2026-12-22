{
  inputs = {
    # Machines are built from stable nixpkgs (clan uses this input for nixosSystem).
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # Individual apps can opt into unstable via pkgs.unstable.<name>.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    # clan-core keeps its own (unstable) nixpkgs for the clan CLI it is tested with.
    clan-core = {
      url = "git+https://git.clan.lol/clan/clan-core";
    };
    home-manager = {
      # Must match the nixpkgs release.
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    minegrub-theme.url = "github:Lxtharia/minegrub-theme";
    catppuccin = {
      # Release branch matching the nixpkgs release.
      url = "github:catppuccin/nix/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake/beta";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };
  };

  outputs =
    {
      self,
      clan-core,
      nixpkgs,
      ...
    }@inputs:
    let
      # Usage see: https://docs.clan.lol
      clan = clan-core.lib.clan {
        inherit self;
        imports = [ ./clan.nix ];
        specialArgs = { inherit inputs; };

        # Only used for vars generators. Machines take their nixpkgs settings
        # (including the pkgs.unstable overlay) from modules/nixos/base.nix.
        pkgsForSystem =
          system:
          import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
      };
    in
    {
      inherit (clan.config) nixosConfigurations nixosModules clanInternals;
      clan = clan.config;
      # Add the Clan cli tool to the dev shell.
      # Use "nix develop" to enter the dev shell.
      devShells =
        nixpkgs.lib.genAttrs
          [
            "x86_64-linux"
            "aarch64-linux"
            "aarch64-darwin"
          ]
          (system: {
            default = clan-core.inputs.nixpkgs.legacyPackages.${system}.mkShell {
              packages = [ clan-core.packages.${system}.clan-cli ];
            };
          });

      # `nix fmt` formats every .nix file with nixfmt (official Nix style);
      # `nix fmt -- --ci` only checks (used in CI).
      formatter = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ] (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);
    };
}
