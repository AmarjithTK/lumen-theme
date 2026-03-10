#!/bin/sh
# Consolidated Lumen boot theme apply (run once via pkexec / as root).
# Snapshots the full pre-change boot state, runs the GRUB and Plymouth
# installers, and restores the snapshot if any step fails.
set -eu
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
SNAP="/var/backups/lumen-suite/boot-$STAMP"

if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root (single pkexec approval): pkexec /bin/sh $0" >&2
  exit 1
fi

mkdir -p "$SNAP/dracut.conf.d"
cp -a /etc/default/grub "$SNAP/grub.default"
cp -a /boot/grub/grub.cfg "$SNAP/grub.cfg"
cp -a /etc/plymouth/plymouthd.conf "$SNAP/plymouthd.conf"
cp -a /etc/dracut.conf.d/. "$SNAP/dracut.conf.d/"
for img in /boot/initramfs-linux.img /boot/initramfs-linux-lts.img; do
  [ -f "$img" ] && cp -a "$img" "$SNAP/$(basename "$img")"
done
echo "$SNAP" > /var/backups/lumen-suite/boot-last-backup

restore_snapshot() {
  echo "Apply failed — restoring pre-change boot snapshot from $SNAP ..." >&2
  cp -a "$SNAP/grub.default" /etc/default/grub
  cp -a "$SNAP/grub.cfg" /boot/grub/grub.cfg
  cp -a "$SNAP/plymouthd.conf" /etc/plymouth/plymouthd.conf
  rm -rf /etc/dracut.conf.d
  install -d -m 755 /etc/dracut.conf.d
  cp -a "$SNAP/dracut.conf.d/." /etc/dracut.conf.d/
  for img in /boot/initramfs-linux.img /boot/initramfs-linux-lts.img; do
    [ -f "$SNAP/$(basename "$img")" ] && cp -a "$SNAP/$(basename "$img")" "$img"
  done
  rm -rf /usr/share/grub/themes/lumen /usr/share/plymouth/themes/lumen
  echo "Restored pre-change GRUB/Plymouth state." >&2
}

echo "== [1/2] Installing Lumen GRUB theme =="
if ! sh "$ROOT/grub/install-root.sh"; then
  restore_snapshot
  exit 1
fi

echo "== [2/2] Installing Lumen Plymouth theme + rebuilding initramfs =="
if ! sh "$ROOT/plymouth/install-root.sh"; then
  restore_snapshot
  exit 1
fi

echo "== Verifying final boot files =="
grep -q 'set theme=.*themes/lumen/theme.txt' /boot/grub/grub.cfg
grep -q 'splash' /boot/grub/grub.cfg
grep -q '^Theme=lumen$' /etc/plymouth/plymouthd.conf
grep -q 'plymouth' /etc/dracut.conf.d/99-lumen-plymouth.conf
echo "Lumen GRUB + Plymouth applied successfully."
echo "Pre-change snapshot: $SNAP"
echo "TTY recovery: boot with 'e' in GRUB or use the shell to restore:"
echo "  cp -a $SNAP/grub.default /etc/default/grub"
echo "  cp -a $SNAP/grub.cfg /boot/grub/grub.cfg"
echo "  cp -a $SNAP/plymouthd.conf /etc/plymouth/plymouthd.conf"
echo "  cp -a $SNAP/initramfs-*.img /boot/ 2>/dev/null || true"
