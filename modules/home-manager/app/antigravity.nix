{
  config,
  lib,
  inputs,
  pkgs,
  ...
}:
let
  cfg = config.modules.home.app.antigravity;
  antigravityPkg =
    inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity;
  wrappedAntigravity = pkgs.symlinkJoin {
    name = "antigravity";
    paths = [ antigravityPkg ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    # The flake ships the raw FHS launcher without any Chromium switches, so
    # native Wayland and fcitx5 IME have to be forced on here.
    postBuild = ''
      wrapProgram $out/bin/antigravity \
        --add-flags "--ozone-platform-hint=auto --enable-features=UseOzonePlatform,WaylandWindowDecorations --enable-wayland-ime --wayland-text-input-version=3"
    '';
    meta = (antigravityPkg.meta or { }) // {
      mainProgram = "antigravity";
    };
  };
in
{
  options.modules.home.app.antigravity.enable = lib.mkEnableOption "Enable Google Antigravity";

  config = lib.mkIf cfg.enable {
    home.packages = [ wrappedAntigravity ];
  };
}
