{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.modules.home.programs.luciole;
in
{
  imports = [ inputs.luciole.homeModules.default ];

  options.modules.home.programs.luciole = {
    enable = lib.mkEnableOption "Enable the Luciole file manager";
    settings = lib.mkOption {
      type = lib.types.oneOf [
        (pkgs.formats.toml { }).type
        lib.types.str
        lib.types.path
      ];
      default = { };
      description = ''
        Base configuration rendered to {file}`~/.config/luciole/config.toml`.
        An attribute set is converted to TOML; a string or path is used verbatim.
        Keys written by Luciole's own Settings panel live in
        {file}`~/.config/luciole/settings.toml` and take precedence over this file.
      '';
      example = lib.literalExpression ''
        {
          schema_version = 1;
          browser = {
            view_mode = "grid";
            show_hidden = true;
            activation_mode = "single_click";
          };
        }
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    programs.luciole = {
      enable = true;
      inherit (cfg) settings;
    };
  };
}
