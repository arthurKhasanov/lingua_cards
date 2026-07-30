#!/usr/bin/env python3
"""Derive the icon and splash-mark assets from the hand-authored raster master.

The master is `assets/branding/app_icon_master.png` (override with argv[1]). It
arrives as artwork on a white page, so: crop to the rounded square, then let the
iOS corner mask (radius ~22.4% of the side) eat the drawn corners. The splash
mark is cut from the same pixels, which is the point — the icon on the home
screen and the mark on the splash cannot drift apart.

The splash *background* is not ours: it stays with `tool/gen_branding.py`, which
takes it from the colour tokens (see the note in `pubspec.yaml`).
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path("assets/branding")
SRC = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT / "app_icon_master.png"
SS = 4  # supersampling for the corner mask
IOS_RADIUS = 0.2237  # Apple's icon corner radius as a fraction of the side


def content_bbox(im: Image.Image) -> tuple[int, int, int, int]:
    """Bounding box of everything that is not the white page around the icon."""
    rgb = im.convert("RGB")
    w, h = rgb.size
    px = rgb.load()

    def is_white(xy):
        r, g, b = px[xy]
        return r > 246 and g > 246 and b > 246

    left = next(x for x in range(w) if not is_white((x, h // 2)))
    right = next(x for x in range(w - 1, -1, -1) if not is_white((x, h // 2)))
    top = next(y for y in range(h) if not is_white((w // 2, y)))
    bottom = next(y for y in range(h - 1, -1, -1) if not is_white((w // 2, y)))
    return left, top, right + 1, bottom + 1


def square_crop(im: Image.Image, size: int = 1024) -> Image.Image:
    l, t, r, b = content_bbox(im)
    # keep it square: grow the short axis around its centre
    side = max(r - l, b - t)
    cx, cy = (l + r) / 2, (t + b) / 2
    box = (
        max(0, round(cx - side / 2)),
        max(0, round(cy - side / 2)),
        min(im.width, round(cx + side / 2)),
        min(im.height, round(cy + side / 2)),
    )
    return im.convert("RGB").crop(box).resize((size, size), Image.LANCZOS)


def rounded_mask(size: int) -> Image.Image:
    m = Image.new("L", (size * SS, size * SS), 0)
    ImageDraw.Draw(m).rounded_rectangle(
        (0, 0, size * SS - 1, size * SS - 1),
        radius=round(size * SS * IOS_RADIUS),
        fill=255,
    )
    return m.resize((size, size), Image.LANCZOS)


def masked(icon: Image.Image) -> Image.Image:
    out = icon.convert("RGBA")
    out.putalpha(rounded_mask(icon.width))
    return out


def splash_mark(icon: Image.Image, canvas: int = 960, mark: int = 640) -> Image.Image:
    small = masked(icon.resize((mark, mark), Image.LANCZOS))
    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    off = (canvas - mark) // 2

    # clay depth: one wide soft layer, one short dense one — same recipe as shadowCard
    for blur, opacity, dy in ((24, 0.14, 18), (6, 0.08, 4)):
        shadow = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
        shadow.paste((0, 0, 0, round(255 * opacity)), (off, off + dy), small.split()[3])
        out.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(blur)))

    out.alpha_composite(small, (off, off))
    return out


icon = square_crop(Image.open(SRC))
icon.save(OUT / "app_icon.png")
masked(icon).save(OUT / "app_icon_dark.png")
mark = splash_mark(icon)
mark.save(OUT / "splash_mark.png")
mark.save(OUT / "splash_mark_dark.png")
print("written:", *(p.name for p in sorted(OUT.glob("*.png"))))
