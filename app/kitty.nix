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
        ORIG_WIN="$KITTY_WINDOW_ID"
        USER_SHELL="''${SHELL:-bash}"

        # Tab 1: lazygit (focused)
        ${kitten} @ launch --type=tab --tab-title "git" --cwd "$PROJECT_DIR" \
          "$USER_SHELL" -c "${pkgs.lazygit}/bin/lazygit; exec $USER_SHELL"
          
        # Tab 2: vim
        ${kitten} @ launch --type=tab --keep-focus --tab-title "editor" --cwd "$PROJECT_DIR" \
          "$USER_SHELL" -c "vim; exec $USER_SHELL"
          
        # Tab 3: shell
        ${kitten} @ launch --type=tab --keep-focus --tab-title "shell" --cwd "$PROJECT_DIR"
          
        # Tab 4: nixos repl
        ${kitten} @ launch --type=tab --keep-focus --tab-title "repl" --cwd "$PROJECT_DIR" \
          "$USER_SHELL" -c "nixos repl; exec $USER_SHELL"
          
        # Tab 5: options search
        ${kitten} @ launch --type=tab --keep-focus --tab-title "search" \
          "$USER_SHELL" -c "ns; exec $USER_SHELL"

        # Close the original tab
        [ -n "$ORIG_WIN" ] && ${kitten} @ close-window --match "id:$ORIG_WIN"
      '';
    in [
      nixDev
    ];
  };
}
