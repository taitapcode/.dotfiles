{
  config,
  lib,
  inputs,
  ...
}:

let
  cfg = config.modules.home.app.zen-browser;
in
{
  imports = [
    inputs.zen-browser.homeModules.beta
  ];

  options.modules.home.app.zen-browser.enable = lib.mkEnableOption "Enable zen browser";

  config = lib.mkIf cfg.enable {
    programs.zen-browser = {
      enable = true;
      setAsDefaultBrowser = true;

      policies =
        let
          mkExtensionSettings = builtins.mapAttrs (
            _: pluginConfig: {
              install_url = "https://addons.mozilla.org/firefox/downloads/latest/${pluginConfig.id}/latest.xpi";
              installation_mode = "force_installed";
              private_browsing = pluginConfig.private_allow or true;
            }
          );
          uboFilterLists = [
            # uBlock filters 5/5
            "ublock-filters"
            "ublock-badware"
            "ublock-privacy"
            "ublock-quick-fixes"
            "ublock-unbreak"
            # Ads 2/3 (removed adguard-mobile)
            "easylist"
            "adguard-generic"
            # Privacy 3/3
            "easyprivacy"
            "adguard-spyware-url"
            "block-lan"
            # Malware / Multipurpose 2/2
            "urlhaus-1"
            "curben-phishing"
            "plowe-0"
            "dpollock-0"
            # Cookie notices 4/4
            "fanboy-cookiemonster"
            "ublock-cookies-easylist"
            "adguard-cookies"
            "ublock-cookies-adguard"
            # Social widgets 3/3
            "fanboy-social"
            "adguard-social"
            "fanboy-thirdparty_social"
            # Annoyances 10/10 (5 EasyList + 4 AdGuard + uBO)
            "easylist-annoyances"
            "easylist-chat"
            "easylist-newsletters"
            "easylist-notifications"
            "fanboy-ai-suggestions"
            "adguard-popup-overlays"
            "adguard-mobile-app-banners"
            "adguard-other-annoyances"
            "adguard-widgets"
            "ublock-annoyances"
            # Regions
            "VIE-1"
          ];
        in
        {
          AutofillAddressEnabled = false;
          AutofillCreditCardEnabled = false;
          DisableAppUpdate = false;
          DisableFeedbackCommands = true;
          DisableFirefoxStudies = true;
          DisablePocket = true;
          DisableTelemetry = true;
          DontCheckDefaultBrowser = true;
          NoDefaultBookmarks = true;
          OfferToSaveLogins = false;
          TranslateEnabled = false;

          # Addons
          ExtensionSettings = mkExtensionSettings {
            "uBlock0@raymondhill.net" = {
              id = "ublock-origin";
            };
            "{446900e4-71c2-419f-a6a7-df9c091e268b}" = {
              id = "bitwarden-password-manager";
            };
            "dont-track-me-google@robwu.nl" = {
              id = "dont-track-me-google1";
            };
            "{74145f27-f039-47ce-a470-a662b129930a}" = {
              id = "clearurls";
            };
          };

          # https://github.com/gorhill/uBlock/blob/master/assets/assets.json
          "3rdparty".Extensions."uBlock0@raymondhill.net".toOverwrite.filterLists = [
            "user-filters"
          ]
          ++ uboFilterLists;
        };

      profiles.default = {
        presets = {
          betterfox.enable = true;
        };

        settings = {
          "zen.welcome-screen.seen" = true;
          "zen.tabs.vertical.right-side" = true;
          "zen.theme.gradient" = true;
          "zen.theme.gradient.show-custom-color" = true;
          "browser.ctrlTab.sortByRecentlyUsed" = true;
          "browser.engagement.ctrlTab.has-used" = true;
          "browser.translations.automaticallyPopup" = false;
          "ui.systemUsesDarkTheme" = 1;
          "general.autoScroll" = true;
          "layout.spellcheckDefault" = 0;
        };

        mods = [
          "a6335949-4465-4b71-926c-4a52d34bc9c0" # Better Find Bar
          "f7c71d9a-bce2-420f-ae44-a64bd92975ab" # Better Unloaded Tabs
          "72f8f48d-86b9-4487-acea-eb4977b18f21" # Better CtrlTab Panel
          "4ab93b88-151c-451b-a1b7-a1e0e28fa7f8" # No Sidebar Scrollbar
          "906c6915-5677-48ff-9bfc-096a02a72379" # Floating Status Bar
          "58649066-2b6f-4a5b-af6d-c3d21d16fc00" # Private Mode Highlighting
          "8039de3b-72e1-41ea-83b3-5077cf0f98d1" # Trackpad Animation
          "599a1599-e6ab-4749-ab22-de533860de2c" # Pimp your PiP
        ];

        keyboardShortcuts = [
          {
            id = "zen-workspace-backward";
            key = "q";
            modifiers = {
              alt = true;
            };
          }
          {
            id = "zen-workspace-forward";
            key = "w";
            modifiers = {
              alt = true;
            };
          }
        ];

        containersForce = true;
        containers = {
          Personal = {
            color = "purple";
            icon = "fingerprint";
            id = 1;
          };
          Study = {
            color = "blue";
            icon = "briefcase";
            id = 2;
          };
        };

        spacesForce = false;
        pinsForce = false;
        pinsForceAction = "remove";
        spaces = {
          "Daily" = {
            position = 1000;
            icon = "💻";
            container = 1;
            pins = {
              "GitHub" = {
                url = "https://github.com";
                position = 101;
                isEssential = true;
                container = 1;
              };
              "Gmail" = {
                url = "https://mail.google.com/mail/u/0/#inbox";
                position = 102;
                isEssential = true;
                container = 1;
              };
              "Drive" = {
                url = "https://drive.google.com/drive/my-drive";
                position = 103;
                isEssential = true;
                container = 1;
              };
              "Youtube" = {
                url = "https://www.youtube.com/";
                position = 104;
                isEssential = true;
                container = 1;
              };
              "Youtube Music" = {
                url = "https://music.youtube.com/";
                position = 105;
                isEssential = true;
                container = 1;
              };
              "NotebookLM" = {
                url = "https://notebook.google.com/";
                position = 106;
                isEssential = true;
                container = 1;
              };
              "Claude" = {
                url = "https://claude.ai/";
                position = 107;
                isEssential = true;
                container = 1;
              };
              "Gemini" = {
                url = "https://gemini.google.com/app";
                position = 108;
                isEssential = true;
                container = 1;
              };
              "Chat GPT" = {
                url = "https://chatgpt.com/";
                position = 109;
                isEssential = true;
                container = 1;
              };
            };
            theme = {
              type = "gradient";
              colors = [
                {
                  red = 59;
                  green = 59;
                  blue = 59;
                  algorithm = "floating";
                  lightness = 23;
                  type = "explicit-lightness";
                }
              ];
              opacity = 0.5;
              texture = 0.0;
            };
          };
          "Study" = {
            position = 2000;
            icon = "📚";
            container = 2;

            pins = {
              "MyBK" = {
                url = "https://mybk.hcmut.edu.vn/my/index.action";
                position = 101;
                isEssential = true;
                container = 2;
              };
              "HCMUT Gmail" = {
                url = "https://mail.google.com/mail/u/0/#inbox";
                position = 102;
                isEssential = true;
                container = 2;
              };
              "HCMUT Drive" = {
                url = "https://drive.google.com/drive/my-drive";
                position = 103;
                isEssential = true;
                container = 2;
              };
              "HCMUT Courseware" = {
                url = "https://www.hcmut-courseware.org/";
                position = 104;
                isEssential = true;
                container = 2;
              };
            };
            theme = {
              type = "gradient";
              colors = [
                {
                  red = 59;
                  green = 59;
                  blue = 59;
                  algorithm = "floating";
                  lightness = 23;
                  type = "explicit-lightness";
                }
              ];
              opacity = 0.5;
              texture = 0.0;
            };
          };
        };
      };
    };
  };
}