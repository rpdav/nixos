{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.admin = {
    lib,
    config,
    pkgs,
    ...
  }: let
    selfpkgs = self.packages."${pkgs.stdenv.hostPlatform.system}";
    nas-boot = pkgs.writeShellScriptBin "nas-boot" "ssh -o RequestTTY=force -p 2224 root@nas \"systemctl default\"";
    nas-wake = pkgs.writeShellScriptBin "nas-wake" "${pkgs.wakeonlan}/bin/wakeonlan 34:5a:60:02:88:bb";
  in {
    imports = [
      inputs.nixos-cli.nixosModules.nixos-cli
    ];

    # Options search and nixos CLI tooling
    programs.nixos-cli = {
      enable = true;
      settings = {
        config_location = "${config.users.users.ryan.home}/nixos";
        differ.command = [
          "nvd"
          "diff"
        ];
        apply = {
          use_git_commit_msg = true;
          use_nom = true;
          reexec_as_root = true;
        };
        ssh.known_hosts_files = [
          (lib.mkIf config.systemOpts.impermanent "${config.systemOpts.persistVol}/home/ryan/.ssh/known_hosts")
        ];
      };
    };

    environment.systemPackages = [
      # nix file conversion tools
      selfpkgs.json2nix
      selfpkgs.nix2json
      selfpkgs.nix2toml
      selfpkgs.nix2yaml
      selfpkgs.toml2nix
      selfpkgs.yaml2nix

      # convenience script for nix-search-tv
      selfpkgs.nix-search-tv

      # wake and boot commands for nas host
      nas-boot
      nas-wake

      # docker scripts and apps
      selfpkgs.dup
      selfpkgs.ddown
      selfpkgs.dcup
      selfpkgs.dcdown
      selfpkgs.dtail
      selfpkgs.dexec
      selfpkgs.dclist
      selfpkgs.dcupall
      selfpkgs.dcdownall
      pkgs.lazydocker

      # misc
      selfpkgs.fs-diff
      pkgs.nvd
      pkgs.jq
      pkgs.yq
    ];

    home-manager.users.ryan.programs.lazydocker = {
      enable = true;
      settings = {
        gui.returnImmediately = true;
      };
    };
  };
}
