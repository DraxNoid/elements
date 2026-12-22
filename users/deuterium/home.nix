{ pkgs, inputs, ... }: {
  imports = [
    inputs.catppuccin.homeModules.catppuccin
    ../../modules/home
  ];

  home.stateVersion = "26.11";

  home.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
  ];

  programs.home-manager.enable = true;
  fonts.fontconfig.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Catppuccin Mocha for every supported program.
  catppuccin = {
    enable = true;
    autoEnable = true;
    flavor = "mocha";
  };
}
