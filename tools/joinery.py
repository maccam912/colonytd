# /// script
# requires-python = ">=3.10"
# dependencies = ["Pillow==13.0.0"]
# ///
"""Draw Lanternwake's cabinet, chart paper, lettering grounds and headlands.
Run with Pillow. Pixel borders are preserved by nine-patching at 2x scale.
"""

from math import cos, pi, sin
from pathlib import Path
from random import Random

from PIL import Image, ImageColor, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets/interface"
OUT.mkdir(parents=True, exist_ok=True)
rng = Random(440)
pick = rng.choice
rr = rng.randint


def c(s):
    return s if isinstance(s, tuple) else ImageColor.getrgb("#" + s)


def start(w, h):
    global im, d, W, H
    W, H = w, h
    im = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(im)


def save(name):
    im.save(OUT / (name + ".png"))


def tint(col, n):
    return tuple(min(255, max(0, k + n)) for k in c(col))


def line(x, y, a, b, col):
    d.line((x, y, a, b), c(col))


def box(x, y, a, b, col):
    d.rectangle((x, y, a, b), c(col))


def cut(x, y, a, b, col, r=2):
    for i in range(r):
        n = r - i
        if i == 0 and r > 2:
            n += 1
        line(x + n, y + i, a - n, y + i, col)
        line(x + n, b - i, a - n, b - i, col)
    box(x, y + r, a, b - r, col)


def edge(n, col, r=2, raised=0):
    cut(n, n, W - n - 1, H - 1 - n - raised, col, r)


def tooth(x, y):
    cut(x - 2, y - 2, x + 2, y + 2, "492942", 1)
    box(x - 1, y - 1, x + 1, y + 1, "d78846")
    line(x - 1, y - 1, x + 1, y - 1, "ffe290")
    line(x - 1, y, x, y, "ffeec1")


def grain(base, pad=5, dy=0, amount=15):
    for j in range(W * H // amount):
        x, y = rr(pad + 1, W - pad - 3), rr(pad + 1, H - pad - 3 - dy)
        k = rr(1, 15)
        d.line((x, y, min(x + k, W - pad - 2), y), tint(base, pick([-8, 6, -5, 8, 6])))


# Masked edges and very restrained fibres let small type stay clear.
def paper(which):
    start(290, 218)
    rim = (
        ["302139", "80482e", "c68044", "ffd886", "62352e", "b16a40", "e1a85f"]
        if which == "journal"
        else ["79422c", "c38c53", "e7b365"]
    )
    for i, col in enumerate(rim):
        edge(i, col, 4 if i < 4 else 2)
    n = len(rim)
    base = "ffe6af" if which != "map" else "eed49b"
    edge(n, base)
    for y in range(n + 1, H - n - 1):
        for x in range(n + 1, W - n - 1):
            z = min(x, y, W - 1 - x, H - 1 - y) - n
            noise = (
                sin(x * 0.05 + y * 0.03) * 2.0
                + cos(x * 0.086 - y * 0.067) * 1.4
                + sin(x * 0.07) * 2.4
            )
            amt = round(noise + rr(-2, 2)) - max(0, 9 - z)
            col = tint(base, amt)
            im.putpixel((x, y), col)
    for _ in range(750):
        x, y = rr(n + 1, W - n - 4), rr(n + 2, H - 4 - n)
        d.line((x, y, x + rr(0, 2), y), tint(base, rr(-16, -6)))
    for i in range(26):
        x = rr(n + 2, W - n - 7)
        y = pick((n, H - n - 1))
        d.line((x, y, x + rr(1, 4), y), tint(base, -27))
    if which == "journal":
        for x in [7, W - 8]:
            for y in [7, H - 8]:
                tooth(x, y)
    if which == "map":
        for x in (76, 199):
            line(x, n + 2, x, H - n - 2, "e4c58c")
            line(x + 1, n + 2, x + 1, H - n - 2, "f9e2aa")
        line(n + 1, 130, W - n - 2, 130, "e6c68d")
        line(n + 1, 131, W - n - 2, 131, "f5dda5")
    save(which)


for name in ["map", "paper", "journal"]:
    paper(name)

start(230, 128)
for y in range(H):
    i = y % 32
    col = {0: "251b2c", 1: "a25d39", 2: "874932", 31: "46283a", 30: "573035"}.get(
        i, "663835"
    )
    d.line((0, y, W, y), tint(col, rr(-4, 4)))
for j in range(710):
    x = rr(0, W)
    y = rr(0, H)
    if y % 32 not in range(3, 30):
        continue
    k = rr(3, 72)
    col = pick(["603236", "703a34", "774434", "553039"])
    line(x, y, x + k, y, col)
    if j % 7 == 0:
        line(x + 3, y - 1, x + k - 2, y - 1, col)
for i in range(11):
    x, y = rr(2, W), 16 + rr(0, 3) * 32 + rr(-8, 8)
    for a, b, col in [(11, 3, "583036"), (7, 2, "734033"), (4, 1, "462339")]:
        d.ellipse((x - a, y - b, x + a, y + b), c(col))
save("desk")
# Raised wood, paint and enamel. Light comes from the upper left.
finishes = {
    "pine": "432637 8f4531 b66337 e78d46 ffd385 f5b867",
    "spruce": "192439 12364a 215c68 358383 74bda0 20575e",
    "coral": "421e32 862736 c64634 e9613c ffad68 c43e33",
    "saffron": "452535 91472a c96a29 f6a434 fff394 ffcb53",
    "slate": "352638 483446 65505a 8b706b ae937d 786367",
    "blue": "202338 293452 344d72 52789a 97caca 2e506c",
    "cream": "643c32 b07644 d99958 f3c77f fff4bd ffe1a1",
    "violet": "242238 39305a 69466c 936387 d9a4a2 64426a",
}
for k, pal in finishes.items():
    a, b, f, g, h, m = pal.split()
    start(105, 36)
    edge(0, a, 3)
    edge(1, b, 2, 1)
    edge(1, f, 2, 3)
    edge(2, g, 2, 3)
    edge(3, m, 1, 4)
    line(5, 2, W - 6, 2, h)
    line(2, 4, 2, H - 9, h)
    line(W - 4, 6, W - 4, H - 9, f)
    line(4, H - 6, W - 6, H - 6, b)
    grain(m, 4, 4)
    for x in [6, W - 7]:
        line(x, 9, x, H - 13, f)
        line(x + 1, 10, x + 1, H - 14, g)
    save(k)
# Cabinet shell with join lines, floating brass corner pieces.
for k in ("case", "nightcase", "header"):
    start(155, 98 if k != "header" else 39)
    inside = {"case": "f9d99e", "nightcase": "21384f", "header": "543037"}[k]
    for i, col in enumerate(
        [
            "211c2d",
            "382135",
            "935037",
            "d58446",
            "ffc26e",
            "b16a40",
            "89432f",
            "442435",
            inside,
        ]
    ):
        edge(i, col, max(1, 4 - i))
    grain(inside, 9, 0, 14)
    for j in range(48):
        x = rr(7, W - 15)
        y = pick((3, 5, H - 5, H - 7))
        d.line((x, y, x + rr(1, 7), y), pick([c("c0703d"), c("ae5c37")]))
    for i in (0, 1):
        im = im.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        for j in (0, 1):
            im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            d = ImageDraw.Draw(im)
            for x, col in [(1, "372333"), (2, "e59b46"), (3, "ffe589")]:
                line(x, 6, x, 13, col)
                line(6, x, 13, x, col)
            cut(2, 2, 8, 8, "573142", 2)
            cut(3, 3, 7, 7, "f1a748", 1)
            tooth(5, 5)
    save(k)

# Cloth pennants for section headings. Fold-back ends are part of the sprite.
for k, pal in [
    ("ribbon", "7f2832 b13a33 d84f32 f98652"),
    ("ensign", "194252 1c5b60 24737a 55a597"),
]:
    start(177, 34)
    b, m, f, h = pal.split()
    for dx, col in [(0, "361f33"), (1, b), (2, m)]:
        for x in range(dx, 22):
            n = max(0, 7 - x + dx)
            for j in [x, W - 1 - x]:
                line(j, 8 + dx, j, 32 - dx, col)
                if n:
                    d.line((j, 20 - n, j, 20 + n), (0, 0, 0, 0))
    for x in range(9, 21):
        for j in [x, W - 1 - x]:
            line(j, 22, j, 24 + (x - 9) * 2 // 3, "401e31")
    for dx, col in [(0, "322136"), (1, b), (2, f), (3, m)]:
        cut(10 + dx, dx, W - 11 - dx, 26 - dx, col, 1)
    line(14, 2, W - 15, 2, h)
    for x in range(15, W - 12, 4):
        line(x, 4, x + 1, 4, h)
        line(x, 22, x + 1, 22, h)
    save(k)
# A gilded circular setting for illustrated controls.
for k, pal in [
    ("brass", "392137 7c3d2f d58b3f ffd575 985832 482e39 633736"),
    ("seal", "472335 932b30 b53929 ed6641 92212e d84d36 b1372f"),
]:
    start(34, 34)
    for i, col in enumerate(pal.split()):
        d.ellipse((i, i, 33 - i, 33 - i), c(col))
        if i == 3:
            d.arc((i, i, 33 - i, 33 - i), 190, 310, c("ffe9ac"), 2)
    save(k)


# Narrow seascape mural over the workbench: reserve the left for lettering.
def headland(night):
    start(208, 50)
    sky = (
        ["11223b", "192e56", "2c4376", "634f80", "c97277", "f8ab73"]
        if night
        else ["256984", "367e98", "529eb2", "80bdc5", "ffdc9a", "ffb570"]
    )
    for y in range(37):
        ix = min(5, int((y / 36) ** 1.8 * 6))
        line(0, y, W - 1, y, sky[ix])
    for j in range(45):
        x = rr(15, 204)
        y = rr(1, 29)
        if night:
            d.point((x, y), c("fff1a1"))
        else:
            line(
                x,
                y,
                min(W, x + rr(4, 22)),
                y,
                tint(sky[min(5, int((y / 36) ** 1.8 * 6))], 15),
            )
    d.ellipse((141, 5, 156, 20), c("fff2a1"))
    if night:
        d.ellipse((145, 3, 157, 15), c("253966"))
    if not night:
        for x, y in [(110, 16), (134, 22), (193, 5)]:
            for j in range(15):
                a = rr(-13, 13)
                b = rr(1, 5)
                d.ellipse(
                    (x + a - b, y - b - rr(0, 3), x + a + b, y + b // 2), c("ffe2aa")
                )
            line(x - 23, y, x + 20, y, "ffedbb")
            line(x - 15, y + 2, x + 26, y + 2, "ffe6b2")
        for x, y in [(122, 8), (128, 11), (112, 10)]:
            d.line([(x - 2, y - 1), (x, y + 1), (x + 2, y - 1)], c("234661"))
    for x in range(W):
        v = 30 + int(sin(0.1 * x) * 3 + sin(0.3 * x) + cos(0.04 * x) * 3)
        line(x, v, x, H, "4e486b" if night else "498294")
    for y in range(35, 50):
        line(
            0,
            y,
            W - 1,
            y,
            ["233654", "304465", "3b5371"][rr(0, 2)]
            if night
            else ["216685", "297993", "338c9d"][rr(0, 2)],
        )
    for j in range(34):
        x = rr(123, 173)
        y = rr(35, 49)
        line(x, y, x + rr(0, 6), y, "e39d68" if night else "fbd390")
    for x in range(154, 208):
        y = round(47 - 14 * sin((x - 154) / 45 * pi * 0.75) - rr(0, 2))
        line(x, y, x, 49, "182e3e")
        line(x, y, x, y + rr(0, 3), "2c6160" if night else "629857")
    for x in [164, 169, 172, 198, 201, 205]:
        h = rr(5, 15)
        d.polygon(
            [(x - 3, 34), (x, 34 - h), (x + 3, 34)], c("142e43" if night else "214a4a")
        )
    lamp = Image.open(OUT.parent / "buildings/lamp_1.png").resize(
        (31, 46), Image.Resampling.NEAREST
    )
    im.alpha_composite(lamp, (169, -3))
    for x in range(135):
        for y in range(H):
            src = im.getpixel((x, y))
            a = max(0, 1 - (x / 135) ** 3) * 0.88
            rgb = (12, 30, 53) if night else (12, 59, 71)
            im.putpixel(
                (x, y), tuple(int(src[i] * (1 - a) + rgb[i] * a) for i in range(3))
            )
    save("dusk" if night else "morning")


headland(False)
headland(True)
