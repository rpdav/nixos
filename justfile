# just is a command runner, Justfile is very similar to Makefile, but simpler.

set positional-arguments

############################################################################
#
#  Nix commands related to the local machine
#
############################################################################

switch:
    sudo nixos-rebuild switch --flake .

dry:
    sudo nixos-rebuild dry-build --flake . 

debug:
    sudo nixos-rebuild switch --flake . --show-trace --verbose

up:
    nix flake update

# Update specific input
upp input:
    nix flake update {{ input }}

clean:
    # remove all generations older than 14 days
    sudo nix profile wipe-history --profile /nix/var/nix/profiles/system  --older-than 14d

gc:
    # garbage collect all unused nix store entries
    sudo nix-collect-garbage --delete-older-than 14d

############################################################################
#
#  nixos-anywhere commands
#
############################################################################

[no-cd]
anywhere-test host:
    nix run github:nix-community/nixos-anywhere -- --flake .#{{ host }} --vm-test

[no-cd]
anywhere host ip:
    nix run github:nix-community/nixos-anywhere -- --flake .#{{ host }} --extra-files ~/hosts/{{ host }}/files root@{{ ip }}

############################################################################
#
#  Docker
#
############################################################################

[no-cd]
compose output='docker-compose.nix':
    # Use current directory to name service
    # Use parent directory to identify sops file
    compose2nix -write_nix_setup=false -runtime docker -project=$(echo ${PWD##*/}) --sops_file ~/nix-secrets/$(basename "$(dirname "$PWD")").yaml -output={{ output }}

############################################################################
#
#  Misc utilities
#
############################################################################

[no-cd]
build system:
    nix build .#nixosConfigurations.{{ system }}.config.system.build.toplevel --log-format internal-json |& nom --json

shell program:
    nix shell nixpkgs#{{ program }}

run program:
    nix run nixpkgs#{{ program }}

search package:
    nix search nixpkgs {{ package }}
