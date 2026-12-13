{
  inputs,
  lib,
  self,
  ...
}: {
  flake.homeModules.luciole = {
    config,
    options,
    pkgs,
    ...
  }: let
    cfg = config.self.mods.luciole;
  in {
    imports = [
      "${inputs.nix-packages.tackInputs.luciole}/nix/home-module.nix"
    ];

    options.self.mods.luciole = {
      enable = self.lib.mkAutoEnableOption options.programs.luciole.enable;
      package =
        options.programs.luciole.package
        // {default = pkgs.callPackage "${inputs.nix-packages.tackInputs.luciole}/nix/package.nix" {};};
    };

    config = lib.mkIf cfg.enable {
      programs.luciole = {inherit (cfg) enable package;};
    };
  };
}
