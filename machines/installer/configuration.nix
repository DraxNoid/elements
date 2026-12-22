{
  config,
  lib,
  clan-core,
  ...
}:
{
  imports = [ clan-core.nixosModules.installer ];

  clan.core.deployment.requireExplicitUpdate = true;

  nixpkgs.hostPlatform = "x86_64-linux";

  networking.wireless.enable = lib.mkForce false;

  services.zerotierone.enable = lib.mkForce false;

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
    settings.publish = {
      disable-publishing = false;
      publish-addresses = true;
    };
  };

  system.stateVersion = config.system.nixos.release;
}
