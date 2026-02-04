# Lumen Linux Theme Suite — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Extend the Lumen identity (ink `#17251f`, warm cream `#fcf9f4`, coral accent `#e75b3a`, teal paper-cut sunrise background) across the whole Linux desktop, from GRUB to developer tools.

**Architecture:** Keep the canonical palette/background in this unified folder (`~/acodingspace/lumen-theme`), keep the KDE Plasma source under `plasma/` beside the other components, reuse the existing `~/acodingspace/lumen-greeter` repo, stage all theme artifacts under `lumen-theme/<component>/`, install user-level files via idempotent scripts, and apply root-level GRUB/Plymouth changes with backups through a single reviewed script.

**Tech Stack:** Shell/Python/Node asset generators, GRUB2 gfxmenu, Plymouth script plugin + dracut, KDE Plasma 6.7 QML/SVG, GTK3/4 CSS, Xcursor, Chromium/Firefox user themes, Konsole, VS Code, Neovim Lua, Zsh, Fastfetch, Btop, WAV/OGG generation.

**Spec:** User checklist (2026-12-16) + priority order: GRUB2 → Plymouth → Login → KDE → Browsers → Icons → Developer tools.

## Execution Status (updated 2026-12-16)

- [x] 1. GRUB2 — rebuilt and installed to `/usr/share/grub/themes/lumen` (static Noto 16/20 fonts, fixed 3-slice rows, baked footer hints, 9-slice scrollbar, OS icons); `GRUB_THEME` updated and `/boot/grub/grub.cfg` regenerated. Validated in real GRUB under QEMU at 1920x1080 with a 13-entry menu. Snapshot: `/var/backups/lumen-suite/boot-20261216-210544`.
- [x] 2. Plymouth — rebuilt and installed to `/usr/share/plymouth/themes/lumen` (full-bleed scalable wallpaper, smooth 36-frame coral dot pulse, mode-aware captions, prompt/message callbacks); `Theme=lumen`, `quiet splash`, dracut `45plymouth`, `initramfs-linux.img` + `initramfs-linux-lts.img` rebuilt and verified with `lsinitrd` (theme files + `script.so` + `drm.so`). Validated with real Plymouth X11 render at 1920x1080, 1280x720, 1024x768. Reboot to view.
- [x] 3. WebKit2 Greeter — Lumen LightDM theme installed; screenshot README pushed (`cf1b149`).
- [x] 4. KDE Plasma — Lumen Teal global theme applied (teal background, coral accent, Onest, taller titlebar, right-side buttons).
- [x] 6. KDE Lock Screen — custom Lumen lockscreen QML + wallpaper installed in `org.lumen.desktop`; `kscreenlockerrc` points to it.
- [x] 7. GTK — `~/.themes/Lumen` built from Breeze + Lumen CSS; gtk3/4 settings + xsettingsd switched to Lumen / LumenCursors / Onest / Lumen sounds.
- [x] 8. Icon Pack — `Lumen` icon theme (970 custom teal folder/place icons + Lumen launcher mark) installed and selected; inherits Breeze.
- [x] 9. Cursor Theme — `LumenCursors` built (30 custom Xcursor files, Breeze fallback) installed and selected.
- [x] 10. Window Decorations — Aurorae Lumen applied; ButtonOnRight=IAX; TitleHeight=32.
- [x] 11. Chrome Theme — `browsers/chrome/lumen-theme` + zip built/validated; load unpacked via `chrome://extensions` (Chrome limitation).
- [x] 12. Firefox Theme — `userChrome.css`, `userContent.css`, `user.js` installed into active profile.
- [x] 13. Konsole — `Lumen.colorscheme` + `Lumen.profile` installed; `konsolerc` defaults applied.
- [x] 14. VS Code — `amarjith.lumen-theme-1.0.0` extension installed; `workbench.colorTheme = Lumen Teal`.
- [x] 15. Neovim — standalone `lumen` colorscheme + NvChad custom theme installed and verified headless.
- [x] 16. Shell (Zsh/Fish) — `lumen.zsh` sourced from `.zshrc` (syntax checked); Fish theme/prompt staged.
- [x] 17. Fastfetch — JSON-validated config + Lumen logo installed.
- [x] 18. Btop — Lumen theme + `color_theme = "lumen"` config installed.
- [x] 19. Wallpaper Pack — `LumenTeal`, `LumenDusk`, `LumenMint`, `LumenDawn` packages built and installed; Teal remains active.
- [x] 20. System Sounds — 17 Lumen OGG chimes installed; sound theme set in xsettingsd, GTK and KDE keys.
- [x] 21. KDE Splash Screen — teal backdrop + coral dots applied and verified.
- [x] 22. Dolphin — `ShowFullPath=true`, icon preview 48; Lumen theme inheritance documented.
- [x] 23. Application Launcher — Kickoff inherits Lumen Plasma style + Lumen launcher icon.
- [x] 24. Notification Styling — Lumen Plasma dialogs/tooltips + Lumen sound theme; documented.
- [x] 25. Alt+Tab Switcher — `lumen` KWin tabbox package installed and `LayoutName=lumen` applied (qmllint passed).


## Global Constraints

- Palette: ink `#17251f`, cream `#fcf9f4` / `#fbf6ee`, muted `#5b6a63`, sunken `#f2ede4`, line `#e3dbce`, coral accent `#e75b3a`, deep coral `#b94325`; teal sunrise background from `plasma/theme/wallpapers/Lumen/contents/images/1920x1080.jpg`.
- Fonts: Onest (UI), Bricolage Grotesque (display/wordmark), already installed under `~/.local/share/fonts/lumen/`.
- Never overwrite user files without a backup under `lumen-theme/backups/<timestamp>/`.
- Root-level changes (GRUB, Plymouth/initramfs) must backup `/etc/default/grub`, `/boot/grub/grub.cfg`, `/etc/plymouth/plymouthd.conf`, `/etc/dracut.conf.d/`, initramfs images before writing, validate generated artifacts, and be reversible.
- Preserve user data and existing panel/session layout; apply theme changes to the current user only unless root-level boot assets are required.
- Item numbering follows the user's checklist (5 is omitted in the original list).

## Review Focus

- GRUB menu remains readable and boots the same default entries after switching the theme.
- Plymouth initramfs rebuild keeps both `linux` and `linux-lts` images present and fallback entries intact.
- Missing tool (fastfetch/btop/firefox binary) still gets valid config so it works once installed.
- JSON/JSONC edits preserve user settings; CSS/GTK parsing does not break existing apps.
- Cursor/icon fallback themes remain intact so no app loses all icons/cursors.
- Re-applying any script is idempotent and does not consume the original pre-Lumen backup.

---

## Checklist & Tasks

### 1. GRUB2 — Bootloader
**Files:** `grub/theme/{theme.txt,background.jpg,*.pf2,select_*.png}`, `grub/install-root.sh`, `scripts/make-grub-assets.mjs`
- Generate 1920x1080 teal paper-cut sunrise GRUB background with dark ink panel on the right + Lumen wordmark.
- Build Onest `.pf2` fonts with `grub-mkfont` (fallback DejaVu if variable TTF unsupported) and theme.txt (cream text, coral selected item, timeout label, right-aligned boot menu).
- Install to `/usr/share/grub/themes/lumen`, point `GRUB_THEME` in `/etc/default/grub`, regenerate `/boot/grub/grub.cfg` via root script with backups.
- Verify: `grep` generated `grub.cfg` for the Lumen theme path; parse `theme.txt` assets exist.

### 2. Plymouth — Boot animation
**Files:** `plymouth/theme/{lumen.plymouth,lumen.script,background.png,logo.png,dots-*.png}`, `plymouth/install-root.sh`
- Create script-plugin theme with teal paper-cut backdrop, centered Lumen card/wordmark, three coral loading dots animation.
- Install to `/usr/share/plymouth/themes/lumen`, set `Theme=lumen` in `/etc/plymouth/plymouthd.conf`.
- Add `splash` to `GRUB_CMDLINE_LINUX_DEFAULT`; ensure dracut includes `plymouth`; rebuild `initramfs-linux.img` and `initramfs-linux-lts.img` via `dracut -f` after backing up.
- Verify: `lsinitrd` contains `/usr/share/plymouth/themes/lumen` and plymouth modules; `plymouth-set-default-theme` reports `lumen`.

### 3. WebKit2 Greeter — Login screen
**Files:** existing `~/acodingspace/lumen-greeter` (installed `/usr/share/lightdm-webkit/themes/lumen`).
- Already complete: Lumen LightDM WebKit2 theme, 40+ history commits, screenshot in README (`cf1b149`), last selection memory, flicker fix.
- Verify installed files still match `dist/` and `lightdm` remains enabled.

### 4. KDE Plasma — Desktop theme
**Files:** existing `~/acodingspace/lumen-theme/plasma`, applied live.
- Complete: `LumenLight` scheme (coral accent), Plasma style `Lumen`, `org.lumen.desktop` global theme, Onest fonts, teal wallpaper + splash backdrop, taller titlebar, right-side window controls.
- Extend wallpaper to a pack in item 19.

### 6. KDE Lock Screen
**Files:** `kde/lockscreen/` + installed QML/wallpaper config.
- Investigate kscreenlocker theme resolution; add Lumen lock screen assets/wallpaper config and, if supported, QML theme package.
- Set lock screen wallpaper/theme to teal Lumen with Lumen clock/wordmark; backup `kscreenlockerrc`.
- Verify config keys and QML syntax.

### 7. GTK — Application theme
**Files:** `gtk/` (`Lumen` theme CSS for GTK3/GTK4 + settings), install into `~/.themes/Lumen/` / `~/.local/share/themes/Lumen/` and update user GTK settings.
- Build on existing KDE-generated `colors.css` (already Lumen colors) with explicit Lumen selectors, cream surfaces, ink text, coral focus/selection, teal accents, Onest font, rounded 10px controls.
- Set `gtk-theme-name=Lumen`, `gtk-font-name=Onest 13`, cursor/icon theme names; sync via gsettings + xsettingsd/kdeglobals where available.
- Verify with `gtk4-demo`/`gtk3-demo` if present or CSS parse check.

### 8. Icon Pack
**Files:** `icons/Lumen/` with `index.theme` inheriting `breeze`, custom Lumen places icons.
- Create `Lumen` icon theme inheriting Breeze; provide custom teal/coral folder/home/places icons (all standard sizes) and color variants; keep Breeze fallback for full coverage.
- Install to `~/.local/share/icons/Lumen`, refresh caches, update `kdeglobals [Icons] Theme=Lumen` and look-and-feel defaults, notify GTK settings.
- Verify `gtk-update-icon-cache` and icon lookups for `folder`, `user-home`, `folder-download`.

### 9. Cursor Theme
**Files:** `cursors/LumenCursors/` + generator `scripts/make-cursors.py`.
- Generate Lumen SVG cursor art (cream/ink pointer with coral highlight; hand; text I-beam; watch; crosshair; resize arrows; not-allowed; move; help; context menu) and encode Xcursor files at 32/48 px.
- Populate remaining cursor aliases from system `breeze_cursors` fallback; install to `~/.local/share/icons/LumenCursors`, update `kcminputrc`, GTK settings, look-and-feel defaults, xsettingsd.
- Verify Xcursor headers/sizes and theme lookup.

### 10. Window Decorations
**Files:** `~/acodingspace/lumen-theme/plasma/theme/aurorae/Lumen`.
- Complete and applied: Aurorae Lumen, cream titlebar, taller height (TitleHeight 32, PaddingTop 12), right-side buttons IAX (minimize, maximize, close), coral close. Verify KWin reports `__aurorae__svg__Lumen`.

### 11. Chrome Theme
**Files:** `browsers/chrome/lumen-theme/manifest.json` + generated icons + optional `.crx` + README.
- Build Chromium theme extension: cream toolbar/frame, ink text, coral accent buttons/links, teal NTP background based on Lumen wallpaper; generate required theme images (if needed) and package instructions.
- Attempt non-destructive application if Chrome profile/load path supports; otherwise install theme folder and provide `chrome://extensions` load-unpacked instructions. Never overwrite profile files without backup.

### 12. Firefox Theme
**Files:** `browsers/firefox/` (chrome/userChrome.css, userContent.css, user.js, README).
- Create Firefox `userChrome.css` targeting toolbar, tabs, urlbar, menus with Lumen palette + rounded corners and Onest; `userContent.css` for about pages/new tab accents.
- Install into `~/.mozilla/firefox/<profile>/chrome/` (backup existing), enable `toolkit.legacyUserProfileCustomizations.stylesheets` in `user.js`.
- Verify CSS syntax/files present for all profiles.

### 13. Terminal Theme (Konsole)
**Files:** `devtools/konsole/Lumen.colorscheme`, `Lumen.profile`.
- Create Konsole 24-color scheme: ink teal background `#0f1f1c`/`#102a27` (or light cream option? choose dark ink for terminal readability with cream foreground, coral/teal ANSI accents), profile `Lumen` using Onest/Hack.
- Install to `~/.local/share/konsole/`, set `[Desktop Entry] DefaultProfile=Lumen.profile` and `[UiSettings] ColorScheme=Lumen` in `konsolerc` with backup.
- Verify files parse and profile exists.

### 14. VS Code Theme
**Files:** `devtools/vscode/lumen-theme/package.json`, `themes/Lumen-color-theme.json`, install script.
- Author Lumen color theme (light cream UI or dark ink? Use **Lumen Light** workbench with cream panels, ink text, coral/teal semantic tokens; terminal colors align Konsole). Copy unzipped extension into `~/.vscode/extensions/amarjith.lumen-1.0.0/`.
- Merge `"workbench.colorTheme": "Lumen"` and `"editor.fontFamily": "Onest"` (if absent) into `~/.config/Code/User/settings.json` with backup. Do not remove existing settings.
- Verify JSON parse + VS Code extension scan (`code --list-extensions` optional).

### 15. Neovim Theme
**Files:** `devtools/nvim/lumen.lua` -> `~/.config/nvim/colors/lumen.lua`, optional config snippet.
- Write standalone Lua colorscheme `lumen` with light cream or dark ink background matching palette (choose dark ink terminal mode with teal/coral accents + cream foreground; include Treesitter, diagnostics, Telescope, git signs groups).
- Install colors file, preserve user's NvChad config; add optional `~/.config/nvim/lua/lumen-theme.lua` or instructions; verify `nvim --headless "+colorscheme lumen" +qa`.

### 16. Shell Theme (Zsh/Fish)
**Files:** `devtools/shell/lumen.zsh`, `devtools/shell/fish/` theme/prompt.
- Create Zsh palette overrides (LS_COLORS, `PROMPT`/`RPROMPT` or p10k color override snippet) matching ink/cream/teal/coral; source from `.zshrc` after p10k with backup.
- Create Fish theme `~/.config/fish/themes/Lumen.theme` + prompt snippet for future Fish installs.
- Verify `zsh -n` and `fish -n` if available.

### 17. Fastfetch Theme
**Files:** `devtools/fastfetch/config.jsonc`.
- Create Lumen fastfetch config with custom ASCII/sun logo, teal/coral key colors, module layout; install to `~/.config/fastfetch/config.jsonc` with backup. Works once fastfetch installed.

### 18. Btop Theme
**Files:** `devtools/btop/lumen.theme`, `btop.conf` snippet.
- Create btop theme with ink background, teal graph, coral highlight, cream text; install theme to `~/.config/btop/themes/lumen.theme` and set `color_theme = "lumen"` in existing/new `btop.conf` with backup.

### 19. Wallpaper Pack
**Files:** extend `~/acodingspace/lumen-theme/plasma/theme/wallpapers` + `wallpapers/` index.
- Generate additional wallpapers in same paper-cut style: **Lumen Teal** (current), **Lumen Dusk** (deep teal evening), **Lumen Dawn** (coral sunrise), **Lumen Mint** (mint/cream) at 1920x1080, package metadata/previews and install under `~/.local/share/wallpapers/`; add a gallery README.
- Keep applied wallpaper Lumen Teal.

### 20. System Sounds
**Files:** `kde/sounds/Lumen/` (index.theme + stereo/*.oga) + installer.
- Synthesize short soft chimes (bell, message, dialog-info/warning/error, service login/logout, device added/removed, complete) using Python + ffmpeg -> OGG/Opus or WAV; theme index inheriting freedesktop.
- Install to `~/.local/share/sounds/Lumen`, set `~/.config/xsettingsd/xsettingsd.conf` Net/SoundThemeName, GTK settings `gtk-sound-theme-name`, KDE config key where applicable, backup.
- Verify `index.theme` and file presence.

### 21. KDE Splash Screen
**Files:** `~/acodingspace/lumen-theme/plasma/theme/look-and-feel/org.lumen.desktop/contents/splash/Splash.qml`.
- Complete and applied: teal paper-cut backdrop, Lumen card/wordmark, coral loading dots; verified with `ksplashqml --test --window`.

### 22. Dolphin — File manager styling
**Files:** `kde/dolphinrc` snippet / install script.
- Ensure Dolphin inherits Lumen colors/icons/fonts; merge safe appearance settings (`ShowFullPath`, details view, use system icons, compact toolbar) into `~/.config/dolphinrc` with backup; verify config parse. (Dolphin binary not installed currently; config ready.)

### 23. Application Launcher
**Files:** `kde/launcher/README.md` / verify config.
- Launcher popup is styled through Lumen Plasma style/color scheme/icons; verify Kickoff popup screenshot; optionally set clean launcher search/favorites defaults in backup-safe script.
- Document that styling follows global theme; no fragile applet override needed.

### 24. Notification Styling
**Files:** `kde/notifications/` + sound theme integration / README.
- Notifications inherit Lumen Plasma style and coral/teal scheme; verify tooltip/notification popup rendering via Plasma style assets; route notification sounds to Lumen sound theme; document verification.

### 25. Alt+Tab Switcher
**Files:** `kde/tabbox/` custom KWin QML tabbox theme or config.
- Inspect `/usr/share/kwin/tabbox` layouts; create a Lumen-styled tabbox QML theme if supported (cream card, ink text, coral/teal highlight, rounded corners, app icons/window titles), install to `~/.local/share/kwin/tabbox/lumen/`, set `kwinrc [TabBox] LayoutName=lumen` with backup. If QML theme requires compiled resources, stage the closest supported configuration (Breeze/compact + Lumen colors) and verify KWin reconfigure.
- Verify KWin accepts layout name and `kwinrc` backup exists.

---

## Execution Order

1. GRUB2 + Plymouth (root script, backup/verify).
2. Verify Login + KDE Plasma/window decorations/splash; add Lock Screen + Alt+Tab + Sounds + Wallpaper Pack + Dolphin/Launcher/Notifications.
3. Browsers: Chrome + Firefox.
4. Icons + Cursors + GTK.
5. Developer tools: Konsole, VS Code, Neovim, Shell, Fastfetch, Btop.
6. Final verification + summary + update PLAN checkboxes.
