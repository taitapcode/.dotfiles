{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.modules.nixos.program.fcitx5;
  ngosen = inputs.ngosen.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  options.modules.nixos.program.fcitx5 = {
    enable = lib.mkEnableOption "Enable Fcitx5 with the Ngó Sen input method";
  };

  config = lib.mkIf cfg.enable {
    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        waylandFrontend = true;
        addons = [
          ngosen
          pkgs.fcitx5-mozc
        ];
      };
    };

    # The settings window (fcitx5-ngosen-settings) and its desktop entry ship inside the addon
    # package, which i18n.inputMethod only links into the wrapped fcitx5 binary — not onto PATH.
    environment.systemPackages = [ ngosen ];

    # NOTE: In Wayland/Niri, GTK_IM_MODULE must NOT be set to fcitx; GTK natively uses text-input-v3.
    environment.sessionVariables = {
      QT_IM_MODULE = "fcitx";
      XMODIFIERS = "@im=fcitx";
      SDL_IM_MODULE = "fcitx";
      GLFW_IM_MODULE = "ibus";
    };
  };
}
