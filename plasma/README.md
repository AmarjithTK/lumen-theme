# Lumen for KDE Plasma

A daylight, paper-cut KDE Plasma 6 global theme matching the [Lumen LightDM WebKit2 greeter](https://github.com/AmarjithTK/lightdm-webkit2-theme-lumen).

![Lumen Plasma preview](previews/preview.png)

## What's included

- **Color scheme** — `LumenLight`: ink `#17251f`, warm cream surfaces (`#fcf9f4`, `#fbf6ee`, `#f2ede4`), coral accent `#e75b3a`.
- **Plasma style** — `Lumen`, a recoloured Breeze-derived desktop theme with cream popups/panels, warm lines and coral highlights.
- **Window decoration** — Aurorae theme `Lumen`: cream titlebar, taller title area, centered ink title, window controls on the **right** (minimize, maximize, coral close).
- **Global theme** — `org.lumen.desktop` look-and-feel package combining the above with the splash screen, wallpaper, icons (`breeze`), cursor (`breeze_cursors`) and UI style (`Breeze`).
- **Splash screen** — teal paper-cut sunrise wallpaper with the Lumen card, wordmark and three coral loading dots (`splash-preview.png`).
- **Wallpaper** — `Lumen Sunrise` in a teal palette, rendered from the greeter backdrop (`1920x1080`).
- **Fonts** — Onest for UI text and Bricolage Grotesque for the splash wordmark, with OFL license files.

## Install & apply

```bash
./install.sh
```

The script:
1. Backs up `kdeglobals`, `plasmarc`, `kwinrc`, `ksplashrc` and `plasma-org.kde.plasma.desktop-appletsrc` to `backups/<timestamp>/` and records `.last-backup` (the first pre-Lumen backup is preserved on reinstall).
2. Copies the theme files to `~/.local/share/` (`plasma/desktoptheme/Lumen`, `plasma/look-and-feel/org.lumen.desktop`, `aurorae/themes/Lumen`, `wallpapers/Lumen`, `color-schemes/LumenLight.colors`, `fonts/lumen/`).
3. Refreshes caches and applies `org.lumen.desktop`, `LumenLight` with coral accent, Onest fonts, Aurorae `Lumen`, the wallpaper and the splash configuration live.

## Restore / uninstall

```bash
./restore.sh             # restore the backed-up KDE config
./restore.sh --uninstall # also remove installed Lumen theme files and fonts
```

A panel/desktop refresh may be needed if a widget keeps cached colours.

## Current applied result

- Global theme: `org.lumen.desktop` — Look and Feel `Lumen`
- Color scheme: `LumenLight` with accent `231,91,58`
- Plasma style: `Lumen`
- Window decoration: `org.kde.kwin.aurorae` / `__aurorae__svg__Lumen`, buttons right (`IAX`)
- Splash: `KSplashQML` / `org.lumen.desktop`
- Wallpaper: `~/.local/share/wallpapers/Lumen/contents/images/1920x1080.jpg`
- UI font: Onest; window title font: Onest SemiBold
- Backup: `backups/20261216-170035/`

## Project layout

```text
plasma/
├── install.sh                 install + backup + live apply
├── restore.sh                 restore or --uninstall
├── scripts/
│   ├── generate-theme.mjs    regenerate Plasma style + Aurorae from Breeze/Nordic
│   └── make-wallpaper.mjs    render the teal paper-cut wallpaper from the greeter backdrop
├── theme/
│   ├── colors/LumenLight.colors
│   ├── plasma/desktoptheme/Lumen/
│   ├── plasma/look-and-feel/org.lumen.desktop/
│   ├── aurorae/Lumen/
│   ├── wallpapers/Lumen/
│   └── fonts/
└── previews/                  generated previews (desktop, splash)
```

## Rebuilding the style assets

`scripts/generate-theme.mjs` sources the KDE Breeze default Plasma desktop theme (`/usr/share/plasma/desktoptheme/default`, LGPL) and the locally installed Nordic Aurorae decoration (`~/.local/share/aurorae/themes/Nordic`, GPL-3.0), recolours them to the Lumen palette and writes the generated files under `theme/`.

```bash
node scripts/generate-theme.mjs
node scripts/make-wallpaper.mjs   # re-render the teal wallpaper into theme/wallpapers/Lumen/
```

After regenerating, run `./install.sh` (or copy the updated theme directories into `~/.local/share/`).

## Credits

- Plasma style based on KDE Breeze (LGPL) and recoloured for Lumen.
- Aurorae window decoration derived from Nordic by EliverLara (GPL-3.0), recoloured for Lumen with a taller titlebar and right-side buttons.
- Onest and Bricolage Grotesque fonts under the SIL Open Font License 1.1.
