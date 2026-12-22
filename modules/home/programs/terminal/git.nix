{ lib, config, ... }:

{
  options.elements = {
    git.enable = lib.mkEnableOption "enables git";
  };

  config = lib.mkIf config.elements.git.enable {
    programs.git = {
      enable = true;
      signing = {
        format = null;
      };
      settings.user = {
        name = "DraxNoid";
        email = "29981870+DraxNoid@users.noreply.github.com";
      };
    };
  };
}
