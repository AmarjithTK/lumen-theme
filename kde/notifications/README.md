# Lumen Notification Styling

Desktop notifications and tooltips use the Lumen Plasma style assets:

- `dialogs/background.svgz` and `widgets/background.svgz` — cream panels with warm line borders and 0.96 opacity
- `widgets/tooltip.svgz` — cream tooltip surface with ink text
- Lumen color scheme — coral focus/accent, ink foreground
- Lumen sound theme `Lumen` (17 soft OGG chimes) configured through `xsettingsd`, GTK settings and `kdeglobals` keys `SoundTheme` / `SoundThemeName`

Plasma notification popups inherit these theme resources automatically, so no applet override is required.
