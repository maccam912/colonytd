# /// script
# requires-python = ">=3.10"
# dependencies = ["Pillow==13.0.0"]
# ///
"""Paint Lanternwake's 64-pixel dialogue portraits. Run with uv run tools/portraits.py."""

from argparse import ArgumentParser
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[1] / "assets" / "portraits"
INK = "#1c1b33"
WHITE = "#fffbe1"
brush: ImageDraw.ImageDraw


def ramp(s):
    return ["#" + t for t in s.split()]


coat = ramp("172b49 1c4963 216e79 278e89 53c5a5 98e2b6")
scarf = ramp("602337 a92d34 d64631 f16433 ff9657 ffcb6a")
wax = ramp("853132 bf4c23 e7741b f7a419 ffcd35 ffe967 fff9bc")
hair = ramp("3b354c 64566a 8d8490 b8b3ad ddd6c1 fff0ce fffce8")
rose = ramp("6d303b b6403b e95943 f98753 ffb671 ffd599")
skin = ramp("702f38 a44737 d36140 f78c52 ffb76b ffd598 ffe1af")
cocoa = ramp("502334 7e3334 a94736 cb6136 ea894d f8ab5d ffd38a")
umber = ramp("241c33 382036 55273a 7a3839 a94f39 d87441")


def poly(color, *coords, rim=None):
    brush.polygon(coords, fill=color, outline=rim)


def line(color, *coords, width=1):
    brush.line(coords, fill=color, width=width)


def oval(color, x, y, rx, ry, rim=None):
    brush.ellipse((x - rx, y - ry, x + rx, y + ry), fill=color, outline=rim)


def box(color, x1, y1, x2, y2):
    brush.rectangle((x1, y1, x2, y2), fill=color)


def dot(color, x, y):
    brush.point((x, y), color)


def portrait():
    global brush
    image = Image.new("RGBA", (64, 64))
    brush = ImageDraw.Draw(image)
    return image


def outlined(image):
    matte = image.getchannel("A").filter(ImageFilter.MaxFilter(3))
    rim = Image.new("RGBA", image.size, INK)
    rim.putalpha(matte)
    return Image.alpha_composite(rim, image)


def button(x, y):
    oval(INK, x, y, 3, 3)
    oval(wax[2], x, y, 2, 2)
    oval(wax[4], x, y - 1, 2, 1)
    box(wax[6], x - 1, y - 2, x, y - 1)
    dot(wax[0], x + 1, y + 1)


def jacket():
    # Sailcloth coat, two lapels and the windward shoulder.
    poly(
        coat[0],
        2,
        63,
        4,
        57,
        9,
        52,
        17,
        49,
        17,
        41,
        46,
        39,
        52,
        47,
        50,
        51,
        57,
        54,
        62,
        63,
    )
    poly(coat[1], 43, 47, 56, 54, 60, 60, 60, 63, 38, 63)
    poly(coat[2], 52, 53, 56, 55, 59, 60, 54, 57, 48, 57)
    line(coat[3], 51, 52, 56, 55, 57, 57)
    poly(coat[0], 43, 43, 53, 42, 52, 50, 48, 58, 43, 61, rim=INK)
    poly(coat[2], 45, 46, 51, 43, 49, 50, 45, 54)
    poly(coat[1], 3, 63, 5, 57, 10, 52, 18, 49, 35, 58, 33, 63)
    poly(coat[3], 4, 61, 5, 57, 10, 52, 17, 50, 23, 54, 18, 54, 10, 58, 9, 57)
    poly(coat[2], 6, 60, 9, 57, 18, 54, 20, 59, 12, 58, 9, 62)
    line(coat[4], 6, 56, 11, 52, 15, 51, 18, 51)
    line(coat[5], 9, 54, 11, 53, 13, 53)
    line(INK, 11, 63, 13, 59, 16, 57)
    line(coat[2], 13, 63, 15, 60, 17, 59)
    poly(coat[0], 11, 43, 24, 41, 39, 62, 21, 60, 17, 57, 19, 55, 14, 52, rim=INK)
    poly(coat[2], 12, 44, 20, 43, 30, 56, 20, 53, 16, 51)
    poly(coat[3], 13, 44, 19, 45, 27, 51, 18, 50, 15, 49)
    line(coat[4], 12, 44, 17, 44, 22, 46)
    poly(coat[1], 19, 57, 23, 55, 34, 60, 25, 59)
    line(coat[3], 19, 57, 23, 56, 26, 57)
    button(19, 61)
    button(53, 60)
    # A knotted kerchief beneath his beard.
    poly(
        scarf[0],
        20,
        45,
        47,
        46,
        49,
        51,
        45,
        58,
        41,
        61,
        44,
        63,
        28,
        63,
        32,
        59,
        25,
        54,
        rim=INK,
    )
    poly(scarf[2], 24, 48, 45, 51, 47, 54, 41, 60, 33, 59, 28, 56)
    poly(scarf[3], 24, 49, 36, 52, 34, 56, 28, 54)
    line(scarf[4], 25, 50, 28, 53, 31, 54)
    poly(scarf[1], 27, 63, 32, 58, 38, 56, 41, 63, rim=INK)
    poly(scarf[3], 30, 63, 34, 59, 37, 58, 36, 63)
    poly(scarf[4], 31, 63, 33, 60, 35, 59, 33, 63)
    poly(scarf[1], 32, 56, 38, 54, 43, 57, 41, 61, 36, 62, 32, 59, rim=INK)
    poly(scarf[3], 33, 57, 38, 55, 41, 57, 36, 60, 34, 59)
    line(scarf[5], 34, 57, 36, 56, 38, 56)


def souwester():
    # Waxed canvas rain hat and blue band, worn askew.
    poly(
        wax[0],
        10,
        22,
        13,
        13,
        18,
        7,
        25,
        4,
        35,
        3,
        43,
        5,
        48,
        10,
        51,
        19,
        47,
        22,
        15,
        26,
        rim=INK,
    )
    poly(wax[3], 12, 20, 14, 13, 19, 7, 26, 4, 35, 4, 42, 6, 47, 10, 49, 16)
    poly(wax[4], 14, 18, 15, 12, 20, 7, 26, 4, 35, 4, 37, 6, 33, 9, 32, 14, 24, 17)
    poly(wax[5], 16, 14, 19, 9, 24, 6, 29, 5, 25, 9, 23, 14)
    line(wax[6], 19, 10, 23, 7, 28, 6, width=2)
    line(wax[5], 28, 5, 36, 5, 39, 6)
    line(wax[2], 31, 13, 33, 8, 36, 6)
    line(wax[5], 33, 13, 34, 9, 37, 6)
    line(wax[2], 17, 14, 19, 14, 21, 13)
    poly(wax[2], 44, 9, 48, 12, 49, 17, 46, 14)
    poly(
        coat[0], 10, 21, 14, 17, 25, 14, 36, 12, 46, 12, 49, 14, 51, 19, 13, 25, rim=INK
    )
    poly(coat[2], 14, 18, 27, 14, 39, 13, 44, 13, 33, 15, 21, 19, 14, 22)
    line(coat[4], 16, 18, 25, 15, 29, 15)
    line(wax[3], 19, 20, 33, 16, 48, 15)
    line(wax[5], 21, 19, 26, 18, 31, 16)
    button(19, 19)
    # Rolled brim overhangs the back of the coat.
    poly(
        wax[0],
        4,
        29,
        10,
        23,
        19,
        20,
        34,
        16,
        46,
        15,
        54,
        16,
        58,
        19,
        58,
        21,
        50,
        25,
        11,
        34,
        5,
        33,
        rim=INK,
    )
    poly(
        wax[2],
        6,
        29,
        10,
        25,
        21,
        20,
        35,
        17,
        49,
        16,
        54,
        17,
        57,
        19,
        49,
        20,
        23,
        25,
        9,
        31,
        5,
        31,
    )
    poly(wax[4], 6, 29, 13, 23, 25, 20, 40, 16, 52, 16, 55, 17, 38, 19, 19, 24)
    line(wax[5], 7, 28, 15, 23, 26, 20, 39, 17, 50, 16)
    line(wax[6], 12, 25, 17, 23, 24, 21)
    line(wax[6], 28, 20, 38, 18, 43, 18)
    line(wax[1], 7, 31, 17, 26, 28, 23, 36, 22)
    line(wax[0], 21, 26, 29, 23, 42, 21, 51, 22, 56, 20)
    poly(INK, 12, 32, 20, 27, 30, 24, 43, 22, 52, 23, 48, 25, 22, 30)


def beard():
    # Blue-grey edge light along the far side.
    poly(
        hair[0],
        15,
        26,
        26,
        24,
        41,
        21,
        50,
        24,
        52,
        29,
        51,
        34,
        53,
        39,
        52,
        42,
        53,
        44,
        49,
        49,
        48,
        53,
        42,
        57,
        36,
        56,
        34,
        58,
        27,
        55,
        23,
        54,
        18,
        49,
        17,
        50,
        13,
        43,
        15,
        38,
        12,
        33,
        rim=INK,
    )
    poly(
        hair[2],
        17,
        34,
        49,
        26,
        50,
        35,
        52,
        39,
        50,
        42,
        51,
        44,
        47,
        48,
        47,
        52,
        41,
        56,
        36,
        55,
        34,
        57,
        27,
        54,
        23,
        53,
        18,
        47,
        17,
        48,
        14,
        43,
    )
    poly(
        hair[3],
        17,
        41,
        48,
        37,
        49,
        41,
        47,
        46,
        45,
        51,
        41,
        54,
        39,
        53,
        36,
        55,
        31,
        54,
        27,
        51,
        23,
        52,
        20,
        47,
        20,
        45,
    )
    poly(
        hair[4],
        18,
        41,
        28,
        38,
        45,
        40,
        47,
        45,
        43,
        50,
        39,
        52,
        39,
        51,
        33,
        53,
        28,
        49,
        27,
        50,
        20,
        44,
    )
    poly(hair[5], 21, 41, 29, 38, 40, 47, 37, 50, 33, 50, 30, 47, 30, 49, 25, 46)
    line(hair[5], 22, 47, 25, 49, 27, 49)
    line(hair[2], 23, 50, 24, 52, 27, 53)
    line(hair[4], 30, 52, 33, 54, 35, 54)
    line(hair[2], 43, 52, 46, 50, 46, 48)
    line(hair[1], 48, 46, 50, 43)
    line(hair[1], 17, 43, 18, 45, 20, 46)


def captain_eye(x, y, expression, right):
    if expression in ("blink", "happy"):
        curve = -2 if expression == "happy" else 1
        line(
            INK, x - 3, y + 1, x - 1, y + curve, x + 1, y + curve, x + 3, y + 1, width=2
        )
        if expression == "happy":
            line(skin[2], x - 3, y + 3, x, y + 2, x + 2, y + 2)
    else:
        oval(skin[2], x, y, 3, 3)
        oval(skin[6], x, y, 3, 2)
        oval(INK, x + 1, y, 2, 3)
        box(WHITE, x, y - 2, x + 1, y - 1)
        dot(coat[3], x + 2, y + 1)
        line(skin[3], x - 2, y + 3, x, y + 4, x + 2, y + 3)
    # Heavy expressive brows.
    dx = -1 if right else 1
    slope = -1 if expression == "worried" else 0
    y -= 6 if expression == "happy" else 5
    poly(
        hair[0],
        x - 6 * dx,
        y + 2 - slope,
        x - 4 * dx,
        y - 1 - slope,
        x + dx,
        y - 2 + slope,
        x + 4 * dx,
        y + slope,
        x + 3 * dx,
        y + 2 + slope,
        x,
        y + 1 + slope,
        x - 3 * dx,
        y + 1 - slope,
    )
    poly(
        hair[5],
        x - 5 * dx,
        y + 1 - slope,
        x - 3 * dx,
        y - 1 - slope,
        x + dx,
        y - 1 + slope,
        x + 3 * dx,
        y + slope,
        x,
        y + slope,
        x - 2 * dx,
        y - slope,
    )
    line(hair[6], x - 3 * dx, y - 1 - slope, x, y - 1 + slope)


def captain(expression):
    image = portrait()
    jacket()
    poly(wax[0], 6, 27, 24, 22, 17, 46, 7, 43, 4, 44, 7, 35, rim=INK)
    poly(wax[2], 8, 30, 15, 26, 12, 43, 8, 41, 6, 42)
    line(wax[4], 9, 32, 7, 40, 6, 41)
    beard()
    poly(skin[1], 19, 25, 44, 19, 49, 23, 51, 32, 49, 38, 40, 43, 27, 41, 20, 36)
    poly(skin[3], 20, 27, 42, 22, 47, 23, 50, 32, 48, 37, 40, 41, 27, 39, 21, 34)
    poly(
        skin[4], 22, 28, 26, 24, 44, 22, 46, 24, 47, 34, 43, 37, 39, 36, 33, 39, 25, 37
    )
    poly(skin[2], 20, 27, 24, 22, 46, 20, 48, 24, 36, 25, 24, 29)
    oval(rose[3], 27, 36, 5, 3)
    line(rose[4], 24, 35, 27, 34, 30, 35)
    line(rose[1], 24, 33, 26, 34)
    dot(rose[1], 27, 36)
    dot(rose[1], 30, 35)
    oval(rose[2], 47, 35, 3, 2)
    line(rose[4], 45, 34, 48, 34)
    # Ear and windswept locks behind the cheek.
    oval(skin[0], 17, 34, 5, 6, INK)
    oval(skin[3], 17, 34, 4, 5)
    poly(skin[1], 14, 34, 15, 32, 18, 32, 20, 35, 17, 34, 17, 37)
    line(skin[5], 13, 34, 14, 31, 17, 30, 19, 31)
    line(skin[4], 15, 37, 16, 38, 18, 38)
    poly(
        hair[2],
        12,
        30,
        14,
        25,
        24,
        23,
        23,
        31,
        21,
        36,
        19,
        33,
        19,
        30,
        16,
        29,
        rim=hair[0],
    )
    poly(hair[5], 15, 28, 23, 25, 22, 31, 20, 33, 20, 29, 18, 28)
    poly(
        hair[4], 15, 40, 20, 37, 22, 33, 24, 38, 29, 40, 31, 44, 20, 44, 21, 42, 17, 43
    )
    poly(hair[6], 17, 40, 21, 37, 22, 36, 23, 40, 27, 41, 23, 42, 21, 41)
    souwester()
    poly(skin[1], 22, 31, 24, 27, 33, 24, 43, 23, 48, 24, 49, 27, 40, 26, 33, 28)
    poly(skin[3], 25, 30, 31, 27, 41, 25, 47, 26, 48, 28, 39, 29, 34, 30)
    captain_eye(31, 32, expression, False)
    captain_eye(45, 31, expression, True)
    if expression == "worried":
        line(hair[6], 31, 26, 33, 25, 34, 25)
        line(hair[6], 42, 24, 44, 25)
    else:
        poly(hair[5], 26, 27, 30, 25, 33, 25, 34, 26, 31, 26, 28, 27)
        line(hair[6], 28, 26, 32, 25)
        line(hair[6], 43, 24, 45, 24, 48, 26)
    # Mouth and moustache.
    if expression == "worried":
        line(hair[0], 35, 46, 38, 44, 42, 44, 44, 46, width=2)
    else:
        oval(INK, 39, 44, 6, 4 if expression == "happy" else 2)
        if expression == "happy":
            oval(scarf[1], 39, 46, 4, 1)
            line(rose[3], 37, 46, 39, 45, 41, 46)
        else:
            line(scarf[2], 38, 45, 40, 45)
    poly(
        hair[1],
        40,
        37,
        45,
        37,
        50,
        41,
        52,
        41,
        51,
        44,
        48,
        45,
        44,
        44,
        39,
        41,
        34,
        45,
        28,
        46,
        24,
        44,
        23,
        41,
        27,
        42,
        33,
        38,
    )
    poly(
        hair[4],
        39,
        38,
        44,
        37,
        49,
        41,
        51,
        42,
        50,
        43,
        46,
        43,
        40,
        40,
        36,
        42,
        31,
        45,
        27,
        44,
        24,
        42,
        29,
        42,
        34,
        38,
    )
    poly(hair[6], 24, 41, 28, 41, 33, 38, 39, 38, 34, 41, 31, 43, 28, 43)
    line(hair[5], 44, 38, 47, 40, 49, 42)
    line(hair[6], 45, 38, 48, 40)
    if expression != "worried":
        line(hair[5], 31, 43, 28, 44, 26, 43)
        line(hair[5], 45, 41, 48, 43, 50, 42)
    # Sweep the whiskers away from a smile.
    if expression in ("captain", "blink", "happy"):
        line(hair[4], 36, 42, 39, 41)
        line(INK, 35, 43, 37, 44, 41, 44, 44, 42)
        line(hair[4], 35, 45, 38, 47, 42, 46)
        dot(hair[4], 43, 45)
    # A round, wind-chapped nose.
    oval(rose[0], 39, 37, 5, 4)
    oval(rose[2], 39, 36, 5, 3)
    oval(rose[3], 38, 35, 4, 2)
    line(rose[4], 35, 35, 37, 33, 40, 33, 42, 35)
    line(skin[6], 36, 35, 37, 34, 38, 34)
    dot(rose[1], 42, 38)
    return outlined(image)


def curl(x, y, r, bright=1):
    """An illuminated crest on a broad curl."""
    oval(umber[1], x, y, r, r, INK)
    oval(umber[2], x, y - 1, r - 1, r - 1)
    if bright:
        poly(
            umber[3],
            x - r + 1,
            y,
            x - r + 2,
            y - 3,
            x - 1,
            y - r + 1,
            x + 2,
            y - r + 1,
            x + 4,
            y - 1,
            x + 1,
            y - 2,
            x - 1,
            y - 1,
        )
        line(umber[4], x - r + 2, y - 2, x - 2, y - r + 2, x + 1, y - r + 2)
        if bright == 2:
            line(umber[5], x - r + 2, y - 2, x - 2, y - r + 2)
    line(
        umber[1],
        x + r - 2,
        y - 1,
        x + r - 2,
        y + 2,
        x + 1,
        y + r - 2,
        x - 2,
        y + r - 2,
        x - 3,
        y + 1,
        x - 1,
        y,
        x + 1,
        y + 1,
    )


def kerchief():
    # Two scarf ends blowing behind her ear.
    poly(scarf[1], 16, 23, 11, 19, 5, 20, 2, 22, 6, 23, 2, 28, 10, 27, 15, 29, rim=INK)
    poly(scarf[3], 13, 24, 9, 20, 5, 21, 7, 23, 5, 26, 10, 24)
    line(scarf[5], 6, 21, 9, 21, 11, 22)
    poly(scarf[2], 15, 24, 8, 30, 8, 39, 11, 36, 12, 40, 15, 31, 18, 30, rim=INK)
    line(scarf[4], 12, 28, 10, 32, 10, 35)
    # Silk headband and edge piping.
    poly(
        scarf[1],
        14,
        25,
        17,
        17,
        22,
        10,
        30,
        6,
        39,
        5,
        46,
        8,
        51,
        13,
        52,
        19,
        49,
        21,
        44,
        16,
        35,
        16,
        25,
        19,
        20,
        26,
        rim=INK,
    )
    poly(
        scarf[3],
        15,
        22,
        19,
        15,
        24,
        10,
        32,
        6,
        40,
        6,
        44,
        8,
        41,
        11,
        31,
        11,
        25,
        15,
        19,
        22,
    )
    poly(
        scarf[2],
        17,
        24,
        23,
        16,
        30,
        12,
        38,
        11,
        44,
        9,
        49,
        12,
        50,
        16,
        47,
        15,
        39,
        14,
        29,
        16,
        24,
        20,
        20,
        25,
    )
    line(scarf[4], 17, 18, 24, 11, 30, 8, 37, 6, width=2)
    line(scarf[5], 18, 19, 22, 15, 28, 11)
    line(scarf[4], 20, 23, 24, 17, 30, 14, 35, 13)
    line(scarf[1], 25, 13, 33, 10, 40, 10)
    for x, y in [(20, 18), (27, 12), (35, 9), (43, 10), (48, 14)]:
        line(wax[5], x, y - 1, x, y + 1)
        line(wax[5], x - 1, y, x + 1, y)
        dot(WHITE, x, y)
    oval(scarf[2], 15, 25, 4, 4, INK)
    poly(scarf[3], 12, 25, 14, 22, 17, 22, 14, 26)
    line(scarf[4], 13, 24, 15, 22, 17, 23)


def navigator_eye(x, y, side):
    # Eyes turn toward the chart.
    oval(cocoa[2], x, y, 4, 4)
    oval(skin[6], x, y, 4, 3)
    box(INK, x - 1, y - 3, x + 3, y + 2)
    box(umber[2], x, y, x + 2, y + 2)
    box(INK, x, y - 2, x + 2, y)
    box(WHITE, x, y - 2, x + 1, y - 1)
    dot(wax[3], x + 1, y + 2)
    line(
        INK,
        x + 4 * side,
        y,
        x + 3 * side,
        y - 2,
        x + 2 * side,
        y - 3,
        x - 2 * side,
        y - 3,
        x - 4 * side,
        y - 1,
        width=2,
    )
    line(INK, x + 5 * side, y - 3, x + 4 * side, y - 1, x + 3 * side, y - 1)
    box(WHITE, x, y - 2, x + 1, y - 1)
    dot(WHITE, x + 2, y + 1)
    dot(wax[2], x, y + 1)
    line(umber[2], x - 2, y + 3, x + 2, y + 3)
    line(cocoa[6], x - 2, y + 4, x + 1, y + 4)
    line(
        umber[1],
        x - 4 * side,
        y - 6,
        x,
        y - 8,
        x + 3 * side,
        y - 8,
        x + 5 * side,
        y - 6,
        width=2,
    )


def navigator():
    image = portrait()
    # Hair knotted at the nape, with shorter temple curls.
    oval(umber[1], 29, 29, 23, 25, INK)
    for x, y, r in [
        (12, 42, 7),
        (18, 49, 7),
        (9, 33, 6),
        (10, 25, 5),
        (13, 19, 6),
        (18, 13, 7),
        (24, 10, 5),
        (32, 8, 6),
        (41, 9, 5),
        (47, 13, 5),
        (50, 18, 5),
        (52, 24, 5),
        (51, 35, 5),
        (47, 42, 6),
    ]:
        curl(x, y, r, 2 if x < 30 else 1)
    # Silhouette and a high, ivory lined collar.
    poly(coat[0], 1, 63, 4, 57, 11, 53, 17, 50, 19, 44, 45, 43, 52, 51, 57, 54, 60, 63)
    poly(coat[1], 3, 63, 5, 57, 12, 53, 22, 51, 38, 54, 53, 52, 57, 56, 59, 63)
    poly(coat[3], 3, 63, 5, 57, 15, 53, 22, 54, 13, 58, 7, 59, 5, 63)
    line(coat[5], 5, 58, 11, 54, 19, 52, width=2)
    line(coat[0], 10, 63, 12, 59, 17, 57)
    poly(coat[2], 14, 62, 17, 58, 23, 56, 30, 62)
    poly(coat[2], 51, 54, 56, 54, 58, 59, 54, 57, 50, 58)
    line(coat[3], 54, 54, 56, 55, 57, 57)
    poly(hair[2], 46, 44, 52, 43, 50, 52, 55, 52, 43, 63, 37, 63, rim=INK)
    poly(hair[5], 47, 45, 51, 44, 48, 53, 52, 53, 44, 59)
    poly(cocoa[0], 27, 39, 45, 42, 42, 50, 46, 56, 39, 63, 28, 56, rim=INK)
    poly(cocoa[2], 27, 45, 33, 49, 42, 50, 42, 54, 38, 60, 26, 55)
    poly(cocoa[4], 28, 49, 39, 54, 43, 53, 39, 59, 33, 57)
    poly(hair[2], 16, 46, 25, 45, 38, 63, 26, 63, 18, 57, 24, 57, rim=INK)
    poly(hair[4], 18, 47, 24, 46, 32, 57, 27, 56, 21, 52)
    line(WHITE, 19, 47, 24, 47, 27, 51, width=2)
    poly(hair[5], 22, 58, 28, 58, 34, 62, 29, 62)
    poly(coat[0], 31, 57, 38, 60, 43, 57, 42, 63, 35, 63)
    button(20, 60)
    button(51, 61)
    # Neck cord with small brass compass.
    line(umber[1], 28, 48, 33, 55, 39, 60, 43, 54)
    button(39, 60)
    dot(coat[1], 39, 60)
    # Cheek, jaw and earlobe on the sunlit side.
    poly(
        cocoa[1],
        19,
        25,
        27,
        16,
        40,
        13,
        48,
        18,
        51,
        27,
        51,
        37,
        49,
        41,
        44,
        47,
        40,
        50,
        35,
        50,
        27,
        46,
        22,
        40,
        18,
        35,
        rim=INK,
    )
    poly(
        cocoa[3],
        21,
        27,
        30,
        16,
        45,
        16,
        49,
        21,
        50,
        35,
        48,
        41,
        43,
        47,
        39,
        49,
        34,
        48,
        26,
        43,
        22,
        37,
    )
    poly(
        cocoa[4],
        22,
        27,
        30,
        21,
        40,
        18,
        47,
        23,
        48,
        32,
        48,
        38,
        43,
        44,
        41,
        47,
        36,
        47,
        33,
        44,
        27,
        42,
        24,
        38,
    )
    poly(cocoa[5], 25, 26, 32, 22, 38, 21, 43, 24, 37, 31, 35, 37, 31, 39, 26, 37)
    line(cocoa[5], 36, 46, 39, 46, 40, 45)
    oval(cocoa[2], 19, 35, 5, 6, INK)
    oval(cocoa[4], 19, 35, 4, 5)
    line(cocoa[5], 15, 34, 17, 31, 20, 31)
    poly(cocoa[2], 16, 35, 18, 33, 21, 34, 21, 37, 19, 36, 18, 38)
    # Brass hoop
    oval(INK, 20, 43, 4, 5)
    oval(wax[3], 20, 43, 3, 4)
    oval(umber[1], 20, 43, 2, 3)
    line(wax[6], 17, 43, 18, 40, 19, 39)
    line(wax[1], 20, 47, 22, 46)
    # Forelocks.
    poly(
        umber[1],
        16,
        25,
        28,
        13,
        45,
        13,
        49,
        20,
        48,
        22,
        43,
        19,
        42,
        16,
        35,
        19,
        31,
        19,
        27,
        23,
        24,
        23,
        24,
        29,
        22,
        34,
        20,
        30,
        17,
        29,
    )
    kerchief()
    curl(21, 26, 5)
    curl(25, 21, 5, 2)
    curl(32, 18, 4)
    curl(39, 16, 4)
    curl(49, 20, 4)
    line(umber[2], 29, 21, 27, 23, 24, 25)
    line(umber[1], 41, 18, 43, 20, 46, 21, 47, 24)
    # Color in the cheeks, eyes, freckles and smile.
    oval(rose[2], 29, 37, 5, 2)
    oval(rose[2], 47, 36, 3, 2)
    navigator_eye(31, 30, -1)
    navigator_eye(45, 29, 1)
    for x, y in [(26, 36), (29, 37), (32, 36), (34, 37), (45, 36), (47, 35), (49, 36)]:
        dot(cocoa[1], x, y)
    line(cocoa[5], 27, 35, 29, 35)
    line(cocoa[2], 40, 32, 42, 36, 40, 37, 38, 37)
    line(cocoa[6], 38, 33, 38, 35, 39, 35)
    dot(cocoa[2], 37, 36)
    line(cocoa[2], 36, 43, 39, 44, 42, 43)
    poly(cocoa[0], 33, 39, 36, 40, 41, 40, 45, 38, 42, 42, 38, 43, 35, 42)
    line(WHITE, 35, 40, 37, 41, 41, 41, 43, 40)
    line(rose[2], 38, 43, 41, 43)
    line(cocoa[1], 33, 39, 35, 40)
    line(cocoa[1], 42, 40, 44, 39)
    return outlined(image)


def main():
    args = ArgumentParser(description=__doc__)
    args.add_argument("--preview", type=Path)
    options = args.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    portraits = {
        name: captain(name) for name in ("captain", "blink", "worried", "happy")
    }
    portraits["navigator"] = navigator()
    for name, tile in portraits.items():
        tile.save(OUT / f"{name}.png")
    if options.preview:
        page = Image.new("RGB", (64 * len(portraits), 144), "#f6d990")
        ImageDraw.Draw(page).rectangle((0, 72, page.width, 144), "#142942")
        for i, tile in enumerate(portraits.values()):
            page.paste(tile, (64 * i, 5), tile)
            page.paste(tile, (64 * i, 76), tile)
        page.resize((page.width * 5, page.height * 5), Image.Resampling.NEAREST).save(
            options.preview
        )


if __name__ == "__main__":
    main()
