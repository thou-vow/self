{
  inputs,
  lib,
  self,
  ...
}: {
  flake.homeModules.umbriel = {
    config,
    options,
    pkgs,
    ...
  }: let
    cfg = config.self.mods.umbriel;
  in {
    imports = [
      "${inputs.nix-packages.tackInputs.umbriel}/nix/home-module.nix"
    ];

    options.self.mods.umbriel = {
      enable = self.lib.mkAutoEnableOption options.programs.umbriel.enable;
      package =
        options.programs.umbriel.package
        // {
          default = pkgs.callPackage "${inputs.nix-packages.tackInputs.umbriel}/nix/package.nix" {};
        };
      portalPackage =
        options.programs.umbriel.package
        // {
          description = ''
            The xdg-desktop-portal-umbriel package to install.
          '';
          default = pkgs.callPackage "${inputs.nix-packages.tackInputs.xdg-desktop-portal-umbriel}/nix/package.nix" {};
        };
    };

    config = lib.mkIf cfg.enable {
      home.packages = with pkgs; [
        dash
        brightnessctl
        playerctl
        wireplumber
        wl-clipboard
      ];

      programs.umbriel = {
        inherit (cfg) enable package;
        settings = {
          include.files =
            (lib.optionals (config.self.style.enable or false) ["umbriel-theme.toml"])
            ++ ["umbriel-manual.toml"];

          keybinds =
            lib.pipe {
              "Mod+Shift+Escape" = "spawn noctalia msg panel-toggle session";
              "Print" = "spawn noctalia msg screenshot-region";
              "Shift+Print" = "spawn noctalia msg screenshot-window";
              "Ctrl+Print" = "spawn noctalia msg screenshot-fullscreen";
              "Mod+A" = "spawn noctalia msg annotate";
              "Mod+backslash" = "spawn noctalia msg panel-toggle control-center";
              "Mod+Shift+backslash" = "spawn noctalia msg settings-toggle";
              "Mod+V" = "spawn noctalia msg panel-toggle clipboard";
              "Mod+Shift+V" = "spawn noctalia msg panel-toggle emoji";
            } [
              (builtins.mapAttrs (_: v: {
                action = v;
                repeat = false;
              }))
              (lib.mkIf (config.self.mods.noctalia.enable or false))
            ];
        };
      };

      xdg = {
        configFile = {
          "umbriel/umbriel-manual.toml".source = ./umbriel-manual.toml;
          "umbriel/umbriel-theme.toml" = lib.mkIf (config.self.style.enable or false) {
            source =
              self.lib.renderMustache pkgs "umbriel-theme.toml"
              config.self.style.palette
              ./umbriel-theme.toml.mustache;
          };
        };

        portal = {
          enable = true;
          configPackages = lib.mkIf (cfg.portalPackage != null) [cfg.portalPackage];
          extraPortals =
            [
              pkgs.xdg-desktop-portal-gtk
            ]
            ++ lib.optional (cfg.portalPackage != null) cfg.portalPackage;
        };
      };
    };
  };
}
