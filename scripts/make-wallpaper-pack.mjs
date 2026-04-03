#!/usr/bin/env node
/**
 * Generates the Lumen wallpaper pack from the greeter's paper-cut backdrop:
 * Teal, Dusk, Mint, Dawn — each as a KDE wallpaper package under wallpapers/.
 */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { chromium } from '../../lumen-greeter/node_modules/playwright/index.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const GREETER = path.resolve(ROOT, '../lumen-greeter/dist/index.html');
const OUT = path.join(ROOT, 'wallpapers');
const PREV = path.join(OUT, 'previews');
fs.mkdirSync(PREV, { recursive: true });

function findChrome() {
  const base = path.join(os.homedir(), '.cache', 'ms-playwright');
  const dirs = fs.readdirSync(base).filter((d) => /^chromium-\d+$/.test(d)).sort().reverse();
  for (const dir of dirs) for (const rel of ['chrome-linux64/chrome', 'chrome-linux/chrome']) {
    const c = path.join(base, dir, rel); if (fs.existsSync(c)) return c;
  }
}

const variants = {
  Teal: null, // existing teal palette from make-wallpaper.mjs
  Dawn: [], // original warm Lumen backdrop (no recolor)
  Dusk: {
    css: `
      .backdrop { background: #071b19 !important; }
      .backdrop__sky {
        background:
          radial-gradient(90% 72% at 94% -4%, #1b4650 0%, rgba(27, 70, 80, 0) 60%),
          radial-gradient(64% 54% at 46% 2%, rgba(70, 140, 134, .55) 0%, rgba(70, 140, 134, 0) 68%),
          linear-gradient(126deg, #0d2a28 0%, #0b2422 34%, #123c3b 62%, #1b5154 100%) !important;
      }
      .backdrop__sun {
        background: radial-gradient(circle at 36% 30%, #d9fff9 0%, #8ee7dc 18%, #4dc6ba 42%, #209a92 66%, #126b69 88%, #0d4f50 100%) !important;
        box-shadow:
          0 0 120px 40px rgba(47, 168, 159, .30),
          0 0 300px 130px rgba(90, 198, 186, .16) !important;
      }
      .backdrop__glow {
        background:
          radial-gradient(70% 55% at 78% 46%, rgba(190, 255, 245, .12) 0%, rgba(190, 255, 245, 0) 70%),
          linear-gradient(180deg, rgba(3, 18, 17, 0) 50%, rgba(3, 18, 17, .34) 78%, rgba(3, 18, 17, .82) 100%) !important;
      }`,
    gradients: { gPlum: ['#1C3E52', '#2A5968', '#4F8790'], gApricot: ['#4FA8A6', '#2D8485', '#1C6367'], gCoral: ['#166B6B', '#0F5154', '#0A3C40'], gTeal: ['#0E2F2D', '#092220', '#051614'] },
    strokes: { '#FFF6E6': '#D6FBF4', '#FFE0C2': '#A9E8DF', '#FFE9CF': '#C8F7F0' },
  },
  Mint: {
    css: `
      .backdrop { background: #effbf7 !important; }
      .backdrop__sky {
        background:
          radial-gradient(90% 72% at 94% -4%, #b9e8e6 0%, rgba(185, 232, 230, 0) 60%),
          radial-gradient(64% 54% at 46% 2%, rgba(240, 255, 250, .94) 0%, rgba(240, 255, 250, 0) 68%),
          linear-gradient(126deg, #f8fefb 0%, #edf8f2 34%, #d3f0e8 62%, #b5dfe0 100%) !important;
      }
      .backdrop__sun {
        background: radial-gradient(circle at 36% 30%, #f4fffb 0%, #c9f5ec 22%, #93e7da 46%, #5ed2c4 68%, #35b5a9 90%, #24938c 100%) !important;
        box-shadow:
          0 0 120px 40px rgba(109, 214, 200, .34),
          0 0 300px 130px rgba(155, 231, 218, .24) !important;
      }
      .backdrop__glow {
        background:
          radial-gradient(70% 55% at 78% 46%, rgba(245, 255, 251, .38) 0%, rgba(245, 255, 251, 0) 70%),
          linear-gradient(180deg, rgba(6, 30, 28, 0) 56%, rgba(6, 30, 28, .20) 78%, rgba(6, 30, 28, .62) 100%) !important;
      }`,
    gradients: { gPlum: ['#4C8D9C', '#6CB4B8', '#A7DFE0'], gApricot: ['#D5F8F1', '#A2E8DE', '#6FD4C8'], gCoral: ['#4DC2B5', '#2FA99F', '#1D8884'], gTeal: ['#1E5E55', '#15463F', '#0C2E2B'] },
    strokes: { '#FFF6E6': '#FFFFFF', '#FFE0C2': '#E4FFFA', '#FFE9CF': '#F4FFFC' },
  },
};

const browser = await chromium.launch({ executablePath: findChrome(), headless: true });
const context = await browser.newContext({ viewport: { width: 1920, height: 1080 }, deviceScaleFactor: 1 });
const page = await context.newPage();

for (const [name, variant] of Object.entries(variants)) {
  const id = `Lumen${name}`;
  const dir = path.join(OUT, id, 'contents', 'images');
  fs.mkdirSync(dir, { recursive: true });

  await page.goto(`file://${GREETER}`, { waitUntil: 'load' });
  await page.evaluate(() => document.fonts.ready);
  await page.evaluate((variant) => {
    document.querySelector('.page').style.display = 'none';
    document.body.style.overflow = 'hidden';
    if (!variant || !variant.css) return;
    const style = document.createElement('style');
    style.textContent = variant.css;
    document.head.appendChild(style);
    for (const [gid, colors] of Object.entries(variant.gradients)) {
      document.querySelectorAll(`#${gid} stop`).forEach((stop, index) => stop.setAttribute('stop-color', colors[index]));
    }
    document.querySelectorAll('.backdrop__waves path[stroke]').forEach((p) => {
      const color = (p.getAttribute('stroke') || '').toUpperCase();
      if (variant.strokes[color]) p.setAttribute('stroke', variant.strokes[color]);
    });
  }, variant);
  await page.waitForTimeout(700);

  const jpg = path.join(dir, '1920x1080.jpg');
  await page.screenshot({ path: jpg, type: 'jpeg', quality: 92 });
  const preview = path.join(OUT, id, 'contents', 'screenshot.jpg');
  execFileSync('magick', [jpg, '-resize', '600x338^', '-gravity', 'center', '-extent', '600x338', preview]);
  fs.copyFileSync(preview, path.join(PREV, `${id}.jpg`));

  const pretty = { Teal: 'Lumen Teal', Dawn: 'Lumen Dawn', Dusk: 'Lumen Dusk', Mint: 'Lumen Mint' }[name];
  fs.writeFileSync(path.join(OUT, id, 'metadata.json'), JSON.stringify({
    KPlugin: {
      Authors: [{ Email: 'amarjithraveendran@gmail.com', Name: 'AmarjithTK' }],
      Description: `${pretty} paper-cut sunrise wallpaper`,
      Id: id,
      License: 'MIT',
      Name: pretty,
    },
  }, null, 2) + '\n');
  console.log('wallpaper', id);
}

await browser.close();
fs.rmSync(path.join(OUT, 'README.md'), { force: true });
const lines = [
  '# Lumen Wallpaper Pack',
  '',
  'Four colorways of the Lumen paper-cut sunrise backdrop (1920x1080), each as a KDE wallpaper package:',
  '',
  '| Package | Preview |',
  '|---|---|',
  ...Object.keys(variants).map((name) => `| \`Lumen${name}\` | ![Lumen ${name}](previews/Lumen${name}.jpg) |`),
  '',
  'Install into `~/.local/share/wallpapers/` and select in System Settings → Wallpaper. The applied wallpaper remains **Lumen Teal**.',
  '',
];
fs.writeFileSync(path.join(OUT, 'README.md'), lines.join('\n'));
