#!/usr/bin/env python3
"""Generate UG Box app icons (1024x1024) — black background, red #ff2d55 mark.

Writes 1024.png, 1024-dark.png and 1024-tinted.png into
SFI/Assets.xcassets/AppIcon.appiconset/ before the Xcode build.
Run from the repo root. Requires Pillow (pip install pillow).
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFont

OUT_DIR = "SFI/Assets.xcassets/AppIcon.appiconset"
SIZE = 1024
RED = (255, 45, 85)
BLACK = (0, 0, 0)
WHITE = (255, 255, 255)


def find_bold_font(size):
    candidates = [
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
        "/Library/Fonts/Arial Bold.ttf",
        "/System/Library/Fonts/Helvetica.ttc",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ]
    for path in candidates:
        if not os.path.exists(path):
            continue
        try:
            if path.endswith(".ttc"):
                # Helvetica.ttc index 1 is the bold face on macOS.
                return ImageFont.truetype(path, size, index=1)
            return ImageFont.truetype(path, size)
        except Exception:
            continue
    return ImageFont.load_default()


def draw_centered(draw, text, font, y_center, fill):
    bbox = draw.textbbox((0, 0), text, font=font)
    w = bbox[2] - bbox[0]
    h = bbox[3] - bbox[1]
    draw.text(((SIZE - w) / 2 - bbox[0], y_center - h / 2 - bbox[1]), text, font=font, fill=fill)


def draw_icon(path, bg, fg, sub):
    img = Image.new("RGB", (SIZE, SIZE), bg)
    draw = ImageDraw.Draw(img)
    # Red rounded border.
    draw.rounded_rectangle([64, 64, SIZE - 64, SIZE - 64], radius=180, outline=fg, width=24)
    # "UG" big, "BOX" below it.
    draw_centered(draw, "UG", find_bold_font(430), 430, fg)
    draw_centered(draw, "BOX", find_bold_font(150), 740, sub)
    img.save(path, "PNG")
    print("wrote", path)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    draw_icon(os.path.join(OUT_DIR, "1024.png"), BLACK, RED, WHITE)
    draw_icon(os.path.join(OUT_DIR, "1024-dark.png"), BLACK, RED, WHITE)
    draw_icon(os.path.join(OUT_DIR, "1024-tinted.png"), RED, BLACK, BLACK)


if __name__ == "__main__":
    sys.exit(main())
