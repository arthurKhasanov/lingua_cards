#!/usr/bin/env python3
"""Repaint the launch storyboard's own view with the splash's top-left stop.

`flutter_native_splash` writes the view's `backgroundColor` as **white**, from a
hardcoded template (`templates.dart`), and never touches it again: its `color`
option only generates a flat 1×1 background image, and with `background_image`
set it is ignored entirely (`ios.dart`, `_createBackground` — the two are an
`else if`). So the last piece of the stock Flutter splash stays in the file.

Normally the background image covers it edge to edge and nothing shows. The case
where it does show is a cold launch slow enough for the view to render before the
image decodes — which is exactly the moment the founder is looking at when they
say the old splash flashes.

Run **after** `dart run flutter_native_splash:create`, which rewrites the file.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STORYBOARD = ROOT / "ios" / "Runner" / "Base.lproj" / "LaunchScreen.storyboard"
COLORS_DART = ROOT / "lib" / "core" / "theme" / "app_colors.dart"

# The one colour on screen before anything else: the same stop the splash
# background starts from, so the view underneath cannot differ from the image
# over it. Read from the tokens, never typed in twice.
TOKEN = "bgGradientStart"
SCHEME = "light"


def token_rgb() -> tuple[float, float, float]:
    source = COLORS_DART.read_text(encoding="utf-8")
    block = re.split(r"AppColors\s+" + SCHEME + r"\b", source)
    if len(block) < 2:
        raise SystemExit(f"{SCHEME} scheme not found in {COLORS_DART}")

    match = re.search(TOKEN + r":\s*Color\(0x([0-9A-Fa-f]{8})\)", block[1])
    if match is None:
        raise SystemExit(f"{TOKEN} not found in the {SCHEME} scheme")

    argb = match.group(1)
    return tuple(int(argb[i : i + 2], 16) / 255 for i in (2, 4, 6))


def main() -> int:
    if not STORYBOARD.exists():
        raise SystemExit(f"not found: {STORYBOARD}")

    red, green, blue = token_rgb()
    replacement = (
        f'<color key="backgroundColor" red="{red:.6f}" green="{green:.6f}" '
        f'blue="{blue:.6f}" alpha="1" colorSpace="custom" '
        f'customColorSpace="sRGB"/>'
    )

    source = STORYBOARD.read_text(encoding="utf-8")
    patched, count = re.subn(
        r'<color key="backgroundColor"[^/]*/>',
        replacement,
        source,
    )
    if count != 1:
        raise SystemExit(
            f"expected exactly one backgroundColor in the storyboard, found {count}"
        )

    STORYBOARD.write_text(patched, encoding="utf-8")
    print(f"  {STORYBOARD.relative_to(ROOT)}  ← {TOKEN} ({SCHEME})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
