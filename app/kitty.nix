{
  flake.homeModules.kitty = {
    config,
    pkgs,
    osConfig,
    ...
  }: {
    programs.kitty = {
      enable = true;
      settings = {
        cursor_trail = 3;
        allow_remote_control = true;
      };
    };
    home.packages = let
      kitten = "${pkgs.kitty}/bin/kitten";
      nixDev = pkgs.writeShellScriptBin "dev" ''
        PROJECT_DIR=${osConfig.programs.nixos-cli.settings.config_location} 
          
        # Tab 2: vim
        ${kitten} @ launch --type=tab --tab-title "editor" --cwd "$PROJECT_DIR" ${config.home.sessionVariables.EDITOR}

        # Tab 3: shell
        ${kitten} @ launch --type=tab --tab-title "shell" --cwd "$PROJECT_DIR"

        # Tab 4: nix repl
        ${kitten} @ launch --type=tab --tab-title "repl" --cwd "$PROJECT_DIR" nixos repl

        # Tab 4: options search
        ${kitten} @ launch --type=tab --tab-title "options" --cwd "$PROJECT_DIR" ns

        # Tab 1: Convert your current tab into lazygit
        ${kitten} @ set-tab-title "git"
        ${kitten} @ focus-tab --match title:git
        cd "$PROJECT_DIR" && exec ${pkgs.lazygit}/bin/lazygit
      '';
    in [
      nixDev
    ];
  };
}
