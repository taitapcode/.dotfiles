{
  config,
  inputs,
  lib,
  pkgs,
  self,
  ...
}:
let
  cfg = config.modules.home.desktop.shell.noctalia;
  wallpaperPath = "${self}/assets/wallpapers";
  defaultWallpaper = "${wallpaperPath}/1.png";
in
{
  options.modules.home.desktop.shell.noctalia.enable =
    lib.mkEnableOption "Enable Noctalia shell configuration";

  config = lib.mkIf cfg.enable {
    home.packages = [
      pkgs.jq
      pkgs.ncdu
    ];

    programs.noctalia = {
      enable = true;
      systemd.enable = true;
      settings = {
        audio.enable_overdrive = true;

        backdrop.enabled = true;

        battery.warning_threshold = 20;

        bar = {
          order = [ "top" ];
          top = {
            background_opacity = 0.9;
            end = [
              "tray"
              "cpu"
              "ram"
              "brightness"
              "volume"
              "notifications"
              "clipboard"
              "bluetooth"
              "network"
              "battery"
              "session"
            ];
            margin_edge = 0;
            margin_ends = 0;
            radius = 0;
            shadow = false;
            start = [ "workspaces" ];
            widget_spacing = 8;
          };
        };

        brightness.sync_all_monitors = true;

        control_center = {
          sidebar = "compact";
          sidebar_section = "none";
          calendar = {
            show_events_card = false;
          };
        };

        desktop_widgets = {
          enabled = false;
          schema_version = 2;
          widget_order = [ ];

          grid = {
            cell_size = 16;
            major_interval = 4;
            visible = true;
          };

          widget = { };
        };

        dock = {
          auto_hide = true;
          auto_hide_reveal_delay_ms = 175;
          background_opacity = 1.0;
          cross_axis_padding = 0;
          enabled = true;
          icon_size = 70;
          inactive_opacity = 0.95;
          item_spacing = 0;
          magnification_scale = 1.5;
          main_axis_padding = 0;
          pinned = [
            "com.mitchellh.ghostty"
            "zen-beta"
            "dev.noctalia.luciole"
            "antigravity"
            "vesktop"
            "org.pwmt.zathura"
            "anki"
            "helium"
            "LocalSend"
            "steam"
            "ai.storyteller.wordcraft"
            "ai.storyteller.deckcraft"
            "ai.storyteller.gridcraft"
            "ai.storyteller.photocraft"
          ];
          position = "bottom";
          reserve_space = false;
          show_dots = true;
          smart_auto_hide = true;
        };

        location.address = "Ho Chi Minh City, Vietnam";

        lockscreen = {
          blur_intensity = 0.1;
          tint_intensity = 0.1;
          transition = [
            "disc"
            "stripes"
            "wipe"
          ];
        };

        lockscreen_widgets = {
          enabled = true;
          schema_version = 2;
          widget_order = [
            "lockscreen-login-box@DP-9"
          ];

          grid = {
            cell_size = 16;
            major_interval = 4;
            visible = true;
          };

          widget = {

            "lockscreen-login-box@DP-9" = {
              box_height = 196.0;
              box_width = 810.0;
              cx = 1280.0;
              cy = 1258.0;
              output = "DP-9";
              placement_height = 1440.0;
              placement_width = 2560.0;
              rotation = 0.0;
              type = "login_box";
              settings = {
                background_color = "surface_container";
                background_opacity = 0.88;
                background_radius = 12.0;
                center_password_text = false;
                input_opacity = 1.0;
                input_radius = 6.0;
                layout = "regular";
                show_caps_lock = true;
                show_keyboard_layout = true;
                show_login_button = true;
                show_media = true;
                show_password_reveal = true;
                show_session_buttons = true;
                show_unlock_hint = true;
                show_weather = true;
              };
            };
          };
        };

        notification = {
          background_opacity = 0.8;
          history_retention_hours = 1;
          position = "top_center";
        };

        osd = {
          background_opacity = 0.8;
          kinds = {
            keyboard_layout = false;
            media = false;
          };
        };

        plugins = {
          enabled = [ "nightwatch75/file-search" ];
          source = [
            {
              name = "official";
              kind = "git";
              location = "https://github.com/noctalia-dev/official-plugins";
              enabled = true;
            }
            {
              name = "community";
              kind = "path";
              location = "${inputs.noctalia-plugins}";
              enabled = true;
            }
          ];
        };

        shell = {
          avatar_path = "${self}/assets/profile.jpg";
          corner_radius_scale = 1.6;
          font_family = "CaskaydiaCove NFM SemiBold";
          greeter_sync = {
            auto_sync = true;
          };
          lang = "en";
          niri_overview_type_to_launch_enabled = true;
          password_style = "random";
          screen_time_enabled = true;
          settings_show_advanced = true;
          settings_window_translucent = true;
          show_location = true;

          launcher = {
            categories = false;
            layout = "simple";
            search_position = "top";
            providers = {
              emoji = {
                global = false;
                prefix = "";
              };
              session.global = false;
              wallpaper.global = false;
            };
          };

          panel = {
            border_width = 0.0;
            clipboard_placement = "floating";
            polkit_placement = "attached";
          };

          screenshot = {
            confirm_region = true;
            directory = "~/Pictures/Screenshots";
            filename_pattern = "Screenshot %Y-%m-%d %H-%M-%S";
          };

          shadow.direction = "down_right";

          window_switcher = {
            mru = true;
          };
        };

        theme = {
          builtin = "Catppuccin";
          community_palette = "Oxocarbon";
          mode = "dark";
          pure_black_dark = true;
          source = "wallpaper";
          terminal_colors = "standard";
          wallpaper_scheme = "m3-content";
          templates = {
            builtin_ids = [
              "luciole"
              "niri"
            ];
            enable_builtin_templates = true;
            enable_community_templates = false;
          };
        };

        wallpaper = {
          default.path = defaultWallpaper;
          directory = wallpaperPath;
          last.path = defaultWallpaper;
          transition = [
            "disc"
            "stripes"
            "wipe"
            "zoom"
          ];
          transition_duration = 1000;
          transition_on_startup = true;
        };

        widget = {
          battery = {
            display_mode = "graphic";
            show_label = true;
          };
          clock = {
            color = "on_surface";
            format = "{: %H:%M - %A, %d/%m/%Y }";
          };
          media.hide_when_no_media = true;
          network.show_label = false;
          workspaces = {
            hide_when_empty = true;
            show_labels = false;
          };
        };
      };
    };
  };
}
