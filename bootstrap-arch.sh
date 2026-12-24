#!/usr/bin/env bash
# Fresh Arch Linux bootstrapper for this Niri dotfiles setup.
# Installs curated official + AUR packages, fetches themed wallpapers, creates user dirs, and links configs.

set -euo pipefail

readonly EXIT_OK=0
readonly EXIT_RUNTIME=1
readonly EXIT_USAGE=2
readonly SUDO_KEEPALIVE_INTERVAL_SECONDS=50
readonly YAY_AUR_URL="https://aur.archlinux.org/yay-bin.git"
# Draft default wallpaper repository (override with --wallpapers-repo or WALLPAPERS_REPO once hosted on your own repo).
readonly DEFAULT_WALLPAPERS_REPO="https://github.com/saatvik333/wallpapers.git"
readonly WALLPAPERS_TARGET_SUBDIR="Pictures/Wallpapers"
readonly LAST_WALLPAPER_CACHE_REL=".cache/awww/last-wallpaper"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly REPO_ROOT="$SCRIPT_DIR"
readonly PACMAN_PKG_FILE="$REPO_ROOT/packages/arch-pacman.txt"
readonly AUR_PKG_FILE="$REPO_ROOT/packages/arch-aur.txt"

# shellcheck source=lib/log.sh
source "$REPO_ROOT/lib/log.sh"

usage() {
  cat <<EOF
Usage: ./bootstrap-arch.sh [OPTIONS]

Bootstrap a fresh Arch Linux system with Niri, desktop utilities, shells, wallpapers, and these dotfiles.

Options:
  -n, --dry-run               Preview all package and setup commands without executing them
  --skip-aur                  Skip AUR helper setup and AUR package installation
  --skip-wallpapers           Skip fetching default themed wallpapers
  --wallpapers-repo <url>     Git URL for themed wallpapers (default: $DEFAULT_WALLPAPERS_REPO)
  --skip-link                 Install packages only; do not run ./install.sh afterward
  --set-fish                  Set fish as the default login shell via chsh
  -h, --help                  Show this help message

Examples:
  ./bootstrap-arch.sh --dry-run
  ./bootstrap-arch.sh
  ./bootstrap-arch.sh --wallpapers-repo https://github.com/<you>/wallpapers.git
  ./bootstrap-arch.sh --set-fish
EOF
}

SUDO_KEEPALIVE_PID=""

cleanup_sudo_keepalive() {
  if [[ -n "$SUDO_KEEPALIVE_PID" ]]; then
    kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
    wait "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
  fi
}

start_sudo_keepalive() {
  local dry_run="$1"
  if [[ "$dry_run" -eq 1 ]]; then
    log_dry "Authenticate sudo once (sudo -v) and keep session alive until bootstrap exits"
    return 0
  fi

  log_info "Authenticating sudo once for the full bootstrap..."
  sudo -v
  trap cleanup_sudo_keepalive EXIT

  (
    while kill -0 "$$" 2>/dev/null; do
      sleep "$SUDO_KEEPALIVE_INTERVAL_SECONDS"
      sudo -n true 2>/dev/null || exit 0
    done
  ) &
  SUDO_KEEPALIVE_PID=$!
}

read_package_list() {
  local file_path="$1"
  local -n out_pkgs="$2"
  out_pkgs=()

  if [[ ! -r "$file_path" ]]; then
    log_error "Package list not found: '$file_path'"
    return 1
  fi

  local line
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    if [[ -n "$line" ]]; then
      out_pkgs+=("$line")
    fi
  done < "$file_path"
}

run_or_dry() {
  local dry_run="$1"
  shift
  if [[ "$dry_run" -eq 1 ]]; then
    log_dry "$*"
  else
    "$@"
  fi
}

detect_aur_helper() {
  if command -v yay >/dev/null 2>&1; then
    printf 'yay\n'
    return 0
  fi
  if command -v paru >/dev/null 2>&1; then
    printf 'paru\n'
    return 0
  fi
  return 1
}

install_yay_bin() {
  local dry_run="$1"
  if [[ "$dry_run" -eq 1 ]]; then
    log_dry "Build and install yay-bin from $YAY_AUR_URL"
    return 0
  fi

  local build_dir
  build_dir="$(mktemp -d)"
  trap 'rm -rf "$build_dir"' RETURN

  log_info "Cloning yay-bin into '$build_dir'..."
  git clone --depth=1 "$YAY_AUR_URL" "$build_dir/yay-bin"
  (cd "$build_dir/yay-bin" && makepkg -si --noconfirm)
  log_ok "Installed yay-bin."
}

ensure_user_dirs() {
  local dry_run="$1"
  local -a dirs=(
    "$HOME/$WALLPAPERS_TARGET_SUBDIR"
    "$HOME/Pictures/Screenshots"
    "$HOME/Videos/screenrecord"
  )
  local d
  for d in "${dirs[@]}"; do
    run_or_dry "$dry_run" mkdir -p "$d"
  done
}

install_wallpapers() {
  local dry_run="$1"
  local repo_url="$2"
  local dest_dir="$HOME/$WALLPAPERS_TARGET_SUBDIR"
  local cache_file="$HOME/$LAST_WALLPAPER_CACHE_REL"

  if [[ "$dry_run" -eq 1 ]]; then
    log_dry "Clone '$repo_url' (--depth=1) and copy themed wallpaper folders (excluding Custom/) into '$dest_dir'"
    log_dry "Seed default wallpaper path into '$cache_file' if not already set"
    return 0
  fi

  local tmp_dir
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf "$tmp_dir"' RETURN

  log_info "Fetching themed wallpapers from '$repo_url'..."
  git clone --depth=1 "$repo_url" "$tmp_dir/wallpapers"

  mkdir -p "$dest_dir"
  local item name
  shopt -s nullglob
  for item in "$tmp_dir/wallpapers/"*; do
    name="$(basename "$item")"
    if [[ "$name" == "Custom" || "$name" == ".git" ]]; then
      continue
    fi
    if [[ -d "$item" ]]; then
      cp -rn "$item" "$dest_dir/"
    fi
  done
  shopt -u nullglob

  if [[ ! -f "$cache_file" ]]; then
    local first_wall
    first_wall="$(find "$dest_dir" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | sort | head -n 1 || true)"
    if [[ -n "$first_wall" ]]; then
      mkdir -p "$(dirname "$cache_file")"
      printf '%s\n' "$first_wall" > "$cache_file"
      log_ok "Seeded initial wallpaper: '$first_wall'"
    fi
  fi

  log_ok "Wallpapers synced to '$dest_dir'."
}

main() {
  local dry_run=0
  local skip_aur=0
  local skip_wallpapers=0
  local skip_link=0
  local set_fish=0
  local wallpapers_repo="${WALLPAPERS_REPO:-$DEFAULT_WALLPAPERS_REPO}"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -n|--dry-run)
        dry_run=1
        shift
        ;;
      --skip-aur)
        skip_aur=1
        shift
        ;;
      --skip-wallpapers)
        skip_wallpapers=1
        shift
        ;;
      --wallpapers-repo)
        if [[ $# -lt 2 ]]; then
          log_error "Option '$1' requires a repository URL."
          exit "$EXIT_USAGE"
        fi
        wallpapers_repo="$2"
        shift 2
        ;;
      --skip-link)
        skip_link=1
        shift
        ;;
      --set-fish)
        set_fish=1
        shift
        ;;
      -h|--help)
        usage
        exit "$EXIT_OK"
        ;;
      *)
        log_error "Unknown option: '$1'. Run './bootstrap-arch.sh --help' for usage."
        exit "$EXIT_USAGE"
        ;;
    esac
  done

  if [[ ! -f /etc/arch-release ]]; then
    log_error "This script targets Arch Linux (/etc/arch-release not found)."
    exit "$EXIT_RUNTIME"
  fi

  if [[ "$EUID" -eq 0 ]]; then
    log_error "Do not run bootstrap-arch.sh as root. Run as your regular user (sudo will be used for pacman)."
    exit "$EXIT_RUNTIME"
  fi

  local -a pacman_pkgs=()
  local -a aur_pkgs=()
  read_package_list "$PACMAN_PKG_FILE" pacman_pkgs
  read_package_list "$AUR_PKG_FILE" aur_pkgs

  start_sudo_keepalive "$dry_run"

  log_info "Installing ${#pacman_pkgs[@]} official Arch package(s)..."
  run_or_dry "$dry_run" sudo pacman -Syu --needed --noconfirm "${pacman_pkgs[@]}"

  if [[ "$skip_aur" -eq 0 && "${#aur_pkgs[@]}" -gt 0 ]]; then
    local aur_helper=""
    if ! aur_helper="$(detect_aur_helper)"; then
      log_warn "No AUR helper (yay/paru) found; installing yay-bin..."
      install_yay_bin "$dry_run"
      aur_helper="yay"
    fi

    log_info "Installing ${#aur_pkgs[@]} AUR package(s) using $aur_helper..."
    run_or_dry "$dry_run" "$aur_helper" -S --needed --noconfirm "${aur_pkgs[@]}"
  elif [[ "$skip_aur" -eq 1 ]]; then
    log_info "Skipping AUR packages (--skip-aur)."
  fi

  log_info "Ensuring standard wallpaper, screenshot, and screenrecord directories exist..."
  ensure_user_dirs "$dry_run"

  if [[ "$skip_wallpapers" -eq 0 ]]; then
    install_wallpapers "$dry_run" "$wallpapers_repo"
  else
    log_info "Skipping wallpaper download (--skip-wallpapers)."
  fi

  if [[ "$skip_link" -eq 0 ]]; then
    log_info "Linking dotfiles via ./install.sh..."
    if [[ "$dry_run" -eq 1 ]]; then
      "$REPO_ROOT/install.sh" --dry-run
    else
      "$REPO_ROOT/install.sh"
    fi
  else
    log_info "Skipping dotfiles linking (--skip-link)."
  fi

  if [[ "$set_fish" -eq 1 ]]; then
    local fish_bin
    fish_bin="$(command -v fish || echo "/usr/bin/fish")"
    log_info "Setting default login shell to '$fish_bin'..."
    run_or_dry "$dry_run" sudo chsh -s "$fish_bin" "$USER"
  fi

  log_ok "Arch bootstrap complete."
  log_info "Next steps:"
  log_info "  1. Start Niri from TTY with 'niri-session' or enable a display manager (e.g., sddm/greetd)."
  log_info "  2. Press Super+W inside Niri to pick a wallpaper and trigger automatic theme sync."
  log_info "  3. Optionally configure your display output in ~/.config/niri/config.kdl after checking 'niri msg outputs'."
}

main "$@"
