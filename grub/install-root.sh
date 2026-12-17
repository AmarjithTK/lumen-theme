#!/bin/sh
# Lumen GRUB installer (run as root via pkexec).
# Backs up /etc/default/grub, /boot/grub/grub.cfg and /etc/grub.d, installs the
# theme, cleans duplicate Grub-Customizer proxy scripts so the menu stays
# minimal, suppresses the terminal loading echo lines, installs the seamless
# loading backdrop, and regenerates /boot/grub/grub.cfg.
set -eu
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
THEME_SRC="$ROOT/grub/theme"
THEME_DST="/usr/share/grub/themes/lumen"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="/var/backups/lumen-suite/grub-$STAMP"

if [ ! -f "$THEME_SRC/theme.txt" ] || [ ! -f "$THEME_SRC/background.jpg" ] || [ ! -f "$THEME_SRC/loading.jpg" ]; then
  echo "Missing GRUB theme assets; run node scripts/make-grub-assets.mjs" >&2
  exit 1
fi
for asset in loading.jpg dejavu-16.pf2 dejavu-20.pf2 dejavu-bold-20.pf2 terminus-16.pf2 \
  item_w.png item_c.png item_e.png select_w.png select_c.png select_e.png \
  terminal_nw.png terminal_n.png terminal_ne.png \
  terminal_w.png terminal_c.png terminal_e.png \
  terminal_sw.png terminal_s.png terminal_se.png \
  icons/endeavouros.png icons/windows.png; do
  if [ ! -f "$THEME_SRC/$asset" ]; then
    echo "Missing GRUB theme asset: $asset (run node scripts/make-grub-assets.mjs)" >&2
    exit 1
  fi
done

mkdir -p "$BACKUP_DIR"
cp -a /etc/default/grub "$BACKUP_DIR/grub.default"
cp -a /boot/grub/grub.cfg "$BACKUP_DIR/grub.cfg"
cp -a /etc/grub.d "$BACKUP_DIR/grub.d"
if [ -d "$THEME_DST" ]; then cp -a "$THEME_DST" "$BACKUP_DIR/theme-lumen"; fi
echo "$BACKUP_DIR" > /var/backups/lumen-suite/grub-last-backup

rollback() {
  cp -a "$BACKUP_DIR/grub.default" /etc/default/grub
  cp -a "$BACKUP_DIR/grub.cfg" /boot/grub/grub.cfg
  rm -rf /etc/grub.d
  cp -a "$BACKUP_DIR/grub.d" /etc/grub.d
  rm -f /boot/grub/grub.cfg.new
  rm -rf "$THEME_DST"
  if [ -d "$BACKUP_DIR/theme-lumen" ]; then cp -a "$BACKUP_DIR/theme-lumen" "$THEME_DST"; fi
}

rm -rf "$THEME_DST"
install -d -m 755 "$THEME_DST"
cp -R "$THEME_SRC/." "$THEME_DST/"
find "$THEME_DST" -type d -exec chmod 755 {} +
find "$THEME_DST" -type f -exec chmod 644 {} +

# Minimal GRUB menu: keep only the standard Arch scripts plus 40_custom, remove
# duplicate Grub-Customizer proxies, EFI BootNext expansion and stale custom
# scripts. Everything removed remains in $BACKUP_DIR/grub.d.
mkdir -p "$BACKUP_DIR/grub.d-removed"
for f in /etc/grub.d/*; do
  [ -e "$f" ] || continue
  base="$(basename "$f")"
  case "$base" in
    00_header|10_linux|20_linux_xen|25_bli|30_uefi-firmware|30_os-prober|40_custom|41_custom|README|.script_sources.txt|backup|bin|proxifiedScripts)
      continue ;;
  esac
  mv "$f" "$BACKUP_DIR/grub.d-removed/"
done

# Keep a single Windows Boot Manager entry in 40_custom.
if ! grep -q 'Windows Boot Manager (on /dev/nvme0n1p1)' /etc/grub.d/40_custom; then
  cat >> /etc/grub.d/40_custom <<'EOF'

menuentry 'Windows Boot Manager (on /dev/nvme0n1p1)' --class windows --class os $menuentry_id_option 'osprober-efi-F4E3-40B1' {
	insmod part_gpt
	insmod fat
	search --no-floppy --fs-uuid --set=root F4E3-40B1
	chainloader /efi/Microsoft/Boot/bootmgfw.efi
}
EOF
fi

python3 - "$THEME_DST/theme.txt" <<'PY'
import re, sys
path = '/etc/default/grub'
theme = sys.argv[1]
s = open(path).read()
if re.search(r'^GRUB_THEME=.*$', s, re.M):
    s = re.sub(r'^GRUB_THEME=.*$', f'GRUB_THEME="{theme}"', s, flags=re.M)
else:
    s += f'GRUB_THEME="{theme}"\n'
if re.search(r'^GRUB_DEFAULT=.*$', s, re.M):
    s = re.sub(r'^GRUB_DEFAULT=.*$', 'GRUB_DEFAULT="0"', s, flags=re.M)
else:
    s += 'GRUB_DEFAULT="0"\n'
if re.search(r'^GRUB_TIMEOUT=.*$', s, re.M):
    s = re.sub(r'^GRUB_TIMEOUT=.*$', 'GRUB_TIMEOUT="5"', s, flags=re.M)
else:
    s += 'GRUB_TIMEOUT="5"\n'
open(path, 'w').write(s)
PY

# Suppress GRUB's "Loading Linux ..." terminal echoes and give gfxterm the
# Lumen loading backdrop so the GRUB -> kernel -> Plymouth handoff is seamless.
python3 "$ROOT/scripts/patch-grub-config.py"

if ! grub-mkconfig -o /boot/grub/grub.cfg.new >"$BACKUP_DIR/grub-mkconfig.log" 2>&1; then
  echo "grub-mkconfig failed; restoring backups" >&2
  cat "$BACKUP_DIR/grub-mkconfig.log" >&2
  rollback
  exit 1
fi
mv /boot/grub/grub.cfg.new /boot/grub/grub.cfg
chmod 644 /boot/grub/grub.cfg

if ! grep -q "themes/lumen/theme.txt" /boot/grub/grub.cfg; then
  echo "Generated grub.cfg does not reference Lumen theme; restoring backups" >&2
  rollback
  exit 1
fi
if ! grep -q 'background_image .*loading.jpg' /boot/grub/grub.cfg; then
  echo "Generated grub.cfg does not configure the Lumen loading backdrop; restoring backups" >&2
  rollback
  exit 1
fi
if grep -qE "^[[:space:]]*echo[[:space:]]+'Loading (Linux|initial ramdisk)" /boot/grub/grub.cfg; then
  echo "Generated grub.cfg still contains terminal loading echoes; restoring backups" >&2
  rollback
  exit 1
fi
if ! grep -qE '^[[:space:]]*set timeout=5$' /boot/grub/grub.cfg; then
  echo "Generated grub.cfg timeout is not 5 seconds; restoring backups" >&2
  rollback
  exit 1
fi
if grep -q 'EFI BootNext' /boot/grub/grub.cfg; then
  echo "Minimal menu check failed: EFI BootNext entries still present" >&2
  rollback
  exit 1
fi
if [ "$(grep -c '^submenu .Advanced options for EndeavourOS Linux' /boot/grub/grub.cfg)" -ne 1 ]; then
  echo "Minimal menu check failed: expected exactly one Advanced options submenu" >&2
  rollback
  exit 1
fi
top_count="$(grep -cE '^(menuentry|submenu) ' /boot/grub/grub.cfg)"
if [ "$top_count" -gt 4 ]; then
  echo "Minimal menu check failed: $top_count top-level entries" >&2
  rollback
  exit 1
fi

echo "Lumen GRUB theme installed: $THEME_DST"
echo "Minimal GRUB menu generated ($top_count top-level entries)."
echo "grub.cfg regenerated; backup: $BACKUP_DIR"
grep -nE '^(menuentry|submenu) ' /boot/grub/grub.cfg
