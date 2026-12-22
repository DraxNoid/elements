{
  inputs,
  lib,
  config,
  pkgs,
  ...
}:

{
  options.elements = {
    clipse.enable = lib.mkEnableOption "enables clipse";
  };

  config = lib.mkIf config.elements.clipse.enable {
    services.clipse.enable = true;
    home.packages = [
      pkgs.wl-clipboard
      pkgs.wl-clip-persist
    ];
  };
}
