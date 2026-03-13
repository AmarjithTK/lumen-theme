# Lumen Lock Screen

Look-and-feel package `org.lumen.desktop` now includes `contents/lockscreen/`, based on the stock KDE lockscreen QML and restyled:

- Teal paper-cut sunrise wallpaper (`lumen-wallpaper.jpg`)
- Ink scrim that deepens when the unlock prompt is shown
- Lumen wordmark in cream at top-left
- Coral accent / cream surfaces inherited from the Lumen color scheme and Onest font
- Clock, password field, media controls and user unlock flow preserved from the KDE implementation

Configured via `kscreenlockerrc [Greeter] Theme=org.lumen.desktop` and matching look-and-feel defaults. QML passed `qmllint`.
