{inputs, ...}: {
  flake.nixosModules.system-fw13 = {pkgs, ...}: {
    # Security hardening
    boot.loader.systemd-boot.editor = false;
    boot.initrd.systemd.emergencyAccess = false;

    # Set up wifi in initrd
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

    # Enable clevis
    boot.initrd.clevis = {
      enable = true;
      useTang = true;
      devices.crypt.secretFile = "${inputs.nix-secrets}/fw13-root.jwe";
    };
  };
}
