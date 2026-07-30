#!/usr/bin/env python3
"""Generates the branding assets: app icon and splash screen, light and dark.

Why a generator instead of five hand-drawn SVG files: the colours are not typed
here, they are *read out of* `lib/core/theme/app_colors.dart`. An icon cannot
drift away from the app's palette if there is only one place where the palette
lives. Change a token in Dart, re-run this, and the icon follows.

Geometry is declared once and reused by every output, so the mark on the splash
screen is the same mark as on the icon, not a look-alike.

Outputs (SVG source + rendered PNG, both committed):
    assets/branding/app_icon.{svg,png}          1024  icon master, opaque
    assets/branding/app_icon_dark.{svg,png}     1024  iOS 18 dark, transparent
    assets/branding/splash_mark.{svg,png}        960  splash mark, light (240 pt @4x)
    assets/branding/splash_mark_dark.{svg,png}   960  splash mark, dark
    assets/branding/splash_bg.{svg,png}         1024  gradient, light
    assets/branding/splash_bg_dark.{svg,png}    1024  gradient, dark

Requires `rsvg-convert` (brew install librsvg) and Pillow.

Usage:  python3 tool/gen_branding.py
"""

from __future__ import annotations

import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
COLORS_DART = ROOT / "lib" / "core" / "theme" / "app_colors.dart"
OUT_DIR = ROOT / "assets" / "branding"

# ---------------------------------------------------------------- tokens

TOKEN_RE = re.compile(r"(\w+):\s*Color\(0x([0-9A-Fa-f]{8})\)")
SCHEME_RE = re.compile(
    r"static const AppColors (light|dark) = AppColors\((.*?)\n  \);",
    re.DOTALL,
)


def read_schemes() -> dict[str, dict[str, str]]:
    """Parses the two `AppColors` const blocks into {scheme: {token: '#rrggbb'}}.

    Alpha is dropped: every token used by the branding is opaque, and a splash
    screen has nothing to be translucent against.
    """
    source = COLORS_DART.read_text(encoding="utf-8")
    schemes: dict[str, dict[str, str]] = {}
    for scheme, body in SCHEME_RE.findall(source):
        schemes[scheme] = {
            name: "#" + argb[2:] for name, argb in TOKEN_RE.findall(body)
        }
    missing = {"light", "dark"} - schemes.keys()
    if missing:
        raise SystemExit(f"app_colors.dart: scheme(s) not found: {missing}")
    return schemes


# ---------------------------------------------------------------- geometry
#
# One 1024 canvas for every output. The icon fills it; the splash mark uses the
# same numbers on a transparent ground, so the two are literally the same shape.
#
# Content is kept inside ~x/y 110..915 because iOS masks the icon into a
# squircle (corner radius ≈22% of the side) and eats anything near a corner.


@dataclass(frozen=True)
class Bubble:
    x: float
    y: float
    w: float
    h: float
    r: float
    tail: str | None  # 'left' | 'right' | None — bottom corner the tail leaves
    glyph: str
    glyph_dy: float = 0.0


# The white shape is the English word and it is a *card*, not a bubble: on the
# study screen the word arrives on a white card, and the icon should show the
# same object. It has no tail. The tailed bubble next to it is the **offered
# translation** — something said about the card, which may be false. That is the
# whole product in two shapes, which is why the thumbs belong to the bubble.
BUBBLE_WORD = Bubble(x=118, y=222, w=452, h=404, r=104, tail=None, glyph="A")
BUBBLE_TRANSLATION = Bubble(
    x=452, y=428, w=452, h=404, r=104, tail="right", glyph="Я", glyph_dy=6
)

# Verdict circles sit on the pull side each one means: 👎 left, 👍 right —
# exactly as on the study screen (decisions_current.md §7).
THUMB_UP = (790, 264, 138)  # cx, cy, r
THUMB_DOWN = (242, 764, 132)

GLYPH_SIZE = 268
SPLASH_MARK_PT = 240
FONT = "SF Pro Display, Helvetica Neue, Helvetica, Arial, sans-serif"


def bubble_path(b: Bubble) -> str:
    """Rounded rect, plus a tail when the shape is a bubble rather than a card."""
    x, y, w, h, r = b.x, b.y, b.w, b.h, b.r
    right, bottom = x + w, y + h
    tail_h = 78.0
    if b.tail is None:
        return (
            f"M {x + r} {y} H {right - r} A {r} {r} 0 0 1 {right} {y + r} "
            f"V {bottom - r} A {r} {r} 0 0 1 {right - r} {bottom} "
            f"H {x + r} A {r} {r} 0 0 1 {x} {bottom - r} V {y + r} "
            f"A {r} {r} 0 0 1 {x + r} {y} Z"
        )
    if b.tail == "left":
        # tail hangs off the bottom-left, pointing down-left
        tx = x + w * 0.20
        return (
            f"M {x + r} {y} H {right - r} A {r} {r} 0 0 1 {right} {y + r} "
            f"V {bottom - r} A {r} {r} 0 0 1 {right - r} {bottom} "
            f"H {tx + 96} C {tx + 52} {bottom} {tx + 34} {bottom + tail_h * 0.5} "
            f"{tx - 26} {bottom + tail_h} "
            f"C {tx + 10} {bottom - 6} {tx - 4} {bottom} {x + r} {bottom} "
            f"A {r} {r} 0 0 1 {x} {bottom - r} V {y + r} "
            f"A {r} {r} 0 0 1 {x + r} {y} Z"
        )
    # Wide at the base and short, so it still reads as a tail at 60 pt instead of
    # thinning into an icicle.
    tx = x + w * 0.80
    return (
        f"M {x + r} {y} H {right - r} A {r} {r} 0 0 1 {right} {y + r} "
        f"V {bottom - r} A {r} {r} 0 0 1 {right - r} {bottom} "
        f"H {tx + 44} "
        f"C {tx + 46} {bottom + 30} {tx + 26} {bottom + 58} {tx - 8} {bottom + tail_h} "
        f"C {tx - 44} {bottom + tail_h * 0.52} {tx - 62} {bottom} {tx - 116} {bottom} "
        f"H {x + r} A {r} {r} 0 0 1 {x} {bottom - r} V {y + r} "
        f"A {r} {r} 0 0 1 {x + r} {y} Z"
    )


# A thumb, drawn in a local 0..100 box as a union of four rounded shapes rather
# than one clever path: at icon sizes the seams are invisible and the shape stays
# editable by hand. Defined pointing up; the down variant is the same group
# mirrored, so the two can never disagree.
THUMB_PARTS = (
    '<rect x="4" y="42" width="26" height="52" rx="9"/>'
    '<path d="M38 94 H74 C86 94 92 87 93 78 L98 52 '
    "C99 43 93 37 84 37 H62 L66 20 "
    'C68 9 62 2 53 2 C46 2 42 6 40 13 L34 34 V90 Z"/>'
)


def thumb(cx: float, cy: float, r: float, up: bool, fill: str) -> str:
    """Places the thumb glyph inside a circle of radius `r` centred at cx,cy."""
    scale = (r * 2 * 0.62) / 100
    flip = "" if up else " scale(1,-1)"
    dx, dy = -50 * scale, -48 * scale
    return (
        f'<g fill="{fill}" transform="translate({cx},{cy})'
        f'{flip} translate({dx},{dy}) scale({scale})">{THUMB_PARTS}</g>'
    )


# ---------------------------------------------------------------- svg


def shadow_defs(opacity: float) -> str:
    """Two-layer soft shadow — `shadowCard` of design_tokens.md §, in SVG terms."""
    return (
        '<filter id="soft" x="-30%" y="-30%" width="170%" height="170%">'
        f'<feDropShadow dx="0" dy="12" stdDeviation="16" '
        f'flood-color="#000" flood-opacity="{opacity}"/>'
        f'<feDropShadow dx="0" dy="2" stdDeviation="3" '
        f'flood-color="#000" flood-opacity="{opacity * 0.5:.3f}"/>'
        "</filter>"
    )


def mark(c: dict[str, str], *, on_gradient: bool) -> str:
    """The mark itself: two bubbles and two verdict circles.

    `on_gradient=True` means a saturated ground (the icon), `False` a pale one
    (the splash). Rule §8 is applied literally in both: a coloured glyph never
    sits directly on the gradient, only on a surface.

    On the icon both shapes are therefore *lighter* than the ground and the
    circles are `surface` carrying a coloured thumb. On the splash the ground is
    already pale, so the translation bubble and the circles are the ones that
    carry colour, and the glyphs on them flip to `surface`.

    The earlier attempt filled the translation bubble with `primary` on the icon
    too. That is the top stop of the icon's own gradient, so the bubble
    dissolved into the background — visible immediately, invisible to any test.
    """
    word_fill = c["surface"]
    word_glyph = c["textPrimary"]
    if on_gradient:
        translation_fill = c["bgGradientStart"]
        translation_glyph = c["primary"]
    else:
        translation_fill = c["primary"]
        translation_glyph = c["onPrimary"]

    # On the splash the card is `surface` on a `surface`-adjacent ground, and in
    # the dark scheme that is #302119 on #241812 — technically visible, actually
    # mush. The `border` token exists for exactly this edge and costs nothing in
    # the light scheme, so the card is outlined on both.
    card_stroke = (
        "" if on_gradient else f' stroke="{c["border"]}" stroke-width="6"'
    )

    parts = [
        # translation bubble first: the word bubble overlaps it, as on the deck
        f'<g filter="url(#soft)">'
        f'<path d="{bubble_path(BUBBLE_TRANSLATION)}" fill="{translation_fill}"/>'
        f"</g>",
        f'<text x="{BUBBLE_TRANSLATION.x + BUBBLE_TRANSLATION.w / 2}" '
        f'y="{BUBBLE_TRANSLATION.y + BUBBLE_TRANSLATION.h / 2 + GLYPH_SIZE * 0.36 + BUBBLE_TRANSLATION.glyph_dy}" '
        f'font-family="{FONT}" font-size="{GLYPH_SIZE}" font-weight="700" '
        f'text-anchor="middle" fill="{translation_glyph}">'
        f"{BUBBLE_TRANSLATION.glyph}</text>",
        f'<g filter="url(#soft)">'
        f'<path d="{bubble_path(BUBBLE_WORD)}" fill="{word_fill}"{card_stroke}/>'
        f"</g>",
        f'<text x="{BUBBLE_WORD.x + BUBBLE_WORD.w / 2}" '
        f'y="{BUBBLE_WORD.y + BUBBLE_WORD.h / 2 + GLYPH_SIZE * 0.36}" '
        f'font-family="{FONT}" font-size="{GLYPH_SIZE}" font-weight="700" '
        f'text-anchor="middle" fill="{word_glyph}">{BUBBLE_WORD.glyph}</text>',
    ]

    for (cx, cy, r), up, verdict in (
        (THUMB_UP, True, c["verdictTrue"]),
        (THUMB_DOWN, False, c["verdictFalse"]),
    ):
        circle_fill = c["surface"] if on_gradient else verdict
        glyph_fill = verdict if on_gradient else c["surface"]
        parts.append(
            f'<g filter="url(#soft)">'
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{circle_fill}"/></g>'
        )
        parts.append(thumb(cx, cy, r, up, glyph_fill))

    return "".join(parts)


def svg(body: str, *, defs: str = "", size: int = 1024, view_box: str = "0 0 1024 1024") -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" '
        f'height="{size}" viewBox="{view_box}">'
        f"<defs>{defs}</defs>{body}</svg>"
    )


def mark_view_box() -> str:
    """Square viewBox tight around the mark, computed from the geometry above.

    The icon wants the full 1024 canvas — iOS gives it a whole tile. The splash
    mark does not: keeping the icon's padding there would leave transparent
    margin baked into the PNG, and `flutter_native_splash` centres the *image*,
    not the ink inside it. The mark would render small and visibly off-centre.
    """
    pad = 22.0  # room for the drop shadow and the card outline
    xs = [
        THUMB_DOWN[0] - THUMB_DOWN[2],
        THUMB_UP[0] + THUMB_UP[2],
        BUBBLE_WORD.x,
        BUBBLE_TRANSLATION.x + BUBBLE_TRANSLATION.w,
    ]
    ys = [
        THUMB_UP[1] - THUMB_UP[2],
        BUBBLE_WORD.y,
        THUMB_DOWN[1] + THUMB_DOWN[2],
        BUBBLE_TRANSLATION.y + BUBBLE_TRANSLATION.h + 78.0,  # tail
    ]
    x0, x1 = min(xs) - pad, max(xs) + pad
    y0, y1 = min(ys) - pad, max(ys) + pad
    side = max(x1 - x0, y1 - y0)
    # centre the shorter axis so the mark is optically centred, not box-centred
    x0 -= (side - (x1 - x0)) / 2
    y0 -= (side - (y1 - y0)) / 2
    return f"{x0:.1f} {y0:.1f} {side:.1f} {side:.1f}"


def gradient_def(start: str, end: str) -> str:
    """`topLeft → bottomRight`, matching AppBackground exactly.

    In objectBoundingBox units this survives being stretched to any aspect
    ratio the same way Flutter's `Alignment.topLeft → bottomRight` does — which
    is what makes the splash meet the first frame without a visible seam.
    """
    return (
        '<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">'
        f'<stop offset="0" stop-color="{start}"/>'
        f'<stop offset="1" stop-color="{end}"/>'
        "</linearGradient>"
    )


def icon_svg(c: dict[str, str], *, opaque: bool) -> str:
    """The launcher icon.

    Opaque variant: a saturated `primary → confettiAccent` ground. The app's own
    `bgGradientStart → End` is far too pale to survive a home screen — it would
    read as a blank white tile. Same two warm poles, turned up.

    Transparent variant feeds iOS 18 dark/tinted, where the system supplies the
    ground itself, so drawing one would be wrong. It keeps the **light** content
    colours on purpose: the shapes have to read against whatever dark ground iOS
    puts behind them, and `surface` of the dark scheme (#302119) would be that
    ground, leaving an icon of invisible cards.
    """
    defs = shadow_defs(0.20 if opaque else 0.28)
    body = ""
    if opaque:
        defs += gradient_def(c["primary"], c["confettiAccent"])
        body += '<rect width="1024" height="1024" fill="url(#bg)"/>'
    return svg(body + mark(c, on_gradient=True), defs=defs)


def splash_mark_svg(c: dict[str, str]) -> str:
    """Authored at 4x for a 240 pt mark — `flutter_native_splash` wants 4x input."""
    return svg(
        mark(c, on_gradient=False),
        defs=shadow_defs(0.16),
        size=SPLASH_MARK_PT * 4,
        view_box=mark_view_box(),
    )


def splash_bg_svg(c: dict[str, str]) -> str:
    return svg(
        '<rect width="1024" height="1024" fill="url(#bg)"/>',
        defs=gradient_def(c["bgGradientStart"], c["bgGradientEnd"]),
    )


# ---------------------------------------------------------------- render


def render(name: str, source: str, px: int) -> None:
    svg_path = OUT_DIR / f"{name}.svg"
    png_path = OUT_DIR / f"{name}.png"
    svg_path.write_text(source, encoding="utf-8")
    subprocess.run(
        [
            "rsvg-convert",
            "--width", str(px),
            "--height", str(px),
            "--output", str(png_path),
            str(svg_path),
        ],
        check=True,
    )
    print(f"  {png_path.relative_to(ROOT)}  {px}×{px}")


def main() -> int:
    if not COLORS_DART.exists():
        raise SystemExit(f"not found: {COLORS_DART}")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    schemes = read_schemes()
    light, dark = schemes["light"], schemes["dark"]

    # The icon and the splash mark are no longer generated here: 2026-07-30 the
    # founder replaced the drawn mark with a hand-authored raster master, and
    # `tool/prepare_icon.py` derives the four files from it. Rendering them here
    # too would silently revert the branding on the next colour tweak. The
    # `icon_svg`/`splash_mark_svg` builders are kept — they are the record of the
    # generated variant, and the only thing needed to go back to it is this call
    # list.
    print("branding assets:")
    render("splash_bg", splash_bg_svg(light), 1024)
    render("splash_bg_dark", splash_bg_svg(dark), 1024)
    return 0


if __name__ == "__main__":
    sys.exit(main())
