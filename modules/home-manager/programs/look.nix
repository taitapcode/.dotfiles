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

    # Look draws through Vulkan and takes whatever device the loader picks, which on
    # a hybrid laptop is the discrete GPU. The resident is Look's own XDG autostart
    # entry, which systemd turns into app-look@autostart.service, so the pin goes on
    # that unit as a drop-in. The binary stays unwrapped: Look rewrites its autostart
    # Exec from current_exe, and a Nix wrapper would move that path off the profile.
    vulkanIcd = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/run/opengl-driver/share/vulkan/icd.d/radeon_icd.x86_64.json";
      description = ''
        Vulkan ICD handed to the autostart unit as VK_DRIVER_FILES, for hosts where
        the loader's default device is the wrong one. `null` leaves the choice to the
        loader.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    xdg.configFile = lib.optionalAttrs (cfg.vulkanIcd != null) {
      "systemd/user/app-look@autostart.service.d/10-vulkan-icd.conf".text = ''
        [Service]
        Environment=VK_DRIVER_FILES=${cfg.vulkanIcd}
      '';
    };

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
