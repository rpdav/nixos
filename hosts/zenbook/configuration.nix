{
  self,
  inputs,
  ...
}: {
  flake.nixosConfigurations.zenbook = inputs.nixpkgs.lib.nixosSystem {
    modules = [self.nixosModules.system-zenbook];
  };
  flake.nixosModules.system-zenbook = {
    lib,
    pkgs,
    config,
    ...
  }:
  ## This file contains host-specific NixOS configuration for host zenbook
  ## CPU: AMD Ryzen 5 4500U 6-core
  ## GPU: NVidea MX350
  ## RAM: 8 GB
  let
    inherit (config.systemOpts) persistVol impermanent;
  in {
    imports = [
      # core config
      self.nixosModules.core

      # optional config
      #self.nixosModules.backup
      self.nixosModules.cinnamon
      self.nixosModules.wifi

      # disk config
      self.diskoConfigurations.luks-lvm-imp

      #users
      self.nixosModules.user-ryan
      self.nixosModules.user-kids
    ];

    # Variable overrides
    systemOpts = {
      primaryUser = "kids"; #primary user (not necessarily only user)
      diskDevice = "nvme0n1";
      swapSize = "8G";
      impermanent = true;
      gui = true;
    };

    # Backup config
    backupOpts = {
      repo = "ssh://borg@borg:2222/backup";
      paths = [
        "${persistVol}/etc"
      ];
      patterns = [
        # Run `borg help patterns` for guidance on exclusion patterns
        "- */var/**" #not needed for restore
        "- **/.Trash*" #automatically made by gui deletions
      ];
    };

    # bootloader
    boot.loader.grub = {
      device = "nodev";
      efiSupport = true;
      efiInstallAsRemovable = true;
    };

    # Networking
    networking.hostName = "zenbook";
    networking.networkmanager.enable = true;

    # Host-specific hardware config
    services.pipewire = {
      audio.enable = true;
      pulse.enable = true;
    };
    hardware.bluetooth.enable = true;
    services.blueman.enable = true;
    services.libinput.enable = true;

    # Printing
    services.printing.enable = true;
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

    # System packages
    environment.systemPackages = with pkgs; [
    ];

    # Create impermanent directories
    environment.persistence.${persistVol} = lib.mkIf impermanent {
      directories = [
        "/var/lib/bluetooth"
        # Entire user directories are persisted for this host
        {
          directory = "/home/ryan";
          user = "ryan";
          mode = "0700";
        }
        {
          directory = "/home/kids";
          user = "kids";
          mode = "0700";
        }
      ];
      files = [
        "/root/.ssh/known_hosts"
      ];
    };

    # Firmware updates
    services.fwupd.enable = true;

    # allow root ssh login for rebuilds
    users.users.root = {
      openssh.authorizedKeys.keyFiles = config.users.users.ryan.openssh.authorizedKeys.keyFiles;
    };

    # minimal root user config
    users.users.root = {
      hashedPasswordFile = config.sops.secrets."passwordHashRyan".path;
    };
  };
}
