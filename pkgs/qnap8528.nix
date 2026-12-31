# Kernel driver for the IT8528 embedded controller in QNAP NASes: fan speeds,
# fan PWM (per group, with pwmX_enable: 1 = host, 2 = the EC's automatic
# mode), temperatures and the front LEDs, through hwmon.
# https://github.com/0xGiddi/qnap8528
{
  lib,
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
}:
stdenv.mkDerivation {
  pname = "qnap8528";
  version = "0-unstable-2026-12-31-${kernel.version}";

  src = fetchFromGitHub {
    owner = "0xGiddi";
    repo = "qnap8528";
    rev = "4a929ed336cf277389d8fd9b4bbc79ae2bfc27aa";
    hash = "sha256-Ex76usnORJ5lOptm1yxT+eNx1+M9X2WVQzeQ9gqTrjQ=";
  };
  sourceRoot = "source/src";

  nativeBuildInputs = kernel.moduleBuildDependencies;
  makeFlags = kernelModuleMakeFlags ++ [
    "KERNEL_DIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "INSTALL_MOD_PATH=${placeholder "out"}"
    "INSTALL_MOD_DIR=extra"
    "INSTALL_MOD_STRIP=1"
    "DEPMOD=true"
  ];

  # modules_install, not a plain copy: it also writes the .cer the kernel's
  # module signing (kmodigest) expects next to each module.
  installFlags = [
    "-C"
    "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "M=$(PWD)"
  ];
  installTargets = [ "modules_install" ];

  meta = {
    description = "hwmon driver for the QNAP IT8528 embedded controller";
    homepage = "https://github.com/0xGiddi/qnap8528";
    license = lib.licenses.gpl2Plus;
    platforms = [ "x86_64-linux" ];
  };
}
