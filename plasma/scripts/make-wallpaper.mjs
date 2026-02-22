#!/usr/bin/env node
/**
 * Renders the Lumen Sunrise wallpaper in its teal palette.
 * Uses the Lumen greeter's authored paper-cut backdrop and recolours its sky,
 * sun and waves to teal/aqua while keeping the Lumen composition and cream highlights.
 *
 * Usage: node scripts/make-wallpaper.mjs [output.jpg]
 */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { chromium } from '../../../lumen-greeter/node_modules/playwright/index.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const OUT = path.resolve(process.argv[2] || path.join(ROOT, 'theme/wallpapers/Lumen/contents/images/1920x1080.jpg'));
const GREETER = path.resolve(ROOT, '../../lumen-greeter/dist/index.html');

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

const browser = await chromium.launch({ executablePath: findChrome(), headless: true });
const context = await browser.newContext({ viewport: { width: 1920, height: 1080 }, deviceScaleFactor: 1 });
const page = await context.newPage();
await page.goto(`file://${GREETER}`, { waitUntil: 'load' });
await page.evaluate(() => document.fonts.ready);

await page.evaluate(() => {
  document.querySelector('.page').style.display = 'none';
  document.body.style.overflow = 'hidden';

  const style = document.createElement('style');
  style.textContent = `
    .backdrop { background: #eaf7f4 !important; }
    .backdrop__sky {
      background:
        radial-gradient(90% 72% at 94% -4%, #9cd6da 0%, rgba(156, 214, 218, 0) 60%),
        radial-gradient(64% 54% at 46% 2%, rgba(221, 250, 242, .92) 0%, rgba(221, 250, 242, 0) 68%),
        linear-gradient(126deg, #f6fbf8 0%, #e6f4ef 34%, #bfe9e2 62%, #9ed0d4 100%) !important;
    }
    .backdrop__sun {
      background: radial-gradient(circle at 36% 30%, #e8fffb 0%, #b9f3ea 21%, #7fdcd0 45%, #3fb7ae 67%, #1f8f8a 89%, #146d6a 100%) !important;
      box-shadow:
        0 0 120px 40px rgba(79, 183, 174, .38),
        0 0 300px 130px rgba(127, 220, 208, .24) !important;
    }
    .backdrop__glow {
      background:
        radial-gradient(70% 55% at 78% 46%, rgba(236, 255, 250, .34) 0%, rgba(236, 255, 250, 0) 70%),
        linear-gradient(180deg, rgba(6, 30, 28, 0) 56%, rgba(6, 30, 28, .26) 78%, rgba(6, 30, 28, .72) 100%) !important;
    }
  `;
  document.head.appendChild(style);

  const gradients = {
    gPlum: ['#3D6F82', '#5A94A3', '#9CCFD1'],
    gApricot: ['#BFF3EA', '#7FDCD0', '#4DBBB4'],
    gCoral: ['#2FA89F', '#1C8883', '#116965'],
    gTeal: ['#1E5045', '#143A33', '#0C2722'],
  };
  for (const [id, colors] of Object.entries(gradients)) {
    document.querySelectorAll(`#${id} stop`).forEach((stop, index) => {
      stop.setAttribute('stop-color', colors[index]);
    });
  }
  const strokes = { '#FFF6E6': '#F2FFFB', '#FFE0C2': '#D6FBF4', '#FFE9CF': '#E6FFF9' };
  document.querySelectorAll('.backdrop__waves path[stroke]').forEach((p) => {
    const color = (p.getAttribute('stroke') || '').toUpperCase();
    if (strokes[color]) p.setAttribute('stroke', strokes[color]);
  });
});

await page.waitForTimeout(700);
await page.screenshot({ path: OUT, type: 'jpeg', quality: 92 });
await browser.close();
console.log(`Wrote ${OUT}`);
