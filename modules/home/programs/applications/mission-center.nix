{
  lib,
  config,
  pkgs,
  ...
}:

{
  options.elements = {
    mission-center.enable = lib.mkEnableOption "enables Mission Center, a task manager";
  };

  config = lib.mkIf config.elements.mission-center.enable {
    home.packages = [ pkgs.mission-center ];
  };
}
