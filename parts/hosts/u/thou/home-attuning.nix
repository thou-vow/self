{...}: {
  flake.homeModules."thou@u" = {
    inputs',
    pkgs,
    ...
  }: {
    self = {
      dev = {
        nix.packages = [inputs'.nix-packages.packages.nixd-attuned];
        rust.packages = [inputs'.nix-packages.packages.rust-analyzer-attuned];
      };
      mods = {
        helix.package = inputs'.nix-packages.packages.steelix-attuned;
        kitty.package = pkgs.symlinkJoin {
          name = "kitty-wrapped";
          paths = [inputs'.nix-packages.packages.kitty-attuned];
          nativeBuildInputs = [pkgs.makeWrapper];
          postBuild = ''
            wrapProgram $out/bin/kitty \
              --add-flags "--single-instance"
          '';
        };
        luciole.package = inputs'.nix-packages.packages.luciole-attuned;
        noctalia.package = inputs'.nix-packages.packages.noctalia-attuned;
        prismlauncher.package = pkgs.prismlauncher.override {
          glfw3-minecraft = inputs'.nix-packages.packages.glfw-attuned;
        };
        umbriel = {
          package = inputs'.nix-packages.packages.umbriel-attuned;
          portalPackage = inputs'.nix-packages.packages.xdg-desktop-portal-umbriel-attuned;
        };
      };
    };
  };
}
