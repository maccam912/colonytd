# /// script
# requires-python = ">=3.10"
# dependencies = ["Pillow==13.0.0"]
# ///
"""Regenerate Lanternwake's eight-frame character sheets with uv run tools/creatures.py.

Coordinates here are art pixels from the centre of each character's footfall.
A pair of eight-frame gait cycles and hand-positioned key poses drive the
animation. The optional --preview file is a contact sheet for art review.
"""

import itertools
from argparse import ArgumentParser
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets" / "creatures"
# Current tile drawing context, gait frame, cycle angle and vertical offset.
d: ImageDraw.ImageDraw
f: int
t: float
lift: int

INK = "#141831"
DEEP = "#24234a"
LIGHT = "#fffbed"
RAYS = {
    "coral": "661d4f a63353 dc3a4a f76c4e fda768 ffe7a2",
    "sun": "76243a b8432a f88618 ffba2e ffd654 fff8af",
    "slate": "282443 384266 4f6484 7798a7 a3d5cd e0fff3",
    "mint": "194569 156680 24aeab 55eac9 adffde f2fffc",
    "tide": "222361 3345a0 2186cc 25caf4 86f1ff f8ffff",
    "shell": "332060 5c3491 8657cc b783f9 eab3ff fff2ff",
    "rose": "551f64 912c88 d84b98 ff80b2 ffc5ce fff1df",
    "leaf": "20395b 0f695b 1b9970 63d782 b2ee7d f9ffbf",
    "dusk": "26194e 3f296d 603c96 926ad7 c6a7ff eadfff",
    "aqua": "192657 203977 245b9a 398fbb 77cfe4 d1fcf8",
}
coral, sun, slate, mint, tide, shell, rose, leaf, dusk, aqua = (
    ["#" + c for c in v.split()] for v in RAYS.values()
)


def at(x, y):
    return round(x) + 32, round(y) + 50 + lift


def dot(c, x, y):
    d.point(at(x, y), fill=c)


def seg(c, *coords, width=1):
    d.line([at(*p) for p in coords], fill=c, width=width, joint="curve")


def poly(c, *coords):
    d.polygon([at(*p) for p in coords], fill=c)


def oval(c, x, y, w, h=None):
    h = w if h is None else h
    if w == 0 or h == 0:
        seg(c, (x - w, y - h), (x + w, y + h))
        return
    d.ellipse([at(x - w, y - h), at(x + w, y + h)], fill=c)


def box(c, x1, y1, x2, y2):
    d.rectangle([at(x1, y1), at(x2, y2)], fill=c)


def pearl(r, x, y, w, h=None, rim=INK):
    """Rounded bead with a thin reflected lower edge."""
    h = w if h is None else h
    oval(rim, x, y, w, h)
    oval(r[1], x, y, w - 1, h - 1)
    oval(r[2], x, y - 1, w - 1, h - 2)
    oval(r[3], x - 1, y - 2, w - 2, max(0, h - 3))
    if w > 3 and h > 3:
        seg(r[4], (x - w + 2, y - 2), (x - 2, y - h + 2), (x, y - h + 2))
        dot(r[5], x - 2, y - h + 2)


def star(x, y, c, small=False):
    if not small:
        seg(c, (x, y - 1), (x, y + 1))
        seg(c, (x - 1, y), (x + 1, y))
    dot(LIGHT, x, y)


def tube(points, r):
    """Paint connected tapering segments, from root to tip."""
    for k, col in enumerate([INK, r[0], r[1], r[2], r[3]]):
        for x, y, w in points:
            if w == 0 and k:
                continue
            radius = w - (k + 1) // 2
            if radius >= 0:
                # Round once, as half-pixel ties alternate even and odd
                # coordinates along diagonal strokes.
                x, y = round(x), round(y)
                if w == 1 and k == 2:
                    dot(r[2], x, y)
                else:
                    oval(col, x, y - max(k // 2 - 1, 0), radius)


def path(*knots):
    steps = []
    for (x, y, w), (a, b, t) in itertools.pairwise(knots):
        n = max(round(max(abs(x - a), abs(y - b))), 1)
        for i in range(n):
            steps.append((x + (a - x) * i / n, y + (b - y) * i / n, round(w + (t - w) * i / n)))
    return steps + [knots[-1]]


def eyes(x, y, color=mint, sep=6, fierce=False, big=False):
    for side in [-1, 1]:
        q = x + side * sep // 2
        if fierce:
            n = 5 if big else 3
            poly(
                INK,
                (q - 2 * side, y - 1),
                (q + n * side, y - n),
                (q + (n - 1) * side, y + 1),
                (q + side, y + 3),
                (q - 2 * side, y + 2),
            )
            seg(color[2], (q - side, y), (q + (n - 1) * side, y - n + 2), (q + side, y + 1), width=2)
            seg(color[4], (q, y), (q + (n - 2) * side, y - n + 3), (q + side, y + 1))
            dot(LIGHT, q + side, y)
        else:
            oval(INK, q, y, 2, 3 if big else 2)
            box(color[3], q - 1, y - 1, q, y + 1)
            seg(color[5], (q - 1, y - 1), (q - 1, y))
            if big:
                box(color[4], q - 1, y - 2, q, y)
                dot(LIGHT, q - 1, y - 2)


def keeper(pack=False):
    global lift
    for side in [1, -1]:
        # Walking cycle, a foot in contact with the path for four frames,
        # then a bent knee and a forward kick.
        x, y = ((4, 0), (2, 0), (0, 0), (-2, 0), (-4, 0), (-3, -1), (0, -2), (3, -1))[
            f if side > 0 else (f + 4) % 8
        ]
        x += side
        knee = side + round((x - side) / 2) + int(y < 0)
        seg(INK, (side, -6), (knee, -3), (x, y - 1), width=4)
        box(INK, x - 1, y - 2, x + 2, y)
        seg(slate[1], (knee, -4), (x, y - 1), (x + 1, y - 1))
        dot(slate[3 if side < 0 else 2], x + 1, y - 1)
    lift = -round(abs(sin(t)))
    hand = round(2 * cos(t))
    oval(INK, 4 - hand, -7, 2, 3)
    oval(sun[2], 4 - hand, -8, 1, 2)
    # Tied scarf and oilskin.
    edge = -8 - round(2 * sin(t))
    poly(INK, (-3, -11), (-9, edge - 2), (-12, edge - 2), (-10, edge + 2), (-3, -7))
    seg(coral[2], (-3, -10), (-8, edge), (-10, edge - 1), width=2)
    seg(coral[4], (-4, -11), (-9, edge - 1))
    poly(INK, (-4, -11), (3, -11), (5, -5), (4, -3), (-4, -3), (-6, -5))
    poly(sun[1], (-3, -10), (2, -10), (4, -5), (3, -4), (-3, -4), (-5, -5))
    poly(sun[2], (-3, -9), (2, -9), (4, -6), (0, -4), (-4, -6))
    seg(sun[4], (2, -8), (2, -6))
    seg(sun[3], (0, -5), (3, -5))
    if pack:
        box(INK, -9, -13, -4, -5)
        box("#783239", -8, -12, -5, -6)
        box("#b7663e", -8, -11, -6, -7)
        box(INK, -10, -14, -4, -10)
        box(slate[3], -9, -13, -5, -11)
        seg(slate[4], (-9, -13), (-6, -13))
        seg("#743738", (-7, -13), (-7, -6))
        dot(sun[5], -7, -10)
    arm = -3 + hand
    seg(INK, (-3, -9), (arm, -6), width=5)
    seg(sun[3], (-3, -9), (arm, -6), width=3)
    seg(sun[4], (-3, -9), (arm - 1, -7))
    oval(INK, arm, -5, 2, 1)
    seg(slate[2], (arm - 1, -5), (arm, -5))
    seg(INK, (-3, -10), (3, -10), width=3)
    seg(coral[2] if not pack else mint[2], (-3, -9), (3, -9))
    dot(LIGHT, 2, -10)
    # A very large sou'wester hood and a shadowed face.
    oval(INK, 0, -16, 7, 6)
    oval(sun[1], 0, -16, 6, 5)
    oval(sun[2], 0, -17, 6, 4)
    oval(sun[3], 0, -18, 5, 3)
    poly(sun[4], (-5, -16), (-5, -18), (-2, -21), (2, -21), (4, -19), (-2, -19))
    seg(sun[5], (-4, -18), (-2, -20), (0, -20))
    dot(sun[5], -5, -16)
    dot(sun[1], -4, -14)
    oval(sun[4], 2, -15, 5, 4)
    oval(INK, 2, -15, 5, 3)
    oval("#41304a", 2, -14, 4, 2)
    seg("#835157", (1, -13), (4, -13))
    for ex in [1, 5]:
        seg("#fff4b9", (ex, -16), (ex, -15))
        dot("#ff926b", ex - 1, -14)
    dot(sun[5], 3, -19)
    if pack:
        seg(coral[3], (-4, -19), (-1, -20), (1, -20))
        dot(INK, -3, -18)
        dot(coral[4], -2, -19)


def porter():
    keeper(True)


def wisp():
    global lift
    lift = round(sin(t) * 2) - 2
    y = round(-4 + sin(t + 1) * 2)
    tube(path((-1, -5, 5), (-5, -3, 3), (-9, y, 2), (-12, y - 3, 0)), mint)
    fin = -18 + round(cos(t) * 2)
    poly(INK, (-7, -8), (-5, -13), (-6, fin - 2), (0, -15), (3, -17), (6, -10))
    poly(mint[3], (-6, -8), (-4, -13), (-5, fin), (0, -14), (3, -16), (5, -10))
    pearl(mint, 0, -9, 7, 7)
    oval(mint[4], -1, -11, 5, 3)
    seg(LIGHT, (-5, -11), (-3, -13), (-1, -13))
    oval(mint[0], 1, -8, 5, 4)
    oval(DEEP, 2, -8, 4, 3)
    eyes(2, -8, mint, 5)
    dot(mint[5], 1, -6)
    for side in [-1, 1]:
        y = -6 + round(side * sin(t))
        oval(INK, 7 * side, y, 2, 2)
        oval(mint[4], 7 * side, y, 1, 1)
    star(-10, -12 + round(3 * sin(t)), mint[3], f % 4 == 1)
    dot(mint[4], -12, -6 + round(2 * sin(t)))


def legs(r, scale=1):
    for i in range(3):
        for side in [1, -1]:
            step = t + pi * (i % 2) + (pi if side == 1 else 0)
            hip = side * (9 - i * 2) * scale
            x = hip + side * round((5 - i) * scale) + round(cos(step) * 2)
            y = -round(max(0, sin(step) * 2)) - 2 + i
            tube(
                path((hip - side * 3, -8, 2), (hip + 3 * side, -6 + i, 2), (x, y - 1, 1), (x + side, y, 0)),
                r,
            )
            seg(r[2], (hip + 3 * side, -5 + i), (x, y - 1))
            dot(r[4], x, y - 1)


def claw(x, y, side, r, n):
    # Crescent-shaped pincers.
    gape = round(1.3 * (1 + sin(t + side)))
    h = n - 2
    tube(
        path((x - 2 * side, y, 2), (x - (n - 2) * side, y - h, 2), (x - side * (1 + gape), y - h - 4, 0)), r
    )
    tube(
        path(
            (x + side, y, 3),
            (x + side * (n - 1), y - h, 2),
            (x + side * (n - 2), y - h - 3, 1),
            (x + side * gape, y - h - 5, 0),
        ),
        r,
    )
    pearl(r, x, y, n, h + 1)
    seg(r[5], (x - 1, y - n + 3), (x + 1, y - n + 3))
    dot(r[4], x + 2, y + 1)
    seg(r[0], (x - 1, y - h - 1), (x, y - h + 1), (x + 2, y - h - 1))
    dot(r[4], x - side * (n - 2), y - h - 2)
    dot(r[5], x + side * (n - 2), y - h - 3)


def crab():
    global lift
    legs(coral)
    lift = round(cos(2 * t))
    # Carapace with coral ridges.
    for x in [-7, -2, 3]:
        poly(INK, (x - 2, -16), (x - 3, -24 + abs(x) // 2), (x + 4, -17))
        poly(coral[2], (x - 1, -17), (x - 2, -22 + abs(x) // 2), (x + 2, -17))
        dot(coral[4], x - 1, -19 + abs(x) // 2)
    pearl(aqua, 0, -12, 11, 8)
    seg(aqua[5], (-8, -14), (-5, -17), (-2, -18))
    seg(aqua[0], (-9, -10), (-6, -13), (5, -15), (9, -13), width=2)
    seg(aqua[4], (-9, -11), (-5, -15), (5, -16), (9, -14))
    oval(INK, 1, -10, 7, 4)
    eyes(1, -10, sun, 6, True)
    seg(coral[3], (-1, -7), (2, -7))
    for side in [1, -1]:
        y = -13 + round(2 * sin(t + side))
        tube(path((side * 8, -8, 2), (side * 11, -6, 2), (side * 14, y, 2)), coral)
        claw(side * 14, y, side, coral, 4)


def eel():
    global lift
    lift = round(sin(t)) - 3

    def wave(i):
        return round(-8 + sin(t - i * 0.24) * (2 + i / 9))

    points = [(8 - i, wave(i), max(1, round(4 - i / 9))) for i in range(25)]
    x, y, w = points[-1]
    poly(INK, (x, y), (x - 6, y - 5), (x - 5, y), (x - 7, y + 4), (x, y + 2))
    poly(tide[3], (x, y), (x - 5, y - 3), (x - 4, y), (x - 5, y + 2), (x, y + 1))
    for i in range(5, 23, 5):
        x, y, w = points[i]
        poly(INK, (x + 3, y), (x - 4, y - w - 4), (x - 3, y))
        poly(tide[3], (x + 2, y), (x - 3, y - w - 2), (x - 2, y))
    tube(points, tide)
    for i in range(4, 24, 5):
        x, y, w = points[i]
        seg(tide[4], (x - 1, y - w + 1), (x, y - 1))
    y = wave(0)
    poly(INK, (9, y - 3), (1, y - 11), (2, y - 6), (0, y - 5), (7, y))
    poly(mint[3], (9, y - 2), (2, y - 9), (4, y - 5), (2, y - 5), (7, y - 1))
    pearl(tide, 9, y, 7, 6)
    oval(INK, 14, y + 1, 5, 3)
    oval(tide[2], 14, y + 1, 4, 2)
    seg(mint[4], (6, y + 3), (11, y + 5), (16, y + 4), (18, y + 2), width=2)
    seg(INK, (8, y + 1), (11, y + 3), (17, y + 2))
    dot(LIGHT, 14, y + 3)
    dot(INK, 16, y)
    eyes(10, y - 1, sun, 6, True)
    seg(mint[3], (2, y - 2), (4, y + 1))
    seg(tide[4], (0, y - 2), (2, y + 1))


def snail():
    global lift
    for i in range(9):
        x = -13 + 3 * i
        y = -3 + round(sin(t - i))
        oval(INK, x, y, 3, 2)
        oval(shell[2], x, y, 2, 1)
    lift = round(cos(t))
    pearl(shell, -3, -14, 12, 11)
    # Cut crystal ridges around a spiral.
    for i in range(8):
        a = 0.785 * i
        x, y = -3 + round(10 * cos(a)), -14 + round(9 * sin(a))
        seg(shell[0], (x, y), (-3 + round(7 * cos(a - 0.22)), -14 + round(6 * sin(a - 0.22))))
        seg(shell[4], (x - 1, y), (-4 + round(7 * cos(a - 0.22)), -14 + round(6 * sin(a - 0.22))))
    pearl(dusk, -3, -14, 8, 7)
    seg(
        dusk[0],
        (-6, -8),
        (-9, -11),
        (-9, -16),
        (-6, -19),
        (-1, -19),
        (2, -16),
        (2, -13),
        (-1, -10),
        (-4, -10),
        (-6, -12),
        (-6, -15),
        (-3, -16),
        (-2, -14),
        width=2,
    )
    seg(shell[4], (-8, -15), (-5, -18), (-1, -18), (1, -16), (1, -13), (-1, -11), (-4, -11))
    dot(LIGHT, -4, -14)
    for x in [9, 15]:
        a = x + round(2 * cos(t + x * 0.4))
        seg(INK, (10, -10), (a, -18), width=2)
        pearl(mint, a, -18, 2)
        dot(LIGHT, a, -19)
    pearl(dusk, 10, -8, 7, 6)
    oval(INK, 11, -8, 5, 3)
    eyes(12, -8, mint, 6)
    seg(shell[4], (8, -3), (12, -3))
    if f < 4:
        star(-10, -21, shell[4], f != 2)


def jelly():
    global lift
    lift = -3 + round(2 * sin(t))
    for i in range(5):
        x = -10 + 5 * i
        y = -2 + round(2 * sin(t + i * 1.3))
        points = [
            (x + round(1.8 * sin(t - k * 0.4 + i)) - k * 0.25, -13 + k, 2 if k < 6 else 1)
            for k in range(14 + y)
        ]
        tube(points, rose)
        seg(rose[3], *[(x, y) for x, y, r in points])
        a, b, _ = points[-1]
        dot(rose[4], a, b)
    w = 11 + round(1.3 * cos(t))
    h = 10 - round(1.2 * cos(t))
    pearl(rose, 0, -15, w, h)
    for i in [-1, 1]:
        seg(rose[1], (i * 2, -14 - h), (i * 5, -13 - h), (i * (w - 3), -17), (i * (w - 3), -14))
        seg(rose[4], (i * 2 - 1, -14 - h), (i * 5 - 1, -13 - h), (i * (w - 3) - 1, -17))
    for i in range(-2, 3):
        x = round(w * i * 0.45)
        y = -12 - abs(i)
        oval(INK, x, y, 4, 3)
        oval(rose[3], x, y, 3, 2)
        seg(rose[5], (x - 2, y + 1), (x, y + 2), (x + 2, y + 1))
    oval(rose[0], 1, -16, 6, 4)
    eyes(2, -16, mint, 6, False, True)
    seg(rose[3], (1, -13), (2, -13))
    for x in [-7, 6]:
        dot(rose[5], x, -18)
    star(-5, -14 - h, rose[4], f == 3)
    star(14, -12 - (f * 2) % 12, mint[4], f % 4 != 2)
    star(-15, -7 - (f * 2 + 3) % 12, mint[4], f % 4 != 0)


def split():
    global lift
    for side in [-1, 1]:
        x = side * 6 + round(2 * cos(t) * side)
        y = -2 - round(max(0, 2 * sin(t) * side))
        oval(INK, x, y, 5, 2)
        oval(leaf[2], x, y, 4, 1)
        dot(leaf[4], x - 1, y - 1)
    lift = -round(abs(sin(t)))
    for i in range(7):
        x = -12 + i * 4
        ax = x + round(3 * sin(t + 2 * i))
        y = -19 + round(2 * cos(t + 2 * i)) - 4 * (i % 2)
        tube(path((x * 0.5, -8, 3), (x, -15, 2), (ax, y, 1)), leaf)
        pearl(leaf, ax, y, 3)
        dot(leaf[5], ax - 1, y - 1)
    pearl(leaf, 0, -8, 12, 6)
    for side in [-1, 1]:
        x = side * 6
        y = -11 + round(1.5 * cos(t) * side)
        pearl(leaf, x, y, 7, 7)
        oval(leaf[0], x + 1, y, 4, 4)
        oval(INK, x + 1, y, 3, 3)
        oval(leaf[3], x + 2, y, 2, 2)
        box(leaf[5], x + 1, y - 1, x + 2, y + 1)
        for j in range(2):
            dot(leaf[4], x - 1 + 3 * j, y + 5)
    seg(leaf[0], (-2, -5), (0, -4), (2, -5))


def skate():
    global lift
    lift = round(2 * cos(t)) - 8
    tube(
        [(-6 - i, -12 + round((i * 0.25) * sin(i * 0.24 + t)), round(2 - i * 0.08)) for i in range(20)],
        tide,
    )
    for i in [0, 1, 2]:
        x = -19 - i * 3
        y = -12 + round((13 + i * 3) * 0.25 * sin((13 + i * 3) * 0.24 + t))
        dot(mint[4], x, y)

    def wing(side):
        bend = round(5 * sin(t))
        x = -6 if side < 0 else -10
        y = -11 + side * 13 + bend
        mid = -11 + side * 9 + round(bend * 0.35)
        poly(INK, (13, -12), (7, mid), (x, y), (x - 4, y + side), (-9, mid - side * 5), (-13, -12))
        poly(tide[1], (11, -12), (6, mid), (x, y - side), (x - 2, y), (-7, mid - side * 5), (-11, -12))
        poly(tide[2], (10, -12), (6, mid - side), (x, y - side), (-3, mid - side * 3))
        poly(tide[3], (10, -12), (6, mid - side), (x - 1, y - side), (-1, mid - side * 2))
        seg(tide[4], (8, mid - side * 3), (5, mid - side), (x - 1, y - side))
        for i in range(3):
            dot(mint[4], 2 - 3 * i, mid - side * 2)

    wing(-1)
    pearl(tide, 2, -12, 13, 7)
    wing(1)
    poly(tide[2], (-8, -15), (0, -18), (9, -15), (12, -11), (-2, -8))
    poly(tide[3], (-8, -15), (0, -18), (9, -15), (0, -16))
    for x, y in [(-4, -13), (-6, -11), (0, -15), (-2, -12), (2, -14)]:
        dot(mint[4], x, y)
    oval(INK, 9, -11, 7, 4)
    eyes(9, -11, mint, 6, True)
    seg(tide[4], (10, -7), (15, -9), (17, -12))
    for i in [-1, 1]:
        y = -11 + i * 6
        tube(path((11, -11 + i * 4, 2), (16, y, 1), (19, y - i * 2, 0)), tide)


def brute():
    global lift
    legs(coral, 1.26)
    lift = round(cos(t * 2))
    # A big barnacled red conch, spiralling into a curved horn.
    for i in range(4):
        x = -18 + 3 * i
        y = -30 + 2 * i
        pearl(coral, x, y, 3 + 2 * i, 3 + 2 * i)
        seg(coral[4], (x - 2 - i, y - 1), (x - 1 - i, y - 2 - i))
    pearl(coral, -5, -18, 14, 13)
    for i in range(5):
        x = 4 * i - 14
        y = -30 + round((x + 5) ** 2 * 0.03)
        seg(coral[0], (x, y), (x - 2, -24), (x, -19), (x + 3, -16), width=2)
        seg(coral[4], (x - 1, y + 1), (x - 3, -24), (x - 1, -19), (x + 2, -16))
    for x, y in [(-16, -19), (-12, -21), (-12, -17), (-4, -24)]:
        pearl(sun, x, y, 2)
        dot(coral[0], x, y)
    for x, y in [(-2, -20), (4, -22), (10, -20)]:
        poly(INK, (x - 3, y + 3), (x, y - 5), (x + 3, y + 3))
        poly(sun[2], (x - 2, y + 2), (x, y - 3), (x + 2, y + 2))
        dot(sun[4], x, y - 1)
    pearl(coral, 4, -13, 12, 9)
    seg(coral[0], (-5, -14), (2, -17), (12, -16), (15, -14), width=2)
    seg(coral[4], (-6, -15), (1, -18), (11, -17), (13, -16))
    oval(INK, 4, -10, 9, 5)
    eyes(4, -11, sun, 8, True, True)
    seg(coral[3], (3, -7), (8, -7))
    for x in [2, 5, 8]:
        seg(sun[5], (x, -8), (x + 1, -7))
    for side in [1, -1]:
        y = -13 + round(2.5 * sin(t + side))
        size = 5 if side > 0 else 7
        x = side * 18
        tube(path((side * 11, -7, 2), (side * 14, -5, 3), (x, y, 3)), coral)
        claw(x, y, side, coral, size)
        if side < 0:
            seg(coral[0], (x - 5, y), (x - 2, y + 2), (x + 1, y + 2))
            seg(coral[4], (x - 5, y - 1), (x - 2, y + 1), (x + 1, y + 1))


def queen():
    global lift
    lift = -1 + round(1.4 * sin(t))

    def tentacle(side, j):
        pts = []
        front = j == 2
        for i in range(28):
            u = i / 27
            # Each arm has its own curl and phase offset. Rear arms flare
            # outward. The shorter front pair curls back toward the beak.
            angle = pi * (1.45, 1.1, 2.05)[j] * u
            r = (8, 9, 5)[j]
            x = side * (5 + u * (17, 15, 10)[j] - r * cos(angle) * 0.8)
            y = (-22, -18, -11)[j] + r * sin(angle) + 1.9 * sin(t + side + 3 * u + j)
            x += side * (sin(t + j) * 2.3 * u)
            pts.append((round(x), round(y), max(1, round(4.5 - 3.5 * u))))
        tube(pts, dusk if front else aqua)
        if front:
            seg(dusk[4], *[(x, y - w + 2) for x, y, w in pts[:-4]])
            seg(dusk[2], *[(x, y + 1) for x, y, w in pts[:-4]])
        else:
            seg(aqua[3], *[(x, y - 1) for x, y, w in pts])
        for x, y, w in pts[5:-3:4]:
            seg(mint[2], (x, y + w - 1), (x + side, y + w - 1))
            dot(mint[4], x, y + w - 1)

    for side in [-1, 1]:
        tentacle(side, 0)
        tentacle(side, 1)
    pearl(dusk, 0, -25, 15, 17)
    for side in [-1, 1]:
        # Ribbed fins.
        x = side * 12
        y = -28 + round(cos(t))
        poly(INK, (x, -29), (x + side * 9, y - 5), (x + side * 8, -25), (x + side * 4, -21), (x, -18))
        poly(aqua[2], (x, -28), (x + side * 8, y - 3), (x + side * 7, -26), (x + side * 3, -22), (x, -20))
        seg(mint[3], (x, -28), (x + side * 8, y - 3))
        seg(aqua[0], (x + side, -24), (x + side * 6, -27))
        seg(mint[3], (x + side, -25), (x + side * 5, -27))
        for i in range(4):
            a = side * (3 + i * 3)
            b = -32 + abs(i - 2)
            dot(dusk[5], a, b)
            dot(dusk[4], a - 1, b + 1)
    # Coral crown around a floating cut stone.
    poly(
        INK,
        (-10, -33),
        (-13, -44),
        (-6, -40),
        (-6, -46),
        (0, -42),
        (6, -46),
        (6, -40),
        (13, -44),
        (10, -33),
        (0, -30),
    )
    poly(
        rose[2],
        (-9, -34),
        (-12, -42),
        (-5, -38),
        (-5, -44),
        (0, -40),
        (5, -44),
        (5, -38),
        (12, -42),
        (9, -34),
        (0, -31),
    )
    seg(rose[4], (-11, -41), (-6, -36), (0, -34), (6, -36), (11, -41), width=2)
    seg(rose[0], (-9, -35), (0, -32), (9, -35))
    poly(INK, (-5, -38), (0, -47), (5, -38), (0, -32))
    poly(mint[2], (-4, -38), (0, -45), (4, -38), (0, -34))
    poly(mint[4], (-4, -38), (0, -45), (0, -35))
    seg(LIGHT, (-2, -39), (0, -43))
    # Main facial disk and slanted inky eyes.
    oval(dusk[0], 1, -21, 12, 8)
    seg(INK, (-10, -25), (1, -21), (12, -25), width=3)
    eyes(1, -22, mint, 12, True, True)
    for side in [-1, 1]:
        seg(dusk[4], (1 + side * 2, -24), (1 + side * 7, -28), (1 + side * 11, -28))
        seg(dusk[2], (1 + side * 3, -18), (1 + side * 9, -20))
        dot(mint[4], 1 + side * 10, -22)
        for j in range(2):
            x = side * (3 + j * 4)
            tube(
                path((x, -16, 3), (x - side * 2, -12, 2), (x + side * round(2 * sin(t + j)), -7 + j, 1)),
                dusk,
            )
    poly(INK, (-2, -16), (1, -19), (4, -16), (1, -11))
    poly(rose[3], (-1, -16), (1, -18), (3, -16), (1, -13))
    dot(rose[5], 0, -16)
    for side in [-1, 1]:
        tentacle(side, 2)
        star(side * 15, -34 - round(sin(t + side) * 4), mint[4], f % 4 != 1)


def wyrm():
    global lift
    lift = round(cos(t)) - 2
    # Sweeping serpentine tail and plated neck.
    wave = round(sin(t) * 2)
    points = path((8, -7, 6), (14, -9, 5), (20, -10 + wave, 3), (24, -16 + wave, 2), (28, -20 + wave, 0))
    tube(points, aqua)
    for x, y, w in points[::5]:
        seg(mint[3], (x - 1, y - 2), (x + 1, y))
    points = path(
        (9, -7, 6), (-1, -6, 6), (-13, -9, 6), (-18, -16, 7), (-16, -23, 7), (-9, -28, 7), (-2, -28, 7)
    )
    for i in range(6):
        a = pi * (0.7 + i * 0.125)
        x = -9 + round(12 * cos(a))
        y = -17 + round(12 * sin(a))
        p = x + round(10 * cos(a))
        q = y + round(10 * sin(a))
        dx = round(4 * sin(a))
        dy = -round(4 * cos(a))
        poly(INK, (x - dx, y - dy), (p, q), (x + dx, y + dy))
        poly(mint[2], (x - dx // 2, y - dy // 2), (p + 1, q), (x + dx // 2, y + dy // 2))
        seg(mint[4], (x, y), (p + 1, q))
    tube(points, aqua)
    for x, y, w in points[4:-3:5]:
        seg(aqua[0], (x - 2, y + 1), (x, y - 3), (x + 2, y - 4), width=2)
        seg(aqua[4], (x - 2, y), (x, y - 4), (x + 2, y - 5))
        dot(mint[4], x + 1, y - 2)
    tube(path((-12, -23, 3), (-13, -15, 3), (-8, -11, 3), (0, -10, 2), (8, -10, 1)), mint)
    for x, y in [(-13, -20), (-13, -16), (-10, -13), (-6, -11), (-2, -10), (3, -10)]:
        seg(mint[0], (x + 1, y - 1), (x - 1, y + 1))
    lift += round(sin(t))
    # Swept golden ivory antlers.
    for x in [13, -1]:
        tube(path((x, -29, 3), (x - 4, -37, 2), (x - 10, -41, 2), (x - 13, -45, 0)), sun)
        tube(path((x - 6, -39, 2), (x - 6, -43, 1), (x - 5, -45, 0)), sun)
        tube(path((x - 9, -41, 1), (x - 14, -41, 1), (x - 18, -44, 0)), sun)
        seg(sun[5], (x - 10, -42), (x - 4, -38), (x - 2, -34))
    # Gills of spectral flame.
    for x in [2, 15]:
        s = -1 if x < 10 else 1
        poly(
            INK,
            (x, -33),
            (x + s * 12, -38 + wave),
            (x + s * 9, -31),
            (x + s * 13, -32),
            (x + s * 8, -25),
            (x + s * 11, -26),
            (x + s * 5, -20),
            (x, -23),
        )
        poly(
            tide[2],
            (x, -32),
            (x + s * 10, -36 + wave),
            (x + s * 7, -29),
            (x + s * 11, -31),
            (x + s * 6, -24),
            (x + s * 9, -25),
            (x + s * 4, -21),
            (x, -23),
        )
        seg(mint[4], (x, -32), (x + s * 10, -36 + wave))
        seg(mint[3], (x, -26), (x + s * 9, -30))
        seg(tide[4], (x, -23), (x + s * 7, -24))
    pearl(aqua, 8, -28, 12, 10)
    for x, y in [(1, -33), (6, -36), (10, -35), (14, -34)]:
        seg(mint[4], (x - 1, y), (x, y + 1), (x + 1, y))
    oval(INK, 9, -27, 11, 6)
    eyes(10, -28, sun, 10, True, True)
    seg(mint[3], (-1, -33), (3, -33), (8, -30), width=2)
    seg(mint[3], (12, -30), (16, -33), (19, -33), width=2)
    seg(LIGHT, (1, -33), (3, -33), (5, -32))
    # Muzzle with two whiskers flowing back along the neck.
    for side in [-1, 1]:
        x = 14 + side * 5
        x2 = 14 + side * 12
        x3 = 14 + side * 14
        line = path((x, -21, 2), (x2, -20 + wave, 1), (x3, -16 + wave, 1), (x3 - 2, -14 + wave, 1))
        tube(line, mint)
        seg(mint[4], *[(a, b) for a, b, w in line])
    pearl(aqua, 13, -20, 8, 6)
    seg(INK, (6, -20), (13, -18), (19, -19), width=2)
    seg(mint[4], (7, -18), (13, -16), (18, -17))
    for x in [11, 17]:
        seg(INK, (x, -22), (x + 1, -22))
        seg(LIGHT, (x - 1, -19), (x - 1, -17))


CAST = {
    "keeper": keeper,
    "porter": porter,
    "wisp": wisp,
    "crab": crab,
    "eel": eel,
    "shell": snail,
    "jelly": jelly,
    "split": split,
    "skate": skate,
    "brute": brute,
    "queen": queen,
    "wyrm": wyrm,
}


def generate(preview=None):
    global d, t, f, lift
    OUT.mkdir(parents=True, exist_ok=True)
    gallery = Image.new("RGB", (512, len(CAST) * 57), "#508278")
    bg = ImageDraw.Draw(gallery)
    for i, (name, paint) in enumerate(CAST.items()):
        sheet = Image.new("RGBA", (512, 64))
        poses = set()
        for f in range(8):
            tile = Image.new("RGBA", (64, 64))
            d = ImageDraw.Draw(tile)
            lift = 0
            t = f * pi / 4
            paint()
            x, y, a, b = tile.getbbox()
            if min(x, y) < 1 or a > 63 or b > 51:
                raise ValueError(f"{name} pose {f} exceeds the sprite margins or foot baseline")
            poses.add(tile.tobytes())
            sheet.paste(tile, (64 * f, 0))
        if len(poses) != 8:
            raise ValueError(f"{name} has duplicate frames")
        sheet.save(OUT / (name + ".png"), optimize=True)
        if i % 2 == 1:
            bg.rectangle((0, i * 57, 511, i * 57 + 56), fill="#a0b876")
        gallery.paste(sheet, (0, i * 57), sheet)
    if preview:
        gallery.resize((1536, len(CAST) * 171), Image.Resampling.NEAREST).save(preview)


if __name__ == "__main__":
    args = ArgumentParser(description=__doc__)
    args.add_argument("--preview", type=Path)
    generate(args.parse_args().preview)
