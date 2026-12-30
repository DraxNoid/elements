# The Matter SDK's OTA provider, which matter-server runs to push firmware
# updates to devices. nixpkgs doesn't package it, so build it from the same
# connectedhomeip checkout (and build setup) as home-assistant-chip-wheels.
{
  lib,
  python3Packages,
}:

python3Packages.home-assistant-chip-wheels.overrideAttrs (old: {
  pname = "chip-ota-provider-app";

  configurePhase = ''
    runHook preConfigure
    gn gen out --root=examples/ota-provider-app/linux --args=${
      lib.escapeShellArg (
        lib.concatStringsSep " " [
          ''chip_crypto="openssl"''
          ''chip_mdns="minimal"''
          ''chip_minmdns_default_policy="libnl"''
          "chip_config_network_layer_ble=false"
          "chip_build_tests=false"
          "treat_warnings_as_errors=false"
          ''custom_toolchain="custom"''
          ''target_cc="cc"''
          ''target_cxx="c++"''
          ''target_ar="ar"''
          ''pkg_config="pkg-config"''
        ]
      )
    }
    cd out
    runHook postConfigure
  '';

  ninjaFlags = [ "chip-ota-provider-app" ];

  installPhase = ''
    runHook preInstall
    install -Dm755 chip-ota-provider-app $out/bin/chip-ota-provider-app
    runHook postInstall
  '';

  meta = old.meta // {
    description = "Matter OTA provider (connectedhomeip example app), used by matter-server for firmware updates";
    mainProgram = "chip-ota-provider-app";
  };
})
