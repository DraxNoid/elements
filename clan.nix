{
  # Ensure this is unique among all clans you want to use.
  meta.name = "elements";
  meta.domain = "elements.internal";

  inventory.machines = {
    # Define machines here.
    hydrogen = {
        # The 'tags' attribute is used to group machines and assign services to them.
        tags = [ "nixos" "server" ];
    };
    helium = {
        tags = [ "nixos" "desktop" ];
    };
  };

  # Docs: See https://docs.clan.lol/services/definition/
  inventory.instances = {
    # Shared nixpkgs settings (unfree + pkgs.unstable overlay) for all machines.
    base = {
        module = {
            name = "importer";
            input = "clan-core";
        };
        roles.default.tags.all = { };
        roles.default.extraModules = [ ./modules/nixos/base.nix ];
    };

    # Shared configuration per machine role (tag).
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

    # Docs: https://docs.clan.lol/services/official/sshd/
    # SSH server with CA-signed host keys on all machines.
    sshd = {
        module = {
            name = "sshd";
            input = "clan-core";
        };
        roles.server.tags.all = { };
        roles.server.settings.authorizedKeys = {
            # Public keys that get root SSH access to all machines.
            "helium" = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINsUtReTMWZdl4M1t9yg1z2aDrhxdqA4phKgWShRp+wx helium";
        };
    };

    # Generated root password on all machines.
    root-user = {
        module = {
            name = "users";
            input = "clan-core";
        };
        roles.default.tags.all = { };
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
        # deuterium's home-manager config comes along wherever the user exists.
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
      # tags.all means 'all machines' will joined
      roles.peer.tags.all = { };
    };

    # Docs: https://docs.clan.lol/services/official/tor/
    # Tor network provides secure, anonymous connections to your machines
    # All machines will be accessible via Tor as a fallback connection method
    tor = {
      roles.server.tags.nixos = { };
    };
  };

  # Additional NixOS configuration can be added here.
  # machines/jon/configuration.nix will be automatically imported.
  # See: https://docs.clan.lol/guides/inventory/autoincludes/
  machines = { };
}
