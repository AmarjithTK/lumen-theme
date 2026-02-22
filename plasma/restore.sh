#!/usr/bin/env bash
# Restores the KDE config backed up by install.sh.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

if [ ! -f "$ROOT/.last-backup" ]; then
  echo "No backup found (.last-backup missing)." >&2
  exit 1
fi
BACKUP_DIR="$(cat "$ROOT/.last-backup")"
if [ ! -d "$BACKUP_DIR/config" ]; then
  echo "Backup directory is missing: $BACKUP_DIR" >&2
  exit 1
fi

echo "==> Restoring KDE config from $BACKUP_DIR"
for file in kdeglobals plasmarc kwinrc ksplashrc plasma-org.kde.plasma.desktop-appletsrc; do
  if [ -f "$BACKUP_DIR/config/$file" ]; then
    cp -a "$BACKUP_DIR/config/$file" "$CONFIG_HOME/$file"
  fi
done

# shellcheck disable=SC1090
source "$BACKUP_DIR/state.env"

kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
if [ -n "${OLD_COLOR_SCHEME:-}" ]; then plasma-apply-colorscheme "$OLD_COLOR_SCHEME" >/dev/null 2>&1 || true; fi
if [ -n "${OLD_DESKTOP_THEME:-}" ]; then plasma-apply-desktoptheme "$OLD_DESKTOP_THEME" >/dev/null 2>&1 || true; fi
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.refreshCurrentShell >/dev/null 2>&1 || true

if [ "${1:-}" = "--uninstall" ]; then
  echo "==> Removing installed Lumen theme files"
  rm -rf "$DATA_HOME/plasma/desktoptheme/Lumen" "$DATA_HOME/plasma/look-and-feel/org.lumen.desktop" \
         "$DATA_HOME/aurorae/themes/Lumen" "$DATA_HOME/wallpapers/Lumen" \
         "$DATA_HOME/color-schemes/LumenLight.colors" "$DATA_HOME/fonts/lumen"
  fc-cache -f >/dev/null 2>&1 || true
  kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
fi
echo "Restored. (A panel/desktop refresh may be needed if a widget keeps cached colors.)"
