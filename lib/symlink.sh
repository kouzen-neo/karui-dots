#!/usr/bin/env bash
# Safe symlink creation, backup, and cleanup operations.

if [[ -n "${DOTFILES_SYMLINK_SH_LOADED:-}" ]]; then
  return 0
fi
readonly DOTFILES_SYMLINK_SH_LOADED=1

readonly BACKUP_SUBDIR_NAME=".dotfiles-backups"

symlink_backup_existing() {
  local target_path="$1"
  local target_rel="$2"
  local backup_root="$3"
  local dry_run="$4"

  local backup_dest="$backup_root/$target_rel"
  local backup_parent
  backup_parent="$(dirname "$backup_dest")"

  if [[ "$dry_run" -eq 1 ]]; then
    log_dry "Backup existing '$target_path' -> '$backup_dest'"
    return 0
  fi

  mkdir -p "$backup_parent"
  mv "$target_path" "$backup_dest"
  log_warn "Backed up existing '$target_path' -> '$backup_dest'"
}

symlink_link_entry() {
  local repo_root="$1"
  local target_home="$2"
  local backup_root="$3"
  local dry_run="$4"
  local src_rel="$5"
  local dst_rel="$6"

  local src_path="$repo_root/$src_rel"
  local dst_path="$target_home/$dst_rel"
  local dst_parent
  dst_parent="$(dirname "$dst_path")"

  if [[ ! -e "$src_path" ]]; then
    log_error "Source path does not exist: '$src_path'"
    return 1
  fi

  if [[ -L "$dst_path" ]]; then
    local current_target
    current_target="$(readlink "$dst_path")"
    if [[ "$current_target" == "$src_path" ]]; then
      log_info "Already linked: '$dst_path' -> '$src_path'"
      return 0
    fi
    symlink_backup_existing "$dst_path" "$dst_rel" "$backup_root" "$dry_run"
  elif [[ -e "$dst_path" ]]; then
    symlink_backup_existing "$dst_path" "$dst_rel" "$backup_root" "$dry_run"
  fi

  if [[ "$dry_run" -eq 1 ]]; then
    log_dry "Link '$dst_path' -> '$src_path'"
    return 0
  fi

  mkdir -p "$dst_parent"
  ln -s "$src_path" "$dst_path"
  log_ok "Linked '$dst_path' -> '$src_path'"
}

symlink_unlink_entry() {
  local repo_root="$1"
  local target_home="$2"
  local dry_run="$3"
  local src_rel="$4"
  local dst_rel="$5"

  local src_path="$repo_root/$src_rel"
  local dst_path="$target_home/$dst_rel"

  if [[ ! -L "$dst_path" ]]; then
    if [[ -e "$dst_path" ]]; then
      log_warn "Skipping non-symlink path: '$dst_path'"
    else
      log_info "Not present: '$dst_path'"
    fi
    return 0
  fi

  local current_target
  current_target="$(readlink "$dst_path")"
  if [[ "$current_target" != "$src_path" ]]; then
    log_warn "Skipping symlink owned elsewhere: '$dst_path' -> '$current_target'"
    return 0
  fi

  if [[ "$dry_run" -eq 1 ]]; then
    log_dry "Unlink '$dst_path'"
    return 0
  fi

  rm "$dst_path"
  log_ok "Unlinked '$dst_path'"
}
