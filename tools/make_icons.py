"""Regenerate the app's geometric launcher icons. Requires Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
image = Image.new("RGB", (1024, 1024), "#f8f7f3")
draw = ImageDraw.Draw(image)
for index, (x, y) in enumerate(((220, 220), (542, 220), (220, 542), (542, 542))):
    draw.rounded_rectangle((x, y, x + 262, y + 262), radius=64,
                           fill="#d46b49" if index == 1 else "#29352f")
for density, size in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
    target = ROOT / f"android/app/src/main/res/mipmap-{density}/ic_launcher.png"
    image.resize((size, size), Image.Resampling.LANCZOS).save(target)
image.save(ROOT / "windows/runner/resources/app_icon.ico", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
