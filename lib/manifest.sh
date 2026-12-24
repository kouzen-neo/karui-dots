#!/usr/bin/env bash
# Declarative registry of dotfiles modules and their source-to-target mappings.

if [[ -n "${DOTFILES_MANIFEST_SH_LOADED:-}" ]]; then
  return 0
fi
readonly DOTFILES_MANIFEST_SH_LOADED=1

# Format: "group|module|source_relative_to_repo|target_relative_to_home"
readonly -a MANIFEST_ENTRIES=(
  "desktop|niri|config/niri|.config/niri"
  "desktop|waybar|config/waybar|.config/waybar"
  "desktop|rofi|config/rofi|.config/rofi"
  "desktop|mako|config/mako|.config/mako"
  "desktop|gtklock|config/gtklock|.config/gtklock"
  "desktop|scripts|config/scripts|.config/scripts"
  "desktop|scripts|config/screenrecord.conf|.config/screenrecord.conf"

  "terminal|alacritty|config/alacritty|.config/alacritty"
  "terminal|fastfetch|config/fastfetch|.config/fastfetch"

  "shell|bash|home/.bashrc|.bashrc"
  "shell|bash|home/.bash_profile|.bash_profile"
  "shell|fish|config/fish|.config/fish"
  "shell|starship|config/starship|.config/starship"

  "tools|yazi|config/yazi|.config/yazi"
  "tools|zathura|config/zathura|.config/zathura"

  "theming|wallust|config/wallust|.config/wallust"
  "theming|gtk|config/gtk-3.0/settings.ini|.config/gtk-3.0/settings.ini"
  "theming|gtk|config/gtk-3.0/colors.css|.config/gtk-3.0/colors.css"
  "theming|gtk|config/gtk-4.0/settings.ini|.config/gtk-4.0/settings.ini"
  "theming|gtk|config/gtk-4.0/colors.css|.config/gtk-4.0/colors.css"
  "theming|xsettingsd|config/xsettingsd/xsettingsd.conf|.config/xsettingsd/xsettingsd.conf"

  "media|mpv|config/mpv|.config/mpv"
  "media|cava|config/cava|.config/cava"
  "media|wiremix|config/wiremix|.config/wiremix"
)

manifest_list_entries() {
  local entry group mod src dst
  printf '%-10s %-12s %-36s -> %s\n' "GROUP" "MODULE" "SOURCE" "TARGET"
  printf '%-10s %-12s %-36s    %s\n' "-----" "------" "------" "------"
  for entry in "${MANIFEST_ENTRIES[@]}"; do
    IFS='|' read -r group mod src dst <<< "$entry"
    printf '%-10s %-12s %-36s -> ~/%s\n' "$group" "$mod" "$src" "$dst"
  done
}

# Validate a comma-separated selector (module names, group names, or "all")
# and populate the caller-provided array name with matching MANIFEST_ENTRIES.
manifest_select_entries() {
  local selector="$1"
  local -n out_entries="$2"
  out_entries=()

  if [[ -z "$selector" || "$selector" == "all" ]]; then
    out_entries=("${MANIFEST_ENTRIES[@]}")
    return 0
  fi

  local -a tokens=()
  IFS=',' read -r -a tokens <<< "$selector"

  local -A selected_keys=()
  local token entry group mod src dst matched

  for token in "${tokens[@]}"; do
    token="${token#"${token%%[![:space:]]*}"}"
    token="${token%"${token##*[![:space:]]}"}"
    if [[ -z "$token" ]]; then
      continue
    fi

    matched=0
    for entry in "${MANIFEST_ENTRIES[@]}"; do
      IFS='|' read -r group mod src dst <<< "$entry"
      if [[ "$token" == "$group" || "$token" == "$mod" ]]; then
        matched=1
        if [[ -z "${selected_keys["$entry"]+x}" ]]; then
          selected_keys["$entry"]=1
          out_entries+=("$entry")
        fi
      fi
    done

    if [[ "$matched" -eq 0 ]]; then
      log_error "Unknown module or group: '$token'. Run './install.sh --list' to see valid targets."
      return 1
    fi
  done

  if [[ "${#out_entries[@]}" -eq 0 ]]; then
    log_error "No valid modules selected from '$selector'."
    return 1
  fi

  return 0
}
