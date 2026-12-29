{
  # Ensure this is unique among all clans you want to use.
  meta.name = "elements";
  meta.domain = "elements.internal";

  inventory.machines = {
    # Define machines here.
    hydrogen = {
      # The 'tags' attribute is used to group machines and assign services to them.
      tags = [
        "nixos"
        "server"
      ];
    };
    beryllium = {
      tags = [
        "nixos"
        "desktop"
      ];
    };
    boron = {
      tags = [
        "nixos"
        "htpc"
      ];
    };
    # Main home server, the QNAP TS-877XU-RP (see machines/helium).
    helium = {
      tags = [
        "nixos"
        "server"
      ];
    };
    # The QNAP TVS-473 in the router closet: runs hydrogen as a VM, keeps
    # helium's backups (see machines/lithium).
    lithium = {
      tags = [
        "nixos"
        "server"
      ];
    };
    installer = {
      tags = [ ];
    };
  };

  # Docs: See https://docs.clan.lol/services/definition/
  inventory.instances = {
    base = {
      module = {
        name = "importer";
        input = "clan-core";
      };
      roles.default.tags.all = { };
      roles.default.extraModules = [ ./modules/nixos/base.nix ];
    };

    desktop = {
      module = {
        name = "importer";
        input = "clan-core";
      };
      roles.default.tags.desktop = { };
      roles.default.extraModules = [ ./modules/nixos/desktop.nix ];
    };

    server = {
      module = {
        name = "importer";
        input = "clan-core";
      };
      roles.default.tags.server = { };
      roles.default.extraModules = [ ./modules/nixos/server.nix ];
    };

    htpc = {
      module = {
        name = "importer";
        input = "clan-core";
      };
      roles.default.tags.htpc = { };
      roles.default.extraModules = [ ./modules/nixos/htpc.nix ];
    };

    sshd = {
      module = {
        name = "sshd";
        input = "clan-core";
      };
      roles.server.tags.all = { };
      roles.server.settings.authorizedKeys = {
        "personal" =
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPdCUyhr82d1p0hTCOBNa4jUMh19M9X43t3T2zJJaMdZ personal-github";
        "beryllium" =
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEwjFn/n+q2hKi+5VRybRTDAYQ16mipCdnE8iwDn+Mp1 deuterium@beryllium";
      };
    };

    root-user = {
      module = {
        name = "users";
        input = "clan-core";
      };
      roles.default.tags = {
        server = { };
        desktop = { };
        htpc = { };
      };
      roles.default.settings = {
        user = "root";
        prompt = false;
      };
    };

    protium-user = {
      module = {
        name = "users";
        input = "clan-core";
      };

      roles.default.tags.server = { };
      roles.default.settings = {
        user = "protium";
        groups = [
          "wheel" # This group allows the user to use 'sudo' to execute commands as root.
          "networkmanager" # This group allows the user to manage network connections using NetworkManager.
          "video" # This group allows the user to access video devices, which is necessary for using the display server and graphical applications.
          "audio" # This group allows the user to access audio devices, which is necessary for using sound in graphical applications.
          "docker" # This group allows the user to manage Docker containers, which is necessary for using Docker without root privileges.
        ];
      };
    };

    deuterium-user = {
      module = {
        name = "users";
        input = "clan-core";
      };

      roles.default.tags.desktop = { };
      roles.default.extraModules = [ ./users/deuterium ];
      roles.default.settings = {
        user = "deuterium";
        groups = [
          "wheel" # This group allows the user to use 'sudo' to execute commands as root.
          "networkmanager" # This group allows the user to manage network connections using NetworkManager.
          "video" # This group allows the user to access video devices, which is necessary for using the display server and graphical applications.
          "audio" # This group allows the user to access audio devices, which is necessary for using sound in graphical applications.
          "docker" # This group allows the user to manage Docker containers, which is necessary for using Docker without root privileges.
        ];
      };
    };

    deuterium-htpc-user = {
      module = {
        name = "users";
        input = "clan-core";
      };

      roles.default.tags.htpc = { };
      roles.default.extraModules = [ ./users/deuterium/htpc.nix ];
      roles.default.settings = {
        user = "deuterium";
        prompt = true;
        groups = [
          "wheel"
          "networkmanager"
          "video"
          "audio"
          "input"
        ];
      };
    };

    # Docs: https://docs.clan.lol/services/official/zerotier/
    # The lines below will define a zerotier network and add all machines as 'peer' to it.
    # !!! Manual steps required:
    #   - Define a controller machine for the zerotier network.
    #   - Deploy the controller machine first to initialize the network.
    zerotier = {
      # Replace with the name (string) of your machine that you will use as zerotier-controller
      # See: https://docs.zerotier.com/controller/
      # Deploy this machine first to create the network secrets
      roles.controller.machines."hydrogen" = { };
      # Peers of the network
      roles.peer.tags = {
        server = { };
        desktop = { };
        htpc = { };
      };
    };

    # Docs: https://docs.clan.lol/services/official/tor/
    # Tor network provides secure, anonymous connections to your machines
    # All machines will be accessible via Tor as a fallback connection method
    tor = {
      roles.server.tags = {
        server = { };
        desktop = { };
        htpc = { };
      };
    };

    wifi = {
      module = {
        name = "wifi";
        input = "clan-core";
      };
      roles.default.machines.installer.settings.networks.home = {
        keyMgmt = "sae";
        autoConnect = true;
      };
    };
  };

  # Additional NixOS configuration can be added here.
  # machines/jon/configuration.nix will be automatically imported.
  # See: https://docs.clan.lol/guides/inventory/autoincludes/
  machines = { };
}
