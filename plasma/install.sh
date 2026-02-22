#!/usr/bin/env bash
# Installs the Lumen KDE Plasma theme into the current user's XDG data dirs,
# backs up the current KDE config, and applies the theme live.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

need() { command -v "$1" >/dev/null 2>&1 || { echo "Missing command: $1" >&2; exit 1; }; }
for cmd in kwriteconfig6 kreadconfig6 plasma-apply-lookandfeel plasma-apply-colorscheme plasma-apply-desktoptheme plasma-apply-wallpaperimage qdbus6 fc-cache kbuildsycoca6; do
  need "$cmd"
done

if [ -f "$ROOT/.last-backup" ] && [ -d "$(cat "$ROOT/.last-backup")/config" ]; then
  BACKUP_DIR="$(cat "$ROOT/.last-backup")"
  echo "==> Keeping existing pre-Lumen backup at $BACKUP_DIR"
else
  echo "==> Backing up current KDE config"
  STAMP="$(date +%Y%m%d-%H%M%S)"
  BACKUP_DIR="$ROOT/backups/$STAMP"
  mkdir -p "$BACKUP_DIR/config"
  for file in kdeglobals plasmarc kwinrc ksplashrc plasma-org.kde.plasma.desktop-appletsrc; do
    if [ -f "$CONFIG_HOME/$file" ]; then
      cp -a "$CONFIG_HOME/$file" "$BACKUP_DIR/config/$file"
    fi
  done
  cat > "$BACKUP_DIR/state.env" <<EOF
OLD_COLOR_SCHEME="$(kreadconfig6 --file kdeglobals --group General --key ColorScheme 2>/dev/null || true)"
OLD_DESKTOP_THEME="$(kreadconfig6 --file plasmarc --group Theme --key name 2>/dev/null || true)"
OLD_ICON_THEME="$(kreadconfig6 --file kdeglobals --group Icons --key Theme 2>/dev/null || true)"
OLD_SPLASH_THEME="$(kreadconfig6 --file ksplashrc --group KSplash --key Theme 2>/dev/null || true)"
OLD_SPLASH_ENGINE="$(kreadconfig6 --file ksplashrc --group KSplash --key Engine 2>/dev/null || true)"
EOF
  printf '%s\n' "$BACKUP_DIR" > "$ROOT/.last-backup"
fi

echo "==> Installing theme files into $DATA_HOME"
mkdir -p "$DATA_HOME/color-schemes" "$DATA_HOME/plasma/desktoptheme" "$DATA_HOME/plasma/look-and-feel" \
         "$DATA_HOME/aurorae/themes" "$DATA_HOME/wallpapers" "$DATA_HOME/fonts/lumen"

rm -rf "$DATA_HOME/plasma/desktoptheme/Lumen" "$DATA_HOME/plasma/look-and-feel/org.lumen.desktop" \
       "$DATA_HOME/aurorae/themes/Lumen" "$DATA_HOME/wallpapers/Lumen"
cp -R "$ROOT/theme/plasma/desktoptheme/Lumen" "$DATA_HOME/plasma/desktoptheme/Lumen"
cp -R "$ROOT/theme/look-and-feel/org.lumen.desktop" "$DATA_HOME/plasma/look-and-feel/org.lumen.desktop"
cp -R "$ROOT/theme/colors/LumenLight.colors" "$DATA_HOME/color-schemes/LumenLight.colors"
cp -R "$ROOT/theme/aurorae/Lumen" "$DATA_HOME/aurorae/themes/Lumen"
cp -R "$ROOT/theme/wallpapers/Lumen" "$DATA_HOME/wallpapers/Lumen"
cp -R "$ROOT/theme/fonts/." "$DATA_HOME/fonts/lumen/"

echo "==> Refreshing font cache and desktop caches"
fc-cache -f "$DATA_HOME/fonts/lumen" >/dev/null 2>&1 || fc-cache -f >/dev/null
kbuildsycoca6 --noincremental >/dev/null 2>&1 || true

echo "==> Applying Lumen global theme"
plasma-apply-lookandfeel -a org.lumen.desktop >/dev/null
plasma-apply-colorscheme --accent-color "#e75b3a" LumenLight >/dev/null
kwriteconfig6 --file kdeglobals --group General --key AccentColor "231,91,58"
kwriteconfig6 --file kdeglobals --group General --key LastUsedCustomAccentColor "231,91,58"
plasma-apply-desktoptheme Lumen >/dev/null

# Lumen typography: Onest for UI, Bricolage Grotesque in the splash.
UI_FONT="Onest,13,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
UI_FONT_STRONG="Onest,13,-1,5,600,0,0,0,0,0,0,0,0,0,0,1"
for key in font menuFont toolBarFont smallestReadableFont; do
  kwriteconfig6 --file kdeglobals --group General --key "$key" "$UI_FONT"
done
kwriteconfig6 --file kdeglobals --group WM --key activeFont "$UI_FONT_STRONG"

# Aurorae window decoration.
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__Lumen
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft ""
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight IAX
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key TitleAlignment Center
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true

# Lumen splash screen.
kwriteconfig6 --file ksplashrc --group KSplash --key Engine KSplashQML
kwriteconfig6 --file ksplashrc --group KSplash --key Theme org.lumen.desktop

# Lumen paper-cut wallpaper.
plasma-apply-wallpaperimage "$DATA_HOME/wallpapers/Lumen/contents/images/1920x1080.jpg" >/dev/null || true

echo "==> Done. Backup saved at $BACKUP_DIR"
echo "    Run ./restore.sh to return to the previous KDE setup."
