# Lumen Linux Theme Suite

A complete Lumen identity for EndeavourOS / Arch KDE Plasma 6: teal paper-cut sunrise background, warm cream surfaces, ink `#17251f` text and coral `#e75b3a` accent — extending from GRUB to developer tools.

- **Primary spec & per-item plan:** [`PLAN.md`](PLAN.md)
- **Greeter theme repository:** https://github.com/AmarjithTK/lightdm-webkit2-theme-lumen
- **Repository layout:** all Lumen desktop theme sources live in this repository; KDE Plasma files live under `plasma/`.

## Fresh install

Theme assets are committed, so a fresh clone can install without regenerating images.

1. Install the Lumen WebKit2 greeter theme from https://github.com/AmarjithTK/lightdm-webkit2-theme-lumen into `/usr/share/lightdm-webkit/themes/lumen` (its repo remains the source of truth for the greeter UI).
2. Apply the user-level themes:
   - `./scripts/install-user.sh`
   - `./scripts/install-devtools.sh`
   - `./plasma/install.sh`
   - `./browsers/firefox/install.sh`
3. Apply the full GRUB → Plymouth → LightDM boot/login chain with one approval:
   - `pkexec /bin/sh scripts/apply-boot.sh`
4. Reboot.

## Checklist status

| # | Item | Artifact / location | Status |
|---|---|---|---|
| 1 | GRUB2 | `grub/theme/` → `/usr/share/grub/themes/lumen`; `/etc/default/grub` + regenerated `/boot/grub/grub.cfg` (verified in real GRUB/QEMU at 1920x1080 with 13 entries) | Installed (reboot to view) |
| 2 | Plymouth | `plymouth/theme/` → `/usr/share/plymouth/themes/lumen`; `splash` cmdline + dracut initramfs rebuilt (verified in real Plymouth renderer at 1920x1080, 1280x720, 1024x768) | Installed (reboot to view) |
| 3 | WebKit2 Greeter | https://github.com/AmarjithTK/lightdm-webkit2-theme-lumen → installed `/usr/share/lightdm-webkit/themes/lumen` | Complete |
| 4 | KDE Plasma | `plasma/` → `org.lumen.desktop` global theme | Applied live |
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
  - `pkexec /bin/sh scripts/apply-boot.sh` — snapshots the full pre-change boot + login state (GRUB, Plymouth configs and initramfs images, LightDM handoff files, installed themes), then runs `grub/install-root.sh`, `plymouth/install-root.sh` and `login/install-root.sh` in order, verifies the generated files and initramfs contents, and restores the snapshot if any step fails. Works from any clone path; backups are written to `/var/backups/lumen-suite/`.
    - **GRUB:** installs the Lumen theme and `loading.jpg` backdrop, keeps a minimal menu (EndeavourOS Linux, Advanced submenu, Windows Boot Manager, UEFI Firmware Settings), sets `GRUB_TIMEOUT=5`, and suppresses terminal loading echoes.
    - **Plymouth:** installs the primary `lumen` and static fallback `lumen-static` themes, configures the silent graphical `splash` cmdline and `Theme=lumen`, writes `/etc/dracut.conf.d/99-lumen-plymouth.conf` (Plymouth module, early `amdgpu` KMS, static fallback assets), and rebuilds every installed main initramfs with `dracut`.
    - **LightDM handoff:** writes `/etc/lightdm/lightdm.conf.d/20-lumen.conf` (`minimum-vt=1`, `greeter-wrapper`, `xserver-command=X -background none -quiet`, `display-setup-script`), installs `/usr/local/bin/lumen-xroot-backdrop`, neutralises `plymouth-quit.service` for `--retain-splash`, caps `session-*.scope` stop timeout at 3s, builds/installs `/usr/local/lib/lumen-greeter-transparent.so`, and installs `/usr/local/bin/lumen-greeter-wrapper` plus `/var/lib/lightdm/.config/gtk-3.0/gtk.css`.
  - Individual stages (run in this order if applying manually): `grub/install-root.sh` → `plymouth/install-root.sh` → `login/install-root.sh` (the login stage needs the installed Plymouth boot backdrop).
  - Runtime prerequisites: Arch/EndeavourOS with GRUB, dracut, Plymouth, LightDM + `lightdm-webkit2-greeter`, `feh`, `gcc`, `binutils` (`nm`) and `python3`; `pkexec` for the root apply. `node` + Playwright are only needed when regenerating image assets.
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

- `previews/grub-preview.png` is a real GRUB 2.16 render captured from QEMU at 1920x1080 with a 13-entry test menu (scrollbar and long entry names included) — not a browser mock. The theme uses integer percentages only (GRUB rejects fractional percentages), crisp **DejaVu Sans Regular 20 / Bold 20** menu text, **DejaVu Sans Regular 16** timeout label and **Terminus Regular 16** styled terminal text (vendored under `grub/fonts/` and copied to `grub/theme/` by the generator), flat-edged 3-slice row pixmaps, baked footer hints, and full-screen solid-ink terminal geometry so GRUB's `Loading Linux…` output no longer appears in a floating box over the wallpaper. A generated `loading.jpg` matches Plymouth's boot frame so the GRUB → kernel handoff stays visually continuous.
- `plymouth/theme/` is the primary `two-step` C-plugin theme (`lumen`): 1920x1080 RGBA background with cream loader capsule and ink caption pill, 36 RGBA coral-dot throbber frames (30 fps over 1.2s), and live per-mode `Title` captions `Starting up` (boot-up), `Restarting` (reboot) and `Shutting down` (shutdown) in Noto Sans 24px white — no caption is baked into the live background. `plymouth/static/` is the native static fallback (`lumen-static`, animation off) with the same live captions and a pre-composed `backdrop.png` boot frame used for GRUB `loading.jpg`, the X root backdrop and the greeter pre-paint background. The installer configures dracut `force_drivers+=" amdgpu "` (early KMS) and includes `two-step.so`, `label-freetype.so`, the Noto Sans font and both themes in the initramfs.
- `previews/plymouth-preview.png` is a visual render preview under Xvfb; the installed theme is the built-in `two-step` C plugin, so it has no runtime script-plugin dependency.
- LightDM handoff (`login/`): reuses Plymouth's active VT (`minimum-vt=1`), starts Xorg with `-background none -quiet`, lets LightDM deactivate Plymouth and quit it with `--retain-splash` after X is ready, paints the exact boot frame via `lumen-xroot-backdrop` (`feh`), and launches `lightdm-webkit2-greeter` through `lumen-greeter-wrapper`. The wrapper points GTK at `/var/lib/lightdm/.config/gtk-3.0/gtk.css` (Lumen boot frame as the window background) and preloads `login/greeter-transparent.c` (compiled to `/usr/local/lib/lumen-greeter-transparent.so`), which makes WebKit's pre-paint background transparent instead of opaque black — removing the greeter's black startup window without modifying any Lumen greeter theme file.
- All Plymouth PNGs are RGBA; Plymouth's image loader silently rejects RGB-only PNGs.

## Backups

- Root boot snapshots: `/var/backups/lumen-suite/boot-<stamp>/` (consolidated pre-change snapshot)
- Root stage backups: `/var/backups/lumen-suite/{grub,plymouth}-<stamp>/`
- User config backups: `backups/user-<stamp>/` (recorded in `.last-user-backup`)
- Devtools config backups: `backups/devtools-<stamp>/`
- Plasma backups: `plasma/backups/` (recorded in `plasma/.last-backup`); greeter theme backups stay in the greeter theme repository.

## Notes

- Reboot to see the GRUB theme, Plymouth boot splash, and the Lumen lock screen/splash at next login.
- GRUB/Plymouth TTY recovery: boot any entry with `e`, or from a TTY restore the snapshot printed by `apply-boot.sh` (`grub.default`, `grub.cfg`, `plymouthd.conf`, `initramfs-*.img`).
- Restart Firefox after applying the Firefox profile CSS.
- Chrome does not allow config-file theme installation; load `browsers/chrome/lumen-theme/` as an unpacked theme in `chrome://extensions` (Developer mode).
- Fastfetch, btop and Dolphin configs are staged and activate once those applications are installed.
- Alt+Tab layout is a KWin QML package; restart/reconfigure KWin after installing it to pick it up.
