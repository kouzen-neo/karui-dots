#!/usr/bin/env bash
# Binary dependency checker for dotfiles modules.

if [[ -n "${DOTFILES_DEPS_SH_LOADED:-}" ]]; then
  return 0
fi
readonly DOTFILES_DEPS_SH_LOADED=1

# Map each module to space-separated commands it expects in PATH.
readonly -A MODULE_REQUIRED_CMDS=(
  [niri]="niri xwayland-satellite awww-daemon wl-paste wl-clip-persist cliphist"
  [waybar]="waybar"
  [rofi]="rofi"
  [mako]="mako notify-send"
  [gtklock]="gtklock"
  [scripts]="swayidle grim slurp wf-recorder wl-copy brightnessctl wpctl playerctl pactl magick ffmpeg awww wiremix bluetui htop"
  [alacritty]="alacritty"
  [fastfetch]="fastfetch"
  [bash]="bash rg"
  [fish]="fish eza bat dust"
  [starship]="starship"
  [yazi]="yazi"
  [zathura]="zathura"
  [wallust]="wallust"
  [gtk]=""
  [xsettingsd]="xsettingsd"
  [mpv]="mpv"
  [cava]="cava"
  [wiremix]="wiremix"
)

readonly -A CONFLICTING_DAEMONS=(
  [dunst]="notification daemon (conflicts with mako)"
  [swaync]="notification daemon (conflicts with mako)"
  [fnott]="notification daemon (conflicts with mako)"
  [swww-daemon]="wallpaper daemon (conflicts with awww-daemon)"
  [hyprpaper]="wallpaper daemon (conflicts with awww-daemon)"
  [swaybg]="wallpaper daemon (conflicts with awww-daemon)"
  [hypridle]="idle daemon (conflicts with idle-mode.sh / swayidle)"
  [polkit-gnome-authentication-agent-1]="polkit agent (conflicts with mate-polkit)"
  [polkit-kde-authentication-agent-1]="polkit agent (conflicts with mate-polkit)"
  [lxpolkit]="polkit agent (conflicts with mate-polkit)"
)

deps_check_conflicts() {
  local proc reason
  local conflict_count=0

  for proc in "${!CONFLICTING_DAEMONS[@]}"; do
    if pgrep -f "(^|/)${proc}([[:space:]]|$)" >/dev/null 2>&1; then
      reason="${CONFLICTING_DAEMONS[$proc]}"
      log_warn "Conflicting process running: '$proc' — $reason"
      conflict_count=$((conflict_count + 1))
    fi
  done

  if [[ "$conflict_count" -eq 0 ]]; then
    log_ok "No conflicting desktop daemons detected."
  else
    log_warn "Found $conflict_count running conflicting daemon(s). See README.md for cleanup steps."
  fi
}

deps_check_entries() {
  local -n target_entries="$1"
  local -A checked_modules=()
  local -A checked_cmds=()
  local -a missing_cmds=()

  local entry group mod src dst cmd
  local total_cmds=0
  local present_cmds=0

  for entry in "${target_entries[@]}"; do
    IFS='|' read -r group mod src dst <<< "$entry"
    if [[ -n "${checked_modules["$mod"]+x}" ]]; then
      continue
    fi
    checked_modules["$mod"]=1

    local cmd_list="${MODULE_REQUIRED_CMDS["$mod"]:-}"
    for cmd in $cmd_list; do
      if [[ -n "${checked_cmds["$cmd"]+x}" ]]; then
        continue
      fi
      checked_cmds["$cmd"]=1
      total_cmds=$((total_cmds + 1))

      if command -v "$cmd" >/dev/null 2>&1; then
        present_cmds=$((present_cmds + 1))
        log_ok "Found: $cmd (for $mod)"
      else
        missing_cmds+=("$cmd ($mod)")
        log_warn "Missing: $cmd (for $mod)"
      fi
    done
  done

  log_info "Dependency summary: $present_cmds/$total_cmds command(s) installed."
  deps_check_conflicts

  if [[ "${#missing_cmds[@]}" -gt 0 ]]; then
    log_warn "Missing ${#missing_cmds[@]} command(s). On Arch Linux, run './bootstrap-arch.sh' to install them."
    return 1
  fi

  log_ok "All required commands for the selected modules are installed."
  return 0
}
