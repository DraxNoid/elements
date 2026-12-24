{
  lib,
  config,
  ...
}:

{
  options.elements = {
    easyeffects.enable = lib.mkEnableOption "enables easyeffects";
  };

  # EasyEffects runs in the background as a PipeWire filter on the default
  # output, so an equalizer set up in its window applies to everything that
  # plays. Presets are saved under ~/.local/share/easyeffects/output.
  config = lib.mkIf config.elements.easyeffects.enable {
    services.easyeffects.enable = true;
  };
}
