# /// script
# dependencies = ["pillow==13.0.0"]
# ///
"""Cut the frame patterns, barley ornaments and launcher icon."""

from PIL import Image, ImageDraw
from pathlib import Path
from random import Random
from math import cos, sin, pi

root = Path(__file__).resolve().parents[1] / "art"
folder = root / "print"
folder.mkdir(exist_ok=True)
r = Random(9349)
for style, colour in {
    "leaf": (28, 57, 48),
    "ink": (32, 36, 34),
    "paper": (248, 233, 193),
    "red": (147, 53, 34),
    "oat": (245, 186, 74),
    "brown": (106, 67, 44),
    "sage": (210, 207, 159),
}.items():
    im = Image.new("RGB", (256, 128), colour)
    for y in range(128):
        a = r.randint(-1, 1)
        for x in range(256):
            n = r.gauss(a, 3)
            im.putpixel((x, y), tuple(int(c + n) for c in colour))
    d = ImageDraw.Draw(im, "RGBA")
    for i in range(540):
        x, y = r.randrange(256), r.randrange(128)
        d.line(
            [x, y, x + r.randrange(2, 10), y + r.randrange(2)],
            r.choice([(255, 246, 188, 10), (87, 55, 33, 12)]),
        )
    im.save(folder / (style + ".png"))
im = Image.new("RGBA", (132, 38))
d = ImageDraw.Draw(im)
for i in range(122):
    y = 28 - (i * i // 840)
    d.line((i, y, i, y + 1), "#fec758")
    if i % 11 != 0 or i < 23:
        continue
    d.polygon([(i - 6, y), (i - 1, y - 8), (i + 9, y - 12), (i + 4, y - 4)], "#f2bf56")
    d.polygon(
        [(i - 1, y + 2), (i + 8, y + 3), (i + 15, y + 8), (i + 6, y + 8)], "#ffe298"
    )
d.polygon([(117, 13), (121, 6), (131, 2), (126, 10)], "#fbd177")
im.save(folder / "barley.png")
im.transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(folder / "barley_l.png")
im = Image.new("RGB", (108, 108), "#17372d")
d = ImageDraw.Draw(im)
for j in range(30):
    theta = 2 * pi * j / 30
    d.polygon(
        [(54, 54)]
        + [
            (54 + int(44 * cos(theta + t)), 54 + int(44 * sin(theta + t)))
            for t in [0, 0.104]
        ],
        "#305136",
    )
d.ellipse((19, 19, 89, 89), fill="#fdd675", outline="#b0552d", width=3)
d.ellipse((23, 23, 85, 85), fill="#ffc054", outline="#f5a532")
farm = Image.open(root / "build" / "house.png").convert("RGBA")
farm = farm.crop(farm.getbbox())
farm.thumbnail((62, 61), Image.Resampling.NEAREST)
im.paste(farm, (54 - farm.width // 2, 55 - farm.height // 2), farm)
im.resize((432, 432), Image.Resampling.NEAREST).save(root / "croft.png")
