"""Regenerate the app's round "pebbles" launcher icons. Requires Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SCALE = 4  # draw large, then shrink, for smooth edges
size = 1024 * SCALE
image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
draw = ImageDraw.Draw(image)
draw.ellipse((0, 0, size - 1, size - 1), fill="#f8f6fc")
unit = size / 108  # same geometry as the adaptive icon's 108dp canvas
for index, (cx, cy) in enumerate(((40, 40), (68, 40), (40, 68), (68, 68))):
    r = 12
    draw.ellipse(((cx - r) * unit, (cy - r) * unit, (cx + r) * unit, (cy + r) * unit),
                 fill="#9c88c9" if index == 1 else "#3b2f5c")
image = image.resize((1024, 1024), Image.Resampling.LANCZOS)
for density, px in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
    target = ROOT / f"android/app/src/main/res/mipmap-{density}/ic_launcher.png"
    image.resize((px, px), Image.Resampling.LANCZOS).save(target)
image.save(ROOT / "windows/runner/resources/app_icon.ico",
           sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
image.save(ROOT / "build/icon-preview.png")
