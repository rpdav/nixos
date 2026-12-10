{self, ...}: {
  flake.homeModules."ryan@zenbook" = {
    ## This file contains all home-manager config unique to user ryan on host zenbook

    imports = with self.homeModules; [
      # core config
      core

      # optional config
      firefox
      chromium
      webApps
      kitty
      defaultApps
      cinnamon
    ];

    userOpts = {
      impermanent = false;
    };
  };
}
