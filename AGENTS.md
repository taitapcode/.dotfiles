# Dotfiles — AI Agent Guidelines & Architecture Rules

Declarative NixOS configuration managed as a Nix flake with Home Manager, built and deployed via `nh`.

**Read this file before touching anything.** It encodes hard safety rules (section 1), the module conventions this repo depends on (section 5), and how to verify work without mutating the system (section 9).

---

## 1. Safety & Execution Bounds (CRITICAL)

### MANUAL ACTIVATION ONLY

The user builds and activates system generations manually. The agent **builds and verifies nothing onto the live system**.

**NEVER run** (non-exhaustive, spirit over letter):

- `nh os build` / `nh os switch` / `nh os boot` / `nh os test`
- `nixos-rebuild` (any subcommand: `switch`, `boot`, `test`, `dry-activate`)
- `home-manager switch` / `home-manager build`
- `systemctl` (any verb), `reboot`, `poweroff`, `shutdown`
- `nixos-activation`, `switch-to-configuration`
- `nix-store --delete`, `nix-collect-garbage`, `nh clean`

**Allowed and encouraged** (read-only / pure evaluation):

- `read_file`, `search_files`, `git status`, `git diff`, `git log`
- `nix flake check` (pure evaluation)
- `nix eval .#nixosConfigurations.<host>...drvPath`
- `nix flake metadata`, `nix flake show`
- `nix run` / `nix shell` for a **tool** (formatter, linter) — it does not touch the current generation
- App-level validators: `niri validate`, `stylua --check`

### Dry Verification Only

| What changed | Verification |
| :--- | :--- |
| Any `.nix` file, `flake.nix`, `flake.lock`, modules, host configs | `nix flake check` **or** `nix eval .#nixosConfigurations.asus-tuf.config.system.build.toplevel.drvPath` |
| Raw configs under `config/`, assets, static text | **Skip `nix eval`.** Run the app's own validator (`niri validate`, `stylua --check`, JSON/KDL parsers) if one exists |
| `scripts/*.sh` | `bash -n` syntax check; the package still needs `nix eval` of the flake if `scripts/default.nix` changed |

Rebuilding or switching is reserved exclusively for the user. If a task seems to require a rebuild, stop and hand the command to the user as text.

### Working Tree Integrity

- Never discard uncommitted changes (`git restore`, `git checkout --`, `git reset --hard`, `git stash drop`) without explicit user permission.
- Always inspect `git status` and `git diff` first — the tree may carry staged work in progress (e.g. a new flake input) that is not yet committed.
- Never commit, amend, or push unless the user asks.

---

## 2. System Architecture & Target Environments

The repository defines two NixOS host configurations (`nixosConfigurations`), both built from shared modules under `hosts/common/`.

### Primary Target: `asus-tuf` (Daily Driver / Active)

- **Model**: ASUS TUF Gaming A15 (FA506NC). `x86_64-linux`, AMD CPU + NVIDIA GeForce RTX 3050.
- **Hardware integration**:
  - `nixos-hardware.nixosModules.asus-fa506nc`.
  - NVIDIA: `modesetting.enable = true`, `powerManagement.enable = true`, `nvidiaPersistenced = true`.
  - `boot.kernelParams = [ "acpi_backlight=native" ]`.
  - Power / battery: `services.asusd` (charge limit **70%**, Quiet on battery / Performance on AC, `disable_nvidia_powerd_on_battery = true`). `powerManagement.powertop.enable = false` on purpose — do not re-enable.
- **Filesystems**: NTFS `/mnt/Storage` via `ntfs3` (`nofail`), mounted by UUID.
- **Network**: NetworkManager + Cloudflare WARP (`services.cloudflare-warp.enable = true`).
- **Desktop**: Niri compositor + Noctalia shell bar, **SDDM (Wayland greeter) with the qylock `enfield` theme as display manager**, Catppuccin Mocha (accent `blue`), Banana cursor (`size = 28`), Colloid-Dark icons. The Noctalia Greeter (`greetd`) module still exists but is *not* enabled on this host.
- **Input**: `keyd` swaps `Caps Lock` ⇄ `Esc` at hardware level; `fcitx5` + Ngó Sen (Vietnamese, Wayland) with `waydroid` for Android apps.
- **Display profile**: `kanshi` pins the internal panel to `1920x1080@144Hz`.
- **All new modules, packages and changes MUST target and be verified against `asus-tuf`.**

### Deprecated / Reference: `acer-aspire`

- **Status**: Legacy backup host, no longer actively used.
- **Guideline**: Do not build against it or introduce breaking changes for it, but **never break flake evaluation** for it (`nix flake check` must stay green).

---

## 3. Flake Design & Dependency Management

`flake.nix` is the single entrypoint. `system = "x86_64-linux"` is the reference platform; `supportedSystems` in the flake is `[ x86_64-linux aarch64-linux aarch64-darwin ]` for `packages`/`overlays` only.

### Inputs

| Input | URL | Notes |
| :--- | :--- | :--- |
| `nixpkgs` | `github:nixos/nixpkgs/nixos-unstable` | Root of the dependency graph |
| `catppuccin` | `github:catppuccin/nix` | follows `nixpkgs` |
| `nixos-hardware` | `github:nixos/nixos-hardware` | follows `nixpkgs` |
| `home-manager` | `github:nix-community/home-manager` | follows `nixpkgs` |
| `zen-browser` | `github:0xc000022070/zen-browser-flake` | follows `nixpkgs` **and** `home-manager` |
| `helium-flake` | `github:oxcl/nix-flake-helium-browser` | follows `nixpkgs` |
| `nix-index-database` | `github:nix-community/nix-index-database` | follows `nixpkgs` |
| `antigravity-nix` | `github:jacopone/antigravity-nix` | follows `nixpkgs`; installs the Antigravity 2.0 app (`google-antigravity`) — the IDE moved to `google-antigravity-ide` (see section 5) |
| `artcraft` | `github:Hy4ri/artcraft-flake` | follows `nixpkgs`; supplies all ArtCraft app packages (`photocraft`, `vectorcraft`, …), consumed by `app/artcraft.nix` |
| `hermes-agent` | `github:NousResearch/hermes-agent` | follows `nixpkgs` **and** `home-manager`; ships the upstream Home Manager module consumed by `programs/hermes.nix` |
| `sops-nix` | `github:Mic92/sops-nix` | follows `nixpkgs`; supplies `homeManagerModules.sops` + `nixosModules.sops` (see section 5) |
| `qylock` | `github:Darkkal44/qylock` | follows `nixpkgs`; supplies `nixosModules.default` (`programs.qylock`) + `packages.qylock-sddm-themes`, consumed by `service/qylock.nix` |
| `look` | `github:kunkka19xx/look` | follows `nixpkgs`; supplies `homeModules.default` (`programs.lookapp`, binary + config merge), consumed by `programs/look.nix` |
| `luciole` | `github:noctalia-dev/luciole` | follows `nixpkgs`; native Wayland file manager, supplies `homeModules.default` + `nixosModules.default`, consumed by `programs/luciole.nix` + `program/luciole.nix` (see section 5) |
| `ngosen` | `github:ngosen/ngosen` | follows `nixpkgs`; Vietnamese fcitx5 addon (`packages.default` = `fcitx5-ngosen`, built from source: Rust + Qt), consumed by `program/fcitx5.nix` (see section 5) |

- **Consistency Rule (hard)**: every new input MUST declare `inputs.nixpkgs.follows = "nixpkgs"` (and `home-manager.follows = "home-manager"` if it consumes Home Manager) to avoid duplicate package closures in the Nix store.
- **Noctalia** is *not* a flake input: it comes from `pkgs.noctalia`, configured through the upstream NixOS/Home-Manager `noctalia` modules.

### Module wiring (zero-boilerplate)

```nix
scanModules = path:
  builtins.filter (p: baseNameOf p != "default.nix" && lib.hasSuffix ".nix" (toString p))
    (lib.filesystem.listFilesRecursive path);

nixosModulesList = scanModules ./modules/nixos;
homeModulesList  = scanModules ./modules/home-manager;
```

Both lists are appended to every `nixosConfigurations.<host>.modules`, and `homeModulesList` is additionally assigned to `home-manager.users.tai.imports`. `specialArgs = { inherit inputs self; }` (plus the same via `home-manager.extraSpecialArgs` in `hosts/common/core.nix`) — this is why every module can take `{ inputs, self, ... }` in its argument list.

### Outputs

- `packages.${system}` — `import ./scripts nixpkgs.legacyPackages.${system}` (see section 6).
- `overlays.default` — injects those scripts as `pkgs.myScripts.*`.
- `nixosConfigurations.asus-tuf`, `nixosConfigurations.acer-aspire` — both get `home-manager.nixosModules.default`; only `asus-tuf` adds `nixos-hardware.nixosModules.asus-fa506nc`.

### Lockfile

- Update with `nix flake update` from the repository root.
- **Never commit `flake.lock` in isolation.** Bundle a lock update with the commit that adds/updates the dependent package, module or input.

---

## 4. Repository Layout & File Wiring

```
.dotfiles/
├── flake.nix                # Entrypoint: inputs, scanModules, overlays, nixosConfigurations
├── flake.lock               # Pinned input hashes
├── assets/                  # icons/, wallpapers/, profile.jpg, screenshot.png
├── config/                  # Raw app configs consumed by modules (see table below)
│   ├── fcitx5/              # config + profile + conf/*.conf + ngosen-default.conf (seed)
│   ├── niri/config.kdl
│   ├── nvim/                # helper/ config/ plugin/ external/ snippets/
│   └── opencode/command/    # commit.md
├── hosts/
│   ├── common/core.nix      # Shared NixOS base (users, fonts, pipewire, catppuccin, home-manager)
│   ├── common/home.nix      # Shared HM base (cursor, gtk/qt, mimeApps, base packages)
│   ├── asus-tuf/            # configuration.nix + hardware.nix + home.nix  (ACTIVE)
│   └── acer-aspire/         # configuration.nix + hardware.nix + home.nix  (LEGACY)
├── modules/
│   ├── home-manager/
│   │   ├── app/             # anki, antigravity, artcraft, ghostty, helium, mpv, obs, vesktop, zathura, zen-browser
│   │   ├── desktop/         # niri.nix
│   │   │   └── shell/       # noctalia.nix
│   │   └── programs/        # bat, eza, fcitx5, fish, fzf, git, hermes, kanshi, look, luciole, nh, nix-index, nvim, opencode, tmux, yazi, zoxide
│   └── nixos/
│       ├── program/         # fcitx5, localsend, luciole, steam, waydroid
│       └── service/         # keyd, noctalia-greeter, qylock, sddm
├── scripts/                 # default.nix + appimg.sh, battery.sh, note.sh, rcc.sh, touchpad.sh
└── secrets/                 # secrets.yaml — sops/age-encrypted (see section 5)
```

### Path Resolution Rules

- **CRITICAL**: NEVER hardcode absolute home paths (`/home/tai/...`) or local clone paths in Nix expressions.
- Reference everything through `self`:
  - `${self}/config/<app>/...`
  - `self + "/config/<app>"`
  - `${self}/assets/wallpapers/3.png`
  - `${self}/assets/icons/battery-full.svg` (used in `xdg.desktopEntries` icons)

### Configuration Consumption Patterns (`config/` → modules)

Check the existing module before wiring a new config. The repo uses three patterns deliberately:

1. **Directory symlink** — whole `config/<app>` tree linked as one unit.
   ```nix
   # modules/home-manager/desktop/niri.nix
   xdg.configFile."niri".source = self + "/config/niri";
   ```
2. **Inline via `builtins.readFile`** — Neovim Lua (`helper/*.lua`, `config/*.lua`, `plugin/*.lua`) is read into Nix strings and injected into Neovim options/plugin specs. Bespoke tooling files (`external/stylua.toml`, `external/clang-format`, `external/asm-lsp.toml`, `snippets/*.json`) are symlinked individually via `xdg.configFile`.
3. **Individual file symlink** — e.g. Fcitx5 links each conf file to `xdg.configFile."fcitx5/..."` rather than the whole directory.
   Caveat: fcitx5 saves a config via temp-file + `rename()`, so a runtime save (settings GUI Apply, tray toggle) *replaces the store symlink with a regular file*. The declared value re-asserts itself on the next switch. `conf/ngosen.conf` is the exception and is deliberately **not** symlinked — see "Input method: Ngó Sen" in section 5.
   Input methods are split into **two groups** on purpose: `Ngó Sen` (`ngosen` alone) and `Japanese` (`keyboard-us` + `mozc`). Ngó Sen has its own `Super+Space` toggle for English, so it needs no keyboard layout next to it; mozc does. `Super+Alt+Space` (`EnumerateGroupForwardKeys`) hops between the groups — do not collapse this back into one group, and do not put `keyboard-us` back beside `ngosen`: Ngó Sen's own migration addon drops it again on the next start.

Never convert one pattern into another opportunistically; each exists because the app behaves differently (e.g. Neovim needs `readFile` so Lua can be interpolated).

---

## 5. Module Development Patterns

### Auto-Discovery — no `default.nix`, no relative imports

- Every `.nix` file under `modules/nixos/` and `modules/home-manager/` is imported automatically by `scanModules`.
- **Never create a `default.nix`** inside `modules/` (it is filtered out and would be dead code).
- **Never** write `import ../../modules/...` in host configs or modules. Hosts only *declare option values*; `flake.nix` owns the wiring.

### Naming convention (hard)

The option path mirrors the file path, and **the file's basename is the last option segment**:

| File | Option namespace |
| :--- | :--- |
| `modules/home-manager/app/ghostty.nix` | `modules.home.app.ghostty` |
| `modules/home-manager/desktop/shell/noctalia.nix` | `modules.home.desktop.shell.noctalia` |
| `modules/nixos/program/steam.nix` | `modules.nixos.program.steam` |
| `modules/nixos/service/keyd.nix` | `modules.nixos.service.keyd` |

Categories in use: `home-manager` → `app/`, `programs/`, `desktop/` (and `desktop/shell/`); `nixos` → `program/`, `service/`. Stay inside an existing category unless there is a real reason not to.

### Standard template

```nix
{ config, lib, pkgs, ... }:
let
  cfg = config.modules.home.<category>.<name>;
in
{
  options.modules.home.<category>.<name> = {
    enable = lib.mkEnableOption "Enable <name> configuration";
  };

  config = lib.mkIf cfg.enable {
    # home.packages, xdg.configFile, programs.*, services.*
  };
}
```

Add `self` / `inputs` to the argument list only when the module actually uses them (e.g. `{ config, lib, pkgs, self, ... }`).

### Options beyond a bare `enable`

Modules may expose extra typed options next to `enable` — follow the existing style:

```nix
# modules/nixos/service/qylock.nix
theme = lib.mkOption {
  type = lib.types.str;
  default = "enfield";
  example = "nier-automata";
  description = "…";
};
```

```nix
# modules/nixos/program/localsend.nix
openFirewall = lib.mkOption { type = lib.types.bool; default = true; };
```

### Specialisation pattern

Heavy / optional profiles are isolated behind a `useSpecialisation` boolean and `lib.mkMerge`, not enabled unconditionally (see `modules/nixos/program/steam.nix`):

```nix
config = lib.mkIf cfg.enable (
  lib.mkMerge [
    (lib.mkIf (!cfg.useSpecialisation) steamConfig)
    (lib.mkIf cfg.useSpecialisation { specialisation.gaming.configuration = steamConfig; })
  ]
);
```

### Upstream module + declarative managed config (Hermes)

`modules/home-manager/programs/hermes.nix` is a thin wrapper: it does **not** define the options itself, it imports the upstream Home Manager module shipped by the `hermes-agent` flake input.

```nix
imports = [ inputs.hermes-agent.homeManagerModules.default ];
```

- The input owns `programs.hermes-agent` (the CLI on `PATH` + `HERMES_HOME`) and `services.hermes-agent` (declarative `config.yaml`).
- `services.hermes-agent.settings` is **deep-merged** into `~/.hermes/config.yaml` on every switch: keys Nix declares always **win**, keys it does not declare (`_config_version`, onboarding state, runtime-written keys) are **preserved**.
- Enabling it writes `~/.hermes/.managed`, after which the CLI **refuses** `hermes config set|edit` and `hermes setup`, pointing at `home-manager switch`. **Change Hermes configuration in `hermes.nix`, never with the CLI.**
- DeepSeek is text-only, so `auxiliary.vision` routes image/OCR work to Gemini. Every config key lives in `settings` — keep them there, do not edit `~/.hermes/config.yaml` by hand.

### Input method: Ngó Sen (`program/fcitx5.nix` + `programs/fcitx5.nix`)

Ngó Sen replaced `fcitx5-lotus` as the Vietnamese IME. It is a fcitx5 addon, so the system side is just the addon package from the `ngosen` flake input:

```nix
# modules/nixos/program/fcitx5.nix
addons = [ ngosen pkgs.fcitx5-mozc ];
environment.systemPackages = [ ngosen ];
```

- **No daemon, no uinput.** Unlike lotus there is no `fcitx5-lotus-server@<user>`, no `uinput_proxy` user, no udev rules, no `systemd.packages` and no `boot.kernelModules = [ "uinput" ]` — Sen/Preedit reach the app through surrounding text and XTest. Do not reintroduce any of that; the module option `users` was deleted for the same reason, so hosts only set `fcitx5.enable`.
- **The addon package must stay in `environment.systemPackages`**: `i18n.inputMethod` only links addons into the wrapped `fcitx5` binary, so `fcitx5-ngosen-settings` (settings window) and its desktop entry would otherwise be off `PATH`.
- **Built from source** (Rust + Qt, `doCheck = true`, absent from `cache.nixos.org`), so the first switch after a version bump compiles it. Bump with `nix flake update ngosen`; the input follows `nixpkgs`.
- **`config/fcitx5/ngosen-default.conf` is a seed, never a symlink.** `home.activation.fcitx5NgosenSeed` copies it to `~/.config/fcitx5/conf/ngosen.conf` as a real file, and only while that file is absent; afterwards the live file is authoritative, because the settings window and the `` ` `` per-app menu rewrite it and the engine writes its siblings with ofstream/rename — a store symlink would be read-only and every GUI save would fail. So change a running box in the GUI (`fcitx5-ngosen-settings`), and extend the seed only with what a fresh install must get right. Nothing under `~/.config/fcitx5/conf/ngosen-*.conf` is tracked back into the repo: `ngosen-app-rules.conf`, `ngosen-vim-apps.conf`, `ngosen-emoji-apps.conf`, `ngosen-suggest-apps.conf`, `ngosen-teencode-apps.conf`, `ngosen-macro-table.conf`, `ngosen-custom-keymap.conf`, `ngosen-app-switch.conf`, `ngosen-emoji-words.conf`, `ngosen-web-terminal-apps.conf` and `ngosen-emoji-history.conf` are all runtime state.
- The seed pins `Mode=Sen`, `InputMethod=Telex`, `OutputCharset=Unicode`, `VietnameseOn=True`, `SettingsVersion=2` and `[ToggleKey] 0=Super+space`; the live file additionally has `AutoNonVnRestore=False`, which the GUI toggled. `SettingsVersion` is load-bearing: without it Ngó Sen's legacy upgrade path rewrites `ToggleKey` to `Ctrl+Space` instead of the declared chord.
- **`Hotkey/TriggerKeys` and `Hotkey/EnumerateForwardKeys` in `config/fcitx5/config` are empty on purpose.** fcitx5 handles its global switch keys in the `InputMethod` event phase, registered before the addon's key handler, so a chord bound in both places is consumed by fcitx5 and Ngó Sen's toggle never fires. `Super+Space` therefore belongs to Ngó Sen alone; `Super+Alt+Space` (`EnumerateGroupForwardKeys`) stays with fcitx5 for the group hop. Do not add `Super+space` back to the fcitx config.
- Per-app modes live in `~/.config/fcitx5/conf/ngosen-app-rules.conf` as plain `app=mode` lines (`0` Off, `2` Sen, `5` Preedit), written by the `` ` `` menu in each app; the addon's migration addon copies the old `lotus-app-rules.conf` there on first start.
- **Migration addon** (`ngosenmigrate`, loaded before the profile is read): copies `lotus.conf`, `lotus-app-rules.conf`, `lotus-macro-table.conf`, `lotus-custom-keymap.conf`, `lotus-emoji-history.conf` to their `ngosen-*` twins, renames `lotus` → `ngosen` in the fcitx5 profile, and drops a lone `keyboard-*` item sitting beside Ngó Sen. It only renames when `inputmethod/lotus.conf` is absent from the addon search path, so never keep `fcitx5-lotus` installed alongside.

### Greeter: qylock SDDM theme (`service/qylock.nix`)

`modules/nixos/service/qylock.nix` imports `inputs.qylock.nixosModules.default` and sets `programs.qylock` (themes from the store + `services.displayManager.sddm.theme`), so `services.displayManager.sddm` must be on — it chains `modules.nixos.service.sddm.enable` itself. `quickshell.enable = false` skips the Quickshell lockscreen wrapper (only the greeter is wanted).

- SDDM finds a theme **by name** through `ThemeDir = /run/current-system/sw/share/sddm/themes`, which is why the upstream module also adds the theme package to `environment.systemPackages` — do not remove that.
- The QML modules the themes import (`Qt5Compat.GraphicalEffects`, `QtMultimedia`, `QtSvg`) arrive via `services.displayManager.sddm.extraPackages`; `enfield` plays `bg.mp4` with the FFmpeg backend already inside `qt6.qtmultimedia`.
- `catppuccin.sddm.enable = false` is mandatory: `catppuccin.autoEnable = true` otherwise installs its own theme and **collides** on `services.displayManager.sddm.theme`.
- `services.displayManager.defaultSession = "niri"` picks the only Wayland session; the greeter runs on `wayland.compositor = "weston"` (nixpkgs default) — switch to `"kwin"` only if the greeter renders black.
- **Cursor**: `[Theme] CursorTheme` alone is not enough on Wayland. SDDM hands the greeter only a whitelist of variables (`LANG*`, `LD_LIBRARY_PATH`, `QML2_IMPORT_PATH`, `QT_PLUGIN_PATH`, `XDG_DATA_DIRS`) and `libwayland-cursor` ignores `XDG_DATA_DIRS`, so the greeter finds no theme and draws **no pointer at all**. `General.GreeterEnvironment = "XCURSOR_PATH=<theme pkg>/share/icons:/run/current-system/sw/share/icons"` is what makes it resolvable — keep it, and keep `banana-cursor` in `environment.systemPackages`. Note `GreeterEnvironment` is also where nixpkgs sets `QT_WAYLAND_SHELL_INTEGRATION=layer-shell` for `compositor = "kwin"`, so merge rather than overwrite if you ever switch.

### Launcher: Look (`programs/look.nix`)

`modules/home-manager/programs/look.nix` imports `inputs.look.homeModules.default` and sets `programs.lookapp` — that single module both installs `lookapp` (upstream default package, i.e. `inputs.look.packages.<system>.default`) and merges declared keys into `~/.look/config`.

- The upstream Home Manager module **merges** declared keys into `~/.look/config` rather than symlinking it, because Look rewrites that file itself from its settings panel; declared keys win, everything else in the file is preserved.
- **The prebuilt binary is only on the project's own cache** (`lookapp` is absent from `cache.nixos.org`), so `lookapp` compiles from source (Rust + gpui) unless that cache is added as a substituter.
- **niri has no API to register an app's global hotkey at runtime**, so Look's own hotkey is off (`settings.launcher_hotkey = "none"`) and the toggle is a hand-written bind in `config/niri/config.kdl`: `Mod+D allow-inhibiting=false { spawn "lookapp" "--toggle"; }`. `launcher_hotkey` is not an alternative to that bind — on niri Look only reports a "bind a key manually" notice (`wayland_shortcut.rs` matches `Compositor::Niri` to `report_niri_keybinding()` and registers nothing). `lookapp --toggle` reaches the running instance over D-Bus (`com.look.Desktop`) or, failing that, its control socket — no `gdbus` wrapper is needed (`gdbus` is not installed on this host; `dbus-send`/`busctl` are).
- `allow-inhibiting=false` matters: without it niri hands `Mod+D` to a window holding a keyboard-shortcuts inhibitor (fullscreen games, browsers, VMs) and Look never opens over them.
- `settings` also widens indexing: `file_scan_extra_roots = [ "~/.dotfiles" "~/Projects" ]` on top of the Linux defaults (`~/Desktop`, `~/Documents`, `~/Downloads`, `~/Pictures`, `~/Videos`) with `file_scan_depth = 8`. Extra roots may not nest inside a default root or in each other; hidden entries and `skip_dir_names` (`node_modules`, `.venv`, …) are never walked, so `.git` costs nothing and needs no `ignored_patterns_*`. Depth matters: the default 4 reaches only 251 of the 1583 files under `~/Projects` (the hermes-brain skills and HCMUT archives sit 5-8 deep) while 8 stays far under `file_scan_limit = 8000`. Translation needs no config — Look's own `t"` prefix uses the built-in `vi,en,ja` default.

- **Autostart is Look's own XDG entry, not a niri `spawn-at-startup`.** `launch_at_login = true` makes Look write `~/.config/autostart/look.desktop` (`Exec=lookapp --hidden`) and `systemd-xdg-autostart-generator` turns it into `app-look@autostart.service` on `graphical-session.target` (proof: `/proc/<pid>/cgroup` of the resident, one start per login in `journalctl --user -u app-look@autostart.service`). Two starters race, so never add a second one.
- `modules.home.programs.look.vulkanIcd` puts `VK_DRIVER_FILES` on that unit as a drop-in; the host picks the ICD. `asus-tuf` pins RADV, because the loader otherwise picks the NVIDIA dGPU: the first `show` after the dGPU idles costs ~1.9 s there, against ~110-200 ms on the iGPU with no `/dev/nvidia*` mapped. The binary stays unwrapped — Look rewrites its autostart `Exec` from `current_exe` and `path_alias`, which lands on the profile path only while no wrapper sits in front of it.

### File manager: Luciole (`programs/luciole.nix` + `program/luciole.nix`)

Nautilus is gone. `hosts/common/home.nix` no longer installs it, `inode/directory` maps to `dev.noctalia.luciole.desktop`, the Noctalia dock pins the app id `dev.noctalia.luciole`, and niri's `Mod+E` spawns `luciole`.

- `programs/luciole.nix` imports `inputs.luciole.homeModules.default` and flips `programs.luciole.enable`, re-exporting the upstream `settings` option as `modules.home.programs.luciole.settings` so host configs never set `programs.*` directly. The upstream module installs the package and renders declared `settings` to `~/.config/luciole/config.toml`, while changes made in the GUI land in `settings.toml` and take precedence. Declare preferences in `settings`; do not edit either file by hand. `settings` accepts an attribute set (converted to TOML), a raw TOML string, or a path, and is validated at build time with `luciole config validate` (`checkConfig`).
- `program/luciole.nix` is the portal half: `xdg.portal.extraPortals` gets the luciole package (it ships `share/xdg-desktop-portal/portals/luciole.portal` plus the D-Bus service) and `xdg-desktop-portal-gtk` as fallback, and `xdg.portal.config.niri."org.freedesktop.impl.portal.FileChooser"` is `lib.mkForce [ "luciole" "gtk" ]`. The force is required: with `programs.niri.useNautilus = false` the niri module sets that same key to the plain string `"gtk"`, so an unforced list is a type conflict.
- `services.gvfs.enable` stays on for Trash, mounted drives and `sftp://`/`smb://`; the Luciole package alone does not start the GVfs daemons.
- The input follows `nixpkgs`, which moves the derivation hash off the project's own Cachix (built against Luciole's pinned nixpkgs), so the first switch compiles `luciole` and its Glycin-patched `gdk-pixbuf`/`librsvg` from source. Do not add `noctalia.cachix.org` expecting a hit, and do not drop `nixpkgs.follows` to obtain one.
- Luciole is 0.1.x: settings keys and shortcuts can move between releases, so read the pinned module before adding `settings`.

### App: Antigravity (`app/antigravity.nix`)

`antigravity-nix` is version-pinned by its own `flake.lock`, so the app only moves when you run `nix flake update antigravity-nix`. Since Antigravity 2.0 (May 2026) the flake splits into three packages and **`default` is no longer the IDE**:

- `google-antigravity` (= `default`) — the Antigravity 2.0 app; this is what the module installs.
- `google-antigravity-ide` — the legacy IDE, same product the `nixpkgs` `antigravity-ide` package ships.
- `google-antigravity-cli` — the `agy` CLI, successor to the Gemini CLI.

Every variant has an `-no-fhs` twin. FHS is the default so the bundled Chromium finds its libraries, but its bubblewrap sandbox sets `no new privileges`, which breaks `sudo` in the integrated terminal — set `useFHS = false` on the `callPackage` if that ever matters.

The flake installs the raw FHS launcher without Chromium switches, unlike the nixpkgs VSCode wrapper (which adds them when `NIXOS_OZONE_WL` is set), so the module wraps the binary itself to force `--ozone-platform-hint=auto`, `--enable-wayland-ime` and `--wayland-text-input-version=3`. The desktop entry is `antigravity.desktop` and the Noctalia dock pins the app id `antigravity`.

### Noctalia settings ownership (`desktop/shell/noctalia.nix`)

`programs.noctalia.settings` renders `~/.config/noctalia/config.toml` as a store symlink. The running shell also keeps a writable override layer at `~/.local/state/noctalia/settings.toml`, written by its own settings GUI, and **every key present there wins over the declarative value** — a `dock.pinned` edit in the module changes nothing while an older list sits in that file. When a GUI change should stick, copy it into `settings` in the module, then remove the override file so the module becomes the only source (`systemctl --user stop noctalia`, delete the file, start it again — a running instance writes its in-memory values back on exit). `theme.templates` only generates the per-app colour files (`ghostty`, `luciole`, the community list) when `enable_builtin_templates` / `enable_community_templates` are true.

### Sops secrets (`secrets/`, `modules.home.programs.sops`)

`sops-nix` is wired from both sides: `inputs.sops-nix.nixosModules.sops` in `hosts/common/core.nix` and `inputs.sops-nix.homeManagerModules.sops` in `hosts/common/home.nix`. `modules/home-manager/programs/sops.nix` sets `defaultSopsFile = self + "/secrets/secrets.yaml"` (age-encrypted, key at `~/.config/sops/age/keys.txt`) and exports `SOPS_AGE_KEY_FILE`.

Consumers declare `sops.secrets."<name>"` guarded by `config.modules.home.programs.sops.enable` — e.g. Hermes pulls `sops.secrets."hermes-env"` out to `~/.hermes/.env`. **Never commit plaintext secrets or age keys**; add new secrets to `secrets/secrets.yaml` with `sops` and reference the same key name from the consumer module.

### Auto-chains (do not duplicate work)

- `modules.home.programs.fish.enable` ⇒ also enables `fzf`, `zoxide`, `yazi`, `nix-index`.
- `modules.home.desktop.niri.enable` ⇒ also enables `modules.home.desktop.shell.noctalia` and sets the Wayland session variables.
- `modules.nixos.service.qylock.enable` ⇒ also enables `modules.nixos.service.sddm` (SDDM is the display manager the qylock theme is applied to).

### Niri runtime state via `include` (`config/niri/config.kdl`)

`~/.config/niri` is a store symlink (`xdg.configFile."niri".source = self + "/config/niri"`), so nothing can edit `config.kdl` at runtime. Anything niri has to change live therefore lives in a writable file that `config.kdl` pulls in:

```kdl
include optional=true "~/.local/state/niri/touchpad.kdl"
```

- `include` works **only at the top level** (26.04 supports `optional=true` and `~` expansion); the included file is watched, so writing it live-reloads the config.
- `input.touchpad` is a **non-merging** section, so the included block replaces the whole touchpad section — keep the included file down to the `off` flag and let the main config keep `tap` / `natural-scroll`.
- Writer: `scripts/touchpad.sh` (`pkgs.myScripts.touchpad`), installed by `modules/home-manager/desktop/niri.nix` and bound to `XF86TouchpadToggle` (Fn+F10, confirmed via `/sys/class/input/*/capabilities/key`).

### Where to enable a new module

Both host `home.nix` (Home Manager modules) and `configuration.nix` (NixOS modules) declare values in a single `modules = { ... }` block. `asus-tuf` is the host that must be updated; touch `acer-aspire` only if the change is genuinely shared.

---

## 6. Helper Scripts (`scripts/`)

- Shell source: `scripts/<name>.sh`.
- Packaging: `scripts/default.nix`, a `pkgs: { ... }` function using `pkgs.writeShellApplication` with **explicit `runtimeInputs`** and `text = builtins.readFile ./<name>.sh;`.

Registered scripts:

| Script | `runtimeInputs` | Exposed as |
| :--- | :--- | :--- |
| `note.sh` | `git`, `neovim`, `coreutils` | `pkgs.myScripts.note` |
| `rcc.sh` | `gcc` | `pkgs.myScripts.rcc` |
| `battery.sh` | `libnotify`, `coreutils`, `gnugrep` + `asusctl` (Linux only) | `pkgs.myScripts.battery` |
| `touchpad.sh` | `libnotify`, `coreutils`, `gnugrep` + `niri` (Linux only) | `pkgs.myScripts.touchpad` |
| `appimg.sh` | `coreutils`, `desktop-file-utils`, `file`, `findutils`, `gawk`, `gnugrep`, `libarchive`, `squashfsTools` | `pkgs.myScripts.appimg` |

### Adding a new script

1. Add `scripts/<name>.sh` with `#!/usr/bin/env bash` and strict handling.
2. Register it in `scripts/default.nix`:
   ```nix
   <name> = pkgs.writeShellApplication {
     name = "<name>";
     runtimeInputs = with pkgs; [ <deps> ];
     text = builtins.readFile ./<name>.sh;
   };
   ```
   Use `pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [ ... ]` for Linux-only deps — packages are built for `aarch64-darwin` too.
3. **`flake.nix` does NOT need modification** — `import ./scripts <pkgs>` and `overlays.default` pick it up.
4. Consume it as `pkgs.myScripts.<name>` (`myScripts.<name>` inside a `with pkgs;` list, as in `hosts/asus-tuf/configuration.nix`).

---

## 7. Code Formatting & Tooling Guidelines

Adhere to the repo's formatters. `nixfmt`, `stylua`, `statix` and `deadnix` are **not on `PATH`** — invoke them through `nix run` / `nix shell` (do not assume a global binary):

| Language | Formatter / linter | Command |
| :--- | :--- | :--- |
| Nix | `nixfmt` (RFC style) | `nix run nixpkgs#nixfmt -- <files>` |
| Lua | `stylua` (2-space indent, single quotes, `config/nvim/external/stylua.toml`) | `nix run nixpkgs#stylua -- --check <files>` |
| Python | `black --line-length 120` | — |
| C / C++ | `clang-format` (settings in `config/nvim/external/clang-format`) | — |
| Shell | bash, `set -euo pipefail` where applicable; `shellcheck` via `writeShellApplication` | — |
| KDL (Niri) | `niri validate` (installed at `/run/current-system/sw/bin/niri`) | — |

Style expectations: modules modular, concise, single-purpose; keep lists alphabetically sorted where the surrounding file already is; two-space Nix indentation as produced by `nixfmt`.

---

## 8. Git & Commit Guidelines

- **Convention**: [Conventional Commits](https://www.conventionalcommits.org/). Types in use: `feat:`, `fix:`, `chore:`, `refactor:`, `docs:`, `style:`.
- **Format**: `<type>: <short lowercase imperative description>` — one logical change per commit.
- Examples from history:
  - `feat: add antigravity ide integration`
  - `fix: update fcitx5 trigger key and wayland support`
  - `refactor: move qbittorrent from home-manager to system packages`
  - `chore: update flake inputs`
- **Identity**: `taitapcode` / `hoangductai2007@gmail.com`, branch `main`.
- **Security & cleanliness**: never commit credentials, SSH keys, VPN secrets or private tokens; do not add ad-hoc ignore rules to a global `.gitignore` unless truly project-wide.
- Stage only the files the change touches; this repo frequently carries unrelated staged work.

---

## 9. Verification Checklist Before Completing Any Task

1. [ ] **Naming & placement**: new module file sits under `modules/{nixos,home-manager}/<category>/`, basename equals the final option segment, no `default.nix`, no relative imports.
2. [ ] **Enable wiring**: the option is actually enabled from the relevant host config (`hosts/asus-tuf/...`) — an unreferenced module silently does nothing.
3. [ ] **Syntax & evaluation**: if any `.nix`, flake input or lock entry changed — `nix flake check` or `nix eval .#nixosConfigurations.asus-tuf.config.system.build.toplevel.drvPath`. If only non-Nix files under `config/` changed — skip Nix evaluation and run the app validator instead.
4. [ ] **Path references**: no hardcoded `/home/tai/...`; only `self`-relative references.
5. [ ] **No system mutations**: confirm no `nh os switch`, `nixos-rebuild`, `systemctl`, or `reboot` was executed.
6. [ ] **Formatting**: touched `.nix` formatted with `nixfmt`, Lua with `stylua`; scripts keep bash strictness.
7. [ ] **Working tree**: `git status` reviewed; no uncommitted user work discarded; nothing committed or pushed unless asked.
