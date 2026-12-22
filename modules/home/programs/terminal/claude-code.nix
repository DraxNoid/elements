{
  lib,
  config,
  pkgs,
  ...
}:

{
  options.elements = {
    claude-code.enable = lib.mkEnableOption "enables claude-code";
  };

  config = lib.mkIf config.elements.claude-code.enable {
    programs.claude-code = {
      enable = true;
      package = pkgs.unstable.claude-code;
    };
  };
}
