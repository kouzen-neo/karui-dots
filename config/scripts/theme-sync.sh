#!/bin/bash

set -uo pipefail

sleep 0.3 # let awww set the wallpaper

# Source common utilities if available
if [[ -f "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh" ]]; then
  source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
else
  # Fallback logging functions if common.sh is not available
  log_info() {
    local -r timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "\\033[1;34m[$timestamp] INFO: $*\\033[0m" >&2
  }

  log_error() {
    local -r timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "\\033[1;31m[$timestamp] ERROR: $*\\033[0m" >&2
  }

  log_success() {
    local -r timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "\\033[1;32m[$timestamp] SUCCESS: $*\\033[0m" >&2
  }

  log_warn() {
    local -r timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "\\033[1;33m[$timestamp] WARN: $*\\033[0m" >&2
  }

  log_debug() {
    local -r timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "\\033[1;36m[$timestamp] DEBUG: $*\\033[0m" >&2
  }

  die() {
    log_error "$*"
    exit 1
  }

  validate_dependencies() {
    local -ra required_deps=("$@")
    local missing_deps=()

    for dep in "${required_deps[@]}"; do
      command -v "$dep" > /dev/null 2>&1 || missing_deps+=("$dep")
    done

    if [[ ${#missing_deps[@]} -gt 0 ]]; then
      die "Missing required dependencies: ${missing_deps[*]}"
    fi
  }
fi

# --- Configuration ---
readonly SCRIPT_NAME="${0##*/}"
readonly WALLPAPERS_DIR="$HOME/Pictures/Wallpapers"
readonly DEFAULT_GTK_THEME="Colloid-Dark"
readonly DEFAULT_ICON_THEME="Colloid-Dark"
readonly THEME_STATE_FILE="$HOME/.cache/theme-sync-state"

# Get theme based on directory and variation
map_to_gtk_theme() {
  local theme_name="$1"
  local variation="$2"

  case "${theme_name}" in
    "catppuccin")
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Light-Catppuccin"
      else
        echo "Colloid-Dark-Catppuccin"
      fi
      ;;
    "dracula")
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Light-Dracula"
      else
        echo "Colloid-Dark-Dracula"
      fi
      ;;
    "everforest")
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Light-Everforest"
      else
        echo "Colloid-Dark-Everforest"
      fi
      ;;
    "gruvbox")
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Light-Gruvbox"
      else
        echo "Colloid-Dark-Gruvbox"
      fi
      ;;
    "material")
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Light"
      else
        echo "Colloid-Grey-Dark"
      fi
      ;;
    "nord")
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Light-Nord"
      else
        echo "Colloid-Dark-Nord"
      fi
      ;;
    "solarized")
      if [[ "$variation" == "light" ]]; then
        echo "Osaka-Light-Solarized"
      else
        echo "Osaka-Dark-Solarized"
      fi
      ;;
    "rose-pine")
      if [[ "$variation" == "light" ]]; then
        echo "Rosepine-Light"
      else
        echo "Rosepine-Dark"
      fi
      ;;
    "tokyo-night")
      if [[ "$variation" == "light" ]]; then
        echo "Tokyonight-Light"
      else
        echo "Tokyonight-Dark"
      fi
      ;;
    *)
      log_warn "Unknown theme: $theme_name, using default theme"
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Light"
      else
        echo "Colloid-Dark"
      fi
      ;;
  esac
}

map_to_icon_theme() {
  local theme_name="$1"
  local variation="$2"

  case "${theme_name}" in
    "catppuccin")
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Catppuccin-Light"
      else
        echo "Colloid-Catppuccin-Dark"
      fi
      ;;
    "dracula")
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Dracula-Light"
      else
        echo "Colloid-Dracula-Dark"
      fi
      ;;
    "everforest")
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Everforest-Light"
      else
        echo "Colloid-Everforest-Dark"
      fi
      ;;
    "gruvbox")
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Gruvbox-Light"
      else
        echo "Colloid-Gruvbox-Dark"
      fi
      ;;
    "material")
      # Base colloid-dark for material as requested
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Light"
      else
        echo "Colloid-Dark"
      fi
      ;;
    "nord")
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Nord-Light"
      else
        echo "Colloid-Nord-Dark"
      fi
      ;;
    "solarized")
      # everforest for osaka (solarized) as requested
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Everforest-Light"
      else
        echo "Colloid-Everforest-Dark"
      fi
      ;;
    "rose-pine" | "tokyo-night")
      # catppuccin for rose-pine and tokyo-night as requested
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Catppuccin-Light"
      else
        echo "Colloid-Catppuccin-Dark"
      fi
      ;;
    *)
      log_warn "Unknown theme: $theme_name, using default icon theme"
      if [[ "$variation" == "light" ]]; then
        echo "Colloid-Light"
      else
        echo "Colloid-Dark"
      fi
      ;;
  esac
}

map_to_wallust_theme() {
  local theme_name="$1"
  local variation="$2"

  case "${theme_name}" in
    "catppuccin")
      if [[ "$variation" == "light" ]]; then
        echo "Catppuccin-Latte"
      else
        echo "Catppuccin-Mocha"
      fi
      ;;
    "dracula")
      if [[ "$variation" == "light" ]]; then
        echo "base16-default-light"
      else
        echo "base16-dracula"
      fi
      ;;
    "everforest")
      if [[ "$variation" == "light" ]]; then
        echo "Everforest-Light-Medium"
      else
        echo "Everforest-Dark-Medium"
      fi
      ;;
    "gruvbox")
      if [[ "$variation" == "light" ]]; then
        echo "Gruvbox"
      else
        echo "Gruvbox-Dark"
      fi
      ;;
    "material")
      if [[ "$variation" == "light" ]]; then
        echo "base16-default-light"
      else
        echo "base16-black-metal-funeral"
      fi
      ;;
    "nord")
      if [[ "$variation" == "light" ]]; then
        echo "Nord-Light"
      else
        echo "Nord"
      fi
      ;;
    "solarized")
      if [[ "$variation" == "light" ]]; then
        echo "Solarized-Light"
      else
        echo "Solarized-Dark"
      fi
      ;;
    "rose-pine")
      if [[ "$variation" == "light" ]]; then
        echo "Rosé-Pine-Dawn"
      else
        echo "Rosé-Pine"
      fi
      ;;
    "tokyo-night")
      if [[ "$variation" == "light" ]]; then
        echo "Tokyo-Night-Light"
      else
        echo "Tokyo-Night"
      fi
      ;;
    *)
      log_warn "Unknown theme: $theme_name, using random theme"
      echo "random"
      ;;
  esac
}

# --- Functions ---

detect_theme_from_wallpaper() {
  log_info "Detecting theme from current wallpaper directory"

  local wallpaper_path=""
  if [[ -f "$HOME/.cache/awww/last-wallpaper" ]]; then
    wallpaper_path=$(<"$HOME/.cache/awww/last-wallpaper")
  fi

  if [[ -z "$wallpaper_path" || ! -f "$wallpaper_path" ]]; then
    wallpaper_path=$(awww query 2> /dev/null | grep -oP '(?<=image: ).*' | head -n1 | tr -d '\n\r')
  fi

  if [[ -z "$wallpaper_path" ]]; then
    die "No wallpaper detected from cache or awww query"
  fi

  if [[ ! -f "$wallpaper_path" ]]; then
    die "Wallpaper file does not exist: $wallpaper_path"
  fi

  log_debug "Found wallpaper: $wallpaper_path"

  local theme_dir
  theme_dir=$(dirname "$wallpaper_path")
  local parent_dir
  parent_dir=$(dirname "$theme_dir")

  local theme_name
  theme_name=$(basename "$parent_dir" | tr '[:upper:]' '[:lower:]')

  local variation
  variation=$(basename "$theme_dir" | tr '[:upper:]' '[:lower:]')

  # Handle wallpapers placed directly under Wallpapers/ or single-level folders like Custom/
  if [[ "$theme_dir" == "$WALLPAPERS_DIR" || "$parent_dir" == "$WALLPAPERS_DIR" ]]; then
    if [[ "$variation" != "light" && "$variation" != "dark" ]]; then
      theme_name="$variation"
      variation="dark"
    fi
  fi

  if [[ "$theme_name" == "osaka" ]]; then
    theme_name="solarized"
  fi

  log_debug "Detected theme: $theme_name, variation: $variation"

  WALLPAPER_PATH="$wallpaper_path"
  WALLPAPER_VARIATION="$variation"
  DETECTED_THEME="$theme_name"

  export WALLPAPER_PATH WALLPAPER_VARIATION
}

check_theme_changed() {
  local -r current_theme="$1"
  local -r current_variation="$2"
  local -r current_wallpaper="$3"

  mkdir -p "$(dirname "$THEME_STATE_FILE")"

  if [[ ! -f "$THEME_STATE_FILE" ]]; then
    log_info "No previous theme state found, this is first run or cache was cleared"
    return 0
  fi

  local previous_theme="" previous_variation="" previous_wallpaper=""
  IFS='|' read -r previous_theme previous_variation previous_wallpaper < "$THEME_STATE_FILE"

  if [[ "$current_theme" == "$previous_theme" && "$current_variation" == "$previous_variation" && "$current_wallpaper" == "$previous_wallpaper" ]]; then
    log_info "Wallpaper and theme unchanged: $current_theme ($current_variation)"
    return 1
  fi

  return 0
}

save_theme_state() {
  local -r theme="$1"
  local -r variation="$2"
  local -r wallpaper="$3"

  mkdir -p "$(dirname "$THEME_STATE_FILE")"
  printf '%s|%s|%s\n' "$theme" "$variation" "$wallpaper" > "$THEME_STATE_FILE"
  log_info "Saved theme state: $theme ($variation) [$wallpaper]"
}

# Function to set values in INI files
set_ini_value() {
  local -r file="$1"
  local -r section="$2"
  local -r key="$3"
  local -r value="$4"

  [[ -f "$file" ]] || touch "$file"

  if grep -q "^\\[$section\\]" "$file"; then
    if grep -q "^$key=" "$file"; then
      sed -i "/^\\[$section\\]/,/^\\[/ s/^$key=.*/$key=$value/" "$file"
    else
      sed -i "/^\\[$section\\]/a $key=$value" "$file"
    fi
  else
    printf '\n[%s]\n%s=%s\n' "$section" "$key" "$value" >> "$file"
  fi
}

manage_gtk_config() {
  local -r version="$1"
  local -r theme="$2"
  local -r variation="${3:-dark}"
  local -r config_file="$HOME/.config/gtk-$version/settings.ini"

  # Create directory if it doesn't exist
  mkdir -p "$(dirname "$config_file")"

  set_ini_value "$config_file" "Settings" "gtk-theme-name" "$theme"

  # Set prefer-dark-theme based on variation
  if [[ "$variation" == "light" ]]; then
    set_ini_value "$config_file" "Settings" "gtk-application-prefer-dark-theme" "0"
  else
    set_ini_value "$config_file" "Settings" "gtk-application-prefer-dark-theme" "1"
  fi
}

update_xsettingsd() {
  local -r theme="$1"
  local -r icon_theme="$2"
  local -r config_file="$HOME/.config/xsettingsd/xsettingsd.conf"

  # Create directory if it doesn't exist
  mkdir -p "$(dirname "$config_file")"

  # Check if file exists, create it with proper format if it doesn't
  if [[ ! -f "$config_file" ]]; then
    printf 'Net/ThemeName "%s"
Net/IconThemeName "%s"
' "$theme" "$icon_theme" > "$config_file"
  else
    sed -i "s/Net\/ThemeName \".*\"/Net\/ThemeName \"$theme\"/; s/Net\/IconThemeName \".*\"/Net\/IconThemeName \"$icon_theme\"/" "$config_file" 2> /dev/null ||
      log_warn "Failed to update xsettingsd config for theme name"
  fi
}

update_gtk_settings() {
  local -r gtk_theme="$1"
  local -r variation="$2"

  # Set the GTK theme using gsettings
  gsettings set org.gnome.desktop.interface gtk-theme "$gtk_theme" 2> /dev/null || {
    log_warn "Failed to set GTK theme via gsettings, may not be available"
  }

  # Set color scheme based on variation
  if [[ "$variation" == "light" ]]; then
    gsettings set org.gnome.desktop.interface color-scheme "prefer-light" 2> /dev/null || {
      log_warn "Failed to set light color scheme via gsettings"
    }
  else
    gsettings set org.gnome.desktop.interface color-scheme "prefer-dark" 2> /dev/null || {
      log_warn "Failed to set dark color scheme via gsettings"
    }
  fi

  # Force reload of GTK settings for running applications
  if command -v dbus-send > /dev/null 2>&1; then
    dbus-send --session --dest=org.gtk.Settings --type=method_call \
      /org/gtk/Settings org.gtk.Settings.NotifyThemeChange 2> /dev/null || true
  fi

  # Reload xsettingsd if running
  if command -v pgrep > /dev/null 2>&1 && command -v pkill > /dev/null 2>&1; then
    if pgrep -x xsettingsd > /dev/null; then
      pkill -HUP xsettingsd
    fi
  else
    log_warn "pgrep/pkill not available, skipping xsettingsd reload"
  fi
}

manage_symlinks() {
  local -r theme="$1"
  local target_dir=""

  # Find theme directory
  local -ra theme_paths=(
    "$HOME/.themes/$theme"
    "$HOME/.local/share/themes/$theme"
    "/usr/share/themes/$theme"
  )

  for path in "${theme_paths[@]}"; do
    if [[ -d "$path" ]]; then
      target_dir="$path"
      break
    fi
  done

  [[ -n "$target_dir" ]] || {
    log_warn "Theme assets not found: $theme, skipping symlinks"
    return 1
  }

  # Create symlinks for GTK 4.0
  local -r gtk4_dir="$HOME/.config/gtk-4.0"
  mkdir -p "$gtk4_dir"

  declare -A links=(
    ["$gtk4_dir/gtk.css"]="gtk-4.0/gtk.css"
    ["$gtk4_dir/gtk-dark.css"]="gtk-4.0/gtk-dark.css"
    ["$gtk4_dir/assets"]="gtk-4.0/assets"
  )

  # Create symlinks
  for link in "${!links[@]}"; do
    local target="$target_dir/${links[$link]}"
    [[ -e "$target" ]] || continue

    mkdir -p "$(dirname "$link")"
    ln -sf "$target" "$link" && log_info "Created symlink: ${link##*/}"
  done
}

set_gtk_theme() {
  local -r gtk_theme="$1"
  local -r variation="${2:-dark}"
  local -r icon_theme="${3:-$DEFAULT_ICON_THEME}"

  log_info "Setting GTK theme to: $gtk_theme"

  # Check if theme directory exists
  local theme_found=0
  local -ra theme_paths=(
    "$HOME/.themes/$gtk_theme"
    "$HOME/.local/share/themes/$gtk_theme"
    "/usr/share/themes/$gtk_theme"
  )

  for path in "${theme_paths[@]}"; do
    if [[ -d "$path" ]]; then
      theme_found=1
      break
    fi
  done

  if [[ $theme_found -eq 0 ]]; then
    log_warn "GTK theme not found: $gtk_theme, skipping theme change"
    return
  fi

  # Apply theme through multiple methods to ensure coverage
  update_gtk_settings "$gtk_theme" "$variation"
  manage_gtk_config "3.0" "$gtk_theme" "$variation"
  manage_gtk_config "4.0" "$gtk_theme" "$variation"
  manage_symlinks "$gtk_theme"
  update_xsettingsd "$gtk_theme" "$icon_theme"

  log_success "GTK theme set to: $gtk_theme with comprehensive configuration"
}

set_icon_theme() {
  local -r icon_theme="$1"

  log_info "Setting icon theme to: $icon_theme"

  # Check if icon theme directory exists
  local theme_found=0
  local -ra icon_theme_paths=(
    "$HOME/.icons/$icon_theme"
    "$HOME/.local/share/icons/$icon_theme"
    "/usr/share/icons/$icon_theme"
  )

  for path in "${icon_theme_paths[@]}"; do
    if [[ -d "$path" ]]; then
      theme_found=1
      break
    fi
  done

  if [[ $theme_found -eq 0 ]]; then
    log_warn "Icon theme not found: $icon_theme, skipping icon theme change"
    return
  fi

  # Set the icon theme
  gsettings set org.gnome.desktop.interface icon-theme "$icon_theme" || {
    log_warn "Failed to set icon theme, gsettings may not be available"
  }

  log_success "Icon theme set to: $icon_theme"
}

run_wallust_theme() {
  local -r wallust_theme="$1"
  local -r variation="$2"
  local -r wallpaper_path="$3"

  log_info "Applying wallust palette ($wallust_theme) for: $wallpaper_path"

  if [[ "$wallust_theme" == "random" ]]; then
    local wallust_input="$wallpaper_path"
    if [[ "${wallpaper_path,,}" =~ \.(mp4|mkv|webm|mov|m4v)$ ]]; then
      wallust_input="$HOME/.cache/awww/video-frame.jpg"
      mkdir -p "$(dirname "$wallust_input")"
      ffmpeg -y -loglevel error -ss 00:00:01 -i "$wallpaper_path" -vframes 1 "$wallust_input" 2>/dev/null || \
        ffmpeg -y -loglevel error -i "$wallpaper_path" -vframes 1 "$wallust_input" 2>/dev/null || true
    fi

    local -a wallust_args=(-q -s)
    if [[ "$variation" == "light" ]]; then
      wallust_args+=(-p softlight)
    fi

    if ! wallust run "${wallust_args[@]}" "$wallust_input"; then
      log_warn "Wallust palette generation failed, continuing..."
    else
      log_success "Wallust palette extracted from wallpaper"
    fi
  else
    if ! wallust theme -q -s "$wallust_theme"; then
      log_warn "Specific wallust theme ($wallust_theme) failed, falling back to wallpaper extraction"
      if ! wallust run -q -s "$wallpaper_path"; then
        log_warn "Wallust generation failed completely, continuing..."
      else
        log_success "Wallust fallback palette generated"
      fi
    else
      log_success "Wallust theme applied: $wallust_theme"
    fi
  fi
}

update_niri_config() {
  local -r niri_config_file="$HOME/.config/niri/config.kdl"
  local -r wallust_colors_file="$HOME/.cache/wallust/colors.json"

  if [[ ! -f "$wallust_colors_file" ]]; then
    log_warn "Wallust color cache not found, skipping niri config update"
    return
  fi

  local background_color active_color inactive_color
  background_color=$(jq -r '.special.background' "$wallust_colors_file")
  active_color=$(jq -r '.colors.color2' "$wallust_colors_file")
  inactive_color=$(jq -r '.colors.color8' "$wallust_colors_file")

  if [[ -z "$active_color" || "$active_color" == "null" ]]; then
    log_warn "Could not extract colors from wallust cache"
    return
  fi

  log_info "Updating niri border colors (active: $active_color, inactive: $inactive_color)"

  sed -i "/border {/,/}/ s/active-color \".*\"/active-color \"$active_color\"/" "$niri_config_file"
  sed -i "/border {/,/}/ s/inactive-color \".*\"/inactive-color \"$inactive_color\"/" "$niri_config_file"
  sed -i "/insert-hint {/,/}/ s/color \".*\"/color \"$background_color\"/" "$niri_config_file"

  log_success "Niri config updated successfully"
}

update_vscode_theme() {
  local -r vscode_settings_file="$HOME/.config/Code/User/settings.json"
  local theme

  if [[ ! -f "$vscode_settings_file" ]]; then
    log_warn "VSCode settings file not found, skipping theme update"
    return
  fi

  if [[ "$WALLPAPER_VARIATION" == "light" ]]; then
    theme="Wallust-Bordered-Light"
  else
    theme="Wallust-Bordered-Dark"
  fi

  log_info "Updating VSCode theme to: $theme"

  if ! sed -i "s/\"workbench.colorTheme\": \".*\"/\"workbench.colorTheme\": \"$theme\"/" "$vscode_settings_file"; then
    log_error "Failed to update VSCode theme with sed"
    return 1
  fi

  log_success "VSCode theme updated successfully"
}

main() {
  log_info "Starting dynamic theme synchronization"

  # Validate dependencies
  validate_dependencies "awww" "wallust" "jq" "sed" "grep" "head" "tr"

  # Detect theme from current wallpaper
  detect_theme_from_wallpaper

  local detected_theme="${DETECTED_THEME:-}"
  local wallpaper_path="${WALLPAPER_PATH:-}"
  local wallpaper_variation="${WALLPAPER_VARIATION:-}"

  if [[ -z "$detected_theme" ]]; then
    die "Unable to determine theme from current wallpaper"
  fi

  if [[ -z "$wallpaper_path" || ! -f "$wallpaper_path" ]]; then
    die "Wallpaper file does not exist: ${wallpaper_path:-unknown}"
  fi

  if [[ -z "$wallpaper_variation" ]]; then
    die "Unable to determine wallpaper variation"
  fi

  log_info "Detected theme: $detected_theme, variation: $wallpaper_variation"

  local theme_changed=0
  if check_theme_changed "$detected_theme" "$wallpaper_variation" "$wallpaper_path"; then
    theme_changed=1
  fi

  # Keep UI/terminal in dark mode even on light wallpapers so ANSI text stays readable
  local -r effective_variation="dark"

  local gtk_theme
  gtk_theme=$(map_to_gtk_theme "$detected_theme" "$effective_variation")

  local icon_theme
  icon_theme=$(map_to_icon_theme "$detected_theme" "$effective_variation")

  local wallust_theme
  wallust_theme=$(map_to_wallust_theme "$detected_theme" "$effective_variation")

  if [[ $theme_changed -eq 1 ]]; then
    set_gtk_theme "$gtk_theme" "$effective_variation" "$icon_theme"
    set_icon_theme "$icon_theme"
    run_wallust_theme "$wallust_theme" "$effective_variation" "$wallpaper_path"
    update_niri_config
    update_vscode_theme

    if command -v makoctl > /dev/null 2>&1; then
      makoctl reload 2> /dev/null || log_warn "Failed to reload mako"
    else
      log_warn "makoctl not available, skipping notification daemon reload"
    fi

    pkill -USR2 cava 2> /dev/null || true

    save_theme_state "$detected_theme" "$wallpaper_variation" "$wallpaper_path"

    log_success "Dynamic theme synchronization completed successfully"
    send_notification "Theme Manager" "Theme Synced to Wallpaper" "" "normal" "preferences-desktop-theme"
  else
    log_info "Wallpaper and theme unchanged, skipping all theming operations"
    log_success "Wallpaper applied, no theme changes needed"
  fi
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi

