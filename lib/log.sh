#!/usr/bin/env bash
# Structured logging helpers for the dotfiles installer.

if [[ -n "${DOTFILES_LOG_SH_LOADED:-}" ]]; then
  return 0
fi
readonly DOTFILES_LOG_SH_LOADED=1

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  readonly LOG_COLOR_RESET=$'\033[0m'
  readonly LOG_COLOR_BLUE=$'\033[0;34m'
  readonly LOG_COLOR_GREEN=$'\033[0;32m'
  readonly LOG_COLOR_YELLOW=$'\033[0;33m'
  readonly LOG_COLOR_RED=$'\033[0;31m'
  readonly LOG_COLOR_CYAN=$'\033[0;36m'
else
  readonly LOG_COLOR_RESET=""
  readonly LOG_COLOR_BLUE=""
  readonly LOG_COLOR_GREEN=""
  readonly LOG_COLOR_YELLOW=""
  readonly LOG_COLOR_RED=""
  readonly LOG_COLOR_CYAN=""
fi

log_info() {
  printf '%s[INFO]%s %s\n' "$LOG_COLOR_BLUE" "$LOG_COLOR_RESET" "$*"
}

log_ok() {
  printf '%s[OK]%s %s\n' "$LOG_COLOR_GREEN" "$LOG_COLOR_RESET" "$*"
}

log_dry() {
  printf '%s[DRY-RUN]%s %s\n' "$LOG_COLOR_CYAN" "$LOG_COLOR_RESET" "$*"
}

log_warn() {
  printf '%s[WARN]%s %s\n' "$LOG_COLOR_YELLOW" "$LOG_COLOR_RESET" "$*" >&2
}

log_error() {
  printf '%s[ERROR]%s %s\n' "$LOG_COLOR_RED" "$LOG_COLOR_RESET" "$*" >&2
}
