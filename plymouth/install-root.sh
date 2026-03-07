#!/bin/sh
# Lumen Plymouth installer (run as root via pkexec).
# Backs up configs + main initramfs images, installs theme, sets splash cmdline,
# rebuilds linux + linux-lts initramfs with dracut, and regenerates grub.cfg.
set -eu
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
SRC="$ROOT/plymouth/theme"
DST="/usr/share/plymouth/themes/lumen"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="/var/backups/lumen-suite/plymouth-$STAMP"

if [ ! -f "$SRC/lumen.plymouth" ] || [ ! -f "$SRC/lumen.script" ] || [ ! -f "$SRC/background.png" ] || [ ! -f "$SRC/loader-boot.png" ] || [ ! -f "$SRC/dots-00.png" ]; then
  echo "Missing Plymouth theme assets; run node scripts/make-plymouth-assets.mjs" >&2
  exit 1
fi

mkdir -p "$BACKUP" /var/backups/lumen-suite
cp -a /etc/default/grub "$BACKUP/grub.default"
cp -a /etc/plymouth/plymouthd.conf "$BACKUP/plymouthd.conf"
cp -a /boot/grub/grub.cfg "$BACKUP/grub.cfg"
for img in /boot/initramfs-linux.img /boot/initramfs-linux-lts.img; do
  [ -f "$img" ] && cp -a "$img" "$BACKUP/$(basename "$img")"
done
[ -f /etc/dracut.conf.d/99-lumen-plymouth.conf ] && cp -a /etc/dracut.conf.d/99-lumen-plymouth.conf "$BACKUP/99-lumen-plymouth.conf" || true
echo "$BACKUP" > /var/backups/lumen-suite/plymouth-last-backup

rollback() {
  echo "Rolling back Plymouth/initramfs changes..." >&2
  cp -a "$BACKUP/grub.default" /etc/default/grub
  cp -a "$BACKUP/plymouthd.conf" /etc/plymouth/plymouthd.conf
  cp -a "$BACKUP/grub.cfg" /boot/grub/grub.cfg
  for img in /boot/initramfs-linux.img /boot/initramfs-linux-lts.img; do
    [ -f "$BACKUP/$(basename "$img")" ] && cp -a "$BACKUP/$(basename "$img")" "$img"
  done
  if [ -f "$BACKUP/99-lumen-plymouth.conf" ]; then
    cp -a "$BACKUP/99-lumen-plymouth.conf" /etc/dracut.conf.d/99-lumen-plymouth.conf
  else
    rm -f /etc/dracut.conf.d/99-lumen-plymouth.conf
  fi
  rm -rf "$DST"
}

rm -rf "$DST"
install -d -m 755 "$DST"
cp -R "$SRC/." "$DST/"
find "$DST" -type d -exec chmod 755 {} +
find "$DST" -type f -exec chmod 644 {} +

python3 - <<'PY'
import re
# plymouthd.conf
path = '/etc/plymouth/plymouthd.conf'
s = open(path).read() if __import__('os').path.exists(path) else '[Daemon]\n'
if re.search(r'^Theme=.*$', s, re.M):
    s = re.sub(r'^Theme=.*$', 'Theme=lumen', s, flags=re.M)
elif '[Daemon]' in s:
    s = s.replace('[Daemon]', '[Daemon]\nTheme=lumen', 1)
else:
    s = '[Daemon]\nTheme=lumen\n' + s
open(path, 'w').write(s)

# grub default cmdline: append quiet + splash
path = '/etc/default/grub'
s = open(path).read()
m = re.search(r'^GRUB_CMDLINE_LINUX_DEFAULT="([^"]*)"', s, re.M)
if not m:
    raise SystemExit('GRUB_CMDLINE_LINUX_DEFAULT not found')
tokens = m.group(1).split()
for tok in ('quiet', 'splash'):
    if tok not in tokens:
        tokens.append(tok)
s = s[:m.start()] + 'GRUB_CMDLINE_LINUX_DEFAULT="' + ' '.join(tokens) + '"' + s[m.end():]
open(path, 'w').write(s)
PY

printf 'add_dracutmodules+=" plymouth "\n' > /etc/dracut.conf.d/99-lumen-plymouth.conf

# Regenerate grub.cfg (keeps Lumen GRUB theme + new cmdline).
if ! grub-mkconfig -o /boot/grub/grub.cfg.new >"$BACKUP/grub-mkconfig.log" 2>&1; then
  echo "grub-mkconfig failed" >&2
  cat "$BACKUP/grub-mkconfig.log" >&2
  rm -f /boot/grub/grub.cfg.new
  rollback
  exit 1
fi
mv /boot/grub/grub.cfg.new /boot/grub/grub.cfg
chmod 644 /boot/grub/grub.cfg
if ! grep -q 'splash' /boot/grub/grub.cfg || ! grep -q 'themes/lumen/theme.txt' /boot/grub/grub.cfg; then
  echo "grub.cfg verification failed" >&2
  rollback
  exit 1
fi

# Rebuild initramfs for each installed kernel package that has a main image.
for moddir in /usr/lib/modules/*; do
  [ -d "$moddir" ] || continue
  kver="$(basename "$moddir")"
  pkgbase="$(cat "$moddir/pkgbase" 2>/dev/null || echo '')"
  img="/boot/initramfs-$pkgbase.img"
  [ -n "$pkgbase" ] && [ -f "$img" ] || continue
  echo "Rebuilding $img ($kver)..."
  if ! dracut -f "$img" "$kver" >"$BACKUP/dracut-$pkgbase.log" 2>&1; then
    echo "dracut failed for $kver" >&2
    tail -40 "$BACKUP/dracut-$pkgbase.log" >&2
    rollback
    exit 1
  fi
  if ! lsinitrd "$img" 2>/dev/null >"$BACKUP/lsinitrd-$(basename "$img").txt"; then
    echo "initramfs verification failed (cannot list $img)" >&2
    rollback
    exit 1
  fi
  for needle in \
    'usr/share/plymouth/themes/lumen/lumen.plymouth' \
    'usr/share/plymouth/themes/lumen/lumen.script' \
    'usr/share/plymouth/themes/lumen/background.png' \
    'usr/share/plymouth/themes/lumen/loader-boot.png' \
    'usr/share/plymouth/themes/lumen/loader-shutdown.png' \
    'usr/share/plymouth/themes/lumen/loader-reboot.png' \
    'usr/share/plymouth/themes/lumen/dots-00.png' \
    'usr/share/plymouth/themes/lumen/dots-35.png' \
    'usr/lib/plymouth/script.so' \
    'etc/plymouth/plymouthd.conf'; do
    if ! grep -q "$needle" "$BACKUP/lsinitrd-$(basename "$img").txt"; then
      echo "initramfs verification failed ($needle missing in $img)" >&2
      rollback
      exit 1
    fi
  done
done

echo "Lumen Plymouth theme installed: $DST"
echo "plymouthd.conf: $(grep -n '^Theme=' /etc/plymouth/plymouthd.conf)"
echo "kernel cmdline default: $(grep -n '^GRUB_CMDLINE_LINUX_DEFAULT=' /etc/default/grub)"
echo "backup: $BACKUP"
