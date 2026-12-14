# /// script
# requires-python = ">=3.10"
# dependencies = ["Pillow==13.0.0"]
# ///
"""Paint Croft's terrain, buildings and walking sprites with a limited pixel palette.

Run with uv run art_tools/croft.py. No network services, external art or OS fonts.
"""

from functools import lru_cache
from math import cos, pi, sin
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw, ImageFilter

out = Path(__file__).resolve().parents[1] / "art"
out.mkdir(exist_ok=True)
rng = Random(120255)
rand = rng.randint
pick = rng.choice
INK = "302833"
WOOD = ["3c2a29", "723b2a", "a76035", "d78d49", "f9c673", "ffe4a2"]
ROCK = ["35303c", "544857", "857879", "ad9d90", "dbccb2", "fff1ca"]
STRAW = ["541f24", "884021", "b56223", "d79427", "f7c845", "ffea8b"]
RED = ["54232b", "88312b", "af4026", "d55a29", "f5833e", "ffa858"]
TEAL = ["223335", "264b47", "336560", "51877a", "7ca583", "b4ce99"]


@lru_cache(1024)
def rgb(s):
    return tuple(bytes.fromhex(s))


def c(s):
    return rgb(s) if isinstance(s, str) else s


def start(w=64, h=64):
    global im, d
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)


def box(x, y, a, b, k):
    d.rectangle((x, y, a, b), c(k))


def pt(x, y, k):
    d.point((x, y), c(k))


def line(x, y, a, b, k, w=1):
    d.line((x, y, a, b), c(k), w)


def poly(p, k):
    d.polygon(p, c(k))


def oval(x, y, r, t, k):
    d.ellipse((x - r, y - t, x + r, y + t), c(k))


def stroke(col=INK):
    global im, d
    a = im.getchannel("A")
    edge = Image.new("RGBA", im.size, c(col))
    edge.putalpha(a.filter(ImageFilter.MaxFilter(3)))
    edge.alpha_composite(im)
    im = edge
    d = ImageDraw.Draw(im)


def save(key):
    p = out / (key + ".png")
    p.parent.mkdir(parents=True, exist_ok=True)
    im.save(p)


def sheet(key, images, cols):
    w, h = images[0].size
    start(w * cols, h * ((len(images) + cols - 1) // cols))
    for i, img in enumerate(images):
        im.paste(img, (i % cols * w, i // cols * h))
    save(key)


# Leaf masses shade into cool blue-green, lit from high on the left.
TREE = [
    s.split()
    for s in [
        "163937 1c4941 266049 36794a 539443 7cac3e aaca4b d5df6f",
        "153734 1a4d3d 306638 4b822d 6c9e2f 91b739 b9cc46 e1e974",
        "213539 2c4d43 396338 6d8030 96932e c0aa2d ebc54a fdee83",
        "243035 333b32 65412b 954828 c96722 f48c2d fdb746 ffde74",
        "333042 463134 702f29 9b3928 c74f28 ea6233 ff9742 fecd75",
        "213536 274f49 356b5d 458378 53a083 71b578 a8d38a d7eaac",
        "203841 2d4a55 53697a 819497 96b4bf c4d6d5 eaeede fff9df",
        "203038 234441 285954 31665b 3c7863 589560 7bae65 b9d170",
    ]
]


def bough(x, y, w, h, pal, value):
    def tone(n):
        return pal[max(0, min(n, 7))]

    oval(x, y, w, h, tone(value - 2))
    for i in range(22):
        a = i * 2 * pi / 22
        q = x + round((w - 1) * cos(a))
        r = y + round((h - 1) * sin(a))
        v = round(1.4 * sin(a) + cos(a) * 0.7)
        oval(q, r, rand(1, 3), rand(1, 2), tone(value - 1 - v))
    oval(x - 1, y - 1, w - 1, h - 1, tone(value))
    for _ in range(w * h // 2):
        a = rand(-w, w)
        b = rand(-h, h)
        if (a / w) ** 2 + (b / h) ** 2 > 1:
            continue
        k = tone(value + pick((-1, 0, 0, 1, 1)) - round((a + b * 2) / h * 0.66))
        q = x + a - 1
        r = y + b - 1
        line(q, r, q + rand(0, 3), r, k)
        if rand(0, 3) == 1:
            pt(q + 1, r - 1, k)
            pt(q - 1, r + 1, k)


def trunk(x, y, n):
    sh = WOOD
    for i in range(7):
        a = x + rand(-9, 9)
        line(a, y + rand(-2, 3), x, y - 10, sh[0], 3)
        line(a - 1, y + rand(-2, 3), x - 1, y - 10, sh[2])
    for j in range(4):
        line(x - 4 + j * 2, y - 1, x - 3 + j * 2, y - n, sh[[1, 2, 1, 0][j]], 2)
        line(x - 4 + j * 2, y, x - 3 + j * 2, y - n, sh[[3, 1, 2, 0][j]])
    for s in [-1, 1]:
        line(x, y - 6, x + s * 14, y - n, sh[0], 3)
        line(x - 1, y - 7, x + s * 14 - 1, y - n, sh[2], 2)


def tree(variant, palette):
    start()
    pal = TREE[palette]
    x = 32
    y = 49
    trunk(x, y, 24)
    if variant % 4 == 1:
        for n in range(5):
            w = 19 - 3 * n
            by = 40 - 6 * n
            for j in range(-w, w + 1):
                q = abs(j)
                b = by - q // 6 - rand(0, 2) + int(sin(q * 0.83))
                a = by - 17 + round(14 * q / w)
                v = max(0, min(4, 1 + int(j < 0) + rand(-1, 1) + n // 2))
                line(32 + j, a, 32 + j, b, pal[0])
                line(32 + j, a - 1, 32 + j, b - 3, pal[v])
                line(32 + j, a - 1, 32 + j, a + max(1, (b - a) // 2), pal[v + 2])
                pt(32 + j, a + rand(0, 3), pal[v + 3])
    else:
        w = rand(15, 20)
        top = rand(13, 19)
        for q, r, ww, v in [
            (0, 36, 11, 2),
            (w - 5, 32, 8, 2),
            (-w + 4, 34, 8, 3),
            (3, 30, 10, 3),
            (w - 4, 24, 8, 3),
            (-w + 4, 25, 8, 4),
            (-3, 23, 9, 4),
            (6, top + 2, 8, 4),
            (-5, top + 1, 9, 5),
            (0, top - 5, 5, 5),
        ]:
            bough(x + q + rand(-2, 2), r + rand(-2, 2), ww, ww - 2, pal, v)
        if variant == 3 and palette < 2:
            for _ in range(44):
                q = rand(19, 45)
                a = rand(12, 32)
                pt(q, a, "fff5db")
                pt(q - 1, a, "f9c8a3")
                if rand(0, 2) == 0:
                    pt(q + 1, a - 1, "ffd3c3")
    return im


def boulder(x, y, w, h):
    r = ROCK
    poly(
        [
            (x - w, y),
            (x - w + 2, y - h + 2),
            (x + 1, y - h - 2),
            (x + w - 2, y - h + 1),
            (x + w, y),
            (x + 3, y + 2),
        ],
        r[0],
    )
    poly(
        [
            (x - w + 1, y - 1),
            (x - w + 3, y - h + 2),
            (x + 1, y - h - 1),
            (x + w - 2, y - h + 2),
            (x + w - 1, y),
            (x + 3, y + 1),
        ],
        r[1],
    )
    poly([(x - w + 1, y - 1), (x - w + 3, y - h + 2), (x + 1, y - h - 1), (x + 2, y + 1)], r[3])
    poly([(x + 1, y - h), (x + w - 3, y - h + 3), (x + 3, y)], r[2])
    poly([(x - w + 3, y - h + 2), (x + 1, y - h - 1), (x + w - 3, y - h + 2), (x - 1, y - h + 4)], r[4])
    line(x - w + 3, y - h + 2, x + 1, y - h - 1, r[5])
    for _ in range(w):
        pt(x + rand(-w + 3, w - 3), y - rand(0, h - 1), pick(r[1:4]))


def crag(i):
    start()
    for q, y, w, h in [
        (35, 34, 11, 15),
        (21, 37, 7, 7),
        (44, 43, 8, 7),
        (31, 45, 11, 10),
        (20, 49, 4, 4),
        (44, 49, 5, 3),
    ]:
        boulder(q + rand(-2, 2), y + rand(-2, 2), w, h + rand(-1, 2))
    return im


def sack(x, y, pal=ROCK):
    oval(x, y, 9, 9, INK)
    oval(x, y, 8, 8, pal[2])
    oval(x - 2, y - 1, 6, 7, pal[3])
    oval(x - 3, y - 2, 5, 5, pal[4])
    oval(x - 4, y - 3, 3, 3, pal[5])
    poly([(x, y - 7), (x - 5, y - 12), (x, y - 11), (x + 4, y - 13), (x + 2, y - 7)], pal[4])
    box(x - 3, y - 8, x + 3, y - 7, WOOD[1])
    line(x - 2, y - 8, x + 1, y - 8, WOOD[3])


def sprig(x, y, angle, pal):
    dx, dy = cos(angle), sin(angle)
    endx = x + round(dx * 17)
    endy = y + round(dy * 17)
    line(x, y, endx, endy, pal[1], 2)
    for i in range(4):
        for sign in [-1, 1]:
            px = x + round(dx * (7 + i * 3) + sign * dy * 1.5)
            py = y + round(dy * (7 + i * 3) - sign * dx * 1.5)
            k = pal[2 + i // 2]
            oval(px, py, 2, 2, k)
            px += round(dx + sign * dy)
            py += round(dy - sign * dx)
            oval(px, py, 1, 1, pal[4])
            pt(px, py - 1, pal[5])
    line(endx, endy, endx + round(dx * 4), endy + round(dy * 4), pal[4], 2)


def icons():
    start(32, 32)
    for x, y in [(10, 21), (20, 23), (14, 14)]:
        line(x, y, x + 5, y - 6, WOOD[0], 10)
        line(x, y - 1, x + 5, y - 6, WOOD[2], 8)
        line(x - 2, y - 3, x + 3, y - 8, WOOD[3], 2)
        line(x - 2, y - 4, x + 3, y - 9, WOOD[4])
        oval(x, y, 5, 5, WOOD[0])
        oval(x, y, 4, 4, WOOD[4])
        oval(x, y, 3, 3, WOOD[2])
        oval(x, y, 2, 2, WOOD[3])
        pt(x, y, WOOD[1])
    stroke()
    save("icons/wood")
    start(32, 32)
    boulder(18, 16, 8, 8)
    boulder(9, 23, 6, 7)
    boulder(22, 24, 6, 4)
    stroke()
    save("icons/stone")
    start(32, 32)
    sack(16, 18)
    sprig(12, 23, -0.88, STRAW)
    stroke()
    save("icons/flour")
    start(32, 32)
    for k in range(2):
        if k:
            start(32, 32)
        pal = STRAW if k == 0 else ["382941", "55405a", "685783", "8781bc", "b4bbf5", "ecedfc"]
        for a in [-1.65, -0.94, -0.28]:
            sprig(11, 24, a, pal)
        line(8, 27, 15, 20, STRAW[3], 3)
        line(9, 18, 16, 23, WOOD[1], 3)
        line(9, 17, 16, 22, WOOD[4])
        stroke()
        save("icons/" + ("flax" if k else "grain"))
    start(32, 32)
    for i, pal in enumerate((TEAL, RED)):
        y = 16 - i * 9
        poly([(4, y + 2), (21, y - 2), (27, y + 1), (27, y + 8), (11, y + 13), (4, y + 10)], pal[0])
        poly([(5, y + 3), (11, y + 5), (26, y + 2), (26, y + 8), (11, y + 11), (5, y + 9)], pal[2])
        poly([(5, y + 2), (21, y - 1), (26, y + 1), (11, y + 5)], pal[4])
        line(7, y + 3, 22, y, pal[5])
        line(11, y + 7, 26, y + 4, pal[1])
        line(11, y + 9, 25, y + 6, pal[3])
    poly([(8, 7), (11, 6), (17, 9), (17, 25), (14, 26), (14, 10)], STRAW[5])
    stroke()
    save("icons/cloth")
    start(32, 32)
    for x, y, n in [(12, 21, 4), (22, 23, 1)]:
        for i in range(n):
            r = y - i * 4
            oval(x, r + 2, 7, 4, STRAW[0])
            oval(x, r + 1, 7, 4, STRAW[2])
            for dx in range(-4, 7, 3):
                pt(x + dx, r + 4, STRAW[4])
            oval(x, r - 1, 7, 4, STRAW[5])
            oval(x, r - 1, 5, 3, STRAW[3])
            oval(x, r - 1, 4, 2, STRAW[4])
            line(x - 2, r - 1, x + 2, r - 1, STRAW[2])
    stroke()
    save("icons/coin")
    start(32, 32)
    line(8, 6, 25, 25, WOOD[1], 5)
    line(8, 6, 25, 25, WOOD[3], 3)
    line(9, 6, 26, 25, WOOD[4])
    poly([(4, 8), (13, 3), (17, 7), (15, 11), (8, 15), (4, 13)], ROCK[1])
    line(5, 9, 13, 4, ROCK[5], 2)
    poly([(5, 10), (14, 5), (16, 7), (8, 13)], ROCK[3])
    line(7, 26, 22, 9, INK, 7)
    line(7, 26, 22, 9, WOOD[2], 5)
    line(6, 25, 22, 8, WOOD[4], 2)
    poly([(14, 7), (20, 4), (26, 8), (28, 12), (26, 18)], ROCK[1])
    poly([(14, 7), (19, 5), (24, 7), (27, 12), (26, 16)], ROCK[3])
    line(16, 7, 21, 6, ROCK[5])
    line(25, 9, 26, 13, ROCK[5])
    stroke()
    save("icons/tools")
    start(32, 32)
    for i in range(12):
        x = 8 + i
        y = 19 - i
        oval(x, y, 6, 6, WOOD[1])
        oval(x, y - 1, 6, 5, WOOD[2])
        oval(x - 1, y - 2, 5, 4, WOOD[3])
        oval(x - 1, y - 3, 3, 3, WOOD[4])
    for i in [0, 4, 8]:
        x = 8 + i
        y = 14 - i
        line(x - 2, y, x + 4, y + 5, WOOD[1], 2)
        line(x - 2, y + 1, x + 3, y + 6, WOOD[5])
    for x in [18, 23]:
        oval(x, 22, 5, 6, RED[0])
        oval(x, 21, 5, 5, RED[2])
        oval(x - 1, 20, 4, 4, RED[3])
        oval(x - 2, 19, 1, 1, STRAW[5])
    line(20, 17, 21, 11, WOOD[0], 2)
    oval(24, 14, 3, 1, TREE[1][5])
    stroke()
    save("icons/food")


icons()


# Timber-framed village roofs. Coordinates refer to the front, sunlit face.
def beam(x, y, a, b):
    line(x, y, a, b, WOOD[0], 3)
    line(x - 1, y - 1, a - 1, b - 1, WOOD[2])


def plaster(x, y, w, h, style="plaster"):
    r = x + w - 1
    b = y + h - 1
    poly([(r, y), (r + 12, y - 12), (r + 12, b - 12), (r, b)], WOOD[0])
    poly([(r, y), (r + 11, y - 11), (r + 11, b - 13), (r, b - 2)], "7d5542")
    for j in range(3, 11, 4):
        line(r + j, y - j, r + j, b - j, WOOD[0])
    box(x, y, r, b, WOOD[0])
    box(x + 1, y + 1, r - 1, b - 3, "f4cf8e")
    if style == "plaster":
        for i in range(w * h // 27):
            xx = x + rand(2, w - 4)
            yy = y + rand(1, h - 4)
            line(xx, yy, xx + 1, yy, pick(["fff2c9", "ffe4b1", "d89562"]))
        box(x + 1, y + 1, r - 1, y + 5, "b47548")
        for i in range(1, w - 5, 12):
            beam(x + i, y, x + i, b)
            beam(x + i, y + 1, min(r - 1, x + i + 10), y + 10)
        beam(x, y + 11, r, y + 11)
    elif style == "barn":
        for i in range(1, w - 2, 3):
            box(x + i, y + 1, x + i + 2, b - 1, pick(RED[:3]))
            line(x + i, y + 3, x + i, b - 3, RED[3])
        for yy in [y + 3, b - 3]:
            beam(x, yy, r, yy)
        for i in range(x + 1, r - 2, 11):
            beam(i, y + 3, i, b - 2)
    elif style == "masonry":
        stonework(x, y, w, h)
    else:
        for yy in range(y, b - 1, 4):
            box(x + 1, yy, r - 1, yy + 3, WOOD[0])
            box(x + 1, yy, r - 1, yy + 2, pick(WOOD[1:3]))
            line(x + 2, yy, r - 2, yy, WOOD[3])
    beam(r, y, r, b)
    beam(x, y, x, b)
    for xx in range(x, r - 4, 6):
        box(xx, b - 3, xx + 4, b, pick(ROCK[1:3]))
        line(xx, b - 3, xx + 3, b - 3, ROCK[3])


def stonework(x, y, w, h):
    box(x, y, x + w - 1, y + h - 1, ROCK[1])
    for n in range(h // 4):
        for q in range(x + 1 - (n % 2) * 3, x + w - 3, 7):
            a = max(x + 1, q)
            r = min(q + 5, x + w - 2)
            b = y + n * 4
            box(a, b, r, b + 2, pick(ROCK[2:4]))
            line(a, b, r, b, pick(ROCK[3:5]))
            if rand(0, 2) == 0:
                pt(a + 1, b, ROCK[5])


def window(x, y, w=7, h=8, boxflowers=False):
    box(x - 2, y - 1, x + w + 1, y + h + 1, WOOD[0])
    box(x - 1, y, x + w, y + h, WOOD[2])
    box(x, y, x + w - 1, y + h - 1, INK)
    for i in range(1, w, 3):
        for j in range(1, h, 4):
            box(x + i, y + j, x + i + 1, y + j + 2, "eca43d")
            line(x + i, y + j + 1, x + i + 1, y + j + 1, "fff9c1")
    line(x - 2, y + h, x + w + 1, y + h, WOOD[4])
    if boxflowers:
        box(x - 2, y + h - 2, x + w + 1, y + h + 1, WOOD[1])
        for i in range(-2, w + 2):
            oval(x + i, y + h - 3 + rand(-1, 1), 1, 1, pick(TREE[1][1:5]))
            pt(x + i, y + h - 4 + rand(-1, 1), pick(["ff6345", "ffe080", "fff2db"]))


def door(x, b, w=12, h=17):
    box(x - 2, b - h - 2, x + w + 2, b, WOOD[0])
    line(x - 2, b - h - 1, x + w + 2, b - h - 1, WOOD[3])
    box(x, b - h, x + w, b, INK)
    for i in range(1, w, 3):
        box(x + i, b - h + 1, x + i + 1, b - 1, WOOD[1])
        line(x + i, b - h + 1, x + i, b - 1, WOOD[2])
    for yy in [b - h + 3, b - 4]:
        line(x + 1, yy, x + w - 1, yy, WOOD[0])
    box(x + 2, b - h // 2, x + 3, b - h // 2 + 1, "ffda73")
    box(x - 2, b, x + w + 2, b + 2, ROCK[1])
    line(x - 2, b, x + w + 2, b, ROCK[4])


def roof(x, y, w, h, pal=RED):
    r = x + w - 1
    # Receding gable end
    poly([(r - 2, y + 2), (r + 10, y - 9), (r + 6, y - h - 1)], WOOD[0])
    poly([(r, y - 1), (r + 9, y - 10), (r + 6, y - h + 4)], WOOD[1])
    line(r + 6, y - h + 1, r + 12, y - 10, pal[0], 3)
    line(r + 6, y - h + 1, r + 12, y - 10, pal[2])
    line(r + 1, y - 2, r + 10, y - 11, WOOD[2])
    for j in range(h):
        left = x + round((h - j) * 6 / h)
        b = y - h + j
        dark = 1 if j > h * 0.6 else 0
        line(left, b, left + w - 1, b, pal[1])
        if pal == STRAW:
            for i in range(w):
                v = max(1, min(5, 3 + round(sin(i * 19) * 0.9 + cos(i)) * 1 + rand(0, 1) - dark))
                pt(left + i, b, pal[v])
        else:
            if j % 4 != 3:
                for i in range(0, w - 1, 5):
                    d1 = (j // 4 % 2) * 2 - 2
                    a = max(0, i + d1)
                    v = 4 if j % 4 == 0 else (3 if j % 4 == 1 else 2)
                    if (i * 3 + j // 4 * 7) % 11 <= 3:
                        v += 1
                    line(left + a, b, left + min(w - 1, i + d1 + 3), b, pal[v - dark])
    for sx in [x, r]:
        line(sx, y, sx + 6, y - h, pal[0], 3)
        line(sx, y - 1, sx + 6, y - h, pal[5])
    line(x - 1, y + 1, r + 1, y + 1, pal[0], 3)
    line(x, y, r, y, pal[3])
    line(x + 5, y - h, r + 6, y - h, pal[0], 3)
    line(x + 5, y - h - 1, r + 6, y - h - 1, pal[4])
    line(x + 5, y - h, r + 6, y - h, pal[2])
    for a in range(x + 6, r + 6, 6):
        line(a, y - h - 1, a + 2, y - h - 1, pal[5])
    if pal == STRAW:
        for i in range(x, r + 1):
            n = rand(0, 3)
            line(i, y - 2, i, y + n, pick(pal[2:5]))


def gable(cx, y, w, pal=RED):
    top = y - w
    poly([(cx - w, y + 1), (cx + w, y + 1), (cx, top)], WOOD[0])
    poly([(cx - w + 2, y), (cx + w - 2, y), (cx, top + 2)], WOOD[4])
    beam(cx, top + 1, cx, y + 1)
    for s in [-1, 1]:
        beam(cx + w * s, y, cx, top)
        line(cx + w * s, y - 3, cx, top - 3, pal[2], 4)
        line(cx + w * s, y - 5, cx, top - 5, pal[4])
        line(cx + w * s, y - 4, cx, top - 4, pal[5])


def chimney(x, y, w=7, h=17):
    stonework(x, y, w, h)
    box(x - 1, y - 3, x + w, y, WOOD[1])
    line(x - 1, y - 3, x + w, y - 3, RED[4])
    line(x, y - 1, x + w - 1, y - 1, RED[2])
    line(x, y - 4, x + w - 1, y - 4, INK)


def porch(x, y, w, h, pal=STRAW):
    for xx in [x + 1, x + w - 1]:
        beam(xx, y, xx, y + h)
    line(x, y, x + w, y, WOOD[0], 3)
    for j in range(0, w - 1, 5):
        p = ROCK if j % 10 == 5 else pal
        a = x + j
        poly([(a, y), (a + 5, y), (a + 4, y + 7), (a - 2, y + 7)], p[4])
        line(a, y + 1, a + 4, y + 1, p[5])
        line(a - 1, y + 6, a + 3, y + 6, p[3])
        oval(a + 1, y + 7, 2, 2, p[2])
        line(a - 1, y + 6, a + 3, y + 6, p[4])
        line(a, y + 9, a + 2, y + 9, p[0])


def barrel(x, y):
    oval(x, y, 4, 2, WOOD[0])
    box(x - 4, y - 9, x + 4, y, WOOD[0])
    box(x - 3, y - 8, x + 3, y, WOOD[2])
    line(x - 2, y - 8, x - 2, y, WOOD[4])
    for a in [y - 6, y - 2]:
        line(x - 4, a, x + 4, a, INK)
    oval(x, y - 9, 4, 1, WOOD[4])
    line(x - 2, y - 9, x + 2, y - 9, WOOD[2])


def crate(x, y):
    box(x - 1, y - 10, x + 10, y + 1, WOOD[0])
    box(x, y - 9, x + 9, y, WOOD[2])
    for i in [0, 4, 8]:
        line(x + i, y - 9, x + i, y, WOOD[1])
    line(x, y - 9, x + 9, y - 9, WOOD[4])
    line(x, y - 1, x + 8, y - 8, WOOD[4], 2)


def shrub(x, y, r):
    bough(x, y, r, max(2, r - 2), TREE[1], 3)
    for i in range(r):
        xx = x + rand(-r, r)
        yy = y + rand(-r + 2, r - 2)
        box(xx, yy, xx + 1, yy + 1, RED[3])
        pt(xx, yy, "ffdaa0")


def wheel(x, y, r):
    for a, k in [(r, INK), (r - 1, WOOD[3]), (r - 2, WOOD[1]), (r - 3, INK)]:
        d.ellipse((x - a, y - a, x + a, y + a), outline=c(k))
    for i in range(8):
        a = i * pi / 4
        q = x + round((r - 2) * cos(a))
        s = y + round((r - 2) * sin(a))
        line(x, y, q, s, WOOD[1], 3)
        line(x - 1, y, q - 1, s, WOOD[4])
    oval(x, y, 3, 3, WOOD[0])
    oval(x - 1, y - 1, 1, 1, WOOD[4])


def crest(x, y, k=""):
    line(x - 2, y - 5, x + 17, y - 5, WOOD[0], 2)
    for dx in [3, 14]:
        line(x + dx, y - 5, x + dx, y, WOOD[1])
    box(x - 2, y - 1, x + 18, y + 15, WOOD[0])
    box(x - 1, y, x + 17, y + 14, WOOD[3])
    box(x, y + 1, x + 16, y + 13, WOOD[1])
    if k:
        icon = Image.open(out / ("icons/" + k + ".png"))
        im.alpha_composite(icon.resize((16, 16), Image.Resampling.NEAREST), (x, y - 1))
    else:
        box(x + 7, y + 2, x + 9, y + 11, "fff3e1")
        box(x + 3, y + 5, x + 13, y + 8, "fff3e1")


def logs(x, y):
    for i in range(3):
        for j in range(3 - i):
            q = x + j * 8 + i * 4
            a = y - i * 6
            line(q, a, q + 6, a - 7, WOOD[0], 9)
            line(q, a, q + 6, a - 7, WOOD[2], 6)
            line(q - 2, a - 2, q + 4, a - 9, WOOD[4])
            oval(q, a, 4, 4, WOOD[0])
            oval(q, a, 3, 3, WOOD[4])
            oval(q, a, 2, 2, WOOD[2])
            pt(q, a, WOOD[1])


def flag(x, y):
    beam(x, y, x, y + 14)
    poly(
        [(x, y), (x + 8, y + 3), (x + 15, y + 1), (x + 11, y + 7), (x + 14, y + 10), (x + 7, y + 9), (x, y + 7)],
        RED[1],
    )
    poly(
        [(x + 1, y + 1), (x + 8, y + 4), (x + 14, y + 2), (x + 10, y + 6), (x + 4, y + 6), (x + 1, y + 4)], RED[3]
    )
    line(x + 2, y + 2, x + 6, y + 4, STRAW[4])
    oval(x, y, 1, 1, STRAW[5])


def windmill():
    start(96, 96)
    for phase in range(4):

        def vv(a, b, phase=phase):
            ang = 0.4 + phase * pi / 2
            return (round(48 + a * cos(ang) - b * sin(ang)), round(48 + a * sin(ang) + b * cos(ang)))

        poly([vv(a, b) for a, b in [(10, 0), (43, 0), (42, 6), (14, 8)]], WOOD[0])
        poly([vv(a, b) for a, b in [(12, 0), (42, 0), (41, 5), (15, 7)]], "ffe4ab")
        for j in range(14, 42, 4):
            line(*vv(j, 0), *vv(j, 6), WOOD[3])
        line(48, 48, *vv(43, 0), WOOD[0], 3)
        line(48, 48, *vv(43, 0), WOOD[3])
    oval(48, 48, 6, 6, WOOD[0])
    oval(48, 48, 4, 4, WOOD[3])
    oval(48, 48, 2, 2, ROCK[1])
    save("detail/sails")


windmill()


def buildings():
    # Village hall
    start(96, 112)
    shrub(82, 82, 7)
    plaster(12, 57, 60, 37)
    for xx in [16, 28, 54, 65]:
        window(xx, 77, 6, 9, True)
    roof(8, 57, 69, 23, RED)
    chimney(62, 24)
    plaster(29, 52, 25, 44)
    door(35, 96, 13, 18)
    gable(41, 53, 16, RED)
    window(38, 60, 7, 11)
    oval(41, 46, 6, 6, WOOD[0])
    oval(41, 46, 5, 5, STRAW[5])
    line(41, 46, 41, 43, WOOD[0])
    line(41, 46, 45, 46, WOOD[0])
    flag(41, 14)
    shrub(20, 93, 5)
    shrub(64, 94, 5)
    stroke()
    save("build/hall")
    start(96, 112)
    shrub(78, 85, 9)
    plaster(18, 68, 48, 25)
    door(36, 93)
    for xx in [21, 53]:
        window(xx, 75, 8, 10, True)
    roof(13, 68, 57, 24, STRAW)
    chimney(59, 33, 7, 21)
    gable(42, 66, 11, STRAW)
    window(39, 58)
    shrub(17, 91, 6)
    barrel(67, 94)
    stroke()
    save("build/house")
    start(96, 112)
    plaster(13, 61, 58, 32, "barn")
    roof(8, 62, 67, 24, TEAL)
    plaster(28, 57, 28, 37, "barn")
    gable(42, 59, 18, TEAL)
    window(39, 56, 7, 7)
    box(30, 69, 54, 94, INK)
    for x in (31, 43):
        box(x, 70, x + 10, 93, WOOD[1])
        for sx in (x, x + 10):
            line(sx, 70, sx, 93, WOOD[3])
        line(x, 70, x + 10, 93, WOOD[4], 2)
        line(x, 93, x + 10, 70, WOOD[4], 2)
    crate(12, 95)
    crate(16, 85)
    barrel(65, 94)
    sack(77, 90, STRAW)
    stroke()
    save("build/barn")
    start(96, 112)
    plaster(12, 55, 34, 22, "log")
    roof(9, 54, 40, 15, TEAL)
    door(18, 77)
    beam(48, 88, 71, 88)
    beam(56, 64, 56, 88)
    beam(71, 64, 71, 89)
    roof(48, 69, 30, 13, RED)
    logs(53, 90)
    logs(28, 96)
    line(10, 90, 19, 80, ROCK[3], 5)
    line(11, 89, 20, 82, ROCK[4], 2)
    stroke()
    save("build/woodcut")
    start(96, 112)
    stonework(10, 64, 35, 19)
    roof(7, 64, 41, 16, TEAL)
    window(16, 69)
    for xx in [59, 65]:
        beam(xx, 42, xx + 11, 87)
        beam(xx + 11, 43, xx - 9, 84)
    beam(62, 46, 37, 76)
    beam(27, 45, 79, 45)
    wheel(67, 61, 8)
    line(33, 46, 33, 70, WOOD[0], 2)
    boulder(33, 76, 9, 7)
    for j in range(9):
        boulder(rand(20, 77), rand(80, 96), rand(4, 9), rand(4, 9))
    stroke()
    save("build/quarry")
    start(96, 112)
    for j in range(10):
        box(8, 56 + 4 * j, 81, 60 + 4 * j, WOOD[1])
        line(8, 57 + 4 * j, 80, 57 + 4 * j, WOOD[3])
        line(8, 58 + 4 * j, 80, 58 + 4 * j, WOOD[2])
    for x in [11, 37, 67, 80]:
        beam(x, 90, x, 99)
        oval(x, 89, 2, 1, WOOD[4])
    plaster(13, 55, 37, 23, "log")
    window(33, 62)
    door(18, 78, 9)
    roof(8, 56, 45, 22, TEAL)
    beam(48, 62, 77, 62)
    beam(76, 55, 76, 83)
    for j in range(3):
        x = 55 + j * 7
        line(x, 62, x, 66, INK)
        oval(x, 71, 2, 5, TEAL[3])
        pt(x, 74, INK)
        line(x - 1, 70, x - 1, 74, ROCK[5])
        line(x - 2, 65, x + 2, 65, RED[3])
    barrel(23, 92)
    crate(48, 91)
    stroke()
    save("build/fishery")
    start(96, 112)
    for i in range(15):
        y = 34 + i * 4
        stonework(30 - i // 3, y, 34 + 2 * (i // 3), 4)
    door(41, 94)
    for y in [39, 61]:
        window(45, y)
    for x in (27, 67):
        beam(x, 64, x, 90)
    beam(22, 65, 72, 65)
    beam(23, 59, 72, 59)
    for x in range(24, 73, 5):
        line(x, 59, x, 64, INK, 2)
    for j in range(20):
        line(47 - j, 15 + j, 47 + j, 15 + j, RED[2 if j % 3 else 1])
        line(47 - j, 15 + j, 47, 15 + j, RED[4 if j % 3 else 3])
    beam(23, 35, 72, 35)
    sack(21, 88)
    shrub(68, 92, 6)
    stroke()
    save("detail/mill")
    im.alpha_composite(Image.open(out / "detail/sails.png"), (0, 0))
    save("build/mill")
    for key, pal, k in [
        ("bakery", RED, "food"),
        ("workshop", TEAL, "tools"),
        ("weaver", STRAW, "cloth"),
        ("clinic", RED, ""),
    ]:
        start(96, 112)
        m = key == "workshop"
        b = key == "bakery"
        v = key == "weaver"
        h = 64 if b else 56 if not m else 62
        plaster(13, h, 54, 92 - h, "masonry" if m else "plaster")
        door(19 if b or v else 46, 92)
        window(46 if b or v else 20, 70, 10, 9, not m)
        roof(9, h, 63, 24, pal)
        if m:
            chimney(58, 17, 11, 36)
            chimney(47, 24, 8, 28)
            wheel(70, 85, 10)
            box(13, 77, 38, 95, ROCK[0])
            box(14, 78, 37, 85, ROCK[3])
            for yy in range(3):
                line(17, 79 + yy * 2, 34, 79 + yy * 2, RED[2 + yy])
        elif b:
            chimney(56, 22, 10, 29)
            porch(35, 69, 32, 23, RED)
            crate(39, 95)
            sack(60, 89)
        elif v:
            for i in range(4):
                x = 35 + i * 10
                box(x, 74, x + 8, 94, INK)
                p = [TEAL, RED, TREE[6], STRAW][i]
                box(x + 1, 75, x + 7, 93, p[3])
                line(x + 3, 76, x + 3, 93, p[4])
                for y in (78, 91):
                    line(x + 1, y, x + 7, y, p[5])
            porch(32, 63, 46, 20, TEAL)
        else:
            gable(34, 56, 16, RED)
            box(31, 39, 37, 55, ROCK[5])
            box(26, 44, 42, 50, ROCK[5])
            shrub(24, 92, 7)
            shrub(68, 92, 5)
        crest(11 if b or v else 49, h - 12, k)
        stroke()
        save("build/" + key)
    start(96, 112)
    for x, y, p in [(27, 28, TEAL), (6, 48, STRAW), (49, 55, RED)]:
        box(x + 1, y + 13, x + 35, y + 37, WOOD[0])
        for j in range(9):
            a = x + j * 4
            pal = p if j % 2 == 0 else ROCK
            poly([(a, y), (a + 4, y), (a + 6, y + 12), (a - 2, y + 12)], pal[3])
            line(a, y, a + 3, y, pal[5])
        porch(x, y + 11, 36, 29, p)
        for i in range(3):
            j = x + 3 + i * 10
            crate(j, y + 39)
            for m in range(9):
                oval(j + rand(1, 8), y + rand(26, 30), 1, 1, pick([RED, TREE[0], STRAW][i][2:6]))
    flag(60, 13)
    barrel(47, 96)
    stroke()
    save("build/market")


buildings()


def tiny():
    start()
    oval(32, 43, 15, 7, ROCK[0])
    for i in range(3):
        oval(32, 40 - i * 4, 15, 7, ROCK[1])
        oval(32, 39 - i * 4, 15, 7, ROCK[3])
        for j in range(-12, 13, 5):
            a = 40 - i * 4 + round(6 * cos(j * pi / 30))
            line(32 + j, a - 3, 32 + j, a, ROCK[1])
            line(33 + j, a - 3, 33 + j, a - 1, ROCK[5])
    oval(32, 30, 11, 5, TEAL[0])
    oval(31, 32, 8, 2, TEAL[3])
    for x in (19, 44):
        beam(x, 18, x, 37)
    beam(20, 24, 43, 24)
    line(32, 24, 32, 31, WOOD[1])
    roof(14, 20, 33, 12, RED)
    barrel(46, 48)
    stroke()
    save("build/well")
    for k in ["bell", "lantern"]:
        start()
        pal = TEAL if k == "bell" else RED
        if k == "bell":
            plaster(19, 32, 19, 18, "log")
            beam(19, 49, 37, 34)
            beam(37, 49, 19, 34)
            for xx in [18, 41]:
                beam(xx, 13, xx, 40)
            oval(30, 31, 2, 2, STRAW[2])
            oval(30, 22, 6, 6, STRAW[0])
            oval(30, 22, 5, 5, STRAW[3])
            box(24, 22, 36, 27, STRAW[3])
            line(26, 20, 26, 26, STRAW[5], 2)
            line(35, 20, 35, 26, STRAW[2], 2)
            box(22, 27, 38, 29, STRAW[2])
            line(23, 27, 37, 27, STRAW[5])
        else:
            stonework(22, 29, 21, 21)
            window(29, 34, 6, 7)
            box(21, 12, 43, 28, INK)
            box(23, 14, 41, 26, STRAW[3])
            box(24, 17, 39, 25, STRAW[5])
            box(28, 18, 37, 23, "ffffd5")
            for x in (27, 36):
                line(x, 14, x, 26, WOOD[1])
        beam(15, 31, 46, 31)
        for i in range(12):
            q = 5 + i
            line(30 - i - 4, q, 32 + i + 4, q, pal[2 if i % 3 else 1])
            line(30 - i - 4, q, 33, q, pal[4 if i % 3 else 3])
        line(27, 4, 37, 4, pal[5])
        oval(31, 3, 1, 2, STRAW[5])
        stroke()
        save("build/" + k)
    start()
    for n in range(5):
        bough(16 + n * 8, 36 - rand(0, 3), 6, 6, TREE[1], 3)
    for n in range(6):
        bough(15 + n * 7, 29 - rand(0, 3), 6, 5, TREE[1], 4)
    for n in range(11):
        x = rand(13, 51)
        y = rand(25, 38)
        line(x, y, x + 2, y - 3, STRAW[5])
        pt(x, y, RED[3])
    stroke()
    save("build/hedge")
    start()
    oval(32, 36, 16, 10, WOOD[0])
    oval(32, 35, 16, 9, WOOD[2])
    oval(32, 35, 14, 8, WOOD[4])
    oval(32, 35, 12, 6, WOOD[0])
    oval(32, 35, 10, 5, WOOD[2])
    line(37, 29, 48, 23, WOOD[4], 2)
    beam(48, 16, 48, 29)
    for x in range(22, 44, 5):
        line(x, 33, x + 3, 39, RED[4])
        line(x, 38, x + 3, 33, STRAW[4])
    stroke()
    save("build/snare")
    start()
    for x in (17, 46):
        beam(x, 16, x, 47)
    for i in range(3):
        beam(15, 18 + i * 9, 49, 18 + i * 9)
    beam(17, 46, 46, 15)
    crate(21, 49)
    barrel(41, 52)
    stroke()
    save("detail/site")


tiny()


def stakes(x, y, a, b):
    for j in range(4):
        q = round(x + (a - x) * j / 3)
        z = round(y + (b - y) * j / 3)
        n = rand(16, 20)
        box(q - 3, z - n, q + 3, z, WOOD[0])
        box(q - 2, z - n, q + 2, z - 1, WOOD[2])
        line(q - 2, z - n, q - 2, z - 1, WOOD[3])
        line(q + 1, z - n, q + 1, z - 1, WOOD[1])
        poly([(q - 3, z - n), (q, z - n - 5), (q + 3, z - n)], WOOD[0])
        poly([(q - 2, z - n), (q, z - n - 4), (q + 2, z - n)], WOOD[4])
        pt(q - 1, z - n - 1, WOOD[5])
    line(x, y - 5, a, b - 5, WOOD[0], 4)
    line(x, y - 6, a, b - 6, WOOD[3])


def paths():
    for mode in ["road", "wall", "gate"]:
        masks = []
        for mask in range(16):
            start()
            if mode == "road":
                for dy in range(-20, 20):
                    for dx in range(-20, 20):
                        dist = min(
                            abs(dx) if mask & (1 if dy < 0 else 4) else 99,
                            abs(dy) if mask & (8 if dx < 0 else 2) else 99,
                            round((dx * dx + dy * dy) ** 0.5),
                        )
                        if dist + rand(-2, 2) < 13:
                            col = pick(
                                ["c18b50", "f3d086"]
                                if dist >= 11
                                else ["e8b96f", "e4b86d", "e9bc72", "e8bb71", "e9bc72", "dfac63"]
                            )
                            pt(32 + dx, 32 + dy, col)
                for _ in range(40):
                    x = rand(14, 50)
                    y = rand(14, 50)
                    if im.getpixel((x, y))[3] > 0:
                        line(x, y, x + 1, y, "dda65a")
                        if rand(0, 3) == 0:
                            line(x, y - 1, x + 2, y - 1, "f7d791")
            elif mode == "wall":
                if mask & 1:
                    stakes(32, 25, 32, 42)
                if mask & 8:
                    stakes(14, 42, 32, 42)
                if mask & 2:
                    stakes(32, 42, 49, 42)
                if not mask:
                    stakes(22, 42, 42, 42)
                if mask & 4:
                    stakes(32, 42, 32, 60)
                stroke()
            else:
                box(18, 24, 46, 44, WOOD[0])
                for x in range(19, 47, 3):
                    line(x, 23, x, 42, WOOD[3], 2)
                    pt(x, 26, ROCK[2])
                beam(18, 24, 31, 42)
                beam(43, 24, 32, 42)
                for q in (16, 47):
                    box(q - 3, 16, q + 3, 45, WOOD[0])
                    box(q - 2, 16, q + 2, 45, WOOD[2])
                roof(10, 21, 40, 11, RED)
                box(29, 30, 34, 35, ROCK[0])
                pt(30, 31, STRAW[5])
                stroke()
            masks.append(im)
            if mask == 10:
                save("build/" + mode)
            if mode == "gate":
                break
        if mode == "gate":
            save("build/gate")
        else:
            sheet("detail/" + mode, masks, 4)


paths()


def farm(mode, g):
    start(128, 128)
    if mode != "orchard":
        for j in range(7, 120):
            i = (j - 7) % 11
            x = 7 + rand(-2, 2)
            h = 120 + rand(-2, 2)
            a = [
                "814d37",
                "a36239",
                "b57644",
                "a76940",
                "b47a48",
                "a56639",
                "935336",
                "8d5133",
                "78452c",
                "78452c",
                "78452c",
            ][i]
            line(x, j, h, j, a)
            for _ in range(15):
                q = rand(7, 118)
                line(q, j, q + rand(0, 4), j, pick(("88472f", "cb8e54"))[:6])
    for i in range(12, 120, 18):
        beam(i, 8, i, 20)
        beam(i, 107, i, 118)
    beam(9, 13, 111, 13)
    if mode == "orchard":
        for y in range(33, 105, 34):
            for x in range(25, 115, 39):
                trunk(x, y + 11, 20)
                bough(x, y - 3, 13, 11, TREE[0], 3)
                bough(x - 4, y - 9, 9, 8, TREE[1], 4)
                for _ in range(g * 3):
                    a = x + rand(-11, 11)
                    q = y + rand(-15, 2)
                    oval(a, q, 2, 2, RED[1])
                    oval(a, q - 1, 2, 1, RED[3])
                    pt(a - 1, q - 1, STRAW[5])
    elif g:
        for j in range(20, 120, 11):
            for i in range(9, 120, 3):
                x = i + rand(-1, 1)
                y = j + rand(-1, 1)
                h = g * 4 + rand(-1, 1)
                pal = TREE[1] if g < 3 or mode == "flax" else STRAW
                line(x, y - 3, x + rand(-1, 2), y - h, pick(pal[2:5]), 2)
                line(x + 1, y - 4, x - 1, y - h - 1, pick(pal[2:6]))
                if g >= 3:
                    if mode == "grain":
                        line(x, y - h + 2, x + 1, y - h - 3, STRAW[3], 3)
                        line(x - 1, y - h + 1, x, y - h - 3, pick(STRAW[4:6]))
                    else:
                        oval(x, y - h, 1, 1, pick(["7872c9", "7380b6", "9495ec", "b5c6fc"]))
                        pt(x - 1, y - h, "fff0be")
    beam(9, 112, 47, 112)
    beam(75, 112, 116, 112)
    if g >= 3 and mode != "orchard":
        beam(88, 64, 88, 87)
        beam(77, 73, 98, 73)
        box(83, 69, 93, 79, RED[1])
        oval(88, 66, 4, 4, WOOD[4])
        line(81, 64, 95, 64, WOOD[1], 2)
        box(85, 60, 91, 63, STRAW[4])
        pt(86, 66, INK)
        pt(89, 66, INK)
    return im


for mode in ["grain", "flax", "orchard"]:
    sheet("detail/" + mode, [farm(mode, i) for i in range(5)], 5)
    if mode != "flax":
        farm(mode, 4)
        save("build/" + ("field" if mode == "grain" else "orchard"))

VIOLET = ["2a2634", "473245", "634864", "906286", "c98fac", "e6cada"]
BLUE = ["253340", "2c4d63", "376b84", "5990a1", "92bbc3", "d6e9e6"]
SKIN = [
    ["78382e", "b2623d", "f79e6d", "ffd699"],
    ["5b2b29", "803b2c", "b96039", "eb9659"],
    ["522626", "703827", "925538", "b9764e"],
    ["873926", "d87949", "f3ac78", "ffd99e"],
]


def person(kind, frame):
    start(32, 32)
    raid = kind >= 8
    coat = [RED, TEAL, STRAW, BLUE, VIOLET, TREE[1], ROCK, RED, VIOLET, RED][kind]
    hair = [WOOD, ROCK, STRAW, RED, WOOD, STRAW, ROCK, WOOD, VIOLET, ROCK][kind]
    hat = [STRAW, ROCK, RED, STRAW, BLUE, TREE[0], TEAL, WOOD, VIOLET, ROCK][kind]
    skin = SKIN[kind % 4]
    work = frame >= 7
    stride = [0, -2, -3, -1, 2, 3, 1, 0, 0, 0][frame]
    bob = [0, 1, 0, 0, 1, 0, 0, 0, 1, 2][frame]
    for sign in [-1, 1]:
        x = 15 + sign * 3
        y = 26 - ((sign * stride) > 0) * 2
        line(x, 20, x + sign * stride, y - 1, ROCK[1], 4)
        box(x - 1 + sign * stride, y - 1, x + 2 + sign * stride, y, WOOD[0])
        line(x - 1 + sign * stride, y - 1, x + 1 + sign * stride, y - 1, WOOD[2])
    y = 11 + bob
    x = 16 + int(work)
    box(x - 5, y + 2, x + 4, y + 10, coat[2])
    box(x - 2, y + 2, x + 2, y + 9, coat[3])
    line(x + 1, y + 3, x + 1, y + 8, coat[4])
    if kind in [1, 3, 4]:
        poly([(x, y + 3), (x + 6, 23), (x - 6, 23)], ROCK[4])
    box(x - 5, y + 8, x + 4, y + 9, WOOD[0])
    pt(x + 1, y + 8, STRAW[5])
    if raid:
        line(x - 7, y + 2, x - 7, y + 8, WOOD[2], 6)
        box(x - 9, y + 1, x - 5, y + 6, WOOD[3])
        line(x - 8, y + 1, x - 8, y + 5, WOOD[4])
    if work:
        hand = (x + 6, 9 + (frame - 7) * 6)
        line(*hand, hand[0] + 4, hand[1] - 4, WOOD[2], 2)
        line(hand[0] + 1, hand[1] - 7, hand[0] + 6, hand[1] - 3, ROCK[2], 3)
        line(hand[0] + 2, hand[1] - 8, hand[0] + 6, hand[1] - 4, ROCK[4])
    else:
        hand = (x - 4 - stride, y + 8 - (abs(stride) > 1))
    line(x - 4, y + 4, *hand, coat[1], 4)
    line(x - 4, y + 4, hand[0] - 1, hand[1] - 1, coat[4], 2)
    oval(*hand, 1, 1, skin[3])
    # Round cheeks, fringes, caps and bonnets.
    oval(x, y - 1, 6, 6, hair[1])
    box(x - 5, y - 3, x + 6, y + 3, skin[1])
    box(x - 2, y - 3, x + 6, y + 2, skin[2])
    box(x - 1, y - 3, x + 5, y + 1, skin[3])
    box(x - 6, y - 4, x - 3, y + 1, hair[1])
    line(x - 6, y - 5, x - 6, y + 1, hair[3])
    pt(x - 4, y + 1, skin[3])
    if raid:
        box(x - 3, y - 2, x + 6, y + 1, INK)
    for i in [0, 5]:
        box(x + i, y - 1, x + i, y, INK if not raid else STRAW[5])
        if not raid:
            pt(x + i - 1, y, skin[1])
    if kind in [2, 6]:
        box(x - 2, y + 2, x + 5, y + 4, hair[2])
    if kind in [0, 3]:
        box(x - 5, y - 8, x + 5, y - 4, hat[3])
        line(x - 4, y - 8, x + 4, y - 8, hat[5])
        box(x - 5, y - 6, x + 5, y - 5, hat[1])
        oval(x, y - 4, 9, 1, hat[4])
        line(x - 8, y - 4, x + 6, y - 4, hat[5])
    elif kind in [1, 4]:
        oval(x - 4, y - 5, 4, 4, hat[4])
        oval(x - 6, y - 2, 2, 4, hat[3])
        line(x - 6, y - 5, x - 2, y - 8, hat[5], 2)
        line(x - 2, y - 8, x + 5, y - 5, hat[5], 2)
    elif kind in [5, 7]:
        oval(x - 2, y - 6, 5, 3, hair[2])
        oval(x + 3, y - 5, 3, 2, hair[3])
        line(x - 6, y - 7, x + 1, y - 8, hair[4])
        oval(x - 6, y - 2, 2, 2, hair[2])
    else:
        oval(x - 1, y - 5, 6, 4, hat[2])
        line(x - 6, y - 7, x + 1, y - 8, hat[4], 2)
        box(x - 6, y - 5, x + 7, y - 3, hat[1])
        line(x - 5, y - 4, x + 5, y - 4, hat[3])
        if kind == 9:
            box(x - 1, y - 10, x + 1, y - 3, RED[3])
    stroke()
    return im


def beast(boar, frame):
    start(32, 32)
    y = 17 + [0, 0, 1, 0, -1, 0, 1, 0, -1, 0][frame]
    pal = WOOD if boar else BLUE
    for i in range(4):
        x = [8, 11, 18, 21][i]
        shift = round(3 * cos(frame * pi / 4 + i * pi))
        line(x, y + 1, x + shift, 25 - int(shift > 0), INK, 3)
        if i % 2 == 0:
            line(x, y + 2, x + shift, 23 - int(shift > 0), pal[2], 2)
    if boar:
        oval(13, y, 11, 7, WOOD[0])
        oval(13, y, 10, 6, WOOD[1])
        oval(11, y - 1, 7, 4, WOOD[2])
        poly([(8, y - 4), (8, y - 8), (11, y - 6), (17, y - 10), (19, y - 6), (22, y - 8), (24, y - 1)], WOOD[0])
        oval(21, y + 1, 6, 6, WOOD[1])
        box(25, y + 2, 29, y + 5, RED[3])
        for a in [27, 29]:
            pt(a, y + 3, INK)
        poly([(21, y + 5), (24, y + 6), (22, y + 1)], ROCK[5])
        poly([(18, y), (16, y - 5), (22, y - 3)], RED[2])
        line(6, y - 3, 11, y - 4, WOOD[3])
        pt(24, y, STRAW[5])
    else:
        line(11, y, 5, y - 3, pal[1], 6)
        line(5, y - 3, 2, y - 7, pal[3], 3)
        oval(15, y, 9, 5, pal[1])
        oval(15, y - 2, 8, 3, pal[3])
        oval(20, y, 5, 6, pal[4])
        oval(22, y - 2, 5, 6, pal[2])
        for x in [18, 24]:
            poly([(x, y - 4), (x - 2, y - 10), (x + 3, y - 5)], pal[1])
            line(x - 2, y - 10, x + 1, y - 6, pal[4])
        line(23, y, 29, y, ROCK[4], 3)
        box(28, y - 2, 29, y - 1, INK)
        pt(24, y - 3, STRAW[5])
        line(13, y - 5, 19, y - 5, pal[4])
    stroke()
    return im


for n, k in enumerate(["villager" + str(i) for i in range(8)] + ["thief", "bandit", "boar", "wolf"]):
    sheet("units/" + k, [person(n, j) if n < 10 else beast(n == 10, j) for j in range(10)], 10)

# Gatherable scenery.
frames = []
for s in range(4):
    for v in range(8):
        pal = [
            (0, 7, 1, 0, 5, 7, 0, 1),
            (1, 7, 2, 0, 0, 7, 1, 2),
            (3, 7, 4, 2, 3, 7, 2, 4),
            (6, 6, 6, 6, 6, 7, 6, 6),
        ][s][v]
        frames.append(tree(v, pal))
sheet("detail/trees", frames, 8)
sheet("detail/rocks", [crag(i) for i in range(6)], 6)
frames = []
for j in range(4):
    start()
    for q, r in [(40, 36), (22, 40), (33, 42), (31, 32)]:
        shrub(q, r, rand(5, 10))
    for i in range(22):
        x = rand(20, 43)
        y = rand(28, 45)
        oval(x, y, 1, 1, RED[2])
        pt(x, y - 1, RED[5])
    frames.append(im)
sheet("detail/berries", frames, 4)
# Tileable swathes are several cells across so no tile grid shows at rest.
GROUND = [
    s.split()
    for s in [
        "547d4b 779d4d 86ac4e 90b551 9abe51 a6c656 b9d465 cfe17e efe790",
        "63793c 83923f 8ea444 9db34b aec252 bccc5a cddd65 e1e674 f6ef8a",
        "815c37 a88044 b4954b bfa250 c9af53 d3b957 e0c462 eed279 f9e38b",
        "6e8996 8babb9 a9bcc3 b9cbd1 c5d4d5 d4dfdb e1e8dc eef2de fffadd",
    ]
]


def turf(season):
    pal = GROUND[season]
    start(400, 400)
    box(0, 0, 399, 399, pal[4])
    for i in range(240):
        x = rand(0, 399)
        y = rand(0, 399)
        radius = rand(9, 49)
        v = pick([2, 3, 3, 3, 4, 4, 5, 5])
        offset = [
            (rand(-radius, radius), rand(-radius, radius), rand(4, 17), rand(-1, 1)) for j in range(radius // 2)
        ]
        for dx in [-400, 0, 400]:
            for dy in [-400, 0, 400]:
                a = x + dx
                b = y + dy
                if not (-70 < a < 470 and -70 < b < 470):
                    continue
                for q, r, n, e in offset:
                    m = a + q
                    n1 = b + r
                    oval(m, n1, n, n // 2, pal[v])
                    oval(m + n // 2, n1 - n // 3, n // 2, n // 3, pal[v + e])
    for i in range(5000):
        x = rand(0, 396)
        y = rand(0, 398)
        line(x, y, x + rand(1, 5), y, pick(pal[2:7]))
    for i in range(920):
        x = rand(2, 396)
        y = rand(2, 398)
        width = rand(2, 6)
        v = rand(0, 3)
        line(x - 1, y, x + width, y, pal[v + 1])
        for dx in range(0, width, 2):
            h = rand(0, 3)
            line(x + dx, y, x + dx - 1, y - h, pal[v + 1])
            pt(x + dx, y - h - 1, pal[v + 4])
    if season < 3:
        for i in range(38):
            x = rand(6, 394)
            y = rand(6, 394)
            color = pick(["fff1c8", "fee16a", "ffd980", "fab150", "fcf5ce", "ee8343"])
            for j in range(rand(1, 6)):
                q = x + rand(-5, 5)
                r = y + rand(-5, 5)
                line(q, r, q + 1, r + 3, pal[0])
                line(q - 1, r, q + 1, r, color)
                pt(q, r - 1, pal[8])
                pt(q, r + 1, pal[6])
    save("detail/turf" + str(season))


for i in range(4):
    turf(i)


def patchset():
    for mode, pal in [
        ("dirt", ["99653e", "b78448", "ce9959", "dba95f", "e5b569", "f0c879"]),
        ("meadow", ["4d763e", "5f9346", "76a545", "81ad49", "8bb34c", "a4c450"]),
        ("sand", ["b7834b", "d3a558", "e5bb6a", "edc77a", "f6d489", "fbe499"]),
        ("yard", ["946139", "b87c42", "cc9251", "d99f5c", "e5b364", "f6cc78"]),
    ]:
        frame = []
        for j in range(4):
            start(64, 64)
            for _ in range(86):
                x = rand(13, 51)
                y = rand(13, 51)
                r = rand(4, 11)
                oval(x, y, r, rand(4, 9), pick(pal[2:5]))
            for _ in range(245):
                x = rand(4, 60)
                y = rand(5, 59)
                line(x, y, x + rand(1, 3), y, pick(pal[1:]))
                if rand(1, 7) == 1:
                    pt(x, y, pal[0])
                    line(x, y - 1, x + rand(0, 2), y - 1, pal[5])
            if mode == "meadow":
                for _ in range(65):
                    x = rand(9, 55)
                    y = rand(9, 55)
                    line(x, y, x + 1, y - 2, pal[0])
                    line(x + 1, y - 2, x + 2, y - 2, pal[5])
                    if rand(1, 7) == 1:
                        pt(x + 1, y - 3, pick(["fcf8ce", "ffbc37", "dc6b42"]))
            frame.append(im)
        sheet("detail/" + mode, frame, 4)


patchset()


def pond():
    global im
    shades = ["1e5266", "236277", "2c7882", "378c8e", "46a39b", "64bd9f", "90d3b5", "ddf6d5"]
    start(400, 400)
    box(0, 0, 399, 399, shades[1])
    for i in range(260):
        x = rand(0, 400)
        y = rand(0, 400)
        k = pick(shades[:3])
        for q in range(5):
            oval(x + rand(-12, 12), y + rand(-14, 14), rand(5, 23), rand(3, 14), k)
    for i in range(860):
        x = rand(0, 395)
        y = rand(0, 398)
        line(x, y, x + rand(1, 14), y, pick(shades[:4]))
    for i in range(18):
        x = rand(12, 388)
        y = rand(12, 388)
        for j in range(rand(2, 4)):
            q = x + rand(-7, 7)
            r = y + rand(-7, 7)
            oval(q, r, 4, 2, shades[0])
            oval(q, r - 1, 4, 2, TREE[5][3])
            line(q - 3, r - 2, q, r - 2, TREE[5][6])
            line(q, r, q + 4, r + 1, shades[1])
        pt(x, y, "ffdccc")
        line(x - 1, y - 1, x + 1, y - 1, "ff9683")
    save("detail/water")
    frames = []
    for mode in range(2):
        start(40, 40)
        # Side strip or the tip of a concave shoreline, at the top / top left.
        for x in range(40):
            offset = rand(-1, 1) + round(1.6 * sin(x * 0.27))
            for y in range(20):
                e = ((x * x + y * y) ** 0.5 if mode else y) - offset
                if e < 0:
                    k = "efc675"
                elif e < 2:
                    k = "deb76a"
                elif e < 3:
                    k = "9c6340"
                elif e < 6:
                    k = "633e35"
                elif e < 7:
                    k = shades[6]
                elif e < 10:
                    k = shades[4]
                elif e < 14:
                    k = shades[3]
                elif e < 18:
                    k = shades[2]
                else:
                    continue
                pt(x, y, k)
        if mode == 0:
            for i in range(30):
                q = rand(0, 38)
                r = rand(7, 16)
                line(q, r, q + rand(1, 4), r, pick(shades[3:6]))
            for i in range(5):
                q = rand(3, 35)
                r = rand(6, 10)
                line(q, r, q + 1, r - 6, TREE[0][3])
                line(q - 1, r, q - 3, r - 4, TREE[0][4])
                pt(q + 1, r - 6, TREE[0][6])
        for i in range(4):
            frames.append(im)
            im = im.transpose(Image.Transpose.ROTATE_270)
    # Round a water tile's projecting corner without rounding its gameplay grid.
    start(40, 40)
    for x in range(21):
        for y in range(21):
            e = 19 - ((19 - x) ** 2 + (19 - y) ** 2) ** 0.5 + rand(-1, 1)
            if e < 1:
                k = "edc57a"
            elif e < 3:
                k = "d5a663"
            elif e < 6:
                k = "734831"
            elif e < 7:
                k = shades[6]
            elif e < 10:
                k = shades[4]
            elif e < 13:
                k = shades[3]
            elif e < 15:
                k = shades[2]
            else:
                continue
            pt(x, y, k)
    for i in range(4):
        frames.append(im)
        im = im.transpose(Image.Transpose.ROTATE_270)
    sheet("detail/shore", frames, 4)


pond()
start(64, 64)
for x in range(64):
    for y in range(64):
        q = (((x - 31.5) ** 2 + (y - 31.5) ** 2) ** 0.5) / 32
        alpha = int(255 * max(0, 1 - q) ** 2)
        pt(x, y, (255, 233, 163, alpha))
save("detail/glow")
start(64, 64)
for i in range(10):
    oval(32, 32, 31 - i, 30 - i, (16, 23, 40, min(180, i * 18)))
save("detail/shadow")


def winter_buildings():
    """Collect a skiff of snow on exposed ledges, ridges and eaves."""
    local = Random(206)
    for key in (
        "hall",
        "woodcut",
        "house",
        "mill",
        "clinic",
        "bakery",
        "workshop",
        "weaver",
        "market",
        "barn",
        "quarry",
        "fishery",
        "bell",
        "lantern",
        "gate",
        "well",
    ):
        image = Image.open(out / (("detail/" if key == "mill" else "build/") + key + ".png")).copy()
        px = image.load()
        snow = ImageDraw.Draw(image)
        w, h = image.size
        for x in range(3, w - 4):
            for y in range(3, h - 4):
                if px[x, y][3] > 0 and px[x, y - 1][3] == 0 and px[x + 1, y + 1][3] != 0:
                    n = local.randrange(2, 5)
                    for z in range(y - 2, y + n - 2):
                        px[x, z] = c(["fffcec", "f1f4e5", "e3eceb", "bfd4dc", "9fabad"][z - y + 2])
                    if local.random() < 0.12:
                        snow.line((x, y, x, y + n), c("c2d7e0"))
                    break
        if key in ["barn", "clinic", "weaver", "workshop", "hall", "house", "fishery", "bakery"]:
            for i in range(200):
                x = local.randint(8, w - 11)
                y = local.randint(21, 62)
                if px[x, y][:3] in [rgb(t) for t in (TEAL + RED + STRAW)[1:]]:
                    snow.line(
                        (x, y, x + local.randrange(1, 5), y), c(local.choice(["c1d8d9", "f5f8ea", "dee3d9"]))
                    )
        dest = out / "snow" / (key + ".png")
        dest.parent.mkdir(parents=True, exist_ok=True)
        image.save(dest)


winter_buildings()


def chicken(i, red):
    start(24, 24)
    head = 11 if i < 3 else 12 if i == 3 else 16
    for leg in (-1, 1):
        step = leg * (1 if i == 0 else -1 if i == 1 else 0)
        line(10 + leg, 14, 10 + leg + step, 19, STRAW[3])
        line(10 + leg + step, 19, 11 + leg + step, 19, WOOD[2])
    pal = RED if red else ROCK
    poly([(4, 16), (3, 10), (7, 13), (10, 12), (14, 11), (16, 14), (13, 16), (8, 17)], pal[2])
    oval(9, 14, 4, 3, pal[4])
    oval(9, 14, 3, 2, pal[3])
    line(6, 13, 9, 13, pal[5])
    oval(14, head, 2, 2, pal[5])
    pt(15, head - 1, INK)
    line(13, head - 3, 15, head - 3, RED[3])
    line(16, head, 17, head, STRAW[4])
    stroke()
    return im


sheet("detail/hens", [chicken(i, r) for r in [0, 1] for i in range(6)], 6)
