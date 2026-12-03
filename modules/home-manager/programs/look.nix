{
  config,
  lib,
  inputs,
  ...
}:
let
  cfg = config.modules.home.programs.look;
in
{
  imports = [ inputs.look.homeModules.default ];

  options.modules.home.programs.look = {
    enable = lib.mkEnableOption "Enable the Look launcher";
  };

  config = lib.mkIf cfg.enable {
    programs.lookapp = {
      enable = true;
      theme = "catppuccin";
      settings = {
        # launch_at_login = false;
        launcher_hotkey = "none";
        bar_slot = "none";
        file_scan_extra_roots = [
          "~/.dotfiles"
          "~/Projects"
        ];
        file_scan_depth = 8;
        text_editor = "nvim";
        code_editor = "nvim";
        terminal = "ghostty";
        ui_theme = "custom";
      };
    };
  };
}
