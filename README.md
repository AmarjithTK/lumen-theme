# Lumen Linux Theme Suite

A complete Lumen identity for EndeavourOS / Arch KDE Plasma 6: teal paper-cut sunrise background, warm cream surfaces, ink `#17251f` text and coral `#e75b3a` accent — extending from GRUB to developer tools.

- **Primary spec & per-item plan:** [`PLAN.md`](PLAN.md)
- **Greeter repo:** `~/acodingspace/lumen-greeter` → https://github.com/AmarjithTK/lightdm-webkit2-theme-lumen
- **Unified folder:** `~/acodingspace/lumen-theme` combines the former `lumen-suite` and `lumen-plasma` sources; KDE Plasma files live in `plasma/`.
- **KDE Plasma theme source:** `~/acodingspace/lumen-theme/plasma`

## Checklist status

| # | Item | Artifact / location | Status |
|---|---|---|---|
| 1 | GRUB2 | `grub/theme/` → `/usr/share/grub/themes/lumen`; `/etc/default/grub` + regenerated `/boot/grub/grub.cfg` (verified in real GRUB/QEMU at 1920x1080 with 13 entries) | Installed (reboot to view) |
| 2 | Plymouth | `plymouth/theme/` → `/usr/share/plymouth/themes/lumen`; `splash` cmdline + dracut initramfs rebuilt (verified in real Plymouth renderer at 1920x1080, 1280x720, 1024x768) | Installed (reboot to view) |
| 3 | WebKit2 Greeter | `~/acodingspace/lumen-greeter` → installed `/usr/share/lightdm-webkit/themes/lumen` | Complete |
| 4 | KDE Plasma | `~/acodingspace/lumen-theme/plasma` → `org.lumen.desktop` global theme | Applied live |
| 6 | KDE Lock Screen | `kde/lockscreen/files/` → `org.lumen.desktop/contents/lockscreen/` + `kscreenlockerrc` | Installed |
| 7 | GTK theme | `gtk/Lumen` → `~/.themes/Lumen`; gtk3/4 settings + xsettingsd | Applied |
| 8 | Icon Pack | `icons/Lumen` → `~/.local/share/icons/Lumen` (inherits Breeze) | Applied |
| 9 | Cursor Theme | `cursors/LumenCursors` → `~/.local/share/icons/LumenCursors` (Breeze base + Lumen cursors) | Applied |
| 10 | Window Decorations | `plasma/theme/aurorae/Lumen` (tall cream titlebar, right-side buttons, coral close) | Applied live |
| 11 | Chrome Theme | `browsers/chrome/lumen-theme/` + `lumen-teal-chrome-theme.zip` | Load via `chrome://extensions` (Chrome limitation) |
| 12 | Firefox Theme | `browsers/firefox/` → profile `chrome/userChrome.css`, `userContent.css`, `user.js` | Installed (restart Firefox) |
| 13 | Konsole | `devtools/konsole/Lumen.colorscheme` + `Lumen.profile` → `~/.local/share/konsole` | Applied |
| 14 | VS Code | `devtools/vscode/lumen-theme` → `~/.vscode/extensions/amarjith.lumen-theme-1.0.0`; `workbench.colorTheme = Lumen Teal` | Applied |
| 15 | Neovim | `devtools/nvim/lumen.lua` → colorscheme; `nvchad-lumen.lua` → NvChad custom theme `lumen` | Applied (verified headless) |
| 16 | Shell (Zsh/Fish) | `devtools/shell/lumen.zsh` → `~/.config/lumen/lumen.zsh` sourced from `.zshrc`; Fish theme staged | Applied |
| 17 | Fastfetch | `devtools/fastfetch/config.jsonc` + `lumen-logo.txt` → `~/.config/fastfetch` | Staged for fastfetch |
| 18 | Btop | `devtools/btop/lumen.theme` → `~/.config/btop/themes/lumen.theme`; `btop.conf` color_theme=lumen | Staged for btop |
| 19 | Wallpaper Pack | `wallpapers/Lumen{Teal,Dusk,Mint,Dawn}` → `~/.local/share/wallpapers/` | Installed (Lumen teal active) |
| 20 | System Sounds | `kde/sounds/Lumen` (17 OGG chimes) → `~/.local/share/sounds/Lumen`; xsettings/GTK/KDE keys | Installed |
| 21 | KDE Splash Screen | `plasma/.../splash/Splash.qml` (teal backdrop, coral dots) | Applied |
| 22 | Dolphin | `dolphinrc` ShowFullPath=true, icon preview 48; inherits Lumen colors/icons/fonts | Config applied |
| 23 | Application Launcher | Kickoff inherits Lumen Plasma style/colors; Lumen `start-here-kde` icon override | Applied via theme |
| 24 | Notification Styling | Lumen Plasma style dialogs/tooltips + Lumen sound theme | Applied via theme |
| 25 | Alt+Tab Switcher | `kde/tabbox/lumen` → `~/.local/share/kwin/tabbox/lumen`; `kwinrc [TabBox] LayoutName=lumen` | Installed |

## Installer scripts

- Root (one consolidated approval via pkexec):
  - `pkexec /bin/sh ~/acodingspace/lumen-theme/scripts/apply-boot.sh` — snapshots the full pre-change boot state, installs GRUB then Plymouth (rebuilding both main initramfs images), verifies the generated files and initramfs contents, and restores the snapshot if any step fails.
  - Individual stages remain available as `grub/install-root.sh` and `plymouth/install-root.sh`.
- User-level:
  - `./scripts/install-user.sh` — icons, cursors, GTK, wallpapers, sounds, KDE lockscreen/tabbox/Dolphin
  - `./scripts/install-devtools.sh` — Konsole, VS Code, Neovim, Zsh/Fish, Fastfetch, btop
  - `./plasma/install.sh` / `./plasma/restore.sh` — KDE Plasma global theme (`plasma/theme/`)
  - `./browsers/firefox/install.sh` — Firefox profile CSS
- Regenerators:
  - `node scripts/make-grub-assets.mjs`
  - `node scripts/make-plymouth-assets.mjs`
  - `node scripts/make-wallpaper-pack.mjs`
  - `node plasma/scripts/generate-theme.mjs`, `node plasma/scripts/make-wallpaper.mjs`
  - `python3 scripts/make-icons.py`, `python3 scripts/make-cursors.py`, `python3 scripts/make-sounds.py`

## Boot theme verification

- `previews/grub-preview.png` is a real GRUB 2.16 render captured from QEMU at 1920x1080 with a 13-entry test menu (scrollbar and long entry names included) — not a browser mock. The theme uses integer percentages only (GRUB rejects fractional percentages), static Noto Sans Regular 16/20 + Bold 20 PF2 fonts, flat-edged 3-slice row pixmaps, baked footer hints, and 9-slice scrollbar pixmaps.
- `previews/plymouth-preview.png` is a real Plymouth `script`-plugin render captured through the X11 renderer under Xvfb at 1920x1080 (boot/shutdown/reboot captions tested separately; background scaling also tested at 1280x720 and 1024x768). The theme is resolution-aware and animates 36 RGBA frames at 30 fps over 1.2s.
- All Plymouth PNGs are RGBA; Plymouth's image loader silently rejects RGB-only PNGs.

## Backups

- Root boot snapshots: `/var/backups/lumen-suite/boot-<stamp>/` (consolidated pre-change snapshot)
- Root stage backups: `/var/backups/lumen-suite/{grub,plymouth}-<stamp>/`
- User config backups: `backups/user-<stamp>/` (recorded in `.last-user-backup`)
- Devtools config backups: `backups/devtools-<stamp>/`
- Plasma backups: `plasma/backups/` (recorded in `plasma/.last-backup`); greeter backups stay in `~/acodingspace/lumen-greeter`.

## Notes

- Reboot to see the GRUB theme, Plymouth boot splash, and the Lumen lock screen/splash at next login.
- GRUB/Plymouth TTY recovery: boot any entry with `e`, or from a TTY restore the snapshot printed by `apply-boot.sh` (`grub.default`, `grub.cfg`, `plymouthd.conf`, `initramfs-*.img`).
- Firefox must be restarted; Firefox binary is not on PATH in this environment but the active profile is patched.
- Chrome does not allow config-file theme installation; load `browsers/chrome/lumen-theme/` as an unpacked theme in `chrome://extensions` (Developer mode).
- `fastfetch`, `btop`, `dolphin`, and `firefox` binaries are not installed in PATH here; their Lumen configs are ready and validated.
- Alt+Tab layout is a KWin QML package; restart/reconfigure KWin (already reconfigured) to pick it up.
