{ lib, config, ... }:

{
  options.elements = {
    ghostty.enable = lib.mkEnableOption "enables ghostty";
  };

  config = lib.mkIf config.elements.ghostty.enable {
    programs.ghostty = {
      enable = true;
      enableFishIntegration = lib.mkIf config.elements.fish.enable true;
      settings = {
        command = if config.elements.zellij.enable then "zellij" else "fish";
      };
    };
  };
}
