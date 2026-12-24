#!/usr/bin/env bash
# Pure Bash dotfiles installer for desktop, terminal, shell, tools, and theming configs.

set -euo pipefail

readonly EXIT_OK=0
readonly EXIT_RUNTIME=1
readonly EXIT_USAGE=2
readonly BACKUP_TIMESTAMP_FORMAT="%Y%m%d_%H%M%S"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly REPO_ROOT="$SCRIPT_DIR"

# shellcheck source=lib/log.sh
source "$REPO_ROOT/lib/log.sh"
# shellcheck source=lib/manifest.sh
source "$REPO_ROOT/lib/manifest.sh"
# shellcheck source=lib/symlink.sh
source "$REPO_ROOT/lib/symlink.sh"
# shellcheck source=lib/deps.sh
source "$REPO_ROOT/lib/deps.sh"

usage() {
  cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Pure Bash symlink manager for desktop, terminal, shell, tools, and theming dotfiles.

Options:
  -n, --dry-run            Preview all changes without modifying any files
  -o, --only <list>        Comma-separated modules or groups (default: all)
  -c, --check-deps         Check whether required commands for selected modules are installed
  -u, --uninstall          Remove symlinks that point to this repository
  -l, --list               List all available groups, modules, and mappings
  -t, --target <dir>       Target home directory (default: $HOME)
  -b, --backup-dir <dir>   Directory for displaced files (default: <target>/.dotfiles-backups/<timestamp>)
  -h, --help               Show this help message

Examples:
  ./install.sh --list
  ./install.sh --check-deps
  ./install.sh --dry-run
  ./install.sh --only desktop,shell --dry-run
  ./install.sh --only niri,fish,yazi
  ./install.sh --uninstall --only fish
EOF
}

main() {
  local dry_run=0
  local uninstall=0
  local list_only=0
  local check_deps=0
  local selector="all"
  local target_home="${HOME:?HOME must be set}"
  local backup_dir=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -n|--dry-run)
        dry_run=1
        shift
        ;;
      -o|--only)
        if [[ $# -lt 2 ]]; then
          log_error "Option '$1' requires an argument."
          exit "$EXIT_USAGE"
        fi
        selector="$2"
        shift 2
        ;;
      -c|--check-deps)
        check_deps=1
        shift
        ;;
      -u|--uninstall)
        uninstall=1
        shift
        ;;
      -l|--list)
        list_only=1
        shift
        ;;
      -t|--target)
        if [[ $# -lt 2 ]]; then
          log_error "Option '$1' requires an argument."
          exit "$EXIT_USAGE"
        fi
        target_home="$2"
        shift 2
        ;;
      -b|--backup-dir)
        if [[ $# -lt 2 ]]; then
          log_error "Option '$1' requires an argument."
          exit "$EXIT_USAGE"
        fi
        backup_dir="$2"
        shift 2
        ;;
      -h|--help)
        usage
        exit "$EXIT_OK"
        ;;
      *)
        log_error "Unknown option: '$1'. Run './install.sh --help' for usage."
        exit "$EXIT_USAGE"
        ;;
    esac
  done

  if [[ "$list_only" -eq 1 ]]; then
    manifest_list_entries
    exit "$EXIT_OK"
  fi

  if [[ ! -d "$target_home" ]]; then
    log_error "Target directory does not exist: '$target_home'"
    exit "$EXIT_RUNTIME"
  fi

  target_home="$(cd -- "$target_home" && pwd -P)"

  if [[ -z "$backup_dir" ]]; then
    local timestamp
    timestamp="$(date +"$BACKUP_TIMESTAMP_FORMAT")"
    backup_dir="$target_home/$BACKUP_SUBDIR_NAME/$timestamp"
  fi

  local -a entries=()
  if ! manifest_select_entries "$selector" entries; then
    exit "$EXIT_USAGE"
  fi

  if [[ "$check_deps" -eq 1 ]]; then
    if deps_check_entries entries; then
      exit "$EXIT_OK"
    fi
    exit "$EXIT_RUNTIME"
  fi

  local mode_label="install"
  if [[ "$uninstall" -eq 1 ]]; then
    mode_label="uninstall"
  fi
  if [[ "$dry_run" -eq 1 ]]; then
    mode_label="$mode_label (dry-run)"
  fi

  log_info "Starting $mode_label for ${#entries[@]} mapping(s) into '$target_home'"

  local entry group mod src dst
  for entry in "${entries[@]}"; do
    IFS='|' read -r group mod src dst <<< "$entry"
    if [[ "$uninstall" -eq 1 ]]; then
      symlink_unlink_entry "$REPO_ROOT" "$target_home" "$dry_run" "$src" "$dst"
    else
      symlink_link_entry "$REPO_ROOT" "$target_home" "$backup_dir" "$dry_run" "$src" "$dst"
    fi
  done

  log_ok "Completed $mode_label."
}

main "$@"
