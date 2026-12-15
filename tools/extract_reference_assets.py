#!/usr/bin/env python3
"""Rasterise the supplied archive's icon glyphs and logo for the standalone Luau file.

Usage: PYTHONPATH=/path/to/freetype-py python3 tools/extract_reference_assets.py nl.zip.txt
Output is Lua on stdout. The source archive is not bundled; FreeType flags and
font size match Fonts::Get/Size in OverlayMenu/src/core/menu_core.h.
"""
import math
import re
import sys
import tempfile
import zipfile
from pathlib import Path

import freetype

if len(sys.argv) != 2:
    raise SystemExit(__doc__)
archive = zipfile.ZipFile(sys.argv[1])
icons = {
    'crosshair': 0xF05B, 'mouse': 0xF8CC, 'image': 0xF03E,
    'layers': 0xF5FD, 'sliders-horizontal': 0xF3F0, 'user': 0xF007,
    'globe': 0xF7A2, 'puzzle': 0xE443, 'chevron-right': 0xF105,
    'chevron-down': 0xF107, 'x': 0xF00D, 'search': 0xF002,
    'save': 0xF0C7, 'settings': 0xE489, 'preview-teammate': 0xF503,
    'preview-universal': 0xE0A0, 'check': 0xF00C,
}
with tempfile.TemporaryDirectory() as temp:
    faces = []
    for name in ('Menu-icons.otf', 'ESP-settings-icons.otf'):
        path = Path(temp) / name
        path.write_bytes(archive.read('OverlayMenu/assets/fonts/' + name))
        face = freetype.Face(str(path))
        face.set_char_size(0, 13 * 64, 72, 72)
        faces.append(face)
    print('local referenceGlyphs = {')
    for name, cp in icons.items():
        face = next((f for f in faces if f.get_char_index(cp)), None)
        if not face:
            raise SystemExit('Missing glyph ' + hex(cp))
        flags = freetype.FT_LOAD_NO_BITMAP | freetype.FT_LOAD_NO_AUTOHINT | freetype.FT_LOAD_TARGET_LIGHT
        face.load_glyph(face.get_char_index(cp), flags)
        face.glyph.render(freetype.FT_RENDER_MODE_NORMAL)
        glyph = face.glyph
        bitmap = glyph.bitmap
        rows = []
        for y in range(bitmap.rows):
            row = bitmap.buffer[y * abs(bitmap.pitch):y * abs(bitmap.pitch) + bitmap.width]
            rows.append(''.join(f'{value:02x}' for value in row))
        print(f'    ["{name}"] = {{{bitmap.width}, {bitmap.rows}, {glyph.bitmap_left}, {glyph.advance.x // 64},')
        for row in rows:
            print(f'        "{row}",')
        print('    },')
    print('}')

text = archive.read('OverlayMenu/src/ui/logo_pixels.h').decode()
array = text.split('LogoRGBA[] = {', 1)[1].split('};', 1)[0]
numbers = [int(n) for n in re.findall(r'\d+', array)]
assert len(numbers) == 51 * 30 * 4
# Exact premultiplied bilinear sampling in menu_core.h at unit scale.
logo_height, logo_width = 13, 13 * 51 / 30
output = []
for y in range(logo_height):
    for x in range(math.ceil(logo_width)):
        u, v = (x + .5) / logo_width * 51 - .5, (y + .5) / logo_height * 30 - .5
        ix, iy = math.floor(u), math.floor(v)
        fx, fy = u - ix, v - iy
        out = [0., 0., 0., 0.]
        for yy in range(2):
            for xx in range(2):
                tx, ty = min(50, max(0, ix + xx)), min(29, max(0, iy + yy))
                r, g, b, a = numbers[(ty * 51 + tx) * 4:(ty * 51 + tx + 1) * 4]
                weight = (fx if xx else 1-fx) * (fy if yy else 1-fy)
                for k, channel in enumerate((r, g, b)):
                    out[k] += channel / 255 * a / 255 * weight
                out[3] += a / 255 * weight
        if out[3] > 0:
            output.append(tuple(max(0, min(255, int(v * 255 + .5))) for v in [out[0]/out[3], out[1]/out[3], out[2]/out[3], out[3]]))
        else:
            output.append((0, 0, 0, 0))
print('local referenceLogo = {')
for y in range(logo_height):
    print('    "' + ''.join(''.join(f'{c:02x}' for c in pixel) for pixel in output[y*math.ceil(logo_width):(y+1)*math.ceil(logo_width)]) + '",')
print('}')
