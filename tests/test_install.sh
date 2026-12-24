#!/usr/bin/env bash
# Isolated integration tests for install.sh (never touches the real $HOME).

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
readonly INSTALLER="$REPO_ROOT/install.sh"

TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT

PASS_COUNT=0
FAIL_COUNT=0

assert_true() {
  local desc="$1"
  shift
  if "$@"; then
    PASS_COUNT=$((PASS_COUNT + 1))
    printf '[PASS] %s\n' "$desc"
  else
    FAIL_COUNT=$((FAIL_COUNT + 1))
    printf '[FAIL] %s\n' "$desc" >&2
  fi
}

assert_symlink_target() {
  local desc="$1"
  local link_path="$2"
  local expected_target="$3"
  if [[ -L "$link_path" && "$(readlink "$link_path")" == "$expected_target" ]]; then
    PASS_COUNT=$((PASS_COUNT + 1))
    printf '[PASS] %s\n' "$desc"
  else
    FAIL_COUNT=$((FAIL_COUNT + 1))
    printf '[FAIL] %s (got: %s, expected: %s)\n' "$desc" "$(readlink "$link_path" 2>/dev/null || echo 'not-a-symlink')" "$expected_target" >&2
  fi
}

# 1. Verify --list works
assert_true "--list exits cleanly" "$INSTALLER" --list >/dev/null

# 2. Verify --dry-run creates nothing
DRY_HOME="$TMP_ROOT/dry_home"
mkdir -p "$DRY_HOME"
"$INSTALLER" --dry-run --target "$DRY_HOME" >/dev/null
assert_true "--dry-run does not create .config/niri" test ! -e "$DRY_HOME/.config/niri"
assert_true "--dry-run does not create .bashrc" test ! -e "$DRY_HOME/.bashrc"

# 3. Verify selective install + backup of existing files & foreign symlinks
FULL_HOME="$TMP_ROOT/full_home"
BACKUP_DIR="$TMP_ROOT/backups"
mkdir -p "$FULL_HOME/.config/gtk-4.0" "$TMP_ROOT/other_repo"
printf 'existing bashrc\n' > "$FULL_HOME/.bashrc"
ln -s "$TMP_ROOT/other_repo" "$FULL_HOME/.config/niri"
ln -s "/nonexistent/theme/gtk.css" "$FULL_HOME/.config/gtk-4.0/gtk.css"

"$INSTALLER" --target "$FULL_HOME" --backup-dir "$BACKUP_DIR" >/dev/null

assert_symlink_target "links .bashrc" "$FULL_HOME/.bashrc" "$REPO_ROOT/home/.bashrc"
assert_symlink_target "links .config/niri" "$FULL_HOME/.config/niri" "$REPO_ROOT/config/niri"
assert_symlink_target "links .config/fish" "$FULL_HOME/.config/fish" "$REPO_ROOT/config/fish"
assert_symlink_target "links .config/screenrecord.conf" "$FULL_HOME/.config/screenrecord.conf" "$REPO_ROOT/config/screenrecord.conf"
assert_symlink_target "links .config/gtk-4.0/settings.ini" "$FULL_HOME/.config/gtk-4.0/settings.ini" "$REPO_ROOT/config/gtk-4.0/settings.ini"
assert_true "preserves unrelated theme symlink in gtk-4.0" test -L "$FULL_HOME/.config/gtk-4.0/gtk.css"
assert_true "backs up displaced regular .bashrc" test -f "$BACKUP_DIR/.bashrc"
assert_true "backs up displaced foreign symlink .config/niri" test -L "$BACKUP_DIR/.config/niri"

# 4. Verify idempotency (second run does not create backups)
BACKUP_DIR_2="$TMP_ROOT/backups_second_run"
"$INSTALLER" --target "$FULL_HOME" --backup-dir "$BACKUP_DIR_2" >/dev/null
assert_true "second run is idempotent with no new backup dir" test ! -e "$BACKUP_DIR_2"

# 5. Verify --only module selection
ONLY_HOME="$TMP_ROOT/only_home"
mkdir -p "$ONLY_HOME"
"$INSTALLER" --only shell --target "$ONLY_HOME" >/dev/null
assert_symlink_target "--only shell links fish" "$ONLY_HOME/.config/fish" "$REPO_ROOT/config/fish"
assert_symlink_target "--only shell links .bashrc" "$ONLY_HOME/.bashrc" "$REPO_ROOT/home/.bashrc"
assert_true "--only shell skips niri" test ! -e "$ONLY_HOME/.config/niri"

# 6. Verify unknown module fails with non-zero exit
if "$INSTALLER" --only nonexistent_module --target "$ONLY_HOME" >/dev/null 2>&1; then
  FAIL_COUNT=$((FAIL_COUNT + 1))
  printf '[FAIL] unknown module should exit non-zero\n' >&2
else
  PASS_COUNT=$((PASS_COUNT + 1))
  printf '[PASS] unknown module exits non-zero\n'
fi

# 7. Verify --uninstall removes owned symlinks only and leaves foreign symlinks/files alone
rm "$FULL_HOME/.config/alacritty"
printf 'user owned file\n' > "$FULL_HOME/.config/alacritty"
rm "$FULL_HOME/.config/mpv"
ln -s "$TMP_ROOT/other_repo" "$FULL_HOME/.config/mpv"

"$INSTALLER" --uninstall --target "$FULL_HOME" >/dev/null
assert_true "--uninstall removes owned .config/niri symlink" test ! -L "$FULL_HOME/.config/niri"
assert_true "--uninstall removes owned .bashrc symlink" test ! -L "$FULL_HOME/.bashrc"
assert_true "--uninstall preserves regular file .config/alacritty" test -f "$FULL_HOME/.config/alacritty"
assert_symlink_target "--uninstall preserves foreign symlink .config/mpv" "$FULL_HOME/.config/mpv" "$TMP_ROOT/other_repo"

# 8. Verify --check-deps behavior
assert_true "--check-deps succeeds for gtk (no external binaries)" "$INSTALLER" --only gtk --check-deps >/dev/null
if PATH="$TMP_ROOT/empty_path" "$INSTALLER" --only niri --check-deps >/dev/null 2>&1; then
  FAIL_COUNT=$((FAIL_COUNT + 1))
  printf '[FAIL] --check-deps should fail when required binaries are missing\n' >&2
else
  PASS_COUNT=$((PASS_COUNT + 1))
  printf '[PASS] --check-deps fails when required binaries are missing\n'
fi

# 9. Verify bootstrap-arch.sh --dry-run (only when /etc/arch-release exists)
if [[ -f /etc/arch-release ]]; then
  assert_true "bootstrap-arch.sh --dry-run exits cleanly" "$REPO_ROOT/bootstrap-arch.sh" --dry-run >/dev/null
  assert_true "bootstrap-arch.sh --dry-run --skip-wallpapers exits cleanly" "$REPO_ROOT/bootstrap-arch.sh" --dry-run --skip-wallpapers >/dev/null
  assert_true "bootstrap-arch.sh --dry-run --wallpapers-repo exits cleanly" "$REPO_ROOT/bootstrap-arch.sh" --dry-run --wallpapers-repo "https://example.com/wallpapers.git" >/dev/null
fi

# 10. Verify interactive setup.sh wizard (stdin test mode)
assert_true "setup.sh choice 0 exits cleanly" bash -c 'printf "0\n" | SETUP_USE_STDIN=1 "$1" --repo-dir "$2" >/dev/null' _ "$REPO_ROOT/setup.sh" "$REPO_ROOT"
assert_true "setup.sh choice 3 resolves numbered groups with dry-run" bash -c 'out=$(printf "3\n1,3\ny\ny\n" | SETUP_USE_STDIN=1 "$1" --repo-dir "$2"); grep -q -- "--only desktop,shell --dry-run" <<< "$out"' _ "$REPO_ROOT/setup.sh" "$REPO_ROOT"
assert_true "setup.sh choice 1 defaults include --set-fish and cancel works" bash -c 'out=$(printf "\n\n\n\ny\nn\n" | SETUP_USE_STDIN=1 "$1" --repo-dir "$2"); grep -q -- "bootstrap-arch.sh --set-fish --dry-run" <<< "$out" && grep -q "Cancelled" <<< "$out"' _ "$REPO_ROOT/setup.sh" "$REPO_ROOT"
if [[ -f /etc/arch-release ]]; then
  assert_true "setup.sh --dry-run enter-only flow succeeds" bash -c 'printf "\n\n\n\n\n\n" | SETUP_USE_STDIN=1 "$1" --dry-run --repo-dir "$2" >/dev/null' _ "$REPO_ROOT/setup.sh" "$REPO_ROOT"
fi

printf '\nSummary: %d passed, %d failed\n' "$PASS_COUNT" "$FAIL_COUNT"
if [[ "$FAIL_COUNT" -ne 0 ]]; then
  exit 1
fi
