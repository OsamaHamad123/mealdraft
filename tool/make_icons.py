"""Draws the app icon in every size the app needs. Run: python tool/make_icons.py

The icon is the plate from the Today page with an egg yolk on it. It is drawn
by code, so the colours stay the same as in lib/core/theme.
"""

from pathlib import Path

from PIL import Image, ImageDraw

COBALT = (27, 63, 160, 255)
WHITE = (255, 255, 255, 255)
WELL = (220, 228, 240, 255)
YOLK = (247, 188, 51, 255)
SHINE = (255, 224, 138, 255)
CLEAR = (0, 0, 0, 0)

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"
WEB = ROOT / "web"


def draw(size, plate, background=CLEAR, corner=None, single_colour=False):
    """`plate` is the width of the plate, as a part of the icon's width."""
    big = size * 8  # Drawn large, then made small, for smooth edges.
    image = Image.new("RGBA", (big, big), CLEAR)
    pen = ImageDraw.Draw(image)

    def circle(radius, colour, dx=0.0, dy=0.0):
        r, x, y = radius * big, (0.5 + dx) * big, (0.5 + dy) * big
        pen.ellipse((x - r, y - r, x + r, y + r), fill=colour)

    if corner is not None:
        pen.rounded_rectangle((0, 0, big - 1, big - 1), corner * big, background)
    elif background != CLEAR:
        pen.rectangle((0, 0, big, big), background)

    r = plate / 2
    if single_colour:
        # Android tints this one, so only the shape matters.
        circle(r, WHITE)
        circle(r * 0.86, CLEAR)
        circle(r * 0.44, WHITE)
    else:
        circle(r, WHITE)
        circle(r * 0.91, COBALT)
        circle(r * 0.84, WHITE)
        circle(r * 0.46, YOLK)
        circle(r * 0.10, SHINE, dx=-r * 0.17, dy=-r * 0.19)
    return image.resize((size, size), Image.LANCZOS)


def save(image, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)


for name, scale in {
    "mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4,
}.items():
    folder = RES / f"mipmap-{name}"
    save(draw(int(48 * scale), 0.76, COBALT, corner=0.22), folder / "ic_launcher.png")
    # Android 8 and newer cut their own shape out of a 108 dp square. Only the
    # middle 66 dp are always visible.
    save(draw(int(108 * scale), 0.56), folder / "ic_launcher_foreground.png")
    save(
        draw(int(108 * scale), 0.56, single_colour=True),
        folder / "ic_launcher_monochrome.png",
    )

for size in (192, 512):
    save(draw(size, 0.76, COBALT, corner=0.22), WEB / f"icons/Icon-{size}.png")
    save(draw(size, 0.62, COBALT), WEB / f"icons/Icon-maskable-{size}.png")
save(draw(32, 1.0), WEB / "favicon.png")
