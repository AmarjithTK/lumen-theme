#!/bin/sh
# Lumen Plymouth installer (run as root via pkexec).
# Backs up configs + main initramfs images, installs theme, sets the silent
# graphical boot cmdline, rebuilds initramfs with dracut, and regenerates
# grub.cfg (including the seamless loading stage).
set -eu
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
SRC="$ROOT/plymouth/theme"
STATIC_SRC="$ROOT/plymouth/static"
DST="/usr/share/plymouth/themes/lumen"
STATIC_DST="/usr/share/plymouth/themes/lumen-static"
DEFAULTS="/usr/share/plymouth/plymouthd.defaults"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="/var/backups/lumen-suite/plymouth-$STAMP"

if [ ! -f "$SRC/lumen.plymouth" ] || [ ! -f "$SRC/background.png" ] || [ ! -f "$SRC/throbber-0.png" ] || [ ! -f "$SRC/lock.png" ] || [ ! -f "$STATIC_SRC/lumen-static.plymouth" ] || [ ! -f "$STATIC_SRC/background.png" ] || [ ! -f "$STATIC_SRC/backdrop.png" ] || [ ! -f "$STATIC_SRC/lock.png" ]; then
  echo "Missing Plymouth theme assets; run node scripts/make-plymouth-assets.mjs" >&2
  exit 1
fi

mkdir -p "$BACKUP" /var/backups/lumen-suite
cp -a /etc/default/grub "$BACKUP/grub.default"
cp -a /etc/plymouth/plymouthd.conf "$BACKUP/plymouthd.conf"
cp -a "$DEFAULTS" "$BACKUP/plymouthd.defaults"
cp -a /boot/grub/grub.cfg "$BACKUP/grub.cfg"
for img in /boot/initramfs-linux.img /boot/initramfs-linux-lts.img; do
  [ -f "$img" ] && cp -a "$img" "$BACKUP/$(basename "$img")"
done
[ -f /etc/dracut.conf.d/99-lumen-plymouth.conf ] && cp -a /etc/dracut.conf.d/99-lumen-plymouth.conf "$BACKUP/99-lumen-plymouth.conf" || true
if [ -d "$DST" ]; then cp -a "$DST" "$BACKUP/theme-lumen"; fi
if [ -d "$STATIC_DST" ]; then cp -a "$STATIC_DST" "$BACKUP/theme-lumen-static"; fi
echo "$BACKUP" > /var/backups/lumen-suite/plymouth-last-backup

rollback() {
  echo "Rolling back Plymouth/initramfs changes..." >&2
  cp -a "$BACKUP/grub.default" /etc/default/grub
  cp -a "$BACKUP/plymouthd.conf" /etc/plymouth/plymouthd.conf
  cp -a "$BACKUP/plymouthd.defaults" "$DEFAULTS"
  cp -a "$BACKUP/grub.cfg" /boot/grub/grub.cfg
  for img in /boot/initramfs-linux.img /boot/initramfs-linux-lts.img; do
    [ -f "$BACKUP/$(basename "$img")" ] && cp -a "$BACKUP/$(basename "$img")" "$img"
  done
  if [ -f "$BACKUP/99-lumen-plymouth.conf" ]; then
    cp -a "$BACKUP/99-lumen-plymouth.conf" /etc/dracut.conf.d/99-lumen-plymouth.conf
  else
    rm -f /etc/dracut.conf.d/99-lumen-plymouth.conf
  fi
  rm -rf "$DST" "$STATIC_DST"
  if [ -d "$BACKUP/theme-lumen" ]; then cp -a "$BACKUP/theme-lumen" "$DST"; fi
  if [ -d "$BACKUP/theme-lumen-static" ]; then cp -a "$BACKUP/theme-lumen-static" "$STATIC_DST"; fi
}

rm -rf "$DST" "$STATIC_DST"
install -d -m 755 "$DST" "$STATIC_DST"
cp -R "$SRC/." "$DST/"
cp -R "$STATIC_SRC/." "$STATIC_DST/"
find "$DST" "$STATIC_DST" -type d -exec chmod 755 {} +
find "$DST" "$STATIC_DST" -type f -exec chmod 644 {} +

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

# grub default cmdline: silent graphical boot. Remove temporary plymouth debug
# tracing and silence kernel/systemd/udev console output so no text can leak
# before Plymouth or during the LightDM handoff.
path = '/etc/default/grub'
s = open(path).read()
m = re.search(r'^GRUB_CMDLINE_LINUX_DEFAULT="([^"]*)"', s, re.M)
if not m:
    raise SystemExit('GRUB_CMDLINE_LINUX_DEFAULT not found')
tokens = [t for t in m.group(1).split() if not t.startswith('plymouth.debug')]
tokens = [t for t in tokens if not t.startswith('loglevel=')]
for tok in ('quiet', 'splash', 'loglevel=0', 'vt.global_cursor_default=0',
            'systemd.show_status=false', 'rd.systemd.show_status=false',
            'udev.log_level=3', 'rd.udev.log_level=3'):
    if tok not in tokens:
        tokens.append(tok)
s = s[:m.start()] + 'GRUB_CMDLINE_LINUX_DEFAULT="' + ' '.join(tokens) + '"' + s[m.end():]
open(path, 'w').write(s)

# Distribution fallback: if the primary lumen theme fails to load, Plymouth
# tries the distribution-default theme before falling back to text/bgrt.
# Point that at our static Lumen image theme.
path = '/usr/share/plymouth/plymouthd.defaults'
s = open(path).read()
if re.search(r'^Theme=.*$', s, re.M):
    s = re.sub(r'^Theme=.*$', 'Theme=lumen-static', s, flags=re.M)
else:
    s += 'Theme=lumen-static\n'
open(path, 'w').write(s)
PY
if ! grep -q '^Theme=lumen-static$' "$DEFAULTS"; then
  echo "Failed to configure plymouthd.defaults fallback theme" >&2
  rollback
  exit 1
fi

# Verify the live per-mode captions and boot backdrop are installed.
for theme_file in "$DST/lumen.plymouth" "$STATIC_DST/lumen-static.plymouth"; do
  if ! grep -q '^TitleFont=Noto Sans 24px$' "$theme_file" || \
     ! grep -q '^Title=Starting up$' "$theme_file" || \
     ! grep -q '^Title=Restarting$' "$theme_file" || \
     ! grep -q '^Title=Shutting down$' "$theme_file"; then
    echo "Plymouth theme verification failed: live mode captions missing from $theme_file" >&2
    rollback
    exit 1
  fi
done
if [ ! -r "$STATIC_DST/backdrop.png" ]; then
  echo "Plymouth theme verification failed: static boot backdrop missing" >&2
  rollback
  exit 1
fi

# Early KMS: force amdgpu to load in the initramfs via dracut's
# rd.driver.pre=amdgpu before udev/plymouth start, so Plymouth never renders on
# the temporary simpledrm device only to be blanked when amdgpu takes over.
# install_items also puts the static fallback theme into the initramfs so the
# native fallback chain can load it if the primary theme ever fails.
cat > /etc/dracut.conf.d/99-lumen-plymouth.conf <<'EOF'
add_dracutmodules+=" plymouth "
force_drivers+=" amdgpu "
install_items+=" /usr/share/plymouth/themes/lumen-static/lumen-static.plymouth /usr/share/plymouth/themes/lumen-static/background.png /usr/share/plymouth/themes/lumen-static/lock.png /usr/share/plymouth/themes/lumen-static/entry.png /usr/share/plymouth/themes/lumen-static/bullet.png "
EOF

# Regenerate grub.cfg (keeps Lumen GRUB theme, loading backdrop + new cmdline).
python3 "$ROOT/scripts/patch-grub-config.py" >/dev/null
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
if grep -q 'plymouth.debug' /boot/grub/grub.cfg; then
  echo "grub.cfg verification failed: temporary plymouth.debug is still present" >&2
  rollback
  exit 1
fi
if ! grep -q 'loglevel=0' /boot/grub/grub.cfg || ! grep -q 'vt.global_cursor_default=0' /boot/grub/grub.cfg; then
  echo "grub.cfg verification failed: silent boot cmdline is incomplete" >&2
  rollback
  exit 1
fi
if ! grep -q 'background_image .*loading.jpg' /boot/grub/grub.cfg; then
  echo "grub.cfg verification failed: loading backdrop missing" >&2
  rollback
  exit 1
fi
if grep -qE "^[[:space:]]*echo[[:space:]]+'Loading (Linux|initial ramdisk)" /boot/grub/grub.cfg; then
  echo "grub.cfg verification failed: terminal loading echo lines present" >&2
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
    'usr/share/plymouth/themes/lumen/background.png' \
    'usr/share/plymouth/themes/lumen/throbber-0.png' \
    'usr/share/plymouth/themes/lumen/throbber-35.png' \
    'usr/share/plymouth/themes/lumen-static/lumen-static.plymouth' \
    'usr/share/plymouth/themes/lumen-static/background.png' \
    'usr/lib/plymouth/two-step.so' \
    'usr/lib/plymouth/label-freetype.so' \
    'usr/share/fonts/Plymouth.ttf' \
    'drivers/gpu/drm/amd/amdgpu/amdgpu.ko' \
    'etc/cmdline.d/20-force_drivers.conf' \
    'etc/plymouth/plymouthd.conf' \
    'usr/share/plymouth/plymouthd.defaults'; do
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
