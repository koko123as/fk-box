#!/usr/bin/env python3
"""Renders every MewBox app, launcher, notification and tray icon.

Sources (see .agents/commands.md, "App and tray icons"):

* the artwork: assets_source/images/icon/mewbox-icon-source.png, a cat in a
  cardboard box on a near-white square. Its background is cut away by a flood
  fill from the edges; the art is centred on its box and scaled by the circle
  around its farthest pixel, so a launcher's circle or squircle mask never
  clips an ear or the box.
* the themed (monochrome) icon: the artwork's dark brown lines alone.
* the tray and notification glyph: the `#cat` path in
  assets_source/images/icon/glyph.svg, kept from the previous icon until a
  glyph is drawn from the new artwork.
* the quick settings tile glyph: the `#tile` path in
  assets_source/images/icon/tile.svg, the new artwork as a white silhouette.

Needs Python 3 with Pillow, cairosvg, fontTools and brotli:

    pip install pillow cairosvg fonttools brotli
    python3 tool/generate_mewbox_icons.py
"""

from __future__ import annotations

import io
import json
import math
import re
import struct
import tempfile
from pathlib import Path

import cairosvg
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets_source/images/icon'
ART_SOURCE = SRC / 'mewbox-icon-source.png'
RES = ROOT / 'android/app/src/main/res'
SERVICE_RES = ROOT / 'android/service/src/main/res'
MAC_ICON = ROOT / 'macos/Runner/AppIcon.icon'

PLATE = '#FFFFFF'
# A source pixel brighter than this in every channel, and reachable from the
# edge through such pixels, is background.
BACKGROUND_MIN = 236
# Source pixels darker than this luminance are the artwork's brown lines,
# fully opaque in the monochrome icon below LINE_FULL.
LINE_MAX = 140
LINE_FULL = 105

# Tray and notification colours, each a horizontal gradient across the cat.
GLYPH_COLORS = {
    # running: pink, violet and blue, deepened to read on any bar
    'glyph': ['#EE6AD6', '#A277F2', '#47A6F5'],
    'status_1': ['#666C7E', '#7C8090', '#9D9FAE'],  # stopped
    'status_2': ['#EE6AD6', '#A277F2', '#47A6F5'],  # running
    'status_3': ['#D24A4C', '#EC6236', '#FA953F'],  # TUN
}

# Tray glyphs draw at 16 to 72 px: their lines are thickened by this many
# glyph units so they stay at least 1.5 px wide at 18 px.
GLYPH_BOLD = 6

# Android adaptive icons: 108 dp layers whose middle 72 dp show, a 66 dp safe
# circle. The art's enclosing circle is ART_DP across, just inside it.
ADAPTIVE_DP = 108.0
VISIBLE_DP = 72.0
SAFE_DP = 66.0
ART_DP = 64.0
# The art's enclosing circle as a share of a plate's side on rasters that are
# not masked by a launcher (Play Store, desktop, banner, pre-O icons).
PLATE_ART = ART_DP / VISIBLE_DP
STORE_ART = 0.80
DESKTOP_ART = 0.80
# The plate's corner radius as a share of half its side.
PLATE_CORNER = 0.47
# Pixels of the square art bitmap shipped in drawable-xxxhdpi (a 64 dp circle
# at 4x is 256 px; 720 leaves room for larger splash and TV draws).
ART_PX = 720

DENSITIES = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0}
ICO_SIZES = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]
TRAY_ICO_SIZES = [16, 20, 24, 32, 40, 48, 64]
TRAY_BASE = 18
TRAY_SCALES = [1, 2, 3, 4]
# Desktop icons: the plate's share of the canvas.
DESKTOP_PLATE = 0.92


def cat_path() -> str:
    svg = (SRC / 'glyph.svg').read_text()
    return re.search(r'<path id="cat"[^>]*\sd="([^"]+)"', svg).group(1)


CAT = cat_path()


def tile_path() -> str:
    svg = (SRC / 'tile.svg').read_text()
    return re.search(r'<path id="tile"[^>]*\sd="([^"]+)"', svg).group(1)


def fmt(v: float, digits: int = 4) -> str:
    s = f'{v:.{digits}f}'.rstrip('0').rstrip('.')
    return '0' if s in ('-0', '') else s


# --- the artwork --------------------------------------------------------------


def cut_out(src: Image.Image) -> Image.Image:
    """The artwork with its background made clear and its edge kept soft."""
    rgb = src.convert('RGB')
    w, h = rgb.size
    r, g, b = rgb.split()
    darkest = ImageChops.darker(ImageChops.darker(r, g), b)
    light = darkest.point(lambda v: 255 if v >= BACKGROUND_MIN else 0)
    # Flood the light pixels connected to the border with grey 128.
    pad = Image.new('L', (w + 2, h + 2), 255)
    pad.paste(light, (1, 1))
    ImageDraw.floodfill(pad, (0, 0), 128)
    outside = pad.crop((1, 1, w + 1, h + 1)).point(lambda v: 255 if v == 128 else 0)
    # Inside: opaque. Outside: alpha by how far the pixel is from white, so
    # the anti-aliased rim stays; faint noise in the background drops to 0.
    rim = darkest.point(lambda v: 0 if v >= 253 else min(255, round((255 - v) * 255 / (255 - 200))))
    alpha = ImageChops.composite(rim, Image.new('L', (w, h), 255), outside)
    out = rgb.convert('RGBA')
    out.putalpha(alpha)
    return out


def enclosing_circle(alpha: Image.Image) -> tuple:
    """(cx, cy, r): the centre of the alpha's visible box and the distance from
    it to the farthest visible pixel, so the art sits centred and its every
    pixel is inside the circle."""
    box = alpha.point(lambda v: 255 if v > 0 else 0).getbbox()
    cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
    px = alpha.load()
    r2 = 0.0
    for y in range(box[1], box[3]):
        xs = [x for x in range(box[0], box[2]) if px[x, y]]
        if not xs:
            continue
        dy = abs(y + 0.5 - cy) + 0.5
        for x in (xs[0], xs[-1]):
            dx = abs(x + 0.5 - cx) + 0.5
            r2 = max(r2, dx * dx + dy * dy)
    return cx, cy, math.sqrt(r2) + 2


def square_art(img: Image.Image, circle: tuple, px: int) -> Image.Image:
    """The art on a clear `px` square whose inscribed circle is its enclosing
    circle."""
    cx, cy, r = circle
    box = (round(cx - r), round(cy - r), round(cx + r), round(cy + r))
    # crop pads with clear pixels where the circle leaves the source.
    return img.crop(box).resize((px, px), Image.LANCZOS)


def monochrome(src: Image.Image, cut: Image.Image) -> Image.Image:
    """The artwork's dark lines as black with alpha, clear elsewhere."""
    lum = src.convert('L')
    lines = lum.point(lambda v: 0 if v >= LINE_MAX else
                      255 if v <= LINE_FULL else round((LINE_MAX - v) * 255 / (LINE_MAX - LINE_FULL)))
    lines = ImageChops.multiply(lines, cut.getchannel('A'))
    out = Image.new('RGBA', src.size, (0, 0, 0, 0))
    out.putalpha(lines)
    return out


def on_plate(art: Image.Image, size: int, plate: float, art_share: float,
             shape: str = 'bleed') -> Image.Image:
    """`art` (a square whose inscribed circle holds the artwork) centred on a
    white plate of side `plate` in a clear `size` canvas, its circle
    `art_share` of the plate across. shape: 'bleed', 'rounded' or 'circle'."""
    ss = 4  # supersample the plate's edge
    big = Image.new('RGBA', (size * ss, size * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    c = size * ss / 2
    half = plate * ss / 2
    box = (c - half, c - half, c + half - 1, c + half - 1)
    if shape == 'rounded':
        d.rounded_rectangle(box, radius=PLATE_CORNER * half, fill=PLATE)
    elif shape == 'circle':
        d.ellipse(box, fill=PLATE)
    else:
        d.rectangle((0, 0, size * ss, size * ss), fill=PLATE)
    out = big.resize((size, size), Image.LANCZOS)
    a = max(1, round(plate * art_share))
    off = round((size - a) / 2)
    out.alpha_composite(art.resize((a, a), Image.LANCZOS), (off, off))
    return out


def outlined(img: Image.Image, plate: float, shape: str) -> Image.Image:
    """A hairline around a white plate so it reads on a white desktop."""
    size = img.width
    ss = 4
    ring = Image.new('RGBA', (size * ss, size * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(ring)
    c = size * ss / 2
    half = plate * ss / 2
    box = (c - half, c - half, c + half - 1, c + half - 1)
    width = max(ss, round(size * ss / 256))
    if shape == 'rounded':
        d.rounded_rectangle(box, radius=PLATE_CORNER * half, outline=(122, 81, 72, 46), width=width)
    else:
        d.ellipse(box, outline=(122, 81, 72, 46), width=width)
    ring = ring.resize((size, size), Image.LANCZOS)
    out = img.copy()
    out.alpha_composite(ring)
    return out


# --- SVG building -------------------------------------------------------------


def svg_doc(w: float, h: float, body: str, defs: str = '') -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
        f'viewBox="0 0 {w} {h}"><defs>{defs}</defs>{body}</svg>'
    )


def render(svg: str, w: int, h: int | None = None) -> Image.Image:
    png = cairosvg.svg2png(bytestring=svg.encode(), output_width=w, output_height=h or w)
    return Image.open(io.BytesIO(png)).convert('RGBA')


def shadowed(img: Image.Image, dy: float, blur: float, opacity: float) -> Image.Image:
    alpha = img.getchannel('A')
    shadow = Image.new('RGBA', img.size, (0, 0, 0, 0))
    mask = alpha.point(lambda a: int(a * opacity))
    shadow.putalpha(mask)
    shadow = shadow.filter(ImageFilter.GaussianBlur(blur))
    out = Image.new('RGBA', img.size, (0, 0, 0, 0))
    out.alpha_composite(shadow, (0, round(dy)))
    out.alpha_composite(img)
    return out


# --- writers ----------------------------------------------------------------


def write(path: Path, data: bytes | str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if isinstance(data, str):
        path.write_text(data)
    else:
        path.write_bytes(data)
    print(f'Generated {path.relative_to(ROOT)}')


def png_bytes(img: Image.Image, opaque: bool = False) -> bytes:
    buf = io.BytesIO()
    (img.convert('RGB') if opaque else img).save(buf, 'PNG', optimize=True)
    return buf.getvalue()


def webp_bytes(img: Image.Image, opaque: bool = False) -> bytes:
    buf = io.BytesIO()
    (img.convert('RGB') if opaque else img).save(buf, 'WEBP', lossless=True, quality=100, method=6)
    return buf.getvalue()


def ico_bytes(images: list) -> bytes:
    images = sorted(images, key=lambda im: im.width)
    pngs = [png_bytes(im) for im in images]
    out = struct.pack('<HHH', 0, 1, len(images))
    offset = 6 + 16 * len(images)
    for im, png in zip(images, pngs):
        d = 0 if im.width == 256 else im.width
        out += struct.pack('<BBBBHHII', d, d, 0, 0, 1, 32, len(png), offset)
        offset += len(png)
    return out + b''.join(pngs)


def vector_cat(width_units: float, fill: str, *, size: str = '108dp',
               gradient: list | None = None, tools_ignore: bool = False) -> str:
    """The cat as a vector drawable on a 240 unit viewport, `width_units` wide."""
    k = width_units / 232
    t = 120 - 120 * k
    head = ['<vector xmlns:android="http://schemas.android.com/apk/res/android"']
    if gradient:
        head.append('    xmlns:aapt="http://schemas.android.com/aapt"')
    if tools_ignore:
        head.append('    xmlns:tools="http://schemas.android.com/tools"')
    head += [
        f'    android:width="{size}"',
        f'    android:height="{size}"',
        '    android:viewportWidth="240"',
        '    android:viewportHeight="240"',
    ]
    if tools_ignore:
        head.append('    tools:ignore="VectorRaster"')
    head[-1] += '>'
    if gradient:
        n = len(gradient) - 1
        items = ''.join(
            f'                    <item android:offset="{fmt(i / n)}" android:color="#FF{c[1:].upper()}" />\n'
            for i, c in enumerate(gradient)
        )
        paint = (
            '>\n'
            '            <aapt:attr name="android:fillColor">\n'
            '                <gradient\n'
            '                    android:type="linear"\n'
            '                    android:startX="4"\n'
            '                    android:startY="120"\n'
            '                    android:endX="236"\n'
            '                    android:endY="120">\n'
            f'{items}'
            '                </gradient>\n'
            '            </aapt:attr>\n'
            '        </path>\n'
        )
    else:
        paint = f'\n            android:fillColor="{fill}" />\n'
    return (
        '\n'.join(head) + '\n'
        '    <group\n'
        f'        android:scaleX="{fmt(k, 5)}"\n'
        f'        android:scaleY="{fmt(k, 5)}"\n'
        f'        android:translateX="{fmt(t, 3)}"\n'
        f'        android:translateY="{fmt(t, 3)}">\n'
        f'        <path android:pathData="{CAT}"{paint}'
        '    </group>\n'
        '</vector>\n'
    )


def glyph_svg(name: str, colors: list, comment: str) -> str:
    n = len(colors) - 1
    stops = ''.join(
        f'\n      <stop offset="{fmt(i / n)}" stop-color="{c}"/>' for i, c in enumerate(colors)
    )
    return (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        f'<!-- {comment} -->\n'
        '<svg width="240" height="240" viewBox="0 0 240 240" xmlns="http://www.w3.org/2000/svg">\n'
        f'  <title>{name}</title>\n'
        '  <defs>\n'
        '    <linearGradient id="fill" x1="4" y1="120" x2="236" y2="120" gradientUnits="userSpaceOnUse">'
        f'{stops}\n'
        '    </linearGradient>\n'
        '  </defs>\n'
        f'  <path id="cat" fill="url(#fill)" stroke="url(#fill)" stroke-width="{fmt(GLYPH_BOLD)}" '
        f'stroke-linejoin="round" d="{CAT}"/>\n'
        '</svg>\n'
    )


def banner_font(size: int) -> ImageFont.FreeTypeFont:
    from fontTools.ttLib import TTFont
    from fontTools.varLib import instancer

    font = TTFont(ROOT / 'site/assets/fonts/instrument-sans.woff2')
    font = instancer.instantiateVariableFont(font, {'wght': 600})
    font.flavor = None
    tmp = tempfile.NamedTemporaryFile(suffix='.ttf', delete=False)
    font.save(tmp.name)
    return ImageFont.truetype(tmp.name, size)


# --- main -------------------------------------------------------------------


def main() -> None:
    comment = ('Tray and notification cat glyph (kept from the previous icon): its box is centred on '
               '(120, 120) and 232 units wide. The Android notification drawable ic_service.xml carries the '
               'same path.')
    for name, colors in GLYPH_COLORS.items():
        note = comment if name == 'glyph' else "glyph.svg's geometry; the state shows only in the colors."
        write(SRC / f'{name}.svg', glyph_svg(name, colors, note))

    src = Image.open(ART_SOURCE).convert('RGB')
    cut = cut_out(src)
    circle = enclosing_circle(cut.getchannel('A'))
    art = square_art(cut, circle, ART_PX)
    mono = square_art(monochrome(src, cut), circle, ART_PX)

    def desktop_icon(size: int) -> Image.Image:
        plate = size * (DESKTOP_PLATE if size >= 32 else 1.0)
        img = on_plate(art, size, plate, DESKTOP_ART, 'rounded')
        return outlined(img, plate, 'rounded') if size >= 32 else img

    # Desktop: the rounded white plate on a clear canvas.
    write(ROOT / 'assets/images/icon.png', png_bytes(desktop_icon(1024)))
    ico = ico_bytes([desktop_icon(s) for s in ICO_SIZES])
    for path in ('assets/images/icon.ico', 'windows/runner/resources/app_icon.ico'):
        write(ROOT / path, ico)

    # macOS Icon Composer layers: a white plate and the art, both on the 1024
    # canvas whose plate macOS draws 824 wide.
    write(MAC_ICON / 'Assets/plate.png',
          png_bytes(Image.new('RGB', (1024, 1024), PLATE), opaque=True))
    mac_art = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
    a = round(824 * DESKTOP_ART)
    mac_art.alpha_composite(art.resize((a, a), Image.LANCZOS), ((1024 - a) // 2, (1024 - a) // 2))
    write(MAC_ICON / 'Assets/art.png', png_bytes(mac_art))
    write(MAC_ICON / 'icon.json', json.dumps({
        'groups': [
            {'layers': [{'glass': False, 'image-name': f'{n}.png', 'name': n}],
             'shadow': {'kind': 'none', 'opacity': 0}, 'specular': False,
             'translucency': {'enabled': False, 'value': 0.5}}
            for n in ('art', 'plate')
        ],
        'supported-platforms': {'squares': ['macOS']},
    }, indent=2) + '\n')

    # Site apple-touch icon: opaque and square; iOS rounds it.
    write(ROOT / 'site/icon.png', png_bytes(on_plate(art, 180, 180, STORE_ART), opaque=True))

    # Android adaptive layers: a white background and the art inset so its
    # enclosing circle is ART_DP across, inside the 66 dp safe circle.
    write(RES / 'drawable/ic_launcher_plate.xml',
          '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
          '    android:width="108dp"\n'
          '    android:height="108dp"\n'
          '    android:viewportWidth="108"\n'
          '    android:viewportHeight="108">\n'
          '    <path android:pathData="M0,0h108v108h-108z"\n'
          f'        android:fillColor="#FF{PLATE[1:].upper()}" />\n'
          '</vector>\n')
    write(RES / 'drawable-xxxhdpi/ic_launcher_art.webp', webp_bytes(art))
    write(RES / 'drawable-xxxhdpi/ic_launcher_monochrome_art.webp', webp_bytes(mono))
    inset = (ADAPTIVE_DP - ART_DP) / 2 / ADAPTIVE_DP * 100
    for name, drawable in (('ic_launcher_foreground', 'ic_launcher_art'),
                           ('ic_launcher_foreground_tv', 'ic_launcher_art'),
                           ('ic_launcher_monochrome', 'ic_launcher_monochrome_art')):
        write(RES / f'drawable/{name}.xml',
              '<inset xmlns:android="http://schemas.android.com/apk/res/android"\n'
              f'    android:drawable="@drawable/{drawable}"\n'
              f'    android:inset="{fmt(inset)}%" />\n')
    write(RES / 'values/ic_launcher_background.xml',
          '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
          f'    <color name="ic_launcher_background">{PLATE}</color>\n</resources>\n')

    # Pre-O launcher icons: the rounded plate in the 152 of 192 square
    # keyline, and the adaptive icon's circle at 176 of 192, each shadowed.
    for density, scale in DENSITIES.items():
        size = round(48 * scale)
        u = size / 192
        square = on_plate(art, size, 152 * u, PLATE_ART, 'rounded')
        write(RES / f'mipmap-{density}/ic_launcher.webp',
              webp_bytes(shadowed(square, 2 * u, 2 * u, .45)))
        rnd = on_plate(art, size, 176 * u, ART_DP / VISIBLE_DP, 'circle')
        write(RES / f'mipmap-{density}/ic_launcher_round.webp',
              webp_bytes(shadowed(rnd, 2 * u, 2 * u, .38)))
        tv = round(80 * scale)
        tv_img = on_plate(art, tv, tv, ART_DP / ADAPTIVE_DP)
        write(RES / f'mipmap-television-{density}/ic_launcher.webp', webp_bytes(tv_img, opaque=True))

    # Play Store: 512 square, white edge to edge; Play rounds the corners.
    write(ROOT / 'android/app/src/main/ic_launcher-playstore.png',
          png_bytes(on_plate(art, 512, 512, STORE_ART), opaque=True))

    # TV banner: the icon left, the name right.
    banner = Image.new('RGBA', (320, 180), '#F5F5F5')
    banner.alpha_composite(outlined(on_plate(art, 104, 104, PLATE_ART, 'rounded'), 104, 'rounded'), (18, 38))
    draw = ImageDraw.Draw(banner)
    font = banner_font(34)
    text = 'MewBox'
    l, t, r, b = draw.textbbox((0, 0), text, font=font)
    draw.text((136 + (172 - (r - l)) / 2 - l, 90 - (t + b) / 2), text, font=font, fill='#5A3C35')
    write(RES / 'mipmap-xhdpi/ic_banner.png', png_bytes(banner, opaque=True))

    # Notification drawable, and the quick settings tile's, which Android
    # draws by its alpha alone.
    write(SERVICE_RES / 'drawable/ic_service.xml',
          vector_cat(232, '', size='240dp', gradient=GLYPH_COLORS['glyph'], tools_ignore=True))
    write(RES / 'drawable/ic_tile.xml',
          '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
          '    xmlns:tools="http://schemas.android.com/tools"\n'
          '    android:width="24dp"\n'
          '    android:height="24dp"\n'
          '    android:viewportWidth="24"\n'
          '    android:viewportHeight="24"\n'
          '    tools:ignore="VectorPath">\n'
          f'    <path android:pathData="{tile_path()}"\n'
          '        android:fillColor="#FFFFFFFF" />\n'
          '</vector>\n')

    # Tray icons; status_4 (safe mode) keeps its own artwork.
    def glyph_img(name: str, size: int, black: bool = False) -> Image.Image:
        svg = (SRC / f'{name}.svg').read_text()
        if black:
            svg = svg.replace('url(#fill)', '#000000')
        return render(svg, size)

    for name in ('status_1', 'status_2', 'status_3'):
        for s in TRAY_SCALES:
            d = '' if s == 1 else f'{s}.0x/'
            write(ROOT / f'assets/images/tray/unix/{d}{name}.png', png_bytes(glyph_img(name, TRAY_BASE * s)))
        write(ROOT / f'assets/images/tray/windows/{name}.ico',
              ico_bytes([glyph_img(name, n) for n in TRAY_ICO_SIZES]))
    for s in TRAY_SCALES:
        d = '' if s == 1 else f'{s}.0x/'
        write(ROOT / f'assets/images/tray/macos/{d}status_1.png',
              png_bytes(glyph_img('glyph', TRAY_BASE * s, black=True)))


if __name__ == '__main__':
    main()
