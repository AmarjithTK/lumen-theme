#!/usr/bin/env python3
"""Builds the Lumen icon theme: teal folders/user places + Lumen launcher mark, inheriting Breeze."""
import os
import re
import shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = '/usr/share/icons/breeze'
OUT = os.path.join(ROOT, 'icons', 'Lumen')
SIZES = ['16', '16@2x', '16@3x', '22', '22@2x', '22@3x', '24', '24@2x', '24@3x', '32', '32@2x', '32@3x', '48', '64', '96']

if os.path.isdir(OUT):
    shutil.rmtree(OUT)
os.makedirs(os.path.join(OUT, 'places'), exist_ok=True)
os.makedirs(os.path.join(OUT, 'apps', 'scalable'), exist_ok=True)

COLOR_MAP = {
    '#3daee9': '#2a9d94', '#3daee6': '#2a9d94', '#2980b9': '#1f7f78', '#1e92ff': '#1f7f78',
    '#31363b': '#17251f', '#232629': '#17251f', '#7b7c7e': '#5b6a63', '#eff0f1': '#fcf9f4',
    '#fcfcfc': '#fffcf8',
}

def recolor(svg):
    def repl(m):
        return COLOR_MAP.get(m.group(0).lower(), m.group(0))
    svg = re.sub(r'#[0-9a-fA-F]{6}\b', repl, svg)
    svg = re.sub(r'(\.ColorScheme-Accent\s*\{\s*color:\s*)#[0-9a-fA-F]{6}', r'\1#2a9d94', svg)
    svg = re.sub(r'(\.ColorScheme-Text\s*\{\s*color:\s*)#[0-9a-fA-F]{6}', r'\1#17251f', svg)
    return svg

count = 0
for size in SIZES:
    src_dir = os.path.join(SRC, 'places', size)
    if not os.path.isdir(src_dir):
        continue
    dst_dir = os.path.join(OUT, 'places', size)
    os.makedirs(dst_dir, exist_ok=True)
    for name in sorted(os.listdir(src_dir)):
        if not name.endswith('.svg'):
            continue
        if not (name.startswith('folder') or name.startswith('user-') or name.startswith('inode-directory') or name == 'desktop.svg'):
            continue
        src = os.path.join(src_dir, name)
        if os.path.islink(src) or not os.path.isfile(src):
            continue
        svg = open(src, encoding='utf-8', errors='ignore').read()
        open(os.path.join(dst_dir, name), 'w').write(recolor(svg))
        count += 1

# Custom Lumen launcher / start-here mark (ink rounded tile, coral sun, cream horizon).
def lumen_mark(viewbox=24):
    r = round(viewbox * 10 / 32, 2)
    sun_r = round(viewbox * 9 / 32, 2)
    sun_cx = round(viewbox / 2, 2)
    sun_cy = round(viewbox * 21 / 32, 2)
    hx = round(viewbox * 6 / 32, 2)
    hw = round(viewbox * 20 / 32, 2)
    hy = round(viewbox * 21 / 32, 2)
    hh = round(viewbox * 2.6 / 32, 2)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {viewbox} {viewbox}">
  <rect width="{viewbox}" height="{viewbox}" rx="{r}" fill="#17251f"/>
  <circle cx="{sun_cx}" cy="{sun_cy}" r="{sun_r}" fill="#e75b3a"/>
  <rect x="{hx}" y="{hy}" width="{hw}" height="{hh}" rx="{hh/2}" fill="#fcf9f4"/>
</svg>
'''

START_NAMES = ['start-here-kde.svg', 'start-here-kde-plasma.svg', 'start-here-kde-symbolic.svg', 'start-here-kde-plasma-symbolic.svg', 'start-here.svg']
start_dirs = set()
for root, dirs, files in os.walk(os.path.join(SRC, 'places')):
    for f in files:
        if f in START_NAMES:
            start_dirs.add(root)
for d in sorted(start_dirs):
    rel = os.path.relpath(d, SRC)
    out_dir = os.path.join(OUT, rel)
    os.makedirs(out_dir, exist_ok=True)
    for n in START_NAMES:
        if os.path.exists(os.path.join(d, n)):
            open(os.path.join(out_dir, n), 'w').write(lumen_mark(24))
            count += 1

# Also place a scalable version under apps for good measure.
open(os.path.join(OUT, 'apps', 'scalable', 'start-here-lumen.svg'), 'w').write(lumen_mark(24))
open(os.path.join(OUT, 'apps', 'scalable', 'lumen.svg'), 'w').write(lumen_mark(24))
count += 2

dirs_list = ','.join(f'places/{s}' for s in SIZES if os.path.isdir(os.path.join(OUT, 'places', s))) + ',apps/scalable'
sections = []
for s in SIZES:
    if not os.path.isdir(os.path.join(OUT, 'places', s)):
        continue
    px = s.split('@')[0]
    sections.append(f'[places/{s}]\nSize={px}\nType=Threshold\nContext=Places\n')
sections.append('[apps/scalable]\nSize=48\nMinSize=8\nMaxSize=512\nType=Scalable\nContext=Applications\n')
index = f'''[Icon Theme]
Name=Lumen
Comment=Lumen teal-folder icon theme with coral launcher mark (inherits Breeze)
Inherits=breeze
Directories={dirs_list}
Example=folder

{chr(10).join(sections)}'''
open(os.path.join(OUT, 'index.theme'), 'w').write(index)
print(f'Built Lumen icon theme: {count} custom icons')
