{
  inputs,
  lib,
  ...
}: {
  flake.homeModules.secrets = {...}: {
    imports = [
      "${inputs.agenix}/modules/age-home.nix"
    ];

    age.secrets = lib.pipe inputs.secrets [
      builtins.readDir
      builtins.attrNames
      (builtins.filter (lib.hasSuffix ".age"))
      (map (name: {
        name = lib.removeSuffix ".age" name;
        value.file = "${inputs.secrets}/${name}";
      }))
      builtins.listToAttrs
    ];
  };
}
