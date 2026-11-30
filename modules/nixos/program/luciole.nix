{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.modules.nixos.program.luciole;
in
{
  options.modules.nixos.program.luciole = {
    enable = lib.mkEnableOption "Luciole as the xdg-desktop-portal FileChooser backend";
  };

  config = lib.mkIf cfg.enable {
    xdg.portal = {
      enable = true;
      extraPortals = [
        inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
        pkgs.xdg-desktop-portal-gtk
      ];
      config.niri."org.freedesktop.impl.portal.FileChooser" = lib.mkForce [
        "luciole"
        "gtk"
      ];
    };
  };
}
