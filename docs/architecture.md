# Architecture & Lightweight Footprint

`karui-dots` is designed around a simple goal: stay **fast, lightweight, and visually cohesive** without pulling heavy desktop frameworks or long-running widget daemons.

## Design Principles

- **Zero-daemon utilities:** `rofi`, `gtklock`, `wiremix`, `bluetui`, `htop`, and `yazi` only run when invoked and consume **0 MiB** while idle.
- **Minimal AUR surface:** only **1** required AUR package (`wallust`); every other component (including `niri`, `awww`, `waybar`, `rofi`, `mako`, `gtklock`, `wiremix`, `bluetui`, `xwayland-satellite`, and `wl-clip-persist`) comes from official Arch `extra`.
- **Dynamic wallpaper theming:** `bgselector.sh` (`MOD + W`) + `theme-sync.sh` automatically synchronize `wallust` color palettes across Waybar, Alacritty, Rofi, Mako, GTK 3/4, Cava, and Zathura.
- **Zero-dependency installer:** Pure Bash interactive wizard (`setup.sh`), fresh-Arch bootstrapper (`bootstrap-arch.sh`), and modular symlink manager (`install.sh`) with automatic conflict backups and an isolated test suite (`tests/test_install.sh`).

## Measured Memory Footprint

Measured live on Arch Linux (`niri` 26.04, 1080p):

| Component | Resident RAM (RSS) |
| --- | ---: |
| `niri` (compositor) | ~80 MiB |
| `waybar` (top bar) | ~71 MiB |
| `awww-daemon` (wallpaper daemon) | ~26 MiB |
| `mako` (notification daemon) | ~16 MiB |
| `mate-polkit`, `swayidle`, `wl-paste` (×2), `wl-clip-persist`, `low-battery-notify` | ~25–30 MiB |
| `rofi`, `gtklock`, `wiremix`, `bluetui`, `htop`, `yazi`, `wallust` | **0 MiB** (on-demand) |
| **Desktop stack subtotal** | **~215–225 MiB** |

On a fresh Arch Linux boot into Niri (including `systemd`, `dbus`, `pipewire`/`wireplumber`, `NetworkManager`, `bluetoothd`, and `xdg-desktop-portal`), total idle RAM is typically **~450–650 MiB** (around **450–550 MiB** on AMD/Intel; ~100–150 MiB higher with proprietary NVIDIA drivers).
