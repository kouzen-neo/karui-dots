<p align="center">
  <img src="assets/logo.png" width="540" alt="karui-dots logo">
</p>

<h1 align="center">karui-dots</h1>

<p align="center">
  <strong>Lightweight, functional Arch Linux + Niri dotfiles.</strong><br>
  Pure Bash installer, interactive setup wizard, dynamic wallust theming, and zero bloat.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Arch_Linux-1793D1?style=flat-square&logo=arch-linux&logoColor=white" alt="Arch Linux">
  <img src="https://img.shields.io/badge/WM-Niri_Wayland-20242A?style=flat-square" alt="Niri Wayland">
  <img src="https://img.shields.io/badge/Installer-Pure_Bash-4EAA25?style=flat-square&logo=gnu-bash&logoColor=white" alt="Pure Bash">
  <img src="https://img.shields.io/badge/AUR_Required-1_(wallust)-FF5E45?style=flat-square" alt="1 AUR Package">
</p>

<p align="center">
  <a href="#screenshots">Screenshots</a> ·
  <a href="#included-modules">Modules</a> ·
  <a href="#quick-start">Quick Start</a> ·
  <a href="#keybindings-niri">Keybindings</a> ·
  <a href="docs/architecture.md">Architecture</a> ·
  <a href="#conflicting-daemons-migrating-from-another-wmde">Migration</a> ·
  <a href="#testing">Testing</a>
</p>

---

## Screenshots

![Desktop — Niri, Waybar, Alacritty, Fastfetch, and Yazi](assets/screenshots/desktop.webp)

| Settings Hub (`MOD + O`) | Wallpaper Selector (`MOD + W`) |
| :---: | :---: |
| ![Settings Hub](assets/screenshots/settings.webp) | ![Wallpaper Selector](assets/screenshots/wallpapers.webp) |

| Audio Mixer (`wiremix`) | System Monitor (`htop`) |
| :---: | :---: |
| ![Audio Mixer](assets/screenshots/audio-mixer.webp) | ![System Monitor](assets/screenshots/system-monitor.webp) |

## Repository Layout

```text
.
├── setup.sh            # Interactive menu wizard (supports local run & curl | bash)
├── bootstrap-arch.sh   # Fresh Arch Linux installer (official + AUR packages + wallpapers + linking)
├── install.sh          # CLI symlink manager (--dry-run, --only, --check-deps, --uninstall, --list)
├── lib/
│   ├── deps.sh         # Per-module binary dependency checker
│   ├── log.sh          # Structured logging helpers
│   ├── manifest.sh     # Declarative group/module source-to-target registry
│   └── symlink.sh      # Safe linking, backup, and ownership-checked unlinking
├── packages/
│   ├── arch-pacman.txt # Curated official Arch packages
│   └── arch-aur.txt    # Curated AUR packages (wallust; optional mpvpaper)
├── config/             # Files and directories linked under ~/.config/
├── home/               # Files linked directly under ~/
├── docs/               # Architecture and memory footprint notes
└── tests/
    └── test_install.sh # Isolated integration test suite
```

## Included Modules

| Group | Modules | Notes |
| --- | --- | --- |
| `desktop` | `niri`, `waybar`, `rofi`, `mako`, `gtklock`, `scripts` | `scripts` includes `settings.sh`, `screenrecord.conf`, and `open-browser.sh` |
| `terminal` | `alacritty`, `fastfetch` | Terminal emulator and system fetch config |
| `shell` | `bash`, `fish`, `starship` | `fish_variables` is excluded as runtime state |
| `tools` | `yazi`, `zathura` | Terminal file manager and PDF viewer |
| `theming` | `wallust`, `gtk`, `xsettingsd` | GTK links individual files to preserve theme symlinks in `~/.config/gtk-4.0` |
| `media` | `mpv`, `cava`, `wiremix` | Media player, audio visualizer, and PipeWire mixer |

## Quick Start

### Interactive Wizard (Recommended)

Run the guided menu — press **Enter** at each prompt to accept the defaults (fresh Arch setup with official packages, `wallust`, themed wallpapers, and `fish` as default shell), or type a number to customize:

```bash
# One-liner (fresh Arch TTY or existing system)
curl -fsSL https://raw.githubusercontent.com/kouzen-neo/karui-dots/main/setup.sh | bash

# Or if cloned locally
./setup.sh
```

### Option 1: Fresh Arch Linux Install via CLI (non-interactive)

Run from a fresh Arch Linux user session (TTY) — no need to install `niri` manually beforehand:

```bash
# Preview everything that will be installed and linked
./bootstrap-arch.sh --dry-run

# Install official + AUR packages, fetch themed wallpapers, and link dotfiles
./bootstrap-arch.sh

# Optional: use your own wallpapers repository or skip wallpapers
./bootstrap-arch.sh --wallpapers-repo https://github.com/<you>/wallpapers.git
./bootstrap-arch.sh --skip-wallpapers

# Optional: also switch default login shell to fish
./bootstrap-arch.sh --set-fish
```

Then start Niri with `niri-session` (or enable a display manager such as `greetd` or `sddm`), and press `Super+W` to select a wallpaper and sync the color theme.

### Option 2: Existing Niri Setup or Non-Arch Distro

Check which binaries are installed or missing for your chosen modules:

```bash
./install.sh --check-deps
./install.sh --only shell,tools --check-deps
```

Preview and link dotfiles without installing system packages:

```bash
./install.sh --list
./install.sh --dry-run
./install.sh
```

Install specific groups or modules only:

```bash
./install.sh --only desktop,shell
./install.sh --only niri,fish,yazi --dry-run
```

Uninstall symlinks owned by this repository (regular files and symlinks pointing elsewhere are left untouched):

```bash
./install.sh --uninstall
./install.sh --uninstall --only fish
```

## Keybindings (Niri)

`MOD` is `Super`, and `Caps Lock` is remapped to `Escape` (`caps:escape`).

### Applications & System

| Shortcut | Action |
| --- | --- |
| `MOD + Shift + Esc` | Show Niri hotkey overlay |
| `MOD + Esc` | Toggle workspace overview |
| `MOD + Enter` / `MOD + T` | Open terminal (`alacritty`) |
| `MOD + Space` | App launcher (`rofi`) |
| `ALT + Tab` | Window switcher (`rofi -show window`) |
| `MOD + V` | Clipboard history (`cliphist` + `rofi`) |
| `MOD + E` | File manager (`thunar`) |
| `MOD + Shift + E` | Terminal file manager (`yazi`) |
| `MOD + B` | Open browser (`open-browser.sh` auto-detects `$BROWSER`, Chrome, Chromium, Firefox, Zen, Brave) |
| `MOD + Shift + K` | KDE Connect (`kdeconnect-app`, optional package) |
| `MOD + W` | Wallpaper selector (`bgselector.sh` + `theme-sync.sh`) |
| `MOD + I` | Idle timeout selector (`60m` / `120m` / `Off`) |
| `MOD + O` | Settings hub (`settings.sh` via Rofi) |
| `MOD + X` | Power menu (Lock / Sleep / Logout / Reboot / Shutdown) |
| `MOD + Shift + Q` | Lock screen (`gtklock`) |
| `MOD + Alt + W` | Toggle / restart Waybar |

### Capture & Utilities

| Shortcut | Action |
| --- | --- |
| `MOD + S` | Full-screen screenshot + copy to clipboard |
| `MOD + Shift + S` | Region screenshot + copy to clipboard |
| `MOD + Ctrl + S` | Active window screenshot (save to disk) |
| `MOD + Shift + G` | Start / stop screen recording (`wf-recorder` + Rofi menu) |
| `MOD + P` | Color picker (copy hex to clipboard) |

### Windows, Workspaces & Monitors

| Shortcut | Action |
| --- | --- |
| `MOD + Q` | Close focused window |
| `MOD + H/J/K/L` or `Arrows` | Focus column / workspace |
| `MOD + Shift + H/L` or `Left/Right` | Move column left / right |
| `MOD + Shift + Up/Down` | Move window up / down within column |
| `MOD + Shift + J/U` | Move column to workspace down / up |
| `MOD + 1..9` / `MOD + Shift + 1..9` | Focus / move column to workspace 1–9 |
| `MOD + Tab` | Focus previous workspace |
| `MOD + ,` / `MOD + .` | Consume / expel window vertically in column |
| `MOD + F` / `MOD + M` / `MOD + Shift + T` | Fullscreen / maximize column / toggle floating |
| `MOD + Alt + Arrows` | Move floating window (`±40px`) |
| `MOD + C` / `MOD + Ctrl + C` | Center active column / visible columns |
| `MOD + [` / `]` or `-` / `=` | Adjust column width (`±10%`; add `Shift` for height) |
| `MOD + Ctrl + H/J/K/L` | Focus monitor (add `Shift` to move column to monitor) |
| `XF86Audio*` / `XF86MonBrightness*` | Volume, mic mute, playback, and brightness (also active when locked) |

## Notes

- **Optional apps:** A web browser (e.g., `firefox`, `chromium`, `google-chrome`), `kdeconnect`, and `mpvpaper` (for video wallpapers) are not forced by `bootstrap-arch.sh`. Install whichever you prefer; `MOD+B` detects installed browsers automatically.
- **Wallpapers:** `bootstrap-arch.sh` fetches themed wallpaper folders (excluding `Custom/`) from `DEFAULT_WALLPAPERS_REPO` into `~/Pictures/Wallpapers`. Override the source with `--wallpapers-repo <url>` or `WALLPAPERS_REPO`, or pass `--skip-wallpapers`.
- **Display output:** `config/niri/config.kdl` keeps `scale 1` on `eDP-1` (without hardcoding refresh rate) to prevent 1.25x auto-scaling on 14" 1080p laptops. Run `niri msg outputs` inside Niri to customize other monitors.
- **Theming assets:** GTK themes and icon packs (e.g., `Colloid-Dark`) are intentionally not vendored in this repository. Install them separately into `~/.themes` and `~/.icons` (or system paths).
- **Secrets:** Never store API keys, tokens, private keys, or credentials in this repository.

## Conflicting Daemons (Migrating from Another WM/DE)

On a minimal Arch install via `./bootstrap-arch.sh`, no cleanup is needed. If you are migrating from another Wayland/X11 setup or the default `archinstall` Niri profile:

- **Safe to remove (redundant, not conflicting):** `fuzzel` (replaced by `rofi`), `swaybg` (replaced by `awww`), `swaylock` (replaced by `gtklock`), and `foot` (replaced by `alacritty`).
- **Disable or remove to avoid runtime conflicts:**
  - Notification daemons (`dunst`, `swaync`, `fnott`) — conflict with `mako` over D-Bus.
  - Wallpaper services (`swww`, `hyprpaper`, `swaybg` user units) — conflict with `awww-daemon`.
  - Idle services (`hypridle` or a standalone `swayidle.service`) — conflict with `config/scripts/idle-mode.sh`.
  - Other polkit agents (`polkit-gnome`, `polkit-kde-agent`, `lxpolkit`) — keep only `mate-polkit`.

Run `./install.sh --check-deps` to detect both missing binaries and currently running conflicting daemons.

## Testing

Run the isolated test suite (uses a temporary directory and never modifies your real `$HOME`):

```bash
./tests/test_install.sh
```
