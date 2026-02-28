#!/bin/sh
# Lumen GRUB theme installer (run as root via pkexec).
# Backs up /etc/default/grub and /boot/grub/grub.cfg, installs the theme and regenerates grub.cfg.
set -eu
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
THEME_SRC="$ROOT/grub/theme"
THEME_DST="/usr/share/grub/themes/lumen"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="/var/backups/lumen-suite/grub-$STAMP"

if [ ! -f "$THEME_SRC/theme.txt" ] || [ ! -f "$THEME_SRC/background.jpg" ]; then
  echo "Missing GRUB theme assets; run node scripts/make-grub-assets.mjs" >&2
  exit 1
fi
for asset in noto-16.pf2 noto-20.pf2 noto-bold-20.pf2 \
  item_w.png item_c.png item_e.png select_w.png select_c.png select_e.png \
  scrollbar_frame_nw.png scrollbar_frame_n.png scrollbar_frame_ne.png \
  scrollbar_frame_w.png scrollbar_frame_c.png scrollbar_frame_e.png \
  scrollbar_frame_sw.png scrollbar_frame_s.png scrollbar_frame_se.png \
  scrollbar_thumb_nw.png scrollbar_thumb_w.png scrollbar_thumb_c.png \
  icons/endeavouros.png icons/windows.png; do
  if [ ! -f "$THEME_SRC/$asset" ]; then
    echo "Missing GRUB theme asset: $asset (run node scripts/make-grub-assets.mjs)" >&2
    exit 1
  fi
done

mkdir -p "$BACKUP_DIR"
cp -a /etc/default/grub "$BACKUP_DIR/grub.default"
cp -a /boot/grub/grub.cfg "$BACKUP_DIR/grub.cfg"
echo "$BACKUP_DIR" > /var/backups/lumen-suite/grub-last-backup

rm -rf "$THEME_DST"
install -d -m 755 "$THEME_DST"
cp -R "$THEME_SRC/." "$THEME_DST/"
find "$THEME_DST" -type d -exec chmod 755 {} +
find "$THEME_DST" -type f -exec chmod 644 {} +

python3 - "$THEME_DST/theme.txt" <<'PY'
import re, sys
path = '/etc/default/grub'
theme = sys.argv[1]
s = open(path).read()
if re.search(r'^GRUB_THEME=.*$', s, re.M):
    s = re.sub(r'^GRUB_THEME=.*$', f'GRUB_THEME="{theme}"', s, flags=re.M)
else:
    s += f'GRUB_THEME="{theme}"\n'
open(path, 'w').write(s)
PY

if ! grub-mkconfig -o /boot/grub/grub.cfg.new >"$BACKUP_DIR/grub-mkconfig.log" 2>&1; then
  echo "grub-mkconfig failed; restoring backups" >&2
  cat "$BACKUP_DIR/grub-mkconfig.log" >&2
  cp -a "$BACKUP_DIR/grub.default" /etc/default/grub
  rm -f /boot/grub/grub.cfg.new
  exit 1
fi
mv /boot/grub/grub.cfg.new /boot/grub/grub.cfg
chmod 644 /boot/grub/grub.cfg

if ! grep -q "themes/lumen/theme.txt" /boot/grub/grub.cfg; then
  echo "Generated grub.cfg does not reference Lumen theme; restoring backups" >&2
  cp -a "$BACKUP_DIR/grub.default" /etc/default/grub
  cp -a "$BACKUP_DIR/grub.cfg" /boot/grub/grub.cfg
  exit 1
fi
echo "Lumen GRUB theme installed: $THEME_DST"
echo "grub.cfg regenerated; backup: $BACKUP_DIR"
grep -n 'themes/lumen/theme.txt' /boot/grub/grub.cfg | head -3
