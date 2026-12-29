# Hydrogen, the home router, as a VM on lithium: the same disk image, MAC
# addresses and devices it had in QTS's Virtualization Station, so its own
# config (machines/hydrogen) needs no change:
#   - disk: the old hydrogen_00.img (qcow2), as an IDE disk with the same
#     serial, so it is still /dev/disk/by-id/ata-QEMU_HARDDISK_0661676aa79441dcbb01
#   - 52:54:00:bf:73:4a on br-wan, 52:54:00:bc:2f:24 on br-lan (hydrogen names
#     its cards "wan" and "lan" by these MACs)
#   - the Sonoff Dongle Plus MG24 (Thread radio for Home Assistant), by USB ID
#   - UEFI without saved boot entries (GRUB is installed as the removable
#     default), as before
# Starts at boot and shuts down cleanly with lithium.
{ pkgs, ... }:
let
  image = "/var/lib/libvirt/images/hydrogen.qcow2";
  domain = pkgs.writeText "hydrogen.xml" ''
    <domain type="kvm">
      <name>hydrogen</name>
      <memory unit="GiB">4</memory>
      <vcpu placement="static">4</vcpu>
      <os>
        <type arch="x86_64" machine="pc">hvm</type>
        <loader type="rom">${pkgs.OVMF.fd}/FV/OVMF.fd</loader>
        <boot dev="hd"/>
      </os>
      <features><acpi/><apic/></features>
      <cpu mode="host-passthrough" check="none" migratable="on"/>
      <clock offset="utc"/>
      <on_poweroff>destroy</on_poweroff>
      <on_reboot>restart</on_reboot>
      <on_crash>restart</on_crash>
      <devices>
        <emulator>/run/libvirt/nix-emulators/qemu-system-x86_64</emulator>
        <disk type="file" device="disk">
          <driver name="qemu" type="qcow2" cache="none" discard="unmap"/>
          <source file="${image}"/>
          <target dev="hdb" bus="ide"/>
          <serial>0661676aa79441dcbb01</serial>
        </disk>
        <interface type="bridge">
          <mac address="52:54:00:bf:73:4a"/>
          <source bridge="br-wan"/>
          <model type="virtio"/>
        </interface>
        <interface type="bridge">
          <mac address="52:54:00:bc:2f:24"/>
          <source bridge="br-lan"/>
          <model type="virtio"/>
        </interface>
        <hostdev mode="subsystem" type="usb" managed="yes">
          <source>
            <vendor id="0x10c4"/>
            <product id="0xea60"/>
          </source>
        </hostdev>
        <serial type="pty"><target port="0"/></serial>
        <console type="pty"><target type="serial" port="0"/></console>
        <channel type="unix">
          <target type="virtio" name="org.qemu.guest_agent.0"/>
        </channel>
        <memballoon model="virtio"/>
        <rng model="virtio"><backend model="random">/dev/urandom</backend></rng>
      </devices>
    </domain>
  '';
in
{
  virtualisation.libvirtd = {
    enable = true;
    onBoot = "ignore";
    onShutdown = "shutdown";
    shutdownTimeout = 120;
    qemu.runAsRoot = false;
  };

  # Define (or redefine, after a change here) and start hydrogen. A missing
  # image (before the move from QTS) leaves the VM defined but stopped.
  systemd.services.hydrogen-vm = {
    description = "Hydrogen (router) VM";
    wantedBy = [ "multi-user.target" ];
    requires = [ "libvirtd.service" ];
    after = [
      "libvirtd.service"
      "systemd-networkd.service"
    ];
    path = [ pkgs.libvirt ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      virsh define ${domain}
      if [ -e ${image} ] && [ "$(virsh domstate hydrogen)" != running ]; then
        virsh start hydrogen
      fi
    '';
  };

  # `virsh console hydrogen` for the router's serial console.
  environment.systemPackages = [ pkgs.libvirt ];
}
