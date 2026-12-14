# /// script
# requires-python = ">=3.10"
# dependencies = ["Pillow==13.0.0"]
# ///
"""Letter the title at native sprite resolution. Run with uv run tools/wordmark.py."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/interface/wordmark.png"
SIZE = (310, 96)

# Hand-cut letters. Top of the x-height is 0, baseline is 25.
# The L's crook carries the keeper's lantern.
# fmt: off
TYPE = {
    'L': [
        [(0,-11),(2,-13),(17,-13),(20,-14),(23,-16),(26,-16),
         (28,-14),(28,-11),(26,-9),(24,-9),(23,-11),(18,-9),(15,-9),
         (14,-8),(14,21),(19,22),(29,25),(30,29),(29,31),
         (19,28),(14,27),(9,27),(5,28),(1,29),(0,28),(0,25),(3,24),
         (4,22),(4,-6),(3,-8),(0,-9)],
    ],
    'a': [
        [(13,2),(16,0),(21,0),(21,19),(23,21),(23,23),(19,25),
         (16,25),(14,23),(13,22),(10,24),(7,25),(4,24),(2,22),
         (0,18),(0,9),(2,5),(6,1),(9,0),(11,0)],
        [(13,6),(11,4),(9,5),(8,8),(8,17),(9,20),(11,20),(13,18)],
    ],
    'n': [
        [(-1,3),(6,0),(8,0),(8,4),(13,1),(16,0),(18,0),(21,2),(22,5),
         (22,19),(23,21),(24,22),(24,24),(13,24),(13,22),(14,20),
         (14,7),(13,6),(11,6),(9,8),(9,20),(10,22),(10,24),(-1,24),
         (-1,22),(1,20),(1,7),(-1,5)],
    ],
    't': [
        [(-1,0),(3,0),(3,-6),(9,-10),(11,-10),(11,0),(17,0),
         (16,5),(11,5),(11,17),(12,19),(13,20),(16,18),
         (16,21),(14,24),(11,25),(7,25),(4,23),(3,20),(3,5),(-1,5)],
    ],
    'e': [
        [(8,16),(10,19),(14,20),(18,18),(20,16),(22,18),(19,22),
         (15,25),(8,25),(4,23),(1,20),(0,16),(0,9),(2,5),(6,1),(9,0),
         (14,0),(18,2),(21,6),(21,10),(20,11)],
        [(7,12),(14,9),(13,5),(11,4),(9,4),(7,7)],
    ],
    'r': [
        [(-1,3),(6,0),(8,0),(8,5),(12,1),(14,0),(17,0),(19,2),(19,6),
         (17,8),(14,8),(12,7),(9,10),(9,19),(10,20),(13,21),(13,24),
         (-1,24),(-1,22),(1,20),(1,7),(-1,5)],
    ],
    'w': [
        [(-1,1),(11,1),(11,3),(10,5),(13,14),(16,1),(21,1),
         (25,14),(28,6),(27,5),(26,4),(26,1),(34,1),(34,3),(32,5),
         (26,24),(20,25),(17,12),(14,24),(8,25),(2,6),(-1,3)],
    ],
    'k': [
        [(-1,-7),(7,-10),(9,-10),(9,11),(15,5),(15,4),(13,3),
         (13,1),(24,1),(24,3),(20,5),(15,10),(22,21),(24,22),(24,24),
         (15,24),(10,15),(9,16),(9,20),(10,22),(10,24),(-1,24),
         (-1,22),(1,20),(1,-3),(-1,-5)],
    ],
}
# fmt: on

OUTLINE = "#07122B"
ink = "#281B34"
amber = "#FA9A26"
gold = "#FFCF47"
cream = "#FFF9CD"


def shifted(mask, dx, dy):
    out = Image.new("L", SIZE)
    out.paste(mask, (dx, dy))
    return out


def ink_edge(img, mask, color, width):
    img.paste(color, mask=mask.filter(ImageFilter.MaxFilter(width * 2 + 1)))


def letter_mask(k, x, y):
    img = Image.new("L", SIZE)
    d = ImageDraw.Draw(img)
    for j, poly in enumerate(TYPE[k]):
        d.polygon([(i + x, h + y) for i, h in poly], 255 if j == 0 else 0)
    return img


def letters(img):
    poses = [
        ("L", 7, 32),
        ("a", 39, 31),
        ("n", 66, 29),
        ("t", 94, 28),
        ("e", 113, 27),
        ("r", 138, 27),
        ("n", 160, 27),
        ("w", 187, 28),
        ("a", 224, 29),
        ("k", 251, 30),
        ("e", 278, 32),
    ]
    letters = [(letter_mask(k, x, y), y) for k, x, y in poses]
    mask = Image.new("L", SIZE)
    for m, y in letters:
        mask.paste(255, mask=m)
    ink_edge(img, shifted(mask, 1, 5), OUTLINE, 3)
    ink_edge(img, mask, OUTLINE, 3)
    for m, top in letters:
        ink_edge(img, shifted(m, 0, 4), ink, 1)
        # Two facets on the copper shadow at the foot of each stroke.
        for step, c in [(5, "#7B3027"), (4, "#A93F1D"), (3, "#C4531B"), (2, "#83301C"), (1, "#5D2020")]:
            img.paste(c, mask=shifted(m, 0, step))
        row = top + 24
        bounds = m.getbbox()
        for x in range(bounds[0], bounds[2]):
            if not m.getpixel((x, row)) or m.getpixel((x, row + 1)):
                continue
            if not m.getpixel((x - 1, row)):
                d = ImageDraw.Draw(img)
                d.line((x, row + 3, x, row + 5), fill="#933D22")
                if m.getpixel((x + 4, row)) and not m.getpixel((x + 4, row + 1)):
                    d.line((x + 1, row + 3, x + 4, row + 3), fill="#EF7924")
                    d.line((x + 1, row + 4, x + 2, row + 4), fill="#D15C1E")
        for y in range(bounds[1], bounds[3]):
            for x in range(bounds[0], bounds[2]):
                if not m.getpixel((x, y)):
                    continue
                t = y - top + (x - bounds[0]) // 6 - 1
                c = "#FFFAD7" if t < 10 else "#FFECAE" if t < 15 else "#FFD372" if t < 21 else "#FFB53A"
                if not m.getpixel((x, y + 1)):
                    c = "#D6692D"
                elif not m.getpixel((x + 1, y)):
                    c = "#EF9530"
                elif not m.getpixel((x, y - 1)) or not m.getpixel((x - 1, y)):
                    c = "#FFFFF4"
                elif not m.getpixel((x - 1, y - 2)):
                    c = "#FFFAC3"
                elif not m.getpixel((x + 1, y + 2)):
                    c = "#F7A633" if t > 8 else "#FFCF77"
                elif not m.getpixel((x - 2, y - 3)):
                    c = "#FFDB7A" if t > 12 else "#FFE89F"
                img.putpixel((x, y), tuple(bytes.fromhex(c[1:])) + (255,))


def lantern(img):
    x, y = 32, 40
    d = ImageDraw.Draw(img)
    # The lantern is backed by a deep outline to keep its handle distinct.
    for r, color in [(10, "#2A1C2E"), (8, "#532A27"), (6, "#8A4029")]:
        for dx in range(-r, r + 1):
            for dy in range(-r, r + 1):
                pos = (x + dx - 1, y + 2 + dy)
                if dx * dx + dy * dy <= r * r and img.getpixel(pos)[:3] in [
                    (7, 18, 43),
                    (42, 28, 46),
                    (83, 42, 39),
                ]:
                    d.point(pos, color)
    # Link, handle, then a domed cap.
    d.line((x, 22, x, 30), fill="#BC5828", width=2)
    d.line((x, 22, x, 30), fill="#FFA64A")
    d.ellipse((x - 2, y - 12, x + 2, y - 8), outline=gold)
    d.rectangle((x - 2, y - 9, x + 2, y - 7), fill="#9A4631")
    d.rectangle((x - 1, y - 9, x, y - 7), fill="#F5B13E")
    d.polygon([(x - 6, y - 4), (x - 3, y - 7), (x + 2, y - 7), (x + 5, y - 4)], fill=amber)
    d.rectangle((x - 6, y - 4, x + 5, y - 3), fill="#85331D")
    d.line((x - 4, y - 6, x - 2, y - 6), fill=cream)
    # Light within the lantern.
    d.rectangle((x - 5, y - 2, x + 4, y + 7), fill="#D0481D")
    d.rectangle((x - 4, y - 2, x + 3, y + 7), fill="#FF7C13")
    d.rectangle((x - 3, y - 1, x + 2, y + 6), fill=gold)
    d.rectangle((x - 2, y, x + 1, y + 5), fill="#FFFEEC")
    d.rectangle((x - 3, y + 2, x + 2, y + 4), fill="#FFFEEC")
    d.line((x - 6, y + 7, x + 5, y + 7), fill=amber)
    d.line((x - 5, y + 8, x + 4, y + 8), fill="#BB5724")
    d.line((x - 4, y + 9, x + 3, y + 9), fill="#783334")
    d.line((x - 1, y + 10, x, y + 10), fill="#FFA132")


def wake(img):
    # Thin foam riding three bands of tide.
    p = Image.new("RGBA", SIZE)
    d = ImageDraw.Draw(p)
    # fmt: off
    d.polygon([(56,72),(84,71),(148,66),(208,68),(182,71),(87,78)],
              fill='#2DAFAB')
    d.polygon([(16,65),(29,64),(41,66),(61,71),(87,74),(130,72),(170,67),
               (185,66),(210,67),(235,71),(250,73),(267,73),(279,70),
               (289,66),(292,66),(285,73),(274,78),(255,81),(230,79),
               (205,76),(180,75),(154,77),(120,81),(98,83),(74,83),
               (56,80),(39,74),(25,67)],fill='#15638C')
    d.polygon([(16,65),(29,64),(41,66),(61,71),(87,74),(130,72),(170,67),
               (185,66),(210,67),(235,71),(250,73),(267,73),(279,70),
               (289,66),(292,66),(279,74),(266,77),(250,78),(203,73),
               (181,72),(158,73),(124,77),(95,81),(76,80),(58,77),(36,69)],
               fill='#1DAFAA')
    d.polygon([(16,65),(29,64),(41,66),(61,71),(87,74),(130,72),(170,67),
               (185,66),(210,67),(235,71),(250,73),(267,73),(279,70),
               (289,66),(292,66),(278,72),(265,75),(246,75),(204,70),
               (182,69),(157,71),(122,75),(96,78),(76,77),(55,72),(25,65)],fill='#8AF3D4')
    d.polygon([(39,66),(60,69),(82,70),(105,69),(140,65),(166,64),(186,65),
               (155,66),(131,69),(99,74),(73,74),(52,70)],fill='#259DAB')
    d.line([(43,66),(62,69),(87,70),(135,65),(155,64)],fill='#CFFFF2')
    d.line([(111,83),(144,78),(170,76),(199,76),(219,78)],fill='#36ABA8',width=2)
    d.polygon([(42,79),(68,85),(100,86),(87,88),(63,86)],fill='#21A7AA')
    d.polygon([(203,66),(224,66),(243,70),(267,71),(250,73),(226,69)],fill='#2493A9')
    # Foam tips.
    d.polygon([(42,66),(63,69),(81,70),(87,70),(79,72),(61,71)],fill='#CFFFF2')
    d.polygon([(126,72),(156,67),(186,65),(209,67),(174,67),(151,70)],fill='#D1FFE7')
    d.polygon([(140,75),(158,71),(186,70),(194,71),(170,71)],fill='#117BA4')
    d.polygon([(215,68),(231,70),(268,73),(248,75)],fill='#BFFFF1')
    d.polygon([(58,77),(76,80),(92,81),(71,81)],fill='#17869A')
    d.line([(110,78),(126,76),(138,76)],fill='#79ECD8')
    d.line([(242,77),(259,78),(277,76)],fill='#17879B')
    d.line([(47,72),(63,76)],fill='#0C718A')
    # fmt: on
    for x, y in [(67, 74), (118, 70), (183, 68), (158, 68), (92, 74), (266, 74), (201, 68)]:
        d.line((x, y, x + 3, y), fill="#E7FFED")
        d.point((x + 5, y - 1), fill="#C0FFF1")
    mask = p.getchannel("A")
    ink_edge(img, mask, OUTLINE, 2)
    img.alpha_composite(p)


def star(d, x, y, r, c):
    d.line((x - r, y, x + r, y), fill=c)
    d.line((x, y - r - 1, x, y + r + 1), fill=c)
    if r >= 3:
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=c)
    if r >= 6:
        d.polygon(
            [
                (x - 4, y),
                (x - 1, y - 2),
                (x, y - 4),
                (x + 2, y - 1),
                (x + 4, y),
                (x + 1, y + 2),
                (x, y + 4),
                (x - 1, y + 2),
            ],
            fill=c,
        )
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill="#FFFFEC")
    d.point((x, y), fill="#FFFEEC")


def details(img):
    d = ImageDraw.Draw(img)
    for x, y, r in [
        (53, 14, 4),
        (66, 21, 1),
        (126, 13, 2),
        (192, 12, 6),
        (210, 17, 2),
        (238, 18, 1),
        (303, 25, 3),
        (14, 75, 3),
        (268, 83, 2),
    ]:
        star(d, x, y, r, gold)
    for x, y, r in [(13, 20, 5), (107, 28, 3), (171, 26, 2), (258, 22, 4), (288, 33, 2)]:
        star(d, x, y, r, "#FFFEE1")
    for x, y in [
        (32, 78),
        (50, 84),
        (100, 85),
        (121, 84),
        (134, 81),
        (215, 80),
        (235, 83),
        (278, 79),
        (296, 67),
    ]:
        d.line((x, y, x + 2, y), fill="#74E9D0")
        d.point((x + 5, y - 1), fill="#45B8C1")


def draw():
    img = Image.new("RGBA", SIZE)
    wake(img)
    letters(img)
    lantern(img)
    details(img)
    OUT.parent.mkdir(exist_ok=True)
    img.save(OUT)


if __name__ == "__main__":
    draw()
