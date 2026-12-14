# /// script
# requires-python = ">=3.10"
# dependencies = ["Pillow==13.0.0"]
# ///
"""Paint the chart margins. Run with uv run tools/cartography.py [--preview proof.png]."""

from argparse import ArgumentParser
from math import cos, sin, tau
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets" / "cartography"
# Printer's ink, hand-applied washes and unbleached sailcloth.
INK, SEA, TEAL, MINT = "#26363a", "#355863", "#558785", "#acbda1"
BROWN, COPPER, OCHRE, GOLD = "#58382b", "#9f5241", "#c28140", "#efba5e"
RUST, RED, CORAL = "#8a342a", "#c74631", "#ed8050"
WASH, LINEN, FOAM = "#c5a571", "#ffe3aa", "#fff8db"


class Block:
    """The geometry below is given in individual print dots."""

    def __init__(self, w, h):
        self.art = Image.new("RGBA", (w, h))
        self.draw = ImageDraw.Draw(self.art)

    def stroke(self, color, *xy):
        self.draw.line(xy, fill=color)

    def flat(self, color, *xy):
        self.draw.polygon(xy, fill=color)

    def shape(self, color, *xy, edge=INK):
        self.draw.polygon(xy, fill=color, outline=edge)

    def dot(self, color, *xy):
        self.draw.point(xy, fill=color)

    def disc(self, x, y, radius, color=None, edge=None):
        self.draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=color, outline=edge)

    def breaker(self, x, y, color=SEA):
        # A hook of unfurled foam and a single line of trough hatching.
        self.flat(
            TEAL,
            (x, y),
            (x + 4, y - 1),
            (x + 6, y - 3),
            (x + 10, y - 3),
            (x + 8, y - 2),
            (x + 9, y - 1),
            (x + 14, y),
        )
        self.stroke(color, (x - 1, y), (x + 3, y), (x + 6, y - 3), (x + 9, y - 3))
        self.stroke(FOAM, (x + 5, y), (x + 7, y - 2), (x + 9, y - 2), (x + 11, y - 1))
        self.stroke(color, (x + 8, y - 1), (x + 10, y), (x + 15, y))
        self.stroke(TEAL, (x + 3, y + 2), (x + 10, y + 2))
        self.dot(MINT, (x + 1, y + 2), (x + 12, y + 2))

    def wake(self, x, y, width):
        self.stroke(SEA, (x, y), (x + width, y))
        for n in range(0, width - 10, 14):
            self.breaker(x + n, y)
        self.stroke(TEAL, (x + 7, y + 4), (x + width // 2 - 3, y + 4))
        self.stroke(SEA, (x + width // 2, y + 4), (x + width - 8, y + 4))
        self.stroke(MINT, (x + width // 2 - 6, y + 6), (x + width // 2 + 9, y + 6))


def compass():
    b = Block(96, 96)
    x = y = 47

    def point(theta, rad):
        return x + round(rad * sin(theta)), y - round(rad * cos(theta))

    # Dual concentric scales, cardinal and intercardinal divisions.
    b.disc(x, y, 33, edge=COPPER)
    b.disc(x, y, 31, LINEN, INK)
    b.disc(x, y, 29, GOLD)
    for i in range(64):
        theta = tau * i / 64
        b.stroke(INK if i % 4 == 0 else OCHRE, point(theta, 27), point(theta, 30 if i % 2 == 0 else 29))
    b.disc(x, y, 26, LINEN, INK)
    b.disc(x, y, 24, edge=OCHRE)
    for i in range(8):
        theta = tau * i / 8
        for j in range(3, 6):
            alpha = theta + j * tau / 64
            b.stroke(WASH, point(alpha, 12), point(alpha, 22))
        a = theta + tau / 16
        b.disc(*point(a, 20), 1, COPPER)
        b.flat(BROWN, point(a, 36), point(a - 0.048, 33), point(a, 31), point(a + 0.048, 33))
        b.dot(GOLD, point(a, 33))
    for i in (1, 3, 5, 7, 0, 2, 4, 6):
        theta = tau * i / 8
        tip = point(theta, 29 if i % 2 else 37)
        l = point(theta - tau / 8, 9 if i % 2 else 10)
        r = point(theta + tau / 8, 9 if i % 2 else 10)
        root = (x, y)
        b.shape(GOLD if i % 2 else FOAM, l, tip, r, root)
        b.flat([INK, COPPER][i % 2] if i else RUST, root, tip, r)
        b.flat(
            [SEA, RED][i % 2] if i else RED,
            point(theta, 7),
            point(theta, 23 if i % 2 else 30),
            point(theta + tau / 12, 10),
        )
        b.stroke(INK, root, tip, r, root)
        b.stroke(OCHRE, point(theta - 0.22, 8), point(theta - 0.08, 14))
    b.disc(x, y, 7, GOLD, INK)
    b.disc(x, y, 5, COPPER, BROWN)
    b.disc(x, y, 4, OCHRE)
    b.disc(x - 1, y - 1, 3, GOLD)
    b.stroke(FOAM, (x - 3, y - 1), (x - 1, y - 3), (x + 1, y - 3))
    b.dot(FOAM, (x - 1, y - 1))
    # Tiny slab-serif compass bearings. Seven rows, seven bits per row.
    for cx, cy, color, rows in [
        (47, 5, RUST, (0b1110111, 0b0100010, 0b0110010, 0b0101010, 0b0100110, 0b0100010, 0b1110010)),
        (90, 47, INK, (0b1111110, 0b0100010, 0b0100100, 0b0111100, 0b0100100, 0b0100010, 0b1111110)),
        (47, 90, INK, (0b0011110, 0b0100010, 0b0100000, 0b0011100, 0b0000010, 0b0100010, 0b0111100)),
        (5, 47, INK, (0b1100011, 0b1000001, 0b1001001, 0b1001001, 0b1010101, 0b0110110, 0b0100010)),
    ]:
        for j, row in enumerate(rows):
            for i in range(7):
                if row & (64 >> i):
                    b.dot(color, (cx + i - 3, cy + j - 3))
    return b.art


def ship():
    b = Block(72, 56)
    # Pennants are blowing astern.
    for x, y, length in ((24, 3, 18), (44, 10, 10)):
        b.shape(
            RED,
            (x, y),
            (x - 4, y - 1),
            (x - length + 4, y + 2),
            (x - length, y + 2),
            (x - length + 4, y + 4),
            (x - 5, y + 2),
            (x, y + 3),
            edge=RUST,
        )
        b.stroke(CORAL, (x - 5, y), (x - 10, y + 2))
        b.stroke(BROWN, (x, y - 1), (x, 42))
        b.stroke(OCHRE, (x + 1, y), (x + 1, 41))
        b.dot(GOLD, (x, y - 1))
    # Shrouds and the tops of the masts.
    b.stroke(BROWN, (6, 35), (24, 7), (44, 14), (64, 37))
    b.stroke(BROWN, (24, 9), (35, 40), (45, 15), (60, 37))
    for x, y in ((24, 9), (44, 15)):
        b.shape(OCHRE, (x - 4, y - 1), (x + 4, y - 1), (x + 2, y + 1), (x - 2, y + 1))
    b.shape(LINEN, (6, 34), (16, 22), (14, 33))
    b.shape(FOAM, (50, 20), (54, 30), (53, 35), (63, 35))
    b.stroke(WASH, (54, 31), (59, 34))

    # Four billowing square sails with sewn panels and crosshatching.
    def sail(l, r, y, base):
        b.stroke(BROWN, (l - 2, y), (r + 2, y))
        b.stroke(BROWN, (l, y), (l - 1, base - 2))
        b.shape(
            FOAM,
            (l, y),
            (r, y),
            (r + 2, y + 3),
            (r + 3, base - 3),
            (r + 3, base),
            (r - 2, base - 2),
            (l + 7, base - 1),
            (l, base + 1),
            (l + 2, base - 4),
            (l + 2, y + 3),
        )
        b.flat(
            LINEN, (l + 1, y + 1), (r - 1, y + 1), (r - 5, y + 2), (l + 4, y + 2), (l + 3, base - 2), (l + 1, base)
        )
        b.stroke(WASH, (l + 4, y + 2), (l + 5, y + 4), (l + 4, base - 2))
        b.stroke(LINEN, (r - 3, y + 2), (r - 2, y + 4), (r - 2, base - 3))
        b.stroke(WASH, (r + 1, y + 4), (r + 2, base - 3))
        for i in range(l + 4, r - 2, 3):
            b.stroke(WASH, (i, base - 3), (i - 1, base - 2))

    sail(36, 48, 17, 24)
    sail(35, 49, 26, 37)
    sail(16, 29, 11, 20)
    sail(13, 30, 22, 36)
    # Embroidered compass on the mainsail echoes the rose on the chart.
    b.flat(RED, (24, 24), (25, 27), (29, 28), (25, 29), (24, 33), (23, 29), (20, 28), (23, 27))
    b.stroke(RUST, (22, 27), (26, 30))
    b.stroke(RUST, (22, 30), (26, 27))
    b.dot(GOLD, (24, 28))
    # High angular stern, tiny gallery windows and a gold sheer line.
    b.stroke(INK, (52, 40), (68, 33))
    b.stroke(OCHRE, (55, 40), (67, 34))
    b.shape(
        COPPER,
        (5, 33),
        (16, 33),
        (20, 36),
        (22, 38),
        (44, 39),
        (51, 36),
        (62, 36),
        (57, 43),
        (50, 47),
        (21, 48),
        (13, 44),
        (9, 39),
    )
    b.stroke(GOLD, (8, 35), (16, 35), (19, 38))
    b.stroke(SEA, (6, 31), (13, 20), (23, 8))
    b.stroke(BROWN, (7, 31), (8, 35))
    b.stroke(OCHRE, (11, 31), (14, 28))
    b.stroke(WASH, (9, 31), (14, 26))
    b.stroke(INK, (10, 38), (21, 40), (47, 41), (58, 38))
    b.stroke(GOLD, (12, 39), (21, 41), (47, 42), (58, 39))
    b.stroke(BROWN, (17, 43), (25, 45), (49, 45), (56, 42))
    b.stroke(OCHRE, (20, 44), (35, 46), (47, 46))
    for x in (11, 14, 17):
        b.stroke(INK, (x, 36), (x, 37))
    for x in range(20, 50, 5):
        b.stroke(INK, (x, 42 if x < 33 else 43), (x + 1, 43))
    b.wake(6, 48, 58)
    return b.art


def whale():
    b = Block(64, 40)
    # Water made of a pair of little engraved jets and scattered spray.
    for flip in (-1, 1):

        def jet(c, *pts, flip=flip):
            b.stroke(c, *[(41 + flip * dx, dy) for dx, dy in pts])

        jet(SEA, (0, 13), (1, 8), (4, 4), (7, 4), (9, 6))
        jet(TEAL, (1, 14), (3, 9), (5, 7), (7, 7))
        jet(TEAL, (2, 5), (5, 2), (7, 2))
        b.dot(TEAL, (41 + flip * 10, 4), (41 + flip * 8, 9), (41 + flip * 5, 10))
    # Broad trailing fluke, plump belly and smiling face.
    b.shape(
        TEAL,
        (3, 14),
        (10, 15),
        (13, 18),
        (15, 13),
        (22, 9),
        (20, 16),
        (15, 20),
        (17, 24),
        (23, 22),
        (28, 17),
        (36, 14),
        (46, 14),
        (53, 16),
        (57, 19),
        (59, 23),
        (59, 27),
        (56, 31),
        (47, 34),
        (30, 33),
        (19, 30),
        (14, 27),
        (11, 21),
        (6, 19),
    )
    b.flat(SEA, (5, 16), (12, 18), (13, 22), (8, 19))
    b.stroke(SEA, (14, 19), (20, 12))
    b.flat(SEA, (12, 21), (17, 26), (25, 23), (34, 24), (42, 27), (49, 30), (45, 32), (23, 32), (16, 28))
    b.stroke(MINT, (21, 24), (30, 18), (36, 16), (47, 16), (53, 18))
    b.stroke(FOAM, (30, 17), (37, 15), (44, 15))
    b.shape(LINEN, (39, 27), (45, 28), (53, 28), (59, 25), (58, 29), (55, 31), (46, 34), (39, 32))
    for x in range(42, 57, 3):
        y = 29 if x < 54 else 28
        b.stroke(OCHRE, (x, y), (x - 1, 32 if x < 53 else 30))
    b.disc(42, 23, 2, INK)
    b.dot(FOAM, (41, 22))
    b.stroke(SEA, (39, 20), (42, 19), (44, 20))
    for x, y in ((22, 25), (24, 24), (26, 23), (28, 22), (30, 22), (32, 21)):
        b.stroke(SEA, (x, y), (x + 1, y + 2))
    b.stroke(SEA, (18, 14), (16, 17))
    b.stroke(MINT, (47, 17), (51, 18))
    b.dot(MINT, (35, 19), (37, 18), (47, 20))
    b.stroke(INK, (39, 26), (39, 28))
    b.stroke(MINT, (49, 24), (52, 23), (55, 21))
    b.shape(TEAL, (36, 24), (33, 29), (26, 32), (25, 30), (30, 25))
    b.stroke(MINT, (29, 29), (33, 26))
    b.wake(4, 33, 55)
    return b.art


def wyrm():
    b = Block(84, 48)
    # Serrated back, curling tail and a second arch break the surface.
    b.shape(
        TEAL,
        (60, 39),
        (68, 30),
        (72, 25),
        (73, 19),
        (67, 18),
        (64, 11),
        (71, 13),
        (75, 17),
        (76, 12),
        (81, 8),
        (80, 18),
        (77, 20),
        (76, 28),
        (73, 34),
        (72, 40),
    )
    b.stroke(SEA, (66, 13), (75, 20), (79, 12))
    b.stroke(MINT, (67, 35), (74, 27), (75, 21))
    b.shape(
        RED,
        (37, 31),
        (37, 24),
        (41, 26),
        (43, 20),
        (46, 23),
        (51, 17),
        (53, 22),
        (59, 19),
        (58, 24),
        (65, 24),
        (63, 30),
        (68, 32),
        (63, 35),
    )
    b.shape(
        TEAL,
        (29, 39),
        (37, 28),
        (46, 23),
        (52, 22),
        (58, 24),
        (63, 29),
        (68, 40),
        (58, 40),
        (55, 33),
        (51, 31),
        (47, 31),
        (43, 34),
        (41, 40),
    )
    b.stroke(MINT, (34, 35), (39, 29), (46, 25), (52, 24), (57, 26), (61, 30))
    b.stroke(SEA, (41, 33), (46, 30), (51, 29), (56, 31), (59, 36))
    for x, y in ((36, 33), (40, 29), (45, 27), (50, 26), (55, 27), (59, 30), (61, 34), (70, 33)):
        b.stroke(SEA, (x, y), (x + 1, y + 2), (x + 3, y + 1))
    # The crest and swept horns point aft, above the gilded throat.
    b.shape(
        RED,
        (15, 15),
        (16, 6),
        (20, 9),
        (24, 3),
        (25, 9),
        (33, 5),
        (30, 12),
        (38, 10),
        (32, 16),
        (37, 19),
        (30, 19),
        (35, 24),
        (29, 24),
        (33, 29),
        (28, 29),
        (29, 35),
        (22, 33),
    )
    b.stroke(CORAL, (22, 11), (25, 10), (29, 9))
    b.shape(GOLD, (15, 12), (14, 8), (10, 6), (7, 2), (7, 8), (13, 14))
    b.shape(
        TEAL,
        (9, 16),
        (13, 11),
        (19, 10),
        (25, 13),
        (29, 18),
        (29, 24),
        (26, 32),
        (31, 39),
        (13, 39),
        (16, 34),
        (21, 26),
        (21, 21),
        (17, 20),
        (11, 24),
        (4, 23),
        (2, 19),
        (4, 16),
    )
    b.flat(SEA, (24, 17), (28, 20), (27, 27), (25, 32), (28, 37), (21, 37), (24, 29))
    b.shape(GOLD, (19, 11), (24, 6), (30, 3), (25, 9), (22, 12))
    b.shape(RED, (21, 14), (28, 13), (25, 17), (29, 18), (23, 21))
    b.stroke(GOLD, (23, 16), (26, 14))
    b.shape(LINEN, (18, 20), (23, 21), (24, 26), (19, 35), (19, 39), (12, 39), (18, 29), (20, 24))
    for x, y in ((21, 23), (21, 26), (19, 29), (17, 32), (15, 35)):
        b.stroke(OCHRE, (x, y), (x + 2, y + 1))
    b.stroke(MINT, (4, 17), (10, 17), (14, 13), (17, 13))
    b.stroke(OCHRE, (9, 6), (13, 10))
    b.stroke(SEA, (25, 23), (27, 20))
    b.stroke(TEAL, (26, 22), (25, 25))
    b.stroke(MINT, (27, 23), (26, 25))
    b.stroke(SEA, (13, 19), (17, 18))
    b.stroke(INK, (6, 19), (7, 19))
    b.stroke(INK, (4, 21), (10, 21), (16, 19))
    b.stroke(GOLD, (4, 22), (10, 22), (14, 21))
    b.disc(15, 16, 2, INK)
    b.dot(GOLD, (14, 15), (15, 15), (14, 16))
    b.stroke(INK, (11, 13), (14, 14), (18, 12))
    b.dot(FOAM, (14, 15))
    b.dot(MINT, (10, 18), (19, 15), (18, 17))
    b.stroke(CORAL, (23, 18), (26, 19))
    b.stroke(OCHRE, (11, 23), (8, 27), (4, 27), (3, 26))
    b.stroke(COPPER, (14, 22), (12, 26), (10, 29))
    b.wake(6, 40, 71)
    return b.art


def waves():
    b = Block(58, 28)
    for x, y in ((3, 20), (16, 19), (29, 22), (41, 19)):
        b.breaker(x, y)
    b.stroke(TEAL, (19, 24), (27, 24))
    b.stroke(SEA, (9, 25), (19, 25))
    b.stroke(MINT, (32, 26), (46, 26))
    b.flat(INK, (5, 6), (11, 6), (14, 8), (18, 4), (23, 4), (18, 6), (14, 11), (11, 8))
    b.stroke(SEA, (25, 10), (29, 10), (32, 12), (35, 9), (38, 9))
    b.stroke(INK, (39, 3), (42, 3), (44, 5), (47, 2), (52, 2), (48, 3), (44, 6))
    return b.art


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--preview", type=Path)
    opt = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    proof = Image.new("RGBA", (270, 124), "#f0d59e")
    for fn, x, y in ((compass, 4, 7), (ship, 110, 1), (whale, 194, 6), (wyrm, 100, 72), (waves, 200, 69)):
        image = fn()
        image.save(OUT / (fn.__name__ + ".png"))
        proof.alpha_composite(image, (x, y))
    if opt.preview:
        contact = Image.new("RGB", (1080, 726), "#f0d59e")
        contact.paste(proof.resize((1080, 496), Image.Resampling.NEAREST))
        contact.paste(proof, (76, 531))
        contact.paste(proof.resize((460, 211), Image.Resampling.NEAREST), (516, 499))
        contact.save(opt.preview)
