{
  description = "Ryan's NixOS configs";

  inputs = {
    # ── Core Nixpkgs ────────────────────────────────────────
    nixpkgs.url = "nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "nixpkgs/nixos-26.11";
    nixpkgs-joplin.url = "nixpkgs/nixos-25.11";

    # ── Home‑manager ────────────────────────────────────────
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ── Flake-Parts tools ───────────────────────────────────
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      # flake-parts does not use nixpkgs as an input; no override
    };
    import-tree = {
      url = "github:vic/import-tree";
      # import-tree does not use nixpkgs as an input; no override
    };

    # ── Utility flakes ──────────────────────────────────────
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvirt = {
      url = "https://flakehub.com/f/AshleyYakeley/NixVirt/*.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      # nixos-hardware does not use nixpkgs as an input; no override
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    impermanence = {
      url = "github:nix-community/impermanence";
    };
    uptix = {
      url = "github:luizribeiro/uptix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nvf = {
      url = "github:notashelf/nvf";
      # separate cache server - no follow nixpkgs
    };
    nixos-cli = {
      url = "github:nix-community/nixos-cli";
      # separate cache server - no follow nixpkgs
    };
    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ── GUI and WM-related flakes ───────────────────────────────
    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    niri-flake = {
      # forked from sodiboo/niri-flake which is not actively maintained.
      url = "github:epireyn/niri-flake";
      # separate cache server - no follow nixpkgs
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia/cachix";
      # separate cache server - no follow nixpkgs
    };
    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprland = {
      url = "github:hyprwm/Hyprland";
      # separate cache server - no follow nixpkgs
    };

    # ── Personal / secret repos ─────────────────────────────────
    nix-secrets = {
      url = "git+ssh://git@github.com/rpdav/nix-secrets";
    };
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake
    {inherit inputs;}
    # Import all .nix files, omitting files/dirs starting with "_" and flake.nix.
    (inputs.import-tree.filterNot (inputs.nixpkgs.lib.hasInfix "flake.nix") ./.);
}
