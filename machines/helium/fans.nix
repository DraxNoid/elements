# The fans. The QNAP's embedded controller (IT8528) drives them; QTS used to
# raise them with the temperature, NixOS doesn't, so they sat at a low speed
# with the CPU at 85-95 °C while idle. qnap8528 exposes them through hwmon
# (fanN_input, pwmN, pwmN_enable: 1 = host sets pwmN, 2 = the EC's automatic
# mode). For now only loaded, to read the fans; nothing is written yet.
{ config, ... }:
let
  qnap8528 = config.boot.kernelPackages.callPackage ../../pkgs/qnap8528.nix { };
in
{
  boot.extraModulePackages = [ qnap8528 ];
  boot.kernelModules = [ "qnap8528" ];
  # Leave the front panel LEDs as the EC has them.
  boot.extraModprobeConfig = ''
    options qnap8528 preserve_leds=1
  '';
}
