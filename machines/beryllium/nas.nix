# The two QNAPs on the home LAN, over NFS v4. Mounting the export root ("/")
# brings in every shared folder that grants NFS access to this host, each as
# a subfolder. IPs, not the .local names: they sit outside the DHCP range and
# don't depend on mDNS being up at mount time.
#
# Mounted on first access and dropped after 10 idle minutes, so neither boot
# nor a suspended laptop hangs when a NAS is off or we're away from home.
let
  options = [
    "nfsvers=4"
    "noauto"
    "x-systemd.automount"
    "x-systemd.idle-timeout=600"
    "x-systemd.mount-timeout=10"
    "_netdev"
    "soft"
    "timeo=50"
  ];
in
{
  boot.supportedFilesystems = [ "nfs" ];

  fileSystems = {
    # NAS3F26F7
    "/mnt/nas1" = {
      device = "10.97.80.2:/";
      fsType = "nfs";
      inherit options;
    };
    # NAS51FBE9
    "/mnt/nas2" = {
      device = "10.97.80.3:/";
      fsType = "nfs";
      inherit options;
    };
  };
}
