{inputs, ...}: {
  # This file contains short-term fixes for upstream bugs that haven't been patched.
  # Best practice is to use mkIf to make sure the overrides only apply to systems that need it.
  # Check this periodically after updating lock file to see if patches are still needed.
  flake.nixosModules.core = {
    config,
    lib,
    pkgs-stable,
    ...
  }: let
  in {
    nixpkgs.config.problems.handlers = {
      "gtk+".broken = "warn"; # downgrade gtk2 error to warning; too many packages not fixed yet
    };

    # Bug in libvirtd causes libvirtd.service to fail.
    # Deleting /var/lib/libvirt/secrets contents seems to fix it
    # Has to be re-deleted on each reboot, so using tmpfiles
    # https://github.com/NixOS/nixpkgs/issues/501336
    # Still open as of 02-May-26
    systemd.tmpfiles.rules = lib.mkIf config.virtualisation.libvirtd.enable [
      "r /var/lib/libvirt/secrets/secrets-encryption-key"
    ];

    # Python3-marshmallow dependency failure on unstable
    # Related to version bump in flit-4
    # https://github.com/NixOS/nixpkgs/issues/607761
    # Opened 26-Dec-26
    services.esphome.package = pkgs-stable.esphome-device-builder;
  };
  flake.homeModules.core = {pkgs, ...}: {
    # 25-Nov-26: unstable joplin-desktop can't copy/paste; joplin doesn't support electron 44
    # https://github.com/NixOS/nixpkgs/issues/597420
    programs.joplin-desktop.package = inputs.nixpkgs-joplin.legacyPackages.${pkgs.stdenv.hostPlatform.system}.joplin-desktop;
  };
}
