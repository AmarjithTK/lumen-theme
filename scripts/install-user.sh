#!/usr/bin/env bash
# Installs and applies the user-level Lumen theme suite:
# icons, cursors, GTK theme, KDE lock screen/tabbox/sounds/wallpaper pack/Dolphin.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
THEMES_DIR="$HOME/.themes"

STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$ROOT/backups/user-$STAMP"
mkdir -p "$BACKUP/config"
for rel in kdeglobals kwinrc kscreenlockerrc kdedefaults/kscreenlockerrc kcminputrc dolphinrc \
           xsettingsd/xsettingsd.conf gtk-3.0/settings.ini gtk-3.0/gtkrc gtk-4.0/settings.ini \
           gtkrc gtkrc-2.0 konsolerc Code/User/settings.json; do
  [ -f "$CONFIG_HOME/$rel" ] && mkdir -p "$BACKUP/config/$(dirname "$rel")" && cp -a "$CONFIG_HOME/$rel" "$BACKUP/config/$rel"
done
printf '%s\n' "$BACKUP" > "$ROOT/.last-user-backup"

echo "==> Installing wallpapers (Lumen Wallpaper Pack)"
mkdir -p "$DATA_HOME/wallpapers"
for pkg in "$ROOT"/wallpapers/Lumen*; do
  [ -d "$pkg" ] || continue
  name="$(basename "$pkg")"
  rm -rf "$DATA_HOME/wallpapers/$name"
  cp -R "$pkg" "$DATA_HOME/wallpapers/$name"
done

echo "==> Installing Lumen sounds"
rm -rf "$DATA_HOME/sounds/Lumen"
mkdir -p "$DATA_HOME/sounds"
cp -R "$ROOT/kde/sounds/Lumen" "$DATA_HOME/sounds/Lumen"

echo "==> Installing Lumen icons"
rm -rf "$DATA_HOME/icons/Lumen"
mkdir -p "$DATA_HOME/icons"
cp -R "$ROOT/icons/Lumen" "$DATA_HOME/icons/Lumen"
gtk-update-icon-cache -f -t "$DATA_HOME/icons/Lumen" >/dev/null 2>&1 || true

echo "==> Installing LumenCursors (Breeze base + Lumen overlay)"
rm -rf "$DATA_HOME/icons/LumenCursors"
cp -R /usr/share/icons/breeze_cursors "$DATA_HOME/icons/LumenCursors"
cp -R "$ROOT/cursors/LumenCursors/." "$DATA_HOME/icons/LumenCursors/"
# Make sure the overlay's cursor files replaced any Breeze symlinks.
for f in "$ROOT"/cursors/LumenCursors/cursors/*; do
  n="$(basename "$f")"
  rm -f "$DATA_HOME/icons/LumenCursors/cursors/$n"
  cp "$f" "$DATA_HOME/icons/LumenCursors/cursors/$n"
done

echo "==> Installing Lumen GTK theme"
mkdir -p "$THEMES_DIR"
rm -rf "$THEMES_DIR/Lumen"
cp -R "$ROOT/gtk/Lumen" "$THEMES_DIR/Lumen"

# GTK settings.ini (preserve other keys)
python3 - <<'PY'
import os
home = os.path.expanduser('~')
updates = {
    'gtk-theme-name': 'Lumen',
    'gtk-icon-theme-name': 'Lumen',
    'gtk-cursor-theme-name': 'LumenCursors',
    'gtk-font-name': 'Onest,  13',
    'gtk-sound-theme-name': 'Lumen',
    'gtk-decoration-layout': 'icon:minimize,maximize,close',
}
for version in ('3.0', '4.0'):
    path = os.path.join(home, '.config', f'gtk-{version}', 'settings.ini')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    lines = open(path).read().splitlines() if os.path.exists(path) else ['[Settings]']
    if not lines or lines[0].strip() != '[Settings]':
        lines.insert(0, '[Settings]')
    seen = set()
    out = []
    for line in lines:
        if '=' in line and not line.strip().startswith('#'):
            k = line.split('=', 1)[0].strip()
            if k in updates:
                out.append(f'{k}={updates[k]}')
                seen.add(k)
                continue
        out.append(line)
    for k, v in updates.items():
        if k not in seen:
            out.append(f'{k}={v}')
    open(path, 'w').write('\n'.join(out) + '\n')
PY

# gtkrc / gtk-2.0
cat > "$CONFIG_HOME/gtkrc" <<EOF
# created by Lumen suite
include "$THEMES_DIR/Lumen/gtk-2.0/gtkrc"
gtk-theme-name="Lumen"
EOF
cat > "$CONFIG_HOME/gtkrc-2.0" <<EOF
# created by Lumen suite
include "$THEMES_DIR/Lumen/gtk-2.0/gtkrc"
gtk-theme-name="Lumen"
gtk-icon-theme-name="Lumen"
gtk-font-name="Onest 13"
gtk-cursor-theme-name="LumenCursors"
EOF

# xsettingsd
python3 - <<'PY'
import os, re
path = os.path.expanduser('~/.config/xsettingsd/xsettingsd.conf')
updates = {
    'Net/ThemeName': 'Lumen',
    'Net/IconThemeName': 'Lumen',
    'Gtk/CursorThemeName': 'LumenCursors',
    'Net/SoundThemeName': 'Lumen',
    'Gtk/FontName': 'Onest,  13',
}
os.makedirs(os.path.dirname(path), exist_ok=True)
lines = open(path).read().splitlines() if os.path.exists(path) else []
seen = set()
out = []
for line in lines:
    m = re.match(r'^([A-Za-z0-9/]+)(\s+)', line)
    if m and m.group(1) in updates:
        out.append(f'{m.group(1)} "{updates[m.group(1)]}"')
        seen.add(m.group(1))
    else:
        out.append(line)
for k, v in updates.items():
    if k not in seen:
        out.append(f'{k} "{v}"')
open(path, 'w').write('\n'.join(out) + '\n')
PY
for pid in $(pgrep -x xsettingsd 2>/dev/null || true); do kill -HUP "$pid" 2>/dev/null || true; done

echo "==> Applying Lumen KDE settings"
# Keep the Lumen look-and-feel defaults in sync with icons/cursor/lockscreen.
LNF="$ROOT/plasma/theme/look-and-feel/org.lumen.desktop/contents/defaults"
python3 - "$LNF" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p).read()
s = re.sub(r'\[kdeglobals\]\[Icons\]\nTheme=.*', '[kdeglobals][Icons]\nTheme=Lumen', s)
s = re.sub(r'\[kcminputrc\]\[Mouse\]\ncursorTheme=.*', '[kcminputrc][Mouse]\ncursorTheme=LumenCursors', s)
if '[kscreenlockerrc]' not in s:
    s += '\n[kscreenlockerrc][Greeter]\nTheme=org.lumen.desktop\n'
open(p, 'w').write(s)
PY
INST_LNF="$DATA_HOME/plasma/look-and-feel/org.lumen.desktop/contents/defaults"
cp -a "$LNF" "$INST_LNF"

kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
plasma-apply-lookandfeel -a org.lumen.desktop >/dev/null 2>&1 || true
plasma-apply-colorscheme --accent-color "#e75b3a" LumenLight >/dev/null 2>&1 || true
kwriteconfig6 --file kdeglobals --group General --key AccentColor "231,91,58"
kwriteconfig6 --file kdeglobals --group General --key LastUsedCustomAccentColor "231,91,58"
# plasma-apply-lookandfeel can reset the desktop wallpaper; re-apply Lumen Teal.
plasma-apply-wallpaperimage "$DATA_HOME/wallpapers/Lumen/contents/images/1920x1080.jpg" >/dev/null 2>&1 || true
# Restore Onest fonts after look-and-feel application.
UI_FONT="Onest,13,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
UI_FONT_STRONG="Onest,13,-1,5,600,0,0,0,0,0,0,0,0,0,0,1"
for key in font menuFont toolBarFont smallestReadableFont; do
  kwriteconfig6 --file kdeglobals --group General --key "$key" "$UI_FONT"
done
kwriteconfig6 --file kdeglobals --group WM --key activeFont "$UI_FONT_STRONG"

# Curtain details: right-side buttons, lock-screen theme, tabbox, sound keys, Dolphin.
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft ""
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight IAX
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key TitleAlignment Center
kwriteconfig6 --file kwinrc --group TabBox --key LayoutName lumen
kwriteconfig6 --file kscreenlockerrc --group Greeter --key Theme org.lumen.desktop
mkdir -p "$CONFIG_HOME/kdedefaults"
kwriteconfig6 --file kdedefaults/kscreenlockerrc --group Greeter --key Theme org.lumen.desktop
kwriteconfig6 --file kdeglobals --group General --key SoundTheme Lumen
kwriteconfig6 --file kdeglobals --group General --key SoundThemeName Lumen
kwriteconfig6 --file dolphinrc --group General --key ShowFullPath true
kwriteconfig6 --file dolphinrc --group IconsMode --key PreviewSize 48

# Re-apply xsettingsd settings after plasma-apply-lookandfeel (kde-gtk-config may reset them).
python3 - <<'PYX'
import os, re
path = os.path.expanduser('~/.config/xsettingsd/xsettingsd.conf')
updates = {'Net/ThemeName': 'Lumen', 'Net/IconThemeName': 'Lumen', 'Gtk/CursorThemeName': 'LumenCursors', 'Net/SoundThemeName': 'Lumen', 'Gtk/FontName': 'Onest,  13'}
lines = open(path).read().splitlines() if os.path.exists(path) else []
seen, out = set(), []
for line in lines:
    m = re.match(r'^([A-Za-z0-9/]+)(\s+)', line)
    if m and m.group(1) in updates:
        out.append(f'{m.group(1)} "{updates[m.group(1)]}"'); seen.add(m.group(1))
    else:
        out.append(line)
for k, v in updates.items():
    if k not in seen: out.append(f'{k} "{v}"')
open(path, 'w').write('\n'.join(out) + '\n')
PYX
for pid in $(pgrep -x xsettingsd 2>/dev/null || true); do kill -HUP "$pid" 2>/dev/null || true; done

# Ensure lock screen files + look-and-feel assets are installed.
if [ -d "$ROOT/kde/lockscreen/files" ]; then
  mkdir -p "$DATA_HOME/plasma/look-and-feel/org.lumen.desktop/contents"
  rm -rf "$DATA_HOME/plasma/look-and-feel/org.lumen.desktop/contents/lockscreen"
  cp -R "$ROOT/kde/lockscreen/files" "$DATA_HOME/plasma/look-and-feel/org.lumen.desktop/contents/lockscreen"
fi

qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true

# Make sure the panel is still running (refreshCurrentShell is intentionally avoided).
if command -v systemctl >/dev/null 2>&1 && ! systemctl --user is-active --quiet plasma-plasmashell.service 2>/dev/null; then
  systemctl --user start plasma-plasmashell.service >/dev/null 2>&1 || true
fi

echo "==> Done. Backup: $BACKUP"
