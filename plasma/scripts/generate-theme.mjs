#!/usr/bin/env node
/**
 * Generates the Lumen Plasma style and Aurorae window decoration.
 *
 * Sources:
 *   - KDE Breeze default Plasma desktop theme (/usr/share/plasma/desktoptheme/default, LGPL)
 *   - Nordic Aurorae decoration (~/.local/share/aurorae/themes/Nordic, GPL-3.0)
 * Both are recoloured to the Lumen palette; generated files live in theme/.
 */
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import os from 'node:os';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const SRC_PLASMA = '/usr/share/plasma/desktoptheme/default';
const SRC_AURORAE = path.join(os.homedir(), '.local/share/aurorae/themes/Nordic');
const OUT_PLASMA = path.join(ROOT, 'theme/plasma/desktoptheme/Lumen');
const OUT_AURORAE = path.join(ROOT, 'theme/aurorae/Lumen');

const plasmaColors = {
  // Breeze blues -> Lumen coral accent
  '#3daee9': '#e75b3a', '#3daee6': '#e75b3a', '#1e92ff': '#b94325',
  '#93cee9': '#f3b7a7', '#1489ff': '#e75b3a', '#2b74c7': '#b94325',
  // Dark surfaces / text -> Lumen ink
  '#232629': '#17251f', '#31363b': '#17251f', '#565c68': '#3e4e47',
  '#7b7c7e': '#5b6a63', '#666666': '#5b6a63', '#111111': '#3e4e47',
  // Light surfaces -> warm Lumen cream
  '#eff0f1': '#fbf6ee', '#fcfcfc': '#fffcf8', '#ffffff': '#fffcf8',
  '#e4e6e8': '#eae2d6', '#d1d1d1': '#d6ccbd', '#e9e8e8': '#f2ede4',
  '#e2e2e2': '#ede6db', '#efefef': '#f2ede4', '#cccccc': '#d6ccbd',
  '#cacaca': '#d6ccbd', '#cbcbcb': '#d6ccbd', '#bcbcbc': '#c4b8a7',
  '#bdc1c6': '#cfc5b6', '#f0f1f2': '#fbf6ee', '#e8e8e8': '#f2ede4',
  '#111314': '#2a1a14', '#1a1c1e': '#17251f', '#141518': '#17251f',
  '#232323': '#3e4e47', '#5a5a5a': '#5b6a63', '#8b8b8b': '#7b8a83',
  // Semantic
  '#da4453': '#c2492d', '#ed333b': '#c2492d', '#cc0000': '#b44328',
  '#c90303': '#b44328', '#27ae60': '#2f7c57', '#4e9a06': '#2f7c57',
  '#2ecc71': '#2f7c57', '#11d116': '#2f7c57', '#f67400': '#b7791f',
  '#fdbc4b': '#d79a32',
};

const auroraeColors = {
  '#353c4a': '#fbf6ee', '#383c4a': '#e3dbce', '#232831': '#fbf6ee',
  '#231d2b': '#f2ede4', '#3b4252': '#5b6a63', '#2e3440': '#17251f',
  '#bf616a': '#e75b3a', '#a3be8c': '#17251f', '#fdbc4b': '#3e4e47',
  '#ebcb8b': '#17251f', '#d08770': '#e75b3a', '#b48ead': '#17251f',
  '#5e81ac': '#17251f', '#324a7d': '#5b6a63', '#713739': '#b94325',
  '#e6e6df': '#17251f', '#e6e6e0': '#17251f', '#e5e5de': '#17251f',
  '#e5e5df': '#17251f', '#e7e7e1': '#17251f', '#dadad3': '#17251f',
  '#dadad4': '#17251f', '#d1d1ca': '#17251f', '#f5f5ee': '#17251f',
  '#f5f5ef': '#17251f', '#eff0f1': '#17251f', '#979791': '#5b6a63',
  '#666666': '#5b6a63', '#646464': '#5b6a63', '#636363': '#5b6a63',
  '#5a5a5a': '#5b6a63', '#303030': '#5b6a63', '#232323': '#5b6a63',
  '#ffffff': '#fffcf8',
};

function recolor(text, map) {
  return text.replace(/#[0-9a-fA-F]{6}\b/g, (match) => {
    const key = match.toLowerCase();
    return map[key] || match;
  });
}

function ensureClean(dir) {
  fs.rmSync(dir, { recursive: true, force: true });
  fs.mkdirSync(dir, { recursive: true });
}

/* ---------- Plasma style ---------- */
ensureClean(path.dirname(OUT_PLASMA));
fs.cpSync(SRC_PLASMA, OUT_PLASMA, { recursive: true });

function walk(dir, fn) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const target = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(target, fn);
    else fn(target);
  }
}

walk(OUT_PLASMA, (file) => {
  if (file.endsWith('.svgz')) {
    const xml = zlib.gunzipSync(fs.readFileSync(file)).toString('utf8');
    let out = recolor(xml, plasmaColors);
    const base = path.basename(file);
    if (base === 'tooltip.svgz' || base === 'background.svgz' || file.endsWith('dialogs/background.svgz')) {
      out = out.replace(/opacity:0\.85;fill:currentColor/g, 'opacity:0.96;fill:currentColor');
    }
    fs.writeFileSync(file, zlib.gzipSync(Buffer.from(out, 'utf8')));
  } else if (file.endsWith('.svg')) {
    const xml = fs.readFileSync(file, 'utf8');
    fs.writeFileSync(file, recolor(xml, plasmaColors));
  }
});

fs.writeFileSync(path.join(OUT_PLASMA, 'metadata.json'), JSON.stringify({
  KPlugin: {
    Authors: [{ Email: 'amarjithraveendran@gmail.com', Name: 'AmarjithTK' }],
    Category: '',
    Description: 'Lumen — a warm daylight paper-cut Plasma style with coral accents, based on Breeze',
    EnabledByDefault: true,
    Id: 'Lumen',
    License: 'LGPL',
    Name: 'Lumen',
    Version: '1.0',
    Website: 'https://github.com/AmarjithTK/lightdm-webkit2-theme-lumen',
  },
  'X-Plasma-API': '5.0',
}, null, 2) + '\n');
fs.writeFileSync(path.join(OUT_PLASMA, 'colors'), fs.readFileSync(path.join(ROOT, 'theme/colors/LumenLight.colors')));
fs.writeFileSync(path.join(OUT_PLASMA, 'plasmarc'), [
  '[Wallpaper]',
  'defaultWallpaperTheme=Lumen',
  'defaultFileSuffix=.jpg',
  'defaultWidth=1920',
  'defaultHeight=1080',
  '',
  '[AdaptiveTransparency]',
  'enabled=true',
  '',
].join('\n'));

/* ---------- Aurorae window decoration ---------- */
ensureClean(OUT_AURORAE);
if (!fs.existsSync(SRC_AURORAE)) throw new Error(`Missing Aurorae source at ${SRC_AURORAE}`);
for (const name of ['alldesktops.svg', 'close.svg', 'decoration.svg', 'keepabove.svg', 'keepbelow.svg', 'maximize.svg', 'minimize.svg', 'restore.svg']) {
  const src = path.join(SRC_AURORAE, name);
  if (!fs.existsSync(src)) continue;
  const xml = fs.readFileSync(src, 'utf8');
  fs.writeFileSync(path.join(OUT_AURORAE, name), recolor(xml, auroraeColors));
}
fs.writeFileSync(path.join(OUT_AURORAE, 'metadata.desktop'), [
  '[Desktop Entry]',
  'Name=Lumen',
  'X-KDE-PluginInfo-Author=AmarjithTK',
  'X-KDE-PluginInfo-Category=',
  'X-KDE-PluginInfo-Depends=',
  'X-KDE-PluginInfo-Email=amarjithraveendran@gmail.com',
  'X-KDE-PluginInfo-EnabledByDefault=true',
  'X-KDE-PluginInfo-License=GPL_V3',
  'X-KDE-PluginInfo-Name=Lumen',
  'X-KDE-PluginInfo-Version=1.0.0',
  '',
].join('\n'));
fs.writeFileSync(path.join(OUT_AURORAE, 'Lumenrc'), [
  '[General]',
  'ActiveFocusedTabColor=251,246,238',
  'ActiveTextColor=23,37,31',
  'ActiveTextShadowColor=251,246,238,255',
  'ActiveUnfocusedTabColor=247,241,231',
  'Animation=0',
  'InactiveFocusedTabColor=247,241,231',
  'InactiveTextColor=91,106,99',
  'InactiveTextShadowColor=247,241,231,255',
  'InactiveUnfocusedTabColor=247,241,231',
  'LeftButtons=',
  'RightButtons=IAX',
  'Shadow=true',
  'TextShadowOffsetX=0',
  'TextShadowOffsetY=0',
  'TitleAlignment=Center',
  'TitleVerticalAlignment=Center',
  'UseTextShadow=false',
  '',
  '[Layout]',
  'BorderBottom=1',
  'BorderLeft=1',
  'BorderRight=1',
  'ButtonHeight=15',
  'ButtonMarginTop=8',
  'ButtonSpacing=8',
  'ButtonWidth=15',
  'ExplicitButtonSpacer=10',
  'PaddingBottom=10',
  'PaddingLeft=10',
  'PaddingRight=10',
  'PaddingTop=12',
  'TitleBorderLeft=1',
  'TitleBorderRight=1',
  'TitleEdgeBottom=6',
  'TitleEdgeBottomMaximized=4',
  'TitleEdgeLeft=8',
  'TitleEdgeLeftMaximized=8',
  'TitleEdgeRight=8',
  'TitleEdgeRightMaximized=8',
  'TitleEdgeTop=6',
  'TitleEdgeTopMaximized=4',
  'TitleHeight=32',
  '',
].join('\n'));
console.log('Generated Lumen Plasma style + Aurorae theme.');
