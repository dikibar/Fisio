"""App icon: three folds of the ribbon in Ribbon.swift. Run: python design/icon.py"""
from pathlib import Path

from PIL import Image, ImageDraw

SIZE, SCALE = 1024, 4                       # drawn larger, then reduced for smooth edges
APP = Path(__file__).resolve().parents[1] / "app"
FRONT, BACK = ("EE5C97", "D62A6F", "B51C59"), ("F48DB4", "FFB6D0", "FFC9DC")
LEFT, TOP, WIDTH, HEIGHT, FOLDS = 192, 322, 640, 380, 3   # inside the circle that the Watch cuts out


def gradient(colors):
    strip = Image.new("RGB", (1, 3))
    for i, c in enumerate(colors):
        strip.putpixel((0, i), tuple(bytes.fromhex(c)))
    return strip.resize((SIZE * SCALE, HEIGHT * SCALE), Image.Resampling.BILINEAR)


def icon():
    image = Image.new("RGB", (SIZE * SCALE, SIZE * SCALE), "white")
    t, base = WIDTH / (2 * FOLDS + 1), TOP + HEIGHT
    for colors, corners in ((BACK, ((1, TOP), (2, TOP), (3, base), (2, base))), (FRONT, ((0, base), (1, TOP), (2, TOP), (1, base)))):
        mask = Image.new("L", image.size)
        for i in range(FOLDS):
            ImageDraw.Draw(mask).polygon([((LEFT + (2 * i + x) * t) * SCALE, y * SCALE) for x, y in corners], fill=255)
        fill = Image.new("RGB", image.size, "#" + colors[-1])      # the edge pixels below the gradient
        fill.paste(gradient(colors), (0, TOP * SCALE))
        image.paste(fill, mask=mask)
    return image.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


if __name__ == "__main__":
    for target in ("LatihanBahu", "LatihanBahu Watch App"):
        icon().save(APP / target / "Assets.xcassets/AppIcon.appiconset/AppIcon.png")
