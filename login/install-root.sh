#!/bin/sh
# Lumen boot -> LightDM handoff installer (run as root via pkexec).
#
# Wires the smooth Plymouth -> LightDM greeter handoff without touching the
# Lumen greeter theme itself:
#   - LightDM reuses Plymouth's active VT (minimum-vt=1) and lets LightDM's
#     built-in Plymouth integration deactivate Plymouth, start Xorg on the
#     same VT with `-background none -quiet`, then `plymouth quit --retain-splash`
#     only after Xorg is ready.
#   - plymouth-quit.service is neutralised so it cannot kill the splash before
#     LightDM's handoff runs; LightDM (or plymouth-quit-wait) finishes it.
#   - A display-setup-script paints the exact Lumen boot frame as the X root
#     background before the greeter maps.
#   - The greeter runs through a small wrapper which points GTK at a user
#     stylesheet (Lumen boot frame as the window background) and preloads a
#     tiny shim that makes WebKit's pre-paint background transparent instead
#     of opaque black. This removes the greeter's black startup window while
#     leaving every Lumen greeter theme file untouched.
#   - session-*.scope stop timeout is capped (LightDM's session-child can
#     deadlock in its SIGTERM handler for 90s; see ubuntu/lightdm#484), so stale
#     greeter Xorg sessions are reaped quickly after login.
set -eu
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="/var/backups/lumen-suite/login-$STAMP"

LIGHTDM_CONF_D="/etc/lightdm/lightdm.conf.d"
LIGHTDM_SNIPPET="$LIGHTDM_CONF_D/20-lumen.conf"
XROOT_SCRIPT="/usr/local/bin/lumen-xroot-backdrop"
PLYMOUTH_QUIT_DROPIN="/etc/systemd/system/plymouth-quit.service.d/lumen-handoff.conf"
SESSION_SCOPE_DROPIN="/etc/systemd/system/session-.scope.d/10-lumen-stop-timeout.conf"
GREETER_WRAPPER="/usr/local/bin/lumen-greeter-wrapper"
GREETER_SHIM="/usr/local/lib/lumen-greeter-transparent.so"
GTK_HOME="/var/lib/lightdm/.config"
GTK_CSS_DIR="$GTK_HOME/gtk-3.0"
GTK_CSS="$GTK_CSS_DIR/gtk.css"

mkdir -p "$BACKUP" /var/backups/lumen-suite
if [ -f "$LIGHTDM_SNIPPET" ]; then cp -a "$LIGHTDM_SNIPPET" "$BACKUP/20-lumen.conf"; else : > "$BACKUP/20-lumen.conf.absent"; fi
if [ -f "$XROOT_SCRIPT" ]; then cp -a "$XROOT_SCRIPT" "$BACKUP/lumen-xroot-backdrop"; else : > "$BACKUP/lumen-xroot-backdrop.absent"; fi
if [ -f "$PLYMOUTH_QUIT_DROPIN" ]; then cp -a "$PLYMOUTH_QUIT_DROPIN" "$BACKUP/lumen-handoff.conf"; else : > "$BACKUP/lumen-handoff.conf.absent"; fi
if [ -f "$SESSION_SCOPE_DROPIN" ]; then cp -a "$SESSION_SCOPE_DROPIN" "$BACKUP/10-lumen-stop-timeout.conf"; else : > "$BACKUP/10-lumen-stop-timeout.conf.absent"; fi
if [ -f "$GREETER_WRAPPER" ]; then cp -a "$GREETER_WRAPPER" "$BACKUP/lumen-greeter-wrapper"; else : > "$BACKUP/lumen-greeter-wrapper.absent"; fi
if [ -f "$GREETER_SHIM" ]; then cp -a "$GREETER_SHIM" "$BACKUP/lumen-greeter-transparent.so"; else : > "$BACKUP/lumen-greeter-transparent.so.absent"; fi
if [ -e "$GTK_CSS" ]; then cp -a "$GTK_CSS" "$BACKUP/gtk.css"; else : > "$BACKUP/gtk.css.absent"; fi
if [ -d "$GTK_CSS_DIR" ]; then : > "$BACKUP/gtk-3.0.dir.existed"; else : > "$BACKUP/gtk-3.0.dir.absent"; fi
if [ -d "$GTK_HOME" ]; then : > "$BACKUP/lightdm-config.dir.existed"; else : > "$BACKUP/lightdm-config.dir.absent"; fi
echo "$BACKUP" > /var/backups/lumen-suite/login-last-backup

rollback() {
  echo "Rolling back Lumen login/display-manager changes..." >&2
  if [ -f "$BACKUP/20-lumen.conf" ]; then cp -a "$BACKUP/20-lumen.conf" "$LIGHTDM_SNIPPET"; else rm -f "$LIGHTDM_SNIPPET"; fi
  if [ -f "$BACKUP/lumen-xroot-backdrop" ]; then cp -a "$BACKUP/lumen-xroot-backdrop" "$XROOT_SCRIPT"; else rm -f "$XROOT_SCRIPT"; fi
  if [ -f "$BACKUP/lumen-handoff.conf" ]; then install -d -m 755 /etc/systemd/system/plymouth-quit.service.d; cp -a "$BACKUP/lumen-handoff.conf" "$PLYMOUTH_QUIT_DROPIN"; else rm -f "$PLYMOUTH_QUIT_DROPIN"; rmdir /etc/systemd/system/plymouth-quit.service.d 2>/dev/null || true; fi
  if [ -f "$BACKUP/10-lumen-stop-timeout.conf" ]; then install -d -m 755 /etc/systemd/system/session-.scope.d; cp -a "$BACKUP/10-lumen-stop-timeout.conf" "$SESSION_SCOPE_DROPIN"; else rm -f "$SESSION_SCOPE_DROPIN"; rmdir /etc/systemd/system/session-.scope.d 2>/dev/null || true; fi
  if [ -f "$BACKUP/lumen-greeter-wrapper" ]; then cp -a "$BACKUP/lumen-greeter-wrapper" "$GREETER_WRAPPER"; else rm -f "$GREETER_WRAPPER"; fi
  if [ -f "$BACKUP/lumen-greeter-transparent.so" ]; then cp -a "$BACKUP/lumen-greeter-transparent.so" "$GREETER_SHIM"; else rm -f "$GREETER_SHIM"; fi
  if [ -f "$BACKUP/gtk.css" ]; then cp -a "$BACKUP/gtk.css" "$GTK_CSS"; else rm -f "$GTK_CSS"; fi
  if [ -f "$BACKUP/gtk-3.0.dir.absent" ]; then rmdir "$GTK_CSS_DIR" 2>/dev/null || true; fi
  if [ -f "$BACKUP/lightdm-config.dir.absent" ]; then rmdir "$GTK_HOME" 2>/dev/null || true; fi
  systemctl daemon-reload 2>/dev/null || true
}

if [ ! -r /usr/share/plymouth/themes/lumen-static/backdrop.png ]; then
  echo "Missing /usr/share/plymouth/themes/lumen-static/backdrop.png (run the Plymouth installer first)" >&2
  rollback
  exit 1
fi
if ! command -v gcc >/dev/null 2>&1; then
  echo "gcc is required to build the Lumen greeter pre-paint shim" >&2
  rollback
  exit 1
fi

# 1. LightDM configuration: same VT as Plymouth, no root-window clear, a
#    root-backdrop guard and the greeter wrapper. The Lumen greeter theme
#    itself is left untouched.
install -d -m 755 "$LIGHTDM_CONF_D"
cat > "$LIGHTDM_SNIPPET" <<'EOF'
[LightDM]
minimum-vt=1

[Seat:*]
greeter-session=lightdm-webkit2-greeter
greeter-wrapper=/usr/local/bin/lumen-greeter-wrapper
xserver-command=X -background none -quiet
display-setup-script=/usr/local/bin/lumen-xroot-backdrop
EOF
chmod 644 "$LIGHTDM_SNIPPET"

# 2. X root-window backdrop: exact same boot frame as Plymouth's first frame.
install -d -m 755 /usr/local/bin
cat > "$XROOT_SCRIPT" <<'EOF'
#!/bin/sh
# Paint the Lumen boot frame as the X root background before the greeter maps.
# LightDM provides DISPLAY and XAUTHORITY to display-setup-script.
[ -n "${DISPLAY:-}" ] || exit 0
IMG=/usr/share/plymouth/themes/lumen-static/backdrop.png
if [ -r "$IMG" ] && command -v feh >/dev/null 2>&1; then
  feh --no-fehbg --bg-fill "$IMG" >/dev/null 2>&1 || true
fi
exit 0
EOF
chmod 755 "$XROOT_SCRIPT"

# 3. Keep Plymouth alive until LightDM's native handoff runs.
install -d -m 755 /etc/systemd/system/plymouth-quit.service.d
cat > "$PLYMOUTH_QUIT_DROPIN" <<'EOF'
[Service]
ExecStart=
ExecStart=/bin/true
EOF
chmod 644 "$PLYMOUTH_QUIT_DROPIN"

# 4. Bound the logind greeter-session stop timeout (Ubuntu/LightDM 90s deadlock).
install -d -m 755 /etc/systemd/system/session-.scope.d
cat > "$SESSION_SCOPE_DROPIN" <<'EOF'
[Scope]
TimeoutStopSec=3s
EOF
chmod 644 "$SESSION_SCOPE_DROPIN"

# 5. Greeter pre-paint backdrop (without touching greeter theme files):
#    wrapper + transparent WebKit background shim + GTK user stylesheet.
install -d -m 755 /usr/local/bin /usr/local/lib
install -m 755 "$ROOT/login/greeter-wrapper.sh" "$GREETER_WRAPPER"
tmp_shim="$(mktemp /usr/local/lib/.lumen-greeter-transparent.XXXXXX)"
if ! gcc -shared -fPIC -O2 -o "$tmp_shim" "$ROOT/login/greeter-transparent.c" -ldl; then
  rm -f "$tmp_shim"
  echo "Failed to build Lumen greeter transparent-background shim" >&2
  rollback
  exit 1
fi
chmod 755 "$tmp_shim"
mv -f "$tmp_shim" "$GREETER_SHIM"

if [ ! -d "$GTK_HOME" ]; then
  mkdir -p "$GTK_HOME"
  chown lightdm:lightdm "$GTK_HOME" 2>/dev/null || true
  chmod 700 "$GTK_HOME"
fi
mkdir -p "$GTK_CSS_DIR"
chown lightdm:lightdm "$GTK_CSS_DIR" 2>/dev/null || true
chmod 755 "$GTK_CSS_DIR"
install -m 644 "$ROOT/login/gtk.css" "$GTK_CSS"
chown lightdm:lightdm "$GTK_CSS" 2>/dev/null || true

systemctl daemon-reload

# Verification (lightdm --show-config writes its report to stderr).
SHOW_CONFIG="$(lightdm --show-config 2>&1 || true)"
if ! printf '%s\n' "$SHOW_CONFIG" | grep -q 'minimum-vt=1'; then
  echo "LightDM verification failed: minimum-vt=1 is not effective" >&2
  printf '%s\n' "$SHOW_CONFIG" >&2
  rollback
  exit 1
fi
if ! printf '%s\n' "$SHOW_CONFIG" | grep -q 'greeter-wrapper=/usr/local/bin/lumen-greeter-wrapper'; then
  echo "LightDM verification failed: greeter-wrapper is not effective" >&2
  printf '%s\n' "$SHOW_CONFIG" >&2
  rollback
  exit 1
fi
if ! printf '%s\n' "$SHOW_CONFIG" | grep -q 'xserver-command=X -background none -quiet'; then
  echo "LightDM verification failed: xserver-command is not effective" >&2
  printf '%s\n' "$SHOW_CONFIG" >&2
  rollback
  exit 1
fi
if ! printf '%s\n' "$SHOW_CONFIG" | grep -q 'display-setup-script=/usr/local/bin/lumen-xroot-backdrop'; then
  echo "LightDM verification failed: display-setup-script is not effective" >&2
  printf '%s\n' "$SHOW_CONFIG" >&2
  rollback
  exit 1
fi
if ! systemctl show plymouth-quit.service -p ExecStart --value | grep -q '/bin/true'; then
  echo "systemd verification failed: plymouth-quit.service still quits Plymouth early" >&2
  rollback
  exit 1
fi
if ! test -x "$GREETER_WRAPPER" || ! sh -n "$GREETER_WRAPPER"; then
  echo "Greeter wrapper verification failed: $GREETER_WRAPPER" >&2
  rollback
  exit 1
fi
if ! test -r "$GREETER_SHIM" || ! nm -D "$GREETER_SHIM" 2>/dev/null | grep -q ' T webkit_web_view_set_background_color'; then
  echo "Greeter shim verification failed: $GREETER_SHIM" >&2
  rollback
  exit 1
fi
if ! test -r "$GTK_CSS" || ! grep -q 'lumen-static/backdrop.png' "$GTK_CSS"; then
  echo "Greeter GTK stylesheet verification failed: $GTK_CSS" >&2
  rollback
  exit 1
fi
if ! grep -q 'lumen-static/backdrop.png' "$XROOT_SCRIPT"; then
  echo "X root backdrop verification failed: $XROOT_SCRIPT" >&2
  rollback
  exit 1
fi

echo "Lumen LightDM handoff installed:"
echo "  LightDM snippet: $LIGHTDM_SNIPPET (minimum-vt=1, X -background none -quiet, greeter-wrapper)"
echo "  Plymouth handoff: plymouth-quit.service -> /bin/true; LightDM handles retain-splash"
echo "  Greeter pre-paint backdrop: $GREETER_WRAPPER + $GREETER_SHIM + $GTK_CSS"
echo "  Session teardown cap: session-*.scope TimeoutStopSec=3s"
echo "  Backup: $BACKUP"
