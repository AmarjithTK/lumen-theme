#!/usr/bin/env node
/**
 * Builds the Lumen Plymouth theme assets (script plugin).
 *
 * Proven-pattern design:
 *  - background.png: full-bleed 1920x1080 RGBA teal paper-cut sunrise wallpaper
 *    (the script crops/scales it to the live Plymouth window size)
 *  - loader-{boot,shutdown,reboot}.png: transparent 260x150 RGBA composition with
 *    a centered cream capsule and a baked Bricolage caption
 *  - dots-00..35.png: transparent 184x56 RGBA frame sequence for a smooth
 *    1.2 second coral pulse at 30 fps (no flat 3-frame jumps)
 *
 * All PNGs are RGBA: Plymouth's image loader silently rejects RGB-only PNGs,
 * which aborts the script after the background colours are painted.
 */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { chromium } from '../../lumen-greeter/node_modules/playwright/index.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const OUT = path.join(ROOT, 'plymouth/theme');
const FONT_DIR = path.resolve(ROOT, 'plasma/theme/fonts');
const WALLPAPER = path.resolve(ROOT, 'plasma/theme/wallpapers/Lumen/contents/images/1920x1080.jpg');

fs.mkdirSync(OUT, { recursive: true });
for (const entry of fs.readdirSync(OUT)) {
  if (/\.(png|jpg|jpeg)$/i.test(entry)) fs.rmSync(path.join(OUT, entry), { force: true });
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
const fontBricolage = b64(path.join(FONT_DIR, 'BricolageGrotesque.ttf'));
const bgB64 = b64(WALLPAPER);
const convertRgba = (file) =>
  execFileSync('python3', ['-c', `from PIL import Image; p=${JSON.stringify(file)}; Image.open(p).convert('RGBA').save(p)`]);

const browser = await chromium.launch({ executablePath: findChrome(), headless: true });

/* ---------- background.png (1920x1080 RGBA) ---------- */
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
  </style></head><body><div class="stage">
    <div class="bg"></div><div class="veil"></div>
    <svg class="birds" viewBox="0 0 190 100" fill="none" aria-hidden="true">
      <path d="M8 48c13-15 28-15 40 0 12-15 27-15 40 0" stroke="#143a33" stroke-width="3.4" stroke-linecap="round"/>
      <path d="M106 22c9-10 19-10 27 0 8-10 18-10 27 0" stroke="#143a33" stroke-width="2.8" stroke-linecap="round"/>
    </svg>
  </div></body></html>`;
  await page.setContent(html, { waitUntil: 'load' });
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(150);
  const bgPath = path.join(OUT, 'background.png');
  await page.screenshot({ path: bgPath, type: 'png' });
  convertRgba(bgPath);
  await ctx.close();
}
console.log('background.png (1920x1080 RGBA)');

/* ---------- loader-{boot,shutdown,reboot}.png (260x150 RGBA) ---------- */
const captions = { boot: 'Starting up', shutdown: 'Shutting down', reboot: 'Restarting' };
for (const [mode, caption] of Object.entries(captions)) {
  const ctx = await browser.newContext({ viewport: { width: 260, height: 150 }, deviceScaleFactor: 1 });
  const page = await ctx.newPage();
  const html = `<!doctype html><html><head><meta charset="utf-8"><style>
  @font-face { font-family: Bricolage; src: url(data:font/ttf;base64,${fontBricolage}) format('truetype'); font-weight: 100 900; }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html, body { width: 260px; height: 150px; overflow: hidden; background: transparent; }
  .pill { position: absolute; left: 38px; top: 24px; width: 184px; height: 56px; border-radius: 28px;
    background: rgba(252,249,244,.95); border: 1px solid rgba(255,255,255,.96);
    box-shadow: 0 22px 48px -14px rgba(8,42,37,.38), 0 8px 16px -6px rgba(8,42,37,.20), inset 0 1px 0 rgba(255,255,255,.9); }
  .cap { position: absolute; left: 0; top: 101px; width: 260px; text-align: center;
    font-family: Bricolage, sans-serif; font-weight: 600; font-size: 24px; letter-spacing: -.4px; line-height: 28px; color: rgba(23,37,31,.86); }
  </style></head><body><div class="pill"></div><div class="cap">${caption}</div></body></html>`;
  await page.setContent(html, { waitUntil: 'load' });
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(100);
  const out = path.join(OUT, `loader-${mode}.png`);
  await page.screenshot({ path: out, type: 'png', omitBackground: true });
  convertRgba(out);
  await ctx.close();
}
console.log('loader-boot.png, loader-shutdown.png, loader-reboot.png (RGBA)');

await browser.close();

/* ---------- dots-NN.png: 36 smooth frames, 184x56 RGBA ---------- */
const py = `
from PIL import Image, ImageDraw
import math, os
out = ${JSON.stringify(OUT)}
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
    im.resize((W, H), Image.Resampling.LANCZOS).save(os.path.join(out, 'dots-%02d.png' % i))
`;
execFileSync('python3', ['-c', py]);
console.log('dots-00.png..dots-35.png (184x56 RGBA, 30 fps / 1.2s loop)');
console.log('Done. Validate with the userns X11 Plymouth harness.');
