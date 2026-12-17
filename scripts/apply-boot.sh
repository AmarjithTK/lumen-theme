#!/bin/sh
# Consolidated Lumen boot/login polish apply (run once via pkexec / as root).
# Snapshots the full pre-change boot + login state, runs the GRUB, Plymouth and
# LightDM/greeter installers, and restores the snapshot if any step fails.
set -eu
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
SNAP="/var/backups/lumen-suite/boot-$STAMP"

if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root (single pkexec approval): pkexec /bin/sh $0" >&2
  exit 1
fi

for tool in grub-mkconfig dracut lsinitrd lightdm feh gcc nm python3; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Missing required tool for boot/login install: $tool" >&2
    exit 1
  fi
done

mkdir -p "$SNAP/dracut.conf.d" "$SNAP/login"
cp -a /etc/default/grub "$SNAP/grub.default"
cp -a /boot/grub/grub.cfg "$SNAP/grub.cfg"
cp -a /etc/grub.d "$SNAP/grub.d"
cp -a /etc/plymouth/plymouthd.conf "$SNAP/plymouthd.conf"
cp -a /usr/share/plymouth/plymouthd.defaults "$SNAP/plymouthd.defaults"
cp -a /etc/dracut.conf.d/. "$SNAP/dracut.conf.d/"
for img in /boot/initramfs-linux.img /boot/initramfs-linux-lts.img; do
  [ -f "$img" ] && cp -a "$img" "$SNAP/$(basename "$img")"
done

# Login/display-manager state snapshot (specific files so unrelated drop-ins
# are never touched).
if [ -f /etc/lightdm/lightdm.conf.d/20-lumen.conf ]; then cp -a /etc/lightdm/lightdm.conf.d/20-lumen.conf "$SNAP/login/20-lumen.conf"; else : > "$SNAP/login/20-lumen.conf.absent"; fi
if [ -f /usr/local/bin/lumen-xroot-backdrop ]; then cp -a /usr/local/bin/lumen-xroot-backdrop "$SNAP/login/lumen-xroot-backdrop"; else : > "$SNAP/login/lumen-xroot-backdrop.absent"; fi
if [ -f /etc/systemd/system/plymouth-quit.service.d/lumen-handoff.conf ]; then cp -a /etc/systemd/system/plymouth-quit.service.d/lumen-handoff.conf "$SNAP/login/lumen-handoff.conf"; else : > "$SNAP/login/lumen-handoff.conf.absent"; fi
if [ -f /etc/systemd/system/session-.scope.d/10-lumen-stop-timeout.conf ]; then cp -a /etc/systemd/system/session-.scope.d/10-lumen-stop-timeout.conf "$SNAP/login/10-lumen-stop-timeout.conf"; else : > "$SNAP/login/10-lumen-stop-timeout.conf.absent"; fi
if [ -f /usr/local/bin/lumen-greeter-wrapper ]; then cp -a /usr/local/bin/lumen-greeter-wrapper "$SNAP/login/lumen-greeter-wrapper"; else : > "$SNAP/login/lumen-greeter-wrapper.absent"; fi
if [ -f /usr/local/lib/lumen-greeter-transparent.so ]; then cp -a /usr/local/lib/lumen-greeter-transparent.so "$SNAP/login/lumen-greeter-transparent.so"; else : > "$SNAP/login/lumen-greeter-transparent.so.absent"; fi
if [ -e /var/lib/lightdm/.config/gtk-3.0/gtk.css ]; then cp -a /var/lib/lightdm/.config/gtk-3.0/gtk.css "$SNAP/login/gtk.css"; else : > "$SNAP/login/gtk.css.absent"; fi
if [ -d /var/lib/lightdm/.config/gtk-3.0 ]; then : > "$SNAP/login/gtk-3.0.dir.existed"; else : > "$SNAP/login/gtk-3.0.dir.absent"; fi
if [ -d /var/lib/lightdm/.config ]; then : > "$SNAP/login/lightdm-config.dir.existed"; else : > "$SNAP/login/lightdm-config.dir.absent"; fi
mkdir -p "$SNAP/themes"
if [ -d /usr/share/grub/themes/lumen ]; then cp -a /usr/share/grub/themes/lumen "$SNAP/themes/grub-lumen"; else : > "$SNAP/themes/grub-lumen.absent"; fi
if [ -d /usr/share/plymouth/themes/lumen ]; then cp -a /usr/share/plymouth/themes/lumen "$SNAP/themes/plymouth-lumen"; else : > "$SNAP/themes/plymouth-lumen.absent"; fi
if [ -d /usr/share/plymouth/themes/lumen-static ]; then cp -a /usr/share/plymouth/themes/lumen-static "$SNAP/themes/plymouth-lumen-static"; else : > "$SNAP/themes/plymouth-lumen-static.absent"; fi
echo "$SNAP" > /var/backups/lumen-suite/boot-last-backup

restore_snapshot() {
  echo "Apply failed — restoring pre-change boot/login snapshot from $SNAP ..." >&2
  cp -a "$SNAP/grub.default" /etc/default/grub
  cp -a "$SNAP/grub.cfg" /boot/grub/grub.cfg
  rm -rf /etc/grub.d
  cp -a "$SNAP/grub.d" /etc/grub.d
  cp -a "$SNAP/plymouthd.conf" /etc/plymouth/plymouthd.conf
  cp -a "$SNAP/plymouthd.defaults" /usr/share/plymouth/plymouthd.defaults
  rm -rf /etc/dracut.conf.d
  install -d -m 755 /etc/dracut.conf.d
  cp -a "$SNAP/dracut.conf.d/." /etc/dracut.conf.d/
  for img in /boot/initramfs-linux.img /boot/initramfs-linux-lts.img; do
    [ -f "$SNAP/$(basename "$img")" ] && cp -a "$SNAP/$(basename "$img")" "$img"
  done
  rm -rf /usr/share/grub/themes/lumen /usr/share/plymouth/themes/lumen /usr/share/plymouth/themes/lumen-static
  if [ -d "$SNAP/themes/grub-lumen" ]; then cp -a "$SNAP/themes/grub-lumen" /usr/share/grub/themes/lumen; fi
  if [ -d "$SNAP/themes/plymouth-lumen" ]; then cp -a "$SNAP/themes/plymouth-lumen" /usr/share/plymouth/themes/lumen; fi
  if [ -d "$SNAP/themes/plymouth-lumen-static" ]; then cp -a "$SNAP/themes/plymouth-lumen-static" /usr/share/plymouth/themes/lumen-static; fi
  # Login/display-manager files
  if [ -f "$SNAP/login/20-lumen.conf" ]; then cp -a "$SNAP/login/20-lumen.conf" /etc/lightdm/lightdm.conf.d/20-lumen.conf; else rm -f /etc/lightdm/lightdm.conf.d/20-lumen.conf; fi
  if [ -f "$SNAP/login/lumen-xroot-backdrop" ]; then cp -a "$SNAP/login/lumen-xroot-backdrop" /usr/local/bin/lumen-xroot-backdrop; else rm -f /usr/local/bin/lumen-xroot-backdrop; fi
  if [ -f "$SNAP/login/lumen-handoff.conf" ]; then install -d -m 755 /etc/systemd/system/plymouth-quit.service.d; cp -a "$SNAP/login/lumen-handoff.conf" /etc/systemd/system/plymouth-quit.service.d/lumen-handoff.conf; else rm -f /etc/systemd/system/plymouth-quit.service.d/lumen-handoff.conf; rmdir /etc/systemd/system/plymouth-quit.service.d 2>/dev/null || true; fi
  if [ -f "$SNAP/login/10-lumen-stop-timeout.conf" ]; then install -d -m 755 /etc/systemd/system/session-.scope.d; cp -a "$SNAP/login/10-lumen-stop-timeout.conf" /etc/systemd/system/session-.scope.d/10-lumen-stop-timeout.conf; else rm -f /etc/systemd/system/session-.scope.d/10-lumen-stop-timeout.conf; rmdir /etc/systemd/system/session-.scope.d 2>/dev/null || true; fi
  if [ -f "$SNAP/login/lumen-greeter-wrapper" ]; then cp -a "$SNAP/login/lumen-greeter-wrapper" /usr/local/bin/lumen-greeter-wrapper; else rm -f /usr/local/bin/lumen-greeter-wrapper; fi
  if [ -f "$SNAP/login/lumen-greeter-transparent.so" ]; then cp -a "$SNAP/login/lumen-greeter-transparent.so" /usr/local/lib/lumen-greeter-transparent.so; else rm -f /usr/local/lib/lumen-greeter-transparent.so; fi
  if [ -e "$SNAP/login/gtk.css" ]; then cp -a "$SNAP/login/gtk.css" /var/lib/lightdm/.config/gtk-3.0/gtk.css; else rm -f /var/lib/lightdm/.config/gtk-3.0/gtk.css; fi
  if [ -f "$SNAP/login/gtk-3.0.dir.absent" ]; then rmdir /var/lib/lightdm/.config/gtk-3.0 2>/dev/null || true; fi
  if [ -f "$SNAP/login/lightdm-config.dir.absent" ]; then rmdir /var/lib/lightdm/.config 2>/dev/null || true; fi
  systemctl daemon-reload 2>/dev/null || true
  echo "Restored pre-change GRUB/Plymouth/LightDM state." >&2
}

echo "== [1/3] Installing Lumen GRUB theme + seamless loading stage =="
if ! sh "$ROOT/grub/install-root.sh"; then
  restore_snapshot
  exit 1
fi

echo "== [2/3] Installing Lumen Plymouth theme + rebuilding initramfs =="
if ! sh "$ROOT/plymouth/install-root.sh"; then
  restore_snapshot
  exit 1
fi

echo "== [3/3] Installing Lumen LightDM/Plymouth handoff =="
if ! sh "$ROOT/login/install-root.sh"; then
  restore_snapshot
  exit 1
fi

echo "== Verifying final boot/login files =="
grep -q 'set theme=.*themes/lumen/theme.txt' /boot/grub/grub.cfg
grep -q 'background_image .*loading.jpg' /boot/grub/grub.cfg
! grep -qE "^[[:space:]]*echo[[:space:]]+'Loading (Linux|initial ramdisk)" /boot/grub/grub.cfg
grep -qE '^[[:space:]]*set timeout=5$' /boot/grub/grub.cfg
grep -q 'splash' /boot/grub/grub.cfg
grep -q 'loglevel=0' /boot/grub/grub.cfg
grep -q 'vt.global_cursor_default=0' /boot/grub/grub.cfg
! grep -q 'plymouth.debug' /boot/grub/grub.cfg
grep -q '^Theme=lumen$' /etc/plymouth/plymouthd.conf
grep -q 'plymouth' /etc/dracut.conf.d/99-lumen-plymouth.conf
lightdm --show-config 2>&1 | grep -q 'minimum-vt=1'
lightdm --show-config 2>&1 | grep -q 'greeter-wrapper=/usr/local/bin/lumen-greeter-wrapper'
lightdm --show-config 2>&1 | grep -q 'xserver-command=X -background none -quiet'
lightdm --show-config 2>&1 | grep -q 'display-setup-script=/usr/local/bin/lumen-xroot-backdrop'
systemctl show plymouth-quit.service -p ExecStart --value | grep -q '/bin/true'
test -x /usr/local/bin/lumen-xroot-backdrop
grep -q 'lumen-static/backdrop.png' /usr/local/bin/lumen-xroot-backdrop
test -f /usr/share/grub/themes/lumen/loading.jpg
grep -q '^Title=Starting up$' /usr/share/plymouth/themes/lumen/lumen.plymouth
grep -q '^Title=Restarting$' /usr/share/plymouth/themes/lumen/lumen.plymouth
grep -q '^Title=Shutting down$' /usr/share/plymouth/themes/lumen/lumen.plymouth
grep -q '^Title=Restarting$' /usr/share/plymouth/themes/lumen-static/lumen-static.plymouth
test -f /usr/share/plymouth/themes/lumen-static/backdrop.png
test -x /usr/local/bin/lumen-greeter-wrapper
test -r /usr/local/lib/lumen-greeter-transparent.so
test -r /var/lib/lightdm/.config/gtk-3.0/gtk.css

echo "Lumen boot/login experience applied successfully."
echo "Pre-change snapshot: $SNAP"
echo "TTY recovery: boot with 'e' in GRUB or use the shell to restore:"
echo "  cp -a $SNAP/grub.default /etc/default/grub"
echo "  cp -a $SNAP/grub.cfg /boot/grub/grub.cfg"
echo "  cp -a $SNAP/plymouthd.conf /etc/plymouth/plymouthd.conf"
echo "  cp -a $SNAP/initramfs-*.img /boot/ 2>/dev/null || true"
