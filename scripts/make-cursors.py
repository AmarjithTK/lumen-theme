#!/usr/bin/env python3
"""Builds LumenCursors: cream/ink/coral Xcursor set, using Breeze for any missing cursors at install time."""
import io
import os
import struct
import subprocess
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'cursors', 'LumenCursors')
CURSORS = os.path.join(OUT, 'cursors')
os.makedirs(CURSORS, exist_ok=True)

SIZES = [24, 32, 48]
INK = '#17251f'
CREAM = '#fcf9f4'
CORAL = '#e75b3a'
TEAL = '#2a9d94'

def wrap(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32">{body}</svg>'

pointer_body = f'''
<path d="M4 3 L4 23.5 L9.7 18.4 L14.2 27.4 L18.4 25.4 L13.9 16.8 L21.8 16.8 Z"
      fill="{CREAM}" stroke="{INK}" stroke-width="2.2" stroke-linejoin="round"/>
<path d="M7.2 10.2 L7.2 17.3" stroke="{CORAL}" stroke-width="2" stroke-linecap="round"/>
'''
hand_body = f'''
<path d="M12.5 3.2c-1.6 0-2.9 1.3-2.9 2.9v8.2l-1.8-1.2c-1.4-.9-3.2-.6-4 .9-.7 1.3-.2 2.8 1 3.7l5 4.7c1.3 1.2 3 1.9 4.8 1.9h3.2c3.4 0 6.2-2.8 6.2-6.2v-5.4c0-1.5-1.2-2.7-2.7-2.7-.6 0-1.2.2-1.6.5v-.6c0-1.5-1.2-2.7-2.7-2.7-.6 0-1.1.2-1.6.4V6.1c0-1.6-1.3-2.9-2.9-2.9z"
      fill="{CREAM}" stroke="{INK}" stroke-width="2.1" stroke-linejoin="round"/>
<path d="M12.5 6v7.6M16.9 7.2v6.4M21.2 9.3v5" stroke="{INK}" stroke-width="1.6" stroke-linecap="round" opacity=".5"/>
<path d="M9 24.4h10.4" stroke="{CORAL}" stroke-width="2.4" stroke-linecap="round"/>
'''
text_body = f'''
<path d="M10.5 4.5h11M10.5 27.5h11M16 4.5v23" stroke="{INK}" stroke-width="4.6" stroke-linecap="round"/>
<path d="M10.5 4.5h11M10.5 27.5h11M16 4.5v23" stroke="{CREAM}" stroke-width="2.2" stroke-linecap="round"/>
<circle cx="16" cy="16" r="1.5" fill="{CORAL}"/>
'''
wait_body = f'''
<circle cx="16" cy="16" r="10.5" fill="{CREAM}" stroke="{INK}" stroke-width="2.4"/>
<path d="M16 9.2V16l4.6 2.8" stroke="{CORAL}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M16 3.6v2M16 26.4v2M3.6 16h2M26.4 16h2" stroke="{INK}" stroke-width="1.8" stroke-linecap="round"/>
'''
crosshair_body = f'''
<path d="M16 3v26M3 16h26" stroke="{INK}" stroke-width="4.6" stroke-linecap="round"/>
<path d="M16 4v24M4 16h24" stroke="{CREAM}" stroke-width="2" stroke-linecap="round"/>
<circle cx="16" cy="16" r="2.2" fill="{CORAL}"/>
'''
move_body = f'''
<path d="M16 3l4.2 4.2h-2.7v6.1h6.1V10.6L28 15l-4.4 4.4v-2.7h-6.1v6.1h2.7L16 27l-4.2-4.2h2.7v-6.1H8.4v2.7L4 15l4.4-4.4v2.7h6.1V7.2H11.8z"
      fill="{CREAM}" stroke="{INK}" stroke-width="2" stroke-linejoin="round"/>
<circle cx="16" cy="15.8" r="2" fill="{CORAL}"/>
'''
hor_base = f'''<path d="M3 16l6-6v4h14v-4l6 6-6 6v-4H9v4z" fill="{CREAM}" stroke="{INK}" stroke-width="2" stroke-linejoin="round"/>'''
def rotated(body, deg):
    return f'<g transform="rotate({deg} 16 16)">{body}</g>'

not_allowed_body = f'''
<circle cx="16" cy="16" r="11" fill="{CREAM}" stroke="{INK}" stroke-width="2.4"/>
<path d="M8.8 8.8l14.4 14.4" stroke="{CORAL}" stroke-width="3" stroke-linecap="round"/>
'''
zoom_base = f'''
<circle cx="13.5" cy="13.5" r="8.5" fill="{CREAM}" stroke="{INK}" stroke-width="2.3"/>
<path d="M19.8 19.8L28 28" stroke="{INK}" stroke-width="4.2" stroke-linecap="round"/>
<path d="M19.8 19.8L28 28" stroke="{CORAL}" stroke-width="2" stroke-linecap="round"/>
'''
zoom_in_body = zoom_base + f'<path d="M9.6 13.5h7.8M13.5 9.6v7.8" stroke="{CORAL}" stroke-width="2.3" stroke-linecap="round"/>'
zoom_out_body = zoom_base + f'<path d="M9.6 13.5h7.8" stroke="{CORAL}" stroke-width="2.3" stroke-linecap="round"/>'
help_body = f'''
<circle cx="16" cy="16" r="11" fill="{CREAM}" stroke="{INK}" stroke-width="2.4"/>
<text x="16" y="22" text-anchor="middle" font-family="DejaVu Sans, sans-serif" font-size="18" font-weight="700" fill="{CORAL}">?</text>
'''
context_body = f'''
<path d="M4 3 L4 21.5 L9 17 L12.7 24.8 L16.2 23.1 L12.5 15.5 L19.5 15.5 Z" fill="{CREAM}" stroke="{INK}" stroke-width="2" stroke-linejoin="round"/>
<rect x="18" y="18" width="11" height="10" rx="2.4" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>
<path d="M21 21.2h5M21 24.2h5" stroke="{CORAL}" stroke-width="1.8" stroke-linecap="round"/>
'''
copy_body = f'''
<rect x="10" y="4" width="16" height="18" rx="3" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>
<rect x="6" y="9" width="16" height="18" rx="3" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>
<path d="M11 15h6M11 19h6M11 23h4" stroke="{CORAL}" stroke-width="2" stroke-linecap="round"/>
'''
alias_body = f'''
<circle cx="10.5" cy="11" r="5" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>
<circle cx="21.5" cy="21" r="5" fill="{CREAM}" stroke="{INK}" stroke-width="2"/>
<path d="M13.5 14l6 4" stroke="{CORAL}" stroke-width="2.4" stroke-linecap="round"/>
'''

CURSOR_SVGS = {
    'default': (wrap(pointer_body), (4, 3)),
    'left_ptr': (wrap(pointer_body), (4, 3)),
    'pointer': (wrap(hand_body), (12, 3)),
    'hand2': (wrap(hand_body), (12, 3)),
    'text': (wrap(text_body), (16, 16)),
    'xterm': (wrap(text_body), (16, 16)),
    'wait': (wrap(wait_body), (16, 16)),
    'watch': (wrap(wait_body), (16, 16)),
    'crosshair': (wrap(crosshair_body), (16, 16)),
    'fleur': (wrap(move_body), (16, 16)),
    'all-scroll': (wrap(move_body), (16, 16)),
    'size_hor': (wrap(hor_base), (16, 16)),
    'size_ver': (wrap(rotated(hor_base, 90)), (16, 16)),
    'size_fdiag': (wrap(rotated(hor_base, 45)), (16, 16)),
    'size_bdiag': (wrap(rotated(hor_base, -45)), (16, 16)),
    'ew-resize': (wrap(hor_base), (16, 16)),
    'ns-resize': (wrap(rotated(hor_base, 90)), (16, 16)),
    'col-resize': (wrap(hor_base), (16, 16)),
    'row-resize': (wrap(rotated(hor_base, 90)), (16, 16)),
    'nwse-resize': (wrap(rotated(hor_base, 45)), (16, 16)),
    'nesw-resize': (wrap(rotated(hor_base, -45)), (16, 16)),
    'not-allowed': (wrap(not_allowed_body), (16, 16)),
    'crossed_circle': (wrap(not_allowed_body), (16, 16)),
    'zoom-in': (wrap(zoom_in_body), (19, 19)),
    'zoom-out': (wrap(zoom_out_body), (19, 19)),
    'help': (wrap(help_body), (16, 16)),
    'left_ptr_help': (wrap(help_body), (16, 16)),
    'context-menu': (wrap(context_body), (4, 3)),
    'copy': (wrap(copy_body), (16, 16)),
    'alias': (wrap(alias_body), (16, 16)),
}


def render(svg, size):
    png = subprocess.run(['rsvg-convert', '-w', str(size), '-h', str(size)], input=svg.encode(), stdout=subprocess.PIPE, check=True).stdout
    return Image.open(io.BytesIO(png)).convert('RGBA')


def write_xcursor(path, svg, hotspot):
    chunks = []
    toc = []
    offset = 16 + 12 * len(SIZES)
    hx, hy = hotspot
    for size in SIZES:
        img = render(svg, size)
        w, h = img.size
        pixels = bytearray()
        for r, g, b, a in img.getdata():
            # Xcursor stores premultiplied ARGB.
            pr = (r * a + 127) // 255
            pg = (g * a + 127) // 255
            pb = (b * a + 127) // 255
            pixels += struct.pack('<I', (a << 24) | (pr << 16) | (pg << 8) | pb)
        xh = round(hx * size / 32)
        yh = round(hy * size / 32)
        header = struct.pack('<IIIIIIIII', 36, 0xFFFD0002, size, 1, w, h, xh, yh, 0)
        chunk = header + bytes(pixels)
        toc.append((0xFFFD0002, size, offset))
        chunks.append(chunk)
        offset += len(chunk)
    with open(path, 'wb') as f:
        f.write(b'Xcur')
        f.write(struct.pack('<III', 16, 0x00010000, len(toc)))
        for entry in toc:
            f.write(struct.pack('<III', *entry))
        for chunk in chunks:
            f.write(chunk)


for name, (svg, hotspot) in CURSOR_SVGS.items():
    write_xcursor(os.path.join(CURSORS, name), svg, hotspot)

with open(os.path.join(OUT, 'index.theme'), 'w') as f:
    f.write('''[Icon Theme]
Name=Lumen Cursors
Comment=Lumen cream, ink and coral cursor theme (Breeze fallback)
Inherits=breeze_cursors
''')
print(f'Wrote {len(CURSOR_SVGS)} Lumen cursors to {CURSORS}')
