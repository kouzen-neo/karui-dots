#!/usr/bin/env bash
# Interactive setup wizard for Arch Linux + Niri dotfiles.
# Supports both local execution (./setup.sh) and piped execution (curl -fsSL ... | bash).

set -euo pipefail

readonly EXIT_OK=0
readonly EXIT_RUNTIME=1
readonly EXIT_USAGE=2

readonly DEFAULT_REPO_URL="https://github.com/kouzen-neo/karui-dots.git"
readonly DEFAULT_CLONE_DIR="$HOME/karui-dots"
readonly DEFAULT_MENU_CHOICE="1"
readonly DEFAULT_CUSTOM_GROUPS="desktop,shell"

readonly -a GROUP_ORDER=(
  "desktop"
  "terminal"
  "shell"
  "tools"
  "theming"
  "media"
)

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  readonly C_RESET=$'\033[0m'
  readonly C_BOLD=$'\033[1m'
  readonly C_BLUE=$'\033[0;34m'
  readonly C_GREEN=$'\033[0;32m'
  readonly C_YELLOW=$'\033[0;33m'
  readonly C_RED=$'\033[0;31m'
  readonly C_CYAN=$'\033[0;36m'
else
  readonly C_RESET=""
  readonly C_BOLD=""
  readonly C_BLUE=""
  readonly C_GREEN=""
  readonly C_YELLOW=""
  readonly C_RED=""
  readonly C_CYAN=""
fi

ui_info()  { printf '%s[INFO]%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ui_ok()    { printf '%s[OK]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
ui_warn()  { printf '%s[WARN]%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
ui_error() { printf '%s[ERROR]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }

usage() {
  cat <<'EOF'
Usage: ./setup.sh [OPTIONS]

Interactive setup wizard for Arch Linux + Niri dotfiles.
Press Enter at any prompt to accept the highlighted default.

Options:
  -n, --dry-run          Default dry-run preview prompt to Yes
  --repo-dir <dir>       Use an existing local repository directory
  -h, --help             Show this help message

Environment overrides:
  DOTFILES_REPO_URL      Git URL used when cloning via curl | bash
  DOTFILES_DIR           Default clone target directory (default: ~/karui-dots)
EOF
}

# Read a line from /dev/tty when piped (curl | bash), or from stdin in test mode.
read_input() {
  local prompt="$1"
  local -n out_var="$2"
  out_var=""

  printf '%s' "$prompt"
  if [[ "${SETUP_USE_STDIN:-0}" == "1" ]]; then
    IFS= read -r out_var || true
  elif [[ -r /dev/tty ]]; then
    IFS= read -r out_var < /dev/tty || true
  else
    IFS= read -r out_var || true
  fi
}

ask_yes_no() {
  local question="$1"
  local default_ans="$2" # "Y" or "N"
  local hint="[Y/n]"
  if [[ "$default_ans" == "N" ]]; then
    hint="[y/N]"
  fi

  local answer=""
  while true; do
    read_input "${C_CYAN}?${C_RESET} ${question} ${hint}: " answer
    answer="${answer#"${answer%%[![:space:]]*}"}"
    answer="${answer%"${answer##*[![:space:]]}"}"

    if [[ -z "$answer" ]]; then
      [[ "$default_ans" == "Y" ]] && return 0 || return 1
    fi

    case "${answer,,}" in
      y|yes) return 0 ;;
      n|no)  return 1 ;;
      *)     ui_warn "Please enter 'y' or 'n' (or press Enter for default '$default_ans')." ;;
    esac
  done
}

detect_local_repo() {
  local source_path="${BASH_SOURCE[0]:-}"
  if [[ -n "$source_path" && -f "$source_path" ]]; then
    local candidate
    candidate="$(cd -- "$(dirname -- "$source_path")" && pwd -P)"
    if [[ -x "$candidate/install.sh" && -x "$candidate/bootstrap-arch.sh" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  fi

  if [[ -x "$PWD/install.sh" && -x "$PWD/bootstrap-arch.sh" ]]; then
    printf '%s\n' "$PWD"
    return 0
  fi

  return 1
}

ensure_repo_ready() {
  local repo_override="$1"
  local -n out_repo="$2"

  if [[ -n "$repo_override" ]]; then
    if [[ ! -x "$repo_override/install.sh" ]]; then
      ui_error "Directory '$repo_override' does not contain an executable install.sh."
      return 1
    fi
    out_repo="$(cd -- "$repo_override" && pwd -P)"
    return 0
  fi

  local detected=""
  if detected="$(detect_local_repo)"; then
    out_repo="$detected"
    return 0
  fi

  if ! command -v git >/dev/null 2>&1; then
    ui_error "git is required to clone the repository. Install it first (e.g. 'sudo pacman -S git')."
    return 1
  fi

  local repo_url="${DOTFILES_REPO_URL:-$DEFAULT_REPO_URL}"
  local default_dir="${DOTFILES_DIR:-$DEFAULT_CLONE_DIR}"
  local target_dir=""

  read_input "${C_CYAN}?${C_RESET} Clone destination [${default_dir}]: " target_dir
  target_dir="${target_dir:-$default_dir}"
  target_dir="${target_dir/#\~/$HOME}"

  if [[ -d "$target_dir/.git" && -x "$target_dir/install.sh" ]]; then
    ui_info "Existing dotfiles repository found at '$target_dir'."
    if ask_yes_no "Pull latest updates?" "Y"; then
      git -C "$target_dir" pull --ff-only
    fi
  elif [[ -e "$target_dir" ]]; then
    ui_error "Path '$target_dir' already exists and is not a dotfiles git repository."
    return 1
  else
    ui_info "Cloning '$repo_url' into '$target_dir'..."
    git clone "$repo_url" "$target_dir"
  fi

  out_repo="$(cd -- "$target_dir" && pwd -P)"
}

resolve_group_selection() {
  local raw="$1"
  local -n out_csv="$2"

  local -a tokens=()
  local -a resolved=()
  IFS=',' read -r -a tokens <<< "$raw"

  local token idx
  for token in "${tokens[@]}"; do
    token="${token#"${token%%[![:space:]]*}"}"
    token="${token%"${token##*[![:space:]]}"}"
    [[ -z "$token" ]] && continue

    if [[ "$token" =~ ^[1-6]$ ]]; then
      idx=$((token - 1))
      resolved+=("${GROUP_ORDER[$idx]}")
    else
      resolved+=("$token")
    fi
  done

  if [[ "${#resolved[@]}" -eq 0 ]]; then
    return 1
  fi

  local IFS=','
  out_csv="${resolved[*]}"
}

print_banner() {
  printf '\n%s============================================%s\n' "$C_BOLD" "$C_RESET"
  printf '%s  Arch Linux + Niri Dotfiles Setup Wizard%s\n' "$C_BOLD" "$C_RESET"
  printf '%s============================================%s\n\n' "$C_BOLD" "$C_RESET"
}

print_main_menu() {
  cat <<EOF
Select an action (press Enter for default [${DEFAULT_MENU_CHOICE}]):
  1) Fresh Arch Linux (Full Setup: packages, AUR, wallpapers, link dotfiles)
  2) Link Dotfiles Only (existing Niri or non-Arch distro)
  3) Select Specific Modules (choose groups or modules)
  4) Check Dependencies & Conflicting Daemons
  5) Uninstall Dotfiles Symlinks
  0) Exit

EOF
}

confirm_and_run() {
  local -n cmd_array="$1"
  printf '\n%sPlanned command:%s\n  %s\n\n' "$C_BOLD" "$C_RESET" "${cmd_array[*]}"

  if ! ask_yes_no "Proceed?" "Y"; then
    ui_info "Cancelled. No changes were made."
    return 0
  fi

  "${cmd_array[@]}"
}

main() {
  local default_dry_run="N"
  local repo_override=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -n|--dry-run)
        default_dry_run="Y"
        shift
        ;;
      --repo-dir)
        if [[ $# -lt 2 ]]; then
          ui_error "Option '$1' requires a directory path."
          exit "$EXIT_USAGE"
        fi
        repo_override="$2"
        shift 2
        ;;
      -h|--help)
        usage
        exit "$EXIT_OK"
        ;;
      *)
        ui_error "Unknown option: '$1'. Run './setup.sh --help' for usage."
        exit "$EXIT_USAGE"
        ;;
    esac
  done

  print_banner

  local repo_dir=""
  ensure_repo_ready "$repo_override" repo_dir
  ui_info "Using repository: $repo_dir"
  printf '\n'

  print_main_menu

  local choice=""
  read_input "${C_CYAN}?${C_RESET} Choice [${DEFAULT_MENU_CHOICE}]: " choice
  choice="${choice:-$DEFAULT_MENU_CHOICE}"

  local -a cmd=()

  case "$choice" in
    1)
      cmd=("$repo_dir/bootstrap-arch.sh")
      if ! ask_yes_no "Install AUR package (wallust)?" "Y"; then
        cmd+=("--skip-aur")
      fi
      if ! ask_yes_no "Download themed wallpapers to ~/Pictures/Wallpapers?" "Y"; then
        cmd+=("--skip-wallpapers")
      fi
      if ask_yes_no "Set fish as default login shell?" "Y"; then
        cmd+=("--set-fish")
      fi
      if ask_yes_no "Preview with --dry-run first (no changes applied)?" "$default_dry_run"; then
        cmd+=("--dry-run")
      fi
      confirm_and_run cmd
      ;;

    2)
      cmd=("$repo_dir/install.sh")
      if ask_yes_no "Preview with --dry-run first (no changes applied)?" "$default_dry_run"; then
        cmd+=("--dry-run")
      fi
      confirm_and_run cmd
      ;;

    3)
      printf '\nAvailable groups:\n'
      local i
      for i in "${!GROUP_ORDER[@]}"; do
        printf '  %d) %s\n' "$((i + 1))" "${GROUP_ORDER[$i]}"
      done
      printf '\nEnter comma-separated numbers or module names (e.g. 1,3 or niri,fish).\n'

      local raw_sel="" resolved_csv=""
      read_input "${C_CYAN}?${C_RESET} Selection [${DEFAULT_CUSTOM_GROUPS}]: " raw_sel
      raw_sel="${raw_sel:-$DEFAULT_CUSTOM_GROUPS}"

      if ! resolve_group_selection "$raw_sel" resolved_csv; then
        ui_error "No valid modules selected."
        exit "$EXIT_USAGE"
      fi

      cmd=("$repo_dir/install.sh" "--only" "$resolved_csv")
      if ask_yes_no "Preview with --dry-run first (no changes applied)?" "$default_dry_run"; then
        cmd+=("--dry-run")
      fi
      confirm_and_run cmd
      ;;

    4)
      "$repo_dir/install.sh" --check-deps
      ;;

    5)
      local uninstall_sel=""
      read_input "${C_CYAN}?${C_RESET} Modules/groups to uninstall [all]: " uninstall_sel
      uninstall_sel="${uninstall_sel:-all}"

      cmd=("$repo_dir/install.sh" "--uninstall")
      if [[ "$uninstall_sel" != "all" ]]; then
        cmd+=("--only" "$uninstall_sel")
      fi
      if ask_yes_no "Preview with --dry-run first (no changes applied)?" "$default_dry_run"; then
        cmd+=("--dry-run")
      fi
      confirm_and_run cmd
      ;;

    0|q|Q)
      ui_info "Exiting."
      exit "$EXIT_OK"
      ;;

    *)
      ui_error "Invalid choice: '$choice'."
      exit "$EXIT_USAGE"
      ;;
  esac
}

main "$@"
