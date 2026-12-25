{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.modules.home.app.artcraft;
  artcraftPackages = inputs.artcraft.packages.${pkgs.stdenv.hostPlatform.system};
  selectedPackages = lib.genAttrs cfg.apps (app: artcraftPackages.${app});
in
{
  options.modules.home.app.artcraft = {
    enable = lib.mkEnableOption "Enable the ArtCraft app suite";

    apps = lib.mkOption {
      type = lib.types.listOf (
        lib.types.enum [
          "anicraft"
          "bimcraft"
          "cadcraft"
          "craft-anything"
          "craft-anything-full"
          "deckcraft"
          "designcraft"
          "effectcraft"
          "fieldcraft"
          "figcraft"
          "filmcraft"
          "fontcraft"
          "gridcraft"
          "lightcraft"
          "mailcraft"
          "materialcraft"
          "pdfcraft"
          "photocraft"
          "solidcraft"
          "soundcraft"
          "stencilcraft"
          "texturecraft"
          "vectorcraft"
          "wordcraft"
        ]
      );
      default = [
        "photocraft"
        "pdfcraft"
        "wordcraft"
        "gridcraft"
        "deckcraft"
      ];
      description = "ArtCraft apps to install from the artcraft-flake input.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = lib.attrValues selectedPackages;
  };
}
