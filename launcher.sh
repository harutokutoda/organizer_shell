#!/usr/bin/env bash
# Launcher: detects the OS and runs the matching organizer.
#   ./launcher.sh --install [name]   # asks what to call the shortcut command
#   ./launcher.sh --uninstall        # removes it
#   <command> [directory] [--dry-run] [--yes] [--no-backup] [--quiet]
# With no directory, the current folder is organized (after confirmation + backup).
# On Windows, run this from Git Bash or WSL.

SOURCE="${BASH_SOURCE[0]}"
while [ -L "$SOURCE" ]; do
  d="$(cd -P "$(dirname "$SOURCE")" && pwd)"
  SOURCE="$(readlink "$SOURCE")"
  [[ "$SOURCE" != /* ]] && SOURCE="$d/$SOURCE"
done
SCRIPT_DIR="$(cd -P "$(dirname "$SOURCE")" && pwd)"
CONF="$HOME/.organizer_command"

case "$(uname -s)" in
  Linux*)               OS="linux" ;;
  Darwin*)              OS="mac" ;;
  MINGW*|MSYS*|CYGWIN*) OS="windows" ;;
  *) echo "Unsupported OS: $(uname -s)" >&2; exit 1 ;;
esac

if [ "$OS" = "windows" ]; then BINDIR="$HOME/bin"; else BINDIR="$HOME/.local/bin"; fi

uninstall_shortcut() {
  if [ -f "$CONF" ]; then
    old="$(cat "$CONF")"
    rm -f "$BINDIR/$old" "$BINDIR/$old.cmd" "$CONF"
    [ "${1:-}" = "quiet" ] || echo "Shortcut '$old' removed."
  else
    [ "${1:-}" = "quiet" ] || echo "No shortcut installed."
  fi
}

install_shortcut() {
  name="${1:-}"
  if [ -z "$name" ]; then
    printf "What command name do you want to type? [organize]: "
    read -r name
    name="${name:-organize}"
  fi
  if ! [[ "$name" =~ ^[A-Za-z0-9_-]+$ ]]; then
    echo "Invalid name. Use only letters, numbers, - and _" >&2; exit 1
  fi
  existing="$(command -v "$name" 2>/dev/null)"
  if [ -n "$existing" ] && [ "$existing" != "$BINDIR/$name" ]; then
    printf "'%s' already exists at %s. Use it anyway? [y/N] " "$name" "$existing"
    read -r ans
    case "$ans" in y|Y|yes|YES) ;; *) echo "Cancelled."; exit 1 ;; esac
  fi

  uninstall_shortcut quiet
  mkdir -p "$BINDIR"
  if [ "$OS" = "windows" ]; then
    ln -sf "$SCRIPT_DIR/launcher.sh" "$BINDIR/$name" 2>/dev/null || cp "$SCRIPT_DIR/launcher.sh" "$BINDIR/$name"
    ps1="$(cygpath -w "$SCRIPT_DIR/organize_windows.ps1")"
    printf '@echo off\r\npowershell -NoProfile -ExecutionPolicy Bypass -File "%s" %%*\r\n' "$ps1" > "$BINDIR/$name.cmd"
    echo "Installed: $BINDIR/$name and $BINDIR/$name.cmd"
    echo "Make sure $(cygpath -w "$BINDIR") is on your Windows PATH."
  else
    ln -sf "$SCRIPT_DIR/launcher.sh" "$BINDIR/$name"
    echo "Installed: $BINDIR/$name"
    case ":$PATH:" in
      *":$BINDIR:"*) ;;
      *) echo "Add this to your ~/.bashrc (or ~/.zshrc on Mac), then restart the terminal:"
         echo "  export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
    esac
  fi
  echo "$name" > "$CONF"
  echo "Now just type '$name' inside any folder to organize it."
}

case "${1:-}" in
  --install)   install_shortcut "${2:-}"; exit 0 ;;
  --uninstall) uninstall_shortcut; exit 0 ;;
  -h|--help)
    prog="$(basename "${BASH_SOURCE[0]}")"
    echo "Usage: $prog [directory] [--dry-run] [--yes] [--no-backup] [--quiet]"
    echo "       $prog --install [name] | --uninstall"
    echo "No directory = organize the current folder (asks first, saves a backup)."
    exit 0 ;;
esac

case "$OS" in
  linux)   exec bash "$SCRIPT_DIR/organize_linux.sh" "$@" ;;
  mac)     exec bash "$SCRIPT_DIR/organize_mac.sh" "$@" ;;
  windows) args=()
           for a in "$@"; do
             if [ -d "$a" ]; then args+=("$(cygpath -w "$a")"); else args+=("$a"); fi
           done
           exec powershell.exe -NoProfile -ExecutionPolicy Bypass \
             -File "$(cygpath -w "$SCRIPT_DIR/organize_windows.ps1")" "${args[@]}" ;;
esac
