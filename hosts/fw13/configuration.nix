{
  inputs,
  self,
  ...
}: {
  flake.nixosConfigurations.fw13 = inputs.nixpkgs.lib.nixosSystem {
    modules = [self.nixosModules.system-fw13];
  };
  flake.nixosModules.system-fw13 = {
    lib,
    pkgs,
    config,
    ...
  }:
  ## This file contains host-specific NixOS configuration for host fw13
  ## CPU: AMD Ryzen 5 7640U 6-core
  ## GPU: AMD Radeon 760M integrated graphics
  ## RAM: 32 GB
  let
    inherit (config.systemOpts) persistVol impermanent;
  in {
    imports = with self.nixosModules;
      [
        # core config
        core

        # optional config
        vim
        backup
        docker
        plymouth
        games
        virtualization
        wifi
        yubikey
        lanzaboote

        # wm
        #hyprland
        niri

        # users
        user-ryan
      ]
      ++ [
        # disk config
        self.diskoConfigurations.luks-lvm-imp

        # host-specific
        inputs.nixos-hardware.nixosModules.framework-13-7040-amd

        # monitoring
        self.serviceModules.beszelAgent
      ];

    # Variable overrides
    systemOpts = {
      primaryUser = "ryan"; #primary user (not necessarily only user)
      screenDimTimeout = 600;
      lockTimeout = 630;
      screenOffTimeout = 800;
      suspendTimeout = 900;
      diskDevice = "nvme0n1";
      swapEnable = true;
      swapSize = "16G";
      impermanent = true;
      gui = true;
    };

    # Services to monitor for failures
    services.failureNotify.units = [
      "borgmatic"
    ];

    # light mode specialization
    specialisation.lightmode.configuration = {
      userOpts.theme = lib.mkForce "mountain";
    };

    # Backup config
    backupOpts = {
      paths = [
        "${persistVol}/etc"
        "${persistVol}/var/lib"
      ];

      patterns = [
        # Run `borg help patterns` for guidance on exclusion patterns
        "- **/.Trash*" #automatically made by gui deletions
        "- **/libvirt" #vdisks made mostly for testing
      ];
    };

    # Boot config with luks
    boot = {
      loader = {
        systemd-boot = {
          enable = false; # replaced by lanzaboote
          # more readable boot menu on hidpi display
          consoleMode = "5";
          configurationLimit = 30;
        };
        efi.canTouchEfiVariables = true;
      };
    };

    ### Clevis config
    # security hardening`
    boot.loader.systemd-boot.editor = false;
    boot.initrd.systemd.emergencyAccess = false;

    boot.initrd.kernelModules = ["mt7921e" "ccm" "ctr" "cmac" "gcm"];
    boot.initrd.systemd = {
      storePaths = [pkgs.wpa_supplicant];
      contents."/etc/wpa_supplicant-initrd.conf".source = "${inputs.nix-secrets}/fw13-initrd-wpa.conf";
      network = {
        enable = true;
        wait-online.timeout = 15;
        networks."40-unlock-wifi" = {
          matchConfig.Type = "wlan";
          networkConfig.DHCP = "ipv4";
          linkConfig.RequiredForOnline = "routable";
        };
      };
      services.wpa-supplicant-initrd = {
        description = "wpa_supplicant for the initrd unlock network";
        wantedBy = ["initrd.target"];
        bindsTo = ["sys-subsystem-net-devices-wlp1s0.device"];
        after = ["sys-subsystem-net-devices-wlp1s0.device"];
        before = ["network.target" "initrd-switch-root.target"];
        conflicts = ["initrd-switch-root.target"];
        unitConfig.DefaultDependencies = false;
        serviceConfig = {
          ExecStart = "${pkgs.wpa_supplicant}/bin/wpa_supplicant -i wlp1s0 -D nl80211 -c /etc/wpa_supplicant-initrd.conf";
          Restart = "on-failure";
        };
      };
    };
    # Later, once the JWE exists:
    # boot.initrd.clevis = {
    #   enable = true;
    #   useTang = true;
    #   devices."<luks-name>".secretFile = "${inputs.nix-secrets}/fw13-root.jwe";
    # };

    # Networking
    networking.hostName = "fw13";
    networking.networkmanager = {
      enable = true;
    };

    # Host-specific hardware config
    services.pipewire = {
      audio.enable = true;
      pulse.enable = true;
    };
    hardware.bluetooth.enable = true;
    services.libinput.enable = true;

    # Printing
    services.printing = {
      enable = true;
      #drivers = [pkgs.cnijfilter2];
      drivers = with pkgs; [
        cups-filters
        cups-browsed
      ];
    };
    services.ipp-usb.enable = true;
    #hardware.printers = {
    #  ensureDefaultPrinter = "Canon_TR8620";
    #  ensurePrinters = [
    #    {
    #      deviceUri = "ipp://10.10.40.10/ipp";
    #      location = "home";
    #      name = "Canon_TR8620";
    #      model = "everywhere";
    #    }
    #  ];
    #};
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

    # Allow building arm packages
    boot.binfmt.emulatedSystems = ["aarch64-linux"];

    # Disable fingerprint for login (causes gnome-keyring unlock to fail).
    # Can still unlock with fingerprint.
    security.pam.services.login.fprintAuth = false;

    # System packages
    environment.systemPackages = with pkgs; [
      blueman
      qdirstat
      zoom-us
    ];

    # Create impermanent directories
    environment.persistence.${persistVol} = lib.mkIf impermanent {
      directories = [
        "/var/lib/bluetooth"
        "/var/lib/fprint"
        "/etc/secureboot"
      ];
      files = [
        "/root/.ssh/known_hosts"
      ];
    };

    # Firmware updates
    services.fwupd.enable = true;

    # pmail bridge must be configured imperatively using the cli tool.
    # State in ~/.config is persisted. Runs as a user service even though
    # it's in system config.
    services.protonmail-bridge = {
      enable = true;
      # make gnome keyring available to bridge in case I'm running KDE
      path = [pkgs.gnome-keyring];
    };

    # Server for gnome calendar
    services.gnome.evolution-data-server.enable = true;

    # minimal root user config
    users.users.root = {
      hashedPasswordFile = config.sops.secrets."passwordHashRyan".path;
    };
  };
}
