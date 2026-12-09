{
  config,
  lib,
  pkgs,
  self,
  ...
}:

let
  cfg = config.modules.home.programs.fcitx5;
in
{
  options.modules.home.programs.fcitx5.enable = lib.mkEnableOption "Enable Fcitx5 configuration";

  config = lib.mkIf cfg.enable {
    # Symlink individual files instead of the whole directory.
    # Fcitx5 needs write access to ~/.config/fcitx5/ for runtime state
    # (active IM persistence, user dictionary, crash logs, etc.).
    # A whole-directory symlink into the read-only Nix store breaks this.
    xdg.configFile = {
      "fcitx5/config".source = self + "/config/fcitx5/config";
      "fcitx5/profile".source = self + "/config/fcitx5/profile";
      "fcitx5/conf/classicui.conf".source = self + "/config/fcitx5/conf/classicui.conf";
      "fcitx5/conf/notifications.conf".source = self + "/config/fcitx5/conf/notifications.conf";
    };

    # Ngó Sen owns conf/ngosen.conf at runtime — the settings window rewrites it and the engine
    # writes its siblings with ofstream/rename — so it is not a store symlink (a read-only one
    # would make every GUI save fail). The seed is installed once, while the file is absent, and
    # the live file stays authoritative afterwards. No other Ngó Sen state is tracked here.
    home.activation.fcitx5NgosenSeed = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      conf="$HOME/.config/fcitx5/conf/ngosen.conf"
      if [ ! -e "$conf" ]; then
        run ${pkgs.coreutils}/bin/install -Dm600 ${self + "/config/fcitx5/ngosen-default.conf"} "$conf"
      fi
    '';
  };
}
