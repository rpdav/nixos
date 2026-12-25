{
  inputs,
  self,
  ...
}: {
  flake.nixosConfigurations.nas = inputs.nixpkgs.lib.nixosSystem {
    modules = [self.nixosModules.system-nas];
  };
  flake.nixosModules.system-nas = {
    lib,
    pkgs,
    config,
    ...
  }:
  ## This file contains host-specific NixOS configuration for host nas
  ## CPU: AMD Ryzen 7 5700X3D 8-core
  ## GPU: Intel B580 12 GB
  ## RAM: 32 GB
  let
    inherit (config.systemOpts) persistVol impermanent;
  in {
    imports = [
      # core config
      self.nixosModules.core

      # optional config
      self.nixosModules.vim
      self.nixosModules.backup
      self.modules.nixos.rcloneSync
      self.nixosModules.rclone
      self.nixosModules.docker
      self.nixosModules.sshUnlock
      self.nixosModules.virtualization
      self.nixosModules.yubikey
      self.nixosModules.ups

      # users
      self.nixosModules.user-ryan

      # disk config
      self.diskoConfigurations.luks-lvm-imp

      # host-specific
      self.modules.nixos.rgb
      self.modules.nixos.displaylinkConsole

      # self-hosted services
      self.serviceModules.swag
      self.serviceModules.beszelAgent
      self.serviceModules.actual
      self.serviceModules.albyhub
      self.serviceModules.beszel-hub
      self.serviceModules.borg
      self.serviceModules.duplicati
      self.serviceModules.flatnotes
      self.serviceModules.gitea
      self.serviceModules.heimdall
      self.serviceModules.home-assistant
      self.serviceModules.immich
      self.serviceModules.jellyfin
      self.serviceModules.lubelogger
      self.serviceModules.nextcloud
      self.serviceModules.planka
      self.serviceModules.searxng
      self.serviceModules.speedtest
      self.serviceModules.sunshine
      self.serviceModules.unifi
      self.serviceModules.vaultwarden
    ];

    # Variable overrides
    systemOpts = {
      primaryUser = "ryan"; # primary user (not necessarily only user)
      swapEnable = true;
      diskDevice = "nvme0n1";
      swapSize = "16G";
      gcRetention = "30d";
      impermanent = true;
      gui = false;
    };
    serviceOpts = {
      dockerDir = "/mnt/docker/appdata";
      proxyDir = "/run/selfhosting/proxyConfs";
    };

    # Backup config
    backupOpts = {
      paths = [
        "${persistVol}/etc"
        "${persistVol}/var/lib"
      ];
      patterns = [
        # Run `borg help patterns` for guidance on exclusion patterns
        "- */home/*/.git/**" # can be restored from repo
        "- **/.local/share/libvirt" # root and user vm images
        "- */var/**"
      ];
    };

    # Remote backup
    services.rcloneSync = {
      configFilePath = config.sops.templates."rclone.conf".path;
      backups = {
        borg = {
          enable = true;
          sourceDir = /mnt/storage/backups/borg;
          remote = "B2:rpdav-rclone";
          extraArgs = ["--log-level" "INFO" "--fast-list"];
        };
        appdata = {
          enable = true;
          sourceDir = /mnt/storage/syncoid/docker/appdata;
          remote = "B2-crypt:";
          # List all child datasets and pass to `zfs mount` explicitly. zfs mount -R won't work here because canmount is set to noauto for syncoid
          preExec = "${pkgs.zfs}/bin/zfs list -rH -o name storage/syncoid/docker/appdata | ${pkgs.findutils}/bin/xargs -L 1 ${pkgs.zfs}/bin/zfs mount";
          postExec = "${pkgs.zfs}/bin/zfs umount storage/syncoid/docker/appdata";
          extraArgs = ["--log-level" "INFO" "--fast-list"];
        };
        nextcloud = {
          enable = true;
          sourceDir = /mnt/storage/syncoid/docker/nextcloud;
          remote = "B2-crypt:";
          preExec = "${pkgs.zfs}/bin/zfs mount storage/syncoid/docker/nextcloud";
          postExec = "${pkgs.zfs}/bin/zfs umount storage/syncoid/docker/nextcloud";
          extraArgs = ["--log-level" "INFO" "--fast-list"];
        };
        photos = {
          enable = true;
          sourceDir = /mnt/storage/syncoid/docker/photos;
          remote = "B2-crypt:";
          preExec = "${pkgs.zfs}/bin/zfs mount storage/syncoid/docker/photos";
          postExec = "${pkgs.zfs}/bin/zfs umount storage/syncoid/docker/photos";
          extraArgs = ["--log-level" "INFO" "--fast-list"];
        };
        media = {
          enable = true;
          sourceDir = /mnt/storage/media;
          remote = "B2-crypt:";
          extraArgs = ["--log-level" "INFO" "--fast-list"];
        };
      };
    };

    # Create impermanent directories
    environment.persistence.${persistVol} = lib.mkIf impermanent {
      directories = [
        "/var/lib/displaylink"
      ];
    };

    # Services to monitor for failures
    services.failureNotify.units = [
      "borgmatic"
      "rclone-appdata"
      "rclone-borg"
      "rclone-media"
      "rclone-nextcloud"
      "rclone-photos"
    ];

    # disable emergency mode from preventing system boot if there are mounting issues
    systemd.enableEmergencyMode = false;

    # Networking
    networking = {
      hostId = "7e3de5fa"; # needed for zfs
      hostName = "nas";
      interfaces.enp42s0.wakeOnLan.enable = true;
    };

    # Boot
    boot = {
      loader = {
        systemd-boot = {
          enable = true;
        };
        efi.canTouchEfiVariables = true;
      };
    };

    # Clevis auto-unlock
    boot.initrd.clevis = {
      enable = true;
      useTang = true;
      devices.crypt.secretFile = "${inputs.nix-secrets}/nas-root.jwe";
    };

    # RGB control
    services.hardware.openrgb = {
      enable = true;
      package = pkgs.openrgb-with-all-plugins;
      motherboard = "amd";
      server.port = 6742;
      autostart = {
        enable = true;
        mode = "color shift";
      };
    };

    # Displaylink Console
    services.displaylinkConsole = {
      enable = true;
      acceptEula = true;
      loginUser = "ryan";
      src = {
        name = "displaylink-630.zip";
        url = "https://www.synaptics.com/sites/default/files/exe_files/2026-06/DisplayLink%20USB%20Graphics%20Software%20for%20Ubuntu6.3-EXE.zip";
        versionPrefix = "6.3";
        hash = "sha256-cmmFbHUnBgxRMhXOG1o2/vB02Oicq4m8qxPfNCrM4Jg=";
      };
    };

    # allow root ssh login for rebuilds
    users.users.root = {
      openssh.authorizedKeys.keyFiles = config.users.users.ryan.openssh.authorizedKeys.keyFiles;
    };
  };
}
