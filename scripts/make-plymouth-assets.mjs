#!/usr/bin/env node
/**
 * Builds the Lumen Plymouth themes using the built-in two-step C plugin
 * (the same proven plugin used by bgrt / spinner / debian-logo):
 *
 *  - theme/background.png: 1920x1080 RGBA static Lumen splash
 *    (teal wallpaper + cream loader capsule + ink title pill; the actual
 *    "Starting up" / "Restarting" / "Shutting down" caption is drawn live
 *    by two-step's white Title label per boot mode so it is never wrong).
 *  - theme/throbber-0..35.png: transparent 184x56 RGBA coral-dot pulse frames
 *    animated by two-step as a centered throbber
 *  - static/background.png: 1920x1080 RGBA static fallback image including the
 *    baked dots frame, used by the lumen-static fallback theme if the primary
 *    theme fails to load (its caption is also drawn live by two-step).
 *  - static/backdrop.png: the boot-up frame with "Starting up" baked in, used
 *    for the GRUB loading backdrop, the LightDM X root backdrop and the GTK
 *    greeter pre-paint window background, matching the live Plymouth frame.
 *
 * No script plugin, no Image.Scale, no runtime font dependency beyond
 * Plymouth's bundled Noto Sans: even if the animation frames fail, the static
 * background image still appears. If the primary theme itself fails to load,
 * Plymouth falls back natively via /usr/share/plymouth/plymouthd.defaults to
 * lumen-static (two-step + static image).
 */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { chromium } from '../../lumen-greeter/node_modules/playwright/index.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const OUT = path.join(ROOT, 'plymouth/theme');
const STATIC_OUT = path.join(ROOT, 'plymouth/static');
const WALLPAPER = path.resolve(ROOT, 'plasma/theme/wallpapers/Lumen/contents/images/1920x1080.jpg');
const NOTO = '/usr/share/fonts/noto/NotoSans-Regular.ttf';

fs.mkdirSync(OUT, { recursive: true });
fs.mkdirSync(STATIC_OUT, { recursive: true });
for (const dir of [OUT, STATIC_OUT]) {
  for (const entry of fs.readdirSync(dir)) {
    if (/\.(png|jpg|jpeg)$/i.test(entry)) fs.rmSync(path.join(dir, entry), { force: true });
  }
}

function findChrome() {
  const base = path.join(os.homedir(), '.cache', 'ms-playwright');
  if (!fs.existsSync(base)) return undefined;
  const dirs = fs.readdirSync(base).filter((d) => /^chromium-\d+$/.test(d)).sort().reverse();
  for (const dir of dirs) {
    for (const rel of ['chrome-linux64/chrome', 'chrome-linux/chrome']) {
      const candidate = path.join(base, dir, rel);
      if (fs.existsSync(candidate)) return candidate;
    }
  }
  return undefined;
}

const b64 = (file) => fs.readFileSync(file).toString('base64');
const bgB64 = b64(WALLPAPER);

const browser = await chromium.launch({ executablePath: findChrome(), headless: true });

/* ---------- 1. wallpaper + title pill frame (1920x1080 opaque) ---------- */
{
  const ctx = await browser.newContext({ viewport: { width: 1920, height: 1080 }, deviceScaleFactor: 1 });
  const page = await ctx.newPage();
  const html = `<!doctype html><html><head><meta charset="utf-8"><style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html, body { width: 1920px; height: 1080px; overflow: hidden; background: #071f1c; }
  .stage { position: relative; width: 1920px; height: 1080px; overflow: hidden; }
  .bg { position: absolute; inset: 0; background: url(data:image/jpeg;base64,${bgB64}) center/cover no-repeat; }
  .veil { position: absolute; inset: 0; background:
    radial-gradient(60% 55% at 50% 46%, rgba(255,255,255,.10) 0%, rgba(255,255,255,0) 70%),
    linear-gradient(180deg, rgba(6,29,26,.08) 0%, rgba(6,29,26,0) 26%, rgba(6,29,26,0) 70%, rgba(6,29,26,.18) 100%); }
  .birds { position: absolute; right: 86px; top: 88px; width: 190px; height: 100px; opacity: .60; }
  .title-pill { position: absolute; left: 832px; top: 552px; width: 256px; height: 48px; border-radius: 24px;
    background: rgba(23,37,31,.92); border: 1px solid rgba(255,255,255,.16);
    box-shadow: 0 14px 30px -12px rgba(8,42,37,.42), 0 6px 14px -8px rgba(8,42,37,.28), inset 0 1px 0 rgba(255,255,255,.14); }
  </style></head><body><div class="stage">
    <div class="bg"></div><div class="veil"></div>
    <svg class="birds" viewBox="0 0 190 100" fill="none" aria-hidden="true">
      <path d="M8 48c13-15 28-15 40 0 12-15 27-15 40 0" stroke="#143a33" stroke-width="3.4" stroke-linecap="round"/>
      <path d="M106 22c9-10 19-10 27 0 8-10 18-10 27 0" stroke="#143a33" stroke-width="2.8" stroke-linecap="round"/>
    </svg>
    <div class="title-pill"></div>
  </div></body></html>`;
  await page.setContent(html, { waitUntil: 'load' });
  await page.waitForTimeout(150);
  const bgPath = path.join(OUT, 'background.png');
  await page.screenshot({ path: bgPath, type: 'png' });
  execFileSync('python3', ['-c', `from PIL import Image; p=${JSON.stringify(bgPath)}; Image.open(p).convert('RGBA').save(p)`]);
  await ctx.close();
}
console.log('wallpaper + title pill base rendered');

/* ---------- 2. loader capsule (260x150 RGBA; caption is live) ---------- */
const loaderPath = path.join(OUT, '_loader-base.png');
{
  const ctx = await browser.newContext({ viewport: { width: 260, height: 150 }, deviceScaleFactor: 1 });
  const page = await ctx.newPage();
  const html = `<!doctype html><html><head><meta charset="utf-8"><style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html, body { width: 260px; height: 150px; overflow: hidden; background: transparent; }
  .pill { position: absolute; left: 38px; top: 24px; width: 184px; height: 56px; border-radius: 28px;
    background: rgba(252,249,244,.95); border: 1px solid rgba(255,255,255,.96);
    box-shadow: 0 22px 48px -14px rgba(8,42,37,.38), 0 8px 16px -6px rgba(8,42,37,.20), inset 0 1px 0 rgba(255,255,255,.9); }
  </style></head><body><div class="pill"></div></body></html>`;
  await page.setContent(html, { waitUntil: 'load' });
  await page.waitForTimeout(100);
  await page.screenshot({ path: loaderPath, type: 'png', omitBackground: true });
  execFileSync('python3', ['-c', `from PIL import Image; p=${JSON.stringify(loaderPath)}; Image.open(p).convert('RGBA').save(p)`]);
  await ctx.close();
}
await browser.close();

/* ---------- 3. throbber frames + static composites + baked backdrop ---------- */
const py = `
from PIL import Image, ImageDraw, ImageFont
import math, os
out = ${JSON.stringify(OUT)}
static_out = ${JSON.stringify(STATIC_OUT)}
noto = ${JSON.stringify(NOTO)}
W, H, SS, N = 184, 56, 4, 36
centers_x = [W / 2 - 28, W / 2, W / 2 + 28]
center_y = H / 2
radius = 6.5
for i in range(N):
    im = Image.new('RGBA', (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    phase = 2 * math.pi * i / N
    for k in range(3):
        wave = 0.5 + 0.5 * math.cos(phase - k * 2 * math.pi / 3)
        pulse = wave * wave
        alpha = int(round(255 * (0.22 + 0.78 * pulse)))
        r = radius * (0.88 + 0.16 * pulse) * SS
        x = centers_x[k] * SS
        y = center_y * SS
        d.ellipse((x - r, y - r, x + r, y + r), fill=(231, 91, 58, alpha))
    im.resize((W, H), Image.Resampling.LANCZOS).save(os.path.join(out, 'throbber-%d.png' % i))

# Compose the full static background: wallpaper + title pill + centered loader capsule.
# No caption is baked in: two-step renders the live Title label (white) on top.
bg = Image.open(os.path.join(out, 'background.png')).convert('RGBA')
base = Image.open(os.path.join(out, '_loader-base.png')).convert('RGBA')
bg.alpha_composite(base, (830, 465))
bg.save(os.path.join(out, 'background.png'))

# Static fallback image: same splash with dots frame 0 baked in (no dependency on throbber)
dots0 = Image.open(os.path.join(out, 'throbber-0.png')).convert('RGBA')
fallback = bg.copy()
fallback.alpha_composite(dots0, (868, 489))
fallback.save(os.path.join(static_out, 'background.png'))

# Boot-up frame with the live title baked in at the exact label geometry
# (TitleFont=Noto Sans 24px, label top y=556, ascender=26 -> baseline=582).
backdrop = fallback.copy()
font = ImageFont.truetype(noto, 24)
text = 'Starting up'
text_width = font.getlength(text)
draw = ImageDraw.Draw(backdrop)
draw.text(((1920 - text_width) / 2, 582), text, font=font, fill=(255, 255, 255, 255), anchor='ls')
backdrop.save(os.path.join(static_out, 'backdrop.png'))

# two-step requires lock.png + entry.png + bullet.png to load a view (even if
# unused in normal boot); box/keymap images are optional. Tiny transparent
# placeholders keep the load path simple and deterministic.
for d in (out, static_out):
    for name in ('lock.png', 'entry.png', 'bullet.png', 'box.png', 'keyboard.png', 'keymap-render.png', 'capslock.png'):
        Image.new('RGBA', (1, 1), (0, 0, 0, 0)).save(os.path.join(d, name))
`;
execFileSync('python3', ['-c', py]);
fs.rmSync(loaderPath, { force: true });
console.log('background.png (live-title primary splash), throbber-0..35.png, static/background.png fallback, static/backdrop.png baked boot frame');
