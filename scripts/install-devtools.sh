#!/usr/bin/env bash
# Installs developer-tool themes: Konsole, VS Code, Neovim (standalone + NvChad),
# Zsh/Fish shell theme, Fastfetch and btop.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$ROOT/backups/devtools-$STAMP"
mkdir -p "$BACKUP"

backup() {
  local rel="$1"
  if [ -f "$CONFIG_HOME/$rel" ]; then
    mkdir -p "$BACKUP/$(dirname "$rel")"
    cp -a "$CONFIG_HOME/$rel" "$BACKUP/$rel"
  fi
}
for f in konsolerc Code/User/settings.json fastfetch/config.jsonc btop/btop.conf \
         nvim/lua/custom/chadrc.lua nvim/lua/custom/themes/lumen.lua nvim/colors/lumen.lua; do
  backup "$f"
done
[ -f "$HOME/.zshrc" ] && cp -a "$HOME/.zshrc" "$BACKUP/zshrc"
printf '%s\n' "$BACKUP" > "$ROOT/.last-devtools-backup"

echo "==> Konsole"
mkdir -p "$DATA_HOME/konsole"
cp "$ROOT/devtools/konsole/Lumen.colorscheme" "$DATA_HOME/konsole/Lumen.colorscheme"
cp "$ROOT/devtools/konsole/Lumen.profile" "$DATA_HOME/konsole/Lumen.profile"
python3 - <<'PY'
import os, re
p = os.path.expanduser('~/.config/konsolerc')
s = open(p).read() if os.path.exists(p) else '[General]\nConfigVersion=1\n'
if '[Desktop Entry]' not in s:
    s = s.rstrip() + '\n\n[Desktop Entry]\n'
if re.search(r'^DefaultProfile=.*$', s, re.M):
    s = re.sub(r'^DefaultProfile=.*$', 'DefaultProfile=Lumen.profile', s, flags=re.M)
else:
    s = s.replace('[Desktop Entry]', '[Desktop Entry]\nDefaultProfile=Lumen.profile', 1)
if re.search(r'^ColorScheme=.*$', s, re.M):
    s = re.sub(r'^ColorScheme=.*$', 'ColorScheme=Lumen', s, flags=re.M)
else:
    s = s.rstrip() + '\nColorScheme=Lumen\n'
open(p, 'w').write(s)
PY

echo "==> VS Code theme"
EXT_DIR="$HOME/.vscode/extensions/amarjith.lumen-theme-1.0.0"
rm -rf "$EXT_DIR"
mkdir -p "$EXT_DIR"
cp -R "$ROOT/devtools/vscode/lumen-theme/." "$EXT_DIR/"
node - "$ROOT/backups/vscode-settings-merge.log" <<'NODE'
const fs = require('fs');
const os = require('os');
const path = require('path');
const file = path.join(os.homedir(), '.config/Code/User/settings.json');
let raw = fs.readFileSync(file, 'utf8');
let parsed;
try { parsed = JSON.parse(raw); } catch (e) { console.error('settings.json is not strict JSON:', e.message); process.exit(1); }
parsed['workbench.colorTheme'] = 'Lumen Teal';
fs.writeFileSync(file, JSON.stringify(parsed, null, 4) + '\n');
console.log('workbench.colorTheme =', parsed['workbench.colorTheme']);
NODE

echo "==> Neovim"
mkdir -p "$CONFIG_HOME/nvim/colors" "$CONFIG_HOME/nvim/lua/custom/themes"
cp "$ROOT/devtools/nvim/lumen.lua" "$CONFIG_HOME/nvim/colors/lumen.lua"
cp "$ROOT/devtools/nvim/nvchad-lumen.lua" "$CONFIG_HOME/nvim/lua/custom/themes/lumen.lua"
if [ -f "$CONFIG_HOME/nvim/lua/custom/chadrc.lua" ]; then
  python3 - <<'PY'
import os, re
p = os.path.expanduser('~/.config/nvim/lua/custom/chadrc.lua')
s = open(p).read()
s = re.sub(r'theme\s*=\s*"[^"]+"', 'theme = "lumen"', s, count=1)
s = re.sub(r'theme_toggle\s*=\s*\{[^}]*\}', 'theme_toggle = { "lumen", "lumen" }', s, count=1)
open(p, 'w').write(s)
PY
fi

echo "==> Shell (Zsh + staged Fish)"
mkdir -p "$CONFIG_HOME/lumen" "$CONFIG_HOME/fish/themes" "$CONFIG_HOME/fish/functions"
cp "$ROOT/devtools/shell/lumen.zsh" "$CONFIG_HOME/lumen/lumen.zsh"
cp "$ROOT/devtools/shell/fish/Lumen.theme" "$CONFIG_HOME/fish/themes/Lumen.theme"
cp "$ROOT/devtools/shell/fish/fish_prompt.fish" "$CONFIG_HOME/fish/functions/fish_prompt.fish"
if [ -f "$HOME/.zshrc" ] && ! grep -q 'lumen/lumen.zsh' "$HOME/.zshrc"; then
  printf '\n# Lumen shell theme\n[ -f "$HOME/.config/lumen/lumen.zsh" ] && source "$HOME/.config/lumen/lumen.zsh"\n' >> "$HOME/.zshrc"
fi

echo "==> Fastfetch"
mkdir -p "$CONFIG_HOME/fastfetch"
cp "$ROOT/devtools/fastfetch/config.jsonc" "$CONFIG_HOME/fastfetch/config.jsonc"
cp "$ROOT/devtools/fastfetch/lumen-logo.txt" "$CONFIG_HOME/fastfetch/lumen-logo.txt"

echo "==> btop"
mkdir -p "$CONFIG_HOME/btop/themes"
cp "$ROOT/devtools/btop/lumen.theme" "$CONFIG_HOME/btop/themes/lumen.theme"
if [ -f "$CONFIG_HOME/btop/btop.conf" ]; then
  python3 - <<'PY'
import os, re
p = os.path.expanduser('~/.config/btop/btop.conf')
s = open(p).read()
if re.search(r'^color_theme\s*=.*$', s, re.M):
    s = re.sub(r'^color_theme\s*=.*$', 'color_theme = "lumen"', s, flags=re.M)
else:
    s = s.rstrip() + '\ncolor_theme = "lumen"\n'
open(p, 'w').write(s)
PY
else
  cat > "$CONFIG_HOME/btop/btop.conf" <<'EOF'
color_theme = "lumen"
theme_background = True
truecolor = True
rounded_corners = True
EOF
fi

echo "==> Done. Backup: $BACKUP"
