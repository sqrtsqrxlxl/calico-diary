"""Regenerate calico's "open diary" launcher icons. Requires Pillow.

Draws the Android launcher PNGs and the Windows .ico. The same shapes are kept
by hand in res/drawable/ic_calico_foreground.xml and ic_calico_monochrome.xml.
"""
import re
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
VIOLET, SUN, COTTON, LILAC = "#5d4b94", "#ef7f55", "#f6eedd", "#dccff3"

# Geometry on a 72-unit square, the visible part of Android's 108dp canvas.
UNITS = 72
CENTRE = UNITS / 2
SUN_CENTRE, SUN_RADIUS = (36, 29.8), 15.5
LEFT_PAGE = "M36 41C30 35.5 22.3 34.3 14.9 36.1Q12.5 36.7 12.5 39.1L12.5 51.4Q12.5 54 15 53.5C22.5 52 30.5 53 36 58Z"
RIGHT_PAGE = "M36 41C42 35.5 49.7 34.3 57.1 36.1Q59.5 36.7 59.5 39.1L59.5 51.4Q59.5 54 57 53.5C49.5 52 41.5 53 36 58Z"
SMALL_SIZES, SMALL_SCALE = (16, 24, 32), 1.16  # draw the picture larger when tiny


def outline(path, steps=48):
    """Turn an SVG path made of M, L, C and Q commands into polygon points."""
    points = []
    for command, numbers in re.findall(r"([MLCQ])([^MLCQZ]*)", path):
        values = [float(n) for n in numbers.split()]
        pairs = list(zip(values[::2], values[1::2]))
        if command in "ML":
            points += pairs
            continue
        curve = [points[-1], *pairs]
        for step in range(1, steps + 1):
            t, level = step / steps, curve
            while len(level) > 1:
                level = [((1 - t) * ax + t * bx, (1 - t) * ay + t * by)
                         for (ax, ay), (bx, by) in zip(level, level[1:])]
            points.append(level[0])
    return points


def draw_icon(px, shape, scale=1.0):
    """Draw one icon at px pixels: large first, then shrunk for smooth edges."""
    size = px * max(8, 1024 // px)
    unit = size / UNITS

    def place(x, y):
        return ((CENTRE + (x - CENTRE) * scale) * unit, (CENTRE + (y - CENTRE) * scale) * unit)

    picture = Image.new("RGB", (size, size), VIOLET)
    draw = ImageDraw.Draw(picture)
    (cx, cy), r = SUN_CENTRE, SUN_RADIUS
    draw.ellipse((*place(cx - r, cy - r), *place(cx + r, cy + r)), fill=SUN)
    draw.polygon([place(*p) for p in outline(LEFT_PAGE)], fill=COTTON)
    draw.polygon([place(*p) for p in outline(RIGHT_PAGE)], fill=LILAC)

    mask = Image.new("L", (size, size), 0)
    box = (0, 0, size - 1, size - 1)
    if shape == "circle":
        ImageDraw.Draw(mask).ellipse(box, fill=255)
    else:
        ImageDraw.Draw(mask).rounded_rectangle(box, radius=16 * unit, fill=255)
    icon = picture.resize((px, px), Image.Resampling.BOX).convert("RGBA")
    icon.putalpha(mask.resize((px, px), Image.Resampling.BOX))
    return icon


def main():
    for density, px in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        draw_icon(px, "circle").save(ROOT / f"android/app/src/main/res/mipmap-{density}/ic_launcher.png")
    sizes = (16, 24, 32, 48, 64, 128, 256)
    images = [draw_icon(px, "square", SMALL_SCALE if px in SMALL_SIZES else 1.0) for px in sizes]
    images[-1].save(ROOT / "windows/runner/resources/app_icon.ico",
                    sizes=[(px, px) for px in sizes], append_images=images[:-1])
    preview = ROOT / "build/icon-preview.png"
    preview.parent.mkdir(exist_ok=True)
    draw_icon(1024, "square").save(preview)


if __name__ == "__main__":
    main()
