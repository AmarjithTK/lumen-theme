#!/usr/bin/env node
/**
 * Builds the Lumen GRUB2 gfxmenu theme.
 *
 * Design + implementation notes (verified by booting the theme in real GRUB
 * under QEMU, not just a browser mock):
 *  - Static Noto Sans PF2 fonts at 16/20 px (Regular 16, Regular 20 + Bold 20)
 *  - Full-bleed 1920x1080 teal paper-cut sunrise background with baked
 *    heading, subtitle, timeout capsule and footer hints
 *  - 3-slice row pixmaps (left cap 22px / stretchable center 32px / right cap 38px,
 *    height 46px) generated from a supersampled full rounded rectangle so the
 *    caps stay flat on the cut edge (GRUB stretches the center slice and the
 *    caps independently; caps whose cut edge is transparent show seams)
 *  - 9-slice scrollbar frame/thumb pixmaps (12x12, 4px slices) rendered with
 *    `scrollbar_thumb_overlay = true` so the coral thumb fits the 12px track
 *  - PNG OS icons under icons/<grub-class>.png; GRUB only looks up entry
 *    classes, so entries without --class simply keep the reserved icon slot
 *  - Baked footer hints avoid missing glyphs (GRUB PF2 arrows rendered as tofu)
 */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { chromium } from '../../lumen-greeter/node_modules/playwright/index.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const OUT = path.join(ROOT, 'grub/theme');
const FONT_DIR = path.resolve(ROOT, 'plasma/theme/fonts');
const WALLPAPER = path.resolve(ROOT, 'plasma/theme/wallpapers/Lumen/contents/images/1920x1080.jpg');
const NOTO = '/usr/share/fonts/noto/NotoSans-Regular.ttf';
const NOTO_BOLD = '/usr/share/fonts/noto/NotoSans-Bold.ttf';

fs.rmSync(OUT, { recursive: true, force: true });
fs.mkdirSync(path.join(OUT, 'icons'), { recursive: true });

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

/* ---------- Static Noto Sans PF2 fonts ---------- */
const fontJobs = [
  [16, 'noto-16.pf2', NOTO],
  [20, 'noto-20.pf2', NOTO],
  [20, 'noto-bold-20.pf2', NOTO_BOLD],
];
for (const [size, file, ttf] of fontJobs) {
  const target = path.join(OUT, file);
  execFileSync('grub-mkfont', ['-s', String(size), '-o', target, ttf], { stdio: 'ignore' });
  if (!fs.existsSync(target)) throw new Error(`Missing generated font ${file}`);
}
console.log('fonts: noto-16.pf2, noto-20.pf2, noto-bold-20.pf2');

/* ---------- Row + scrollbar pixmap slices (supersampled PIL) ---------- */
const pythonSlices = `
from PIL import Image, ImageDraw
import os

OUT = ${JSON.stringify(OUT)}
H = 46
SS = 4  # supersample for clean rounded corners / chevron
L, R, CW = 22, 38, 32
FULLW = 600

def full_row(fill, border=None, border_w=0, radius=17, chevron=False):
    w, h = FULLW * SS, H * SS
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = radius * SS
    if border_w:
        d.rounded_rectangle((0, 0, w - 1, h - 1), radius=r, fill=fill,
                            outline=border, width=border_w * SS)
    else:
        d.rounded_rectangle((0, 0, w - 1, h - 1), radius=r, fill=fill)
    if chevron:
        cx = w - 19 * SS
        cy = h // 2
        pts = [(cx - 3 * SS, cy - 5 * SS), (cx + 2 * SS, cy), (cx - 3 * SS, cy + 5 * SS)]
        col = (250, 140, 105, 255)
        d.line(pts, fill=col, width=3 * SS, joint='curve')
        for px, py in (pts[0], pts[-1]):
            rr = 1.5 * SS
            d.ellipse((px - rr, py - rr, px + rr, py + rr), fill=col)
    return im

def save_slices(prefix, im):
    w, h = im.size
    left = im.crop((0, 0, L * SS, h)).resize((L, H), Image.Resampling.LANCZOS)
    right = im.crop((w - R * SS, 0, w, h)).resize((R, H), Image.Resampling.LANCZOS)
    cx = w // 2 - (CW * SS) // 2
    center = im.crop((cx, 0, cx + CW * SS, h)).resize((CW, H), Image.Resampling.LANCZOS)
    left.save(os.path.join(OUT, prefix + '_w.png'))
    center.save(os.path.join(OUT, prefix + '_c.png'))
    right.save(os.path.join(OUT, prefix + '_e.png'))

save_slices('item', full_row((246, 241, 233, 255), (228, 219, 205, 255), 2))
save_slices('select', full_row((23, 37, 31, 255), None, 0, chevron=True))

def save_nine(prefix, fill, border, border_w, size=12, radius=6, corner=4):
    w = size * SS
    im = Image.new('RGBA', (w, w), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if border_w:
        d.rounded_rectangle((0, 0, w - 1, w - 1), radius=radius * SS, fill=fill,
                            outline=border, width=border_w * SS)
    else:
        d.rounded_rectangle((0, 0, w - 1, w - 1), radius=radius * SS, fill=fill)
    c = corner * SS
    boxes = {
        'nw': (0, 0, c, c), 'n': (c, 0, w - c, c), 'ne': (w - c, 0, w, c),
        'w': (0, c, c, w - c), 'c': (c, c, w - c, w - c), 'e': (w - c, c, w, w - c),
        'sw': (0, w - c, c, w), 's': (c, w - c, w - c, w), 'se': (w - c, w - c, w, w),
    }
    for name, box in boxes.items():
        piece = im.crop(box).resize((corner, corner), Image.Resampling.LANCZOS)
        piece.save(os.path.join(OUT, prefix + '_' + name + '.png'))

save_nine('scrollbar_frame', (238, 230, 219, 255), (219, 209, 195, 255), 1)
save_nine('scrollbar_thumb', (231, 91, 58, 255), (185, 67, 37, 255), 1)
`;
execFileSync('python3', ['-c', pythonSlices]);
console.log('pixmaps: item_*.png, select_*.png, scrollbar_*.png');

/* ---------- 32x32 entry icons (icons/<grub-class>.png) ---------- */
const iconSvg = {
  sunrise:
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect x="0.75" y="0.75" width="30.5" height="30.5" rx="9.5" fill="#fffcf8" stroke="#d8cebe" stroke-width="1.5"/><circle cx="16" cy="14.5" r="4.3" fill="#e75b3a"/><path d="M6.5 20.8h19" stroke="#17251f" stroke-width="2.2" stroke-linecap="round"/><path d="M7.4 25.2c2.9-2.2 5.8-2.2 8.6 0s5.8 2.2 8.6 0" fill="none" stroke="#2a9d94" stroke-width="2.2" stroke-linecap="round"/></svg>',
  windows:
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect x="0.75" y="0.75" width="30.5" height="30.5" rx="9.5" fill="#fffcf8" stroke="#d8cebe" stroke-width="1.5"/><rect x="7.4" y="7.4" width="7.6" height="7.6" rx="1.7" fill="#2a9d94"/><rect x="17" y="7.4" width="7.6" height="7.6" rx="1.7" fill="#2a9d94"/><rect x="7.4" y="17" width="7.6" height="7.6" rx="1.7" fill="#2a9d94"/><rect x="17" y="17" width="7.6" height="7.6" rx="1.7" fill="#e75b3a"/></svg>',
  submenu:
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect x="0.75" y="0.75" width="30.5" height="30.5" rx="9.5" fill="#fffcf8" stroke="#d8cebe" stroke-width="1.5"/><path d="M7.8 11h16.4M7.8 16h16.4M7.8 21h16.4" stroke="#17251f" stroke-width="2" stroke-linecap="round"/><circle cx="13.2" cy="11" r="2.7" fill="#e75b3a"/><circle cx="20.2" cy="16" r="2.7" fill="#2a9d94"/><circle cx="11.8" cy="21" r="2.7" fill="#e75b3a"/></svg>',
  uefi:
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect x="0.75" y="0.75" width="30.5" height="30.5" rx="9.5" fill="#fffcf8" stroke="#d8cebe" stroke-width="1.5"/><rect x="10.2" y="10.2" width="11.6" height="11.6" rx="2.8" fill="none" stroke="#17251f" stroke-width="2"/><rect x="13.8" y="13.8" width="4.4" height="4.4" rx="1.2" fill="#e75b3a"/><path d="M12.2 7.2v3M16 7.2v3M19.8 7.2v3M12.2 21.8v3M16 21.8v3M19.8 21.8v3M7.2 12.2h3M7.2 16h3M7.2 19.8h3M21.8 12.2h3M21.8 16h3M21.8 19.8h3" stroke="#17251f" stroke-width="1.7" stroke-linecap="round"/></svg>',
  drive:
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect x="0.75" y="0.75" width="30.5" height="30.5" rx="9.5" fill="#fffcf8" stroke="#d8cebe" stroke-width="1.5"/><rect x="6.8" y="10.2" width="18.4" height="11.6" rx="3" fill="none" stroke="#17251f" stroke-width="2"/><path d="M10.6 16h4.2" stroke="#2a9d94" stroke-width="2" stroke-linecap="round"/><circle cx="20.8" cy="16" r="1.6" fill="#e75b3a"/></svg>',
};
const iconSources = {
  endeavouros: 'sunrise',
  'gnu-linux': 'sunrise',
  linux: 'sunrise',
  windows: 'windows',
  submenu: 'submenu',
  uefi: 'uefi',
  uefi_: 'uefi',
  efi: 'uefi',
  unknown: 'uefi',
  'uefi-firmware': 'uefi',
  default: 'uefi',
  kingston: 'drive',
  sandisk: 'drive',
};
for (const [name, src] of Object.entries(iconSources)) {
  const svg = iconSvg[src];
  execFileSync('rsvg-convert', ['-w', '32', '-h', '32', '-o', path.join(OUT, 'icons', `${name}.png`)], { input: svg });
}
console.log(`icons: ${Object.keys(iconSources).join(', ')}`);

/* ---------- Background (1920x1080, baked type + footer hints) ---------- */
const b64 = (file) => fs.readFileSync(file).toString('base64');
const fontBricolage = b64(path.join(FONT_DIR, 'BricolageGrotesque.ttf'));
const fontNoto = b64(NOTO);
const bgB64 = b64(WALLPAPER);

const bgHtml = `<!doctype html><html><head><meta charset="utf-8"><style>
@font-face { font-family: Bricolage; src: url(data:font/ttf;base64,${fontBricolage}) format('truetype'); font-weight: 100 900; }
@font-face { font-family: Noto; src: url(data:font/ttf;base64,${fontNoto}) format('truetype'); }
* { box-sizing: border-box; margin: 0; padding: 0; }
html, body { width: 1920px; height: 1080px; overflow: hidden; background: #071f1c; }
.stage { position: relative; width: 1920px; height: 1080px; font-family: Noto, "DejaVu Sans", sans-serif; }
.bg { position: absolute; inset: 0; background: url(data:image/jpeg;base64,${bgB64}) center/cover no-repeat; }
.bg-veil { position: absolute; inset: 0; background:
  radial-gradient(60% 55% at 50% 46%, rgba(255,255,255,.10) 0%, rgba(255,255,255,0) 70%),
  linear-gradient(180deg, rgba(6,29,26,.08) 0%, rgba(6,29,26,0) 26%, rgba(6,29,26,0) 70%, rgba(6,29,26,.18) 100%); }
.birds { position: absolute; right: 86px; top: 88px; width: 190px; height: 100px; opacity: .60; }
.sheet { position: absolute; left: 360px; top: 128px; width: 1200px; height: 824px; border-radius: 44px; overflow: hidden;
  background: rgba(252,249,244,.95); border: 1px solid rgba(255,255,255,.94);
  box-shadow: 0 0 0 12px rgba(252,249,244,.22), 0 0 0 13px rgba(255,255,255,.22),
    0 0 0 1px rgba(23,37,31,.06), 0 42px 92px -30px rgba(8,42,37,.5), 0 16px 34px -18px rgba(8,42,37,.26), inset 0 1px 0 rgba(255,255,255,.9); }
.inner-wave-a { position: absolute; right: -110px; bottom: -170px; width: 560px; height: 380px; border-radius: 50%; background: rgba(42,157,148,.075); transform: rotate(-12deg); }
.inner-wave-b { position: absolute; left: -130px; bottom: -190px; width: 540px; height: 360px; border-radius: 50%; background: rgba(231,91,58,.055); transform: rotate(10deg); }
.heading { position: absolute; left: 360px; top: 200px; width: 1200px; text-align: center;
  font-family: Bricolage, sans-serif; font-weight: 600; font-size: 48px; letter-spacing: -1.5px; line-height: 1.1; color: #17251f; }
.subhead { position: absolute; left: 360px; top: 267px; width: 1200px; text-align: center;
  font-family: Noto, sans-serif; font-size: 17px; line-height: 24px; color: #5b6a63; }
.timeout-pill { position: absolute; left: 840px; top: 901px; width: 240px; height: 34px; border-radius: 17px;
  background: #f2ede4; border: 1px solid #e3dbce; }
.hint { position: absolute; top: 906px; font-size: 15px; line-height: 22px; color: #7b8a83; letter-spacing: .1px; }
.hint.left { left: 470px; text-align: left; }
.hint.right { left: 1220px; width: 230px; text-align: right; }
.kbd { display: inline-block; font-family: "DejaVu Sans", sans-serif; font-size: 14px; color: #5b6a63; }
</style></head><body><div class="stage">
  <div class="bg"></div><div class="bg-veil"></div>
  <svg class="birds" viewBox="0 0 190 100" fill="none" aria-hidden="true">
    <path d="M8 48c13-15 28-15 40 0 12-15 27-15 40 0" stroke="#143a33" stroke-width="3.4" stroke-linecap="round"/>
    <path d="M106 22c9-10 19-10 27 0 8-10 18-10 27 0" stroke="#143a33" stroke-width="2.8" stroke-linecap="round"/>
  </svg>
  <div class="sheet"><div class="inner-wave-a"></div><div class="inner-wave-b"></div></div>
  <div class="heading">What are we booting?</div>
  <div class="subhead">Pick an entry to start your computer</div>
  <div class="timeout-pill"></div>
  <div class="hint left"><span class="kbd">↑ ↓</span>&nbsp;&nbsp;Select</div>
  <div class="hint right">Enter&nbsp;&nbsp;Boot</div>
</div></body></html>`;

const browser = await chromium.launch({ executablePath: findChrome(), headless: true });
const context = await browser.newContext({ viewport: { width: 1920, height: 1080 }, deviceScaleFactor: 1 });
const page = await context.newPage();
await page.setContent(bgHtml, { waitUntil: 'load' });
await page.evaluate(() => document.fonts.ready);
await page.waitForTimeout(200);
await page.screenshot({ path: path.join(OUT, 'background.jpg'), type: 'jpeg', quality: 95 });
await browser.close();
console.log('background: background.jpg');

/* ---------- theme.txt ---------- */
const themeTxt = `# Lumen GRUB2 theme — validated in real GRUB (QEMU) at 1920x1080.
# Integer percentages only: GRUB's theme parser rejects fractional percentages.
# item_padding is outer padding around the whole list, so it is 0; row padding
# comes from the 22px/38px 3-slice caps and item_icon_space.
title-text: ""
desktop-image: "background.jpg"
desktop-color: "#0b2a26"
terminal-font: "Noto Sans Regular 16"

+ boot_menu {
  left = 24%
  top = 29%
  width = 52%
  height = 55%
  item_font = "Noto Sans Regular 20"
  selected_item_font = "Noto Sans Bold 20"
  item_color = "#17251f"
  selected_item_color = "#fcf9f4"
  item_pixmap_style = "item_*.png"
  selected_item_pixmap_style = "select_*.png"
  icon_width = 32
  icon_height = 32
  item_icon_space = 14
  item_height = 46
  item_padding = 0
  item_spacing = 6
  info_font = "Noto Sans Regular 20"
  info_color = "#5b6a63"
  scrollbar = true
  scrollbar_frame = "scrollbar_frame_*.png"
  scrollbar_thumb = "scrollbar_thumb_*.png"
  scrollbar_thumb_overlay = true
  scrollbar_width = 12
  scrollbar_left_pad = 10
  scrollbar_right_pad = 4
  scrollbar_top_pad = 0
  scrollbar_bottom_pad = 26
  scrollbar_slice = "center"
}

# Static footer hints and the timeout capsule are baked into background.jpg;
# only the live countdown is rendered by GRUB.
+ label {
  left = 40%
  top = 84%
  width = 20%
  align = "center"
  id = "__timeout__"
  text = "Booting in %d seconds"
  color = "#5b6a63"
  font = "Noto Sans Regular 16"
}
`;
fs.writeFileSync(path.join(OUT, 'theme.txt'), themeTxt);
console.log('theme.txt written');
console.log('Done. Validate with grub-mkrescue + QEMU, not a browser mock.');
