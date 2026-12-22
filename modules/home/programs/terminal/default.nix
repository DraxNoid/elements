{
  lib,
  config,
  options,
  ...
}:
{
  imports = [
    ./common.nix
    ./ghostty.nix
    ./fish.nix
    ./starship.nix
    ./tmux.nix
    ./git.nix
    ./gh.nix
    ./yazi
    ./neovim
    ./lazygit.nix
    ./zellij
    ./claude-code.nix
  ];

  config = {
    elements.ghostty.enable = lib.mkDefault true;
    elements.fish.enable = lib.mkDefault true;
    elements.starship.enable = lib.mkDefault true;
    elements.tmux.enable = lib.mkDefault true;
    elements.git.enable = lib.mkDefault true;
    elements.gh.enable = lib.mkDefault true;
    elements.yazi.enable = lib.mkDefault true;
    elements.neovim.enable = lib.mkDefault true;
    elements.lazygit.enable = lib.mkDefault true;
    elements.zellij.enable = lib.mkDefault true;
    elements.claude-code.enable = lib.mkDefault true;

    elements.shared.terminal = lib.findFirst (term: (config.elements.${term}.enable or false)) "" [
      "ghostty"
      "kitty"
    ];
  };
}
