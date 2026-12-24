{
  lib,
  config,
  ...
}:
let
  images = [
    "image/png"
    "image/jpeg"
    "image/gif"
    "image/webp"
    "image/bmp"
    "image/tiff"
    "image/svg+xml"
    "image/avif"
    "image/heic"
    "image/jxl"
  ];
in
{
  options.elements = {
    imv.enable = lib.mkEnableOption "enables imv, a keyboard-driven Wayland image viewer";
  };

  config = lib.mkIf config.elements.imv.enable {
    programs.imv.enable = true;
    xdg.mimeApps.defaultApplications = lib.genAttrs images (_: [ "imv.desktop" ]);
  };
}
