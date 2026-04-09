#!/usr/bin/env bash
# Installs Lumen Firefox userChrome/userContent CSS into all existing Firefox profiles.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FF_HOME="${HOME}/.mozilla/firefox"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$ROOT/../../backups/firefox-$STAMP"
mkdir -p "$BACKUP"
if [ ! -d "$FF_HOME" ]; then
  echo "No ~/.mozilla/firefox directory; profile files remain staged at $ROOT"
  exit 0
fi
installed=0
for profile in "$FF_HOME"/*/; do
  [ -f "${profile}prefs.js" ] || continue
  name="$(basename "$profile")"
  mkdir -p "$profile/chrome"
  for f in userChrome.css userContent.css; do
    if [ -L "$profile/chrome/$f" ]; then
      readlink "$profile/chrome/$f" > "$BACKUP/$name-$f.symlink-target"
      rm -f "$profile/chrome/$f"
    elif [ -f "$profile/chrome/$f" ]; then
      cp -a "$profile/chrome/$f" "$BACKUP/$name-$f"
    fi
    cp "$ROOT/chrome/$f" "$profile/chrome/$f"
  done
  [ -f "$profile/user.js" ] && cp -a "$profile/user.js" "$BACKUP/$name-user.js"
  if [ -f "$profile/user.js" ]; then
    grep -q 'toolkit.legacyUserProfileCustomizations.stylesheets' "$profile/user.js" || cat "$ROOT/user.js" >> "$profile/user.js"
  else
    cp "$ROOT/user.js" "$profile/user.js"
  fi
  echo "Installed Lumen Firefox theme into $profile (restart Firefox to load)"
  installed=$((installed + 1))
done
printf '%s\n' "$BACKUP" > "$ROOT/.last-backup"
[ "$installed" -gt 0 ] || echo "No Firefox profile with prefs.js found; staged at $ROOT"
