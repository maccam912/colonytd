# /// script
# requires-python = ">=3.10"
# dependencies = ["fonttools==4.69.1"]
# ///
"""Wharf, original pixel lettering for Lanternwake. Requires fonttools."""

from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

# One hex byte per row. Most glyphs have 6 columns, with two-pixel uprights.
# Each glyph is trimmed to its ink width. Lowercase sits two rows down.
patterns = {
    "A": "1e3333333f333333",
    "B": "3e33333e3333333e",
    "C": "1e3330303030331e",
    "D": "3c3633333333363c",
    "E": "3f30303e3030303f",
    "F": "3f30303e30303030",
    "G": "1e3330303733331f",
    "H": "3333333f33333333",
    "I": "0f0606060606060f",
    "J": "0f0303030333331e",
    "K": "3333363c3c363333",
    "L": "303030303030303f",
    "M": "63777f6b63636363",
    "N": "333b3f3f37333333",
    "O": "1e3333333333331e",
    "P": "3e3333333e303030",
    "Q": "1e3333333333371e03",
    "R": "3e3333333e363333",
    "S": "1f30301e0303033e",
    "T": "3f0c0c0c0c0c0c0c",
    "U": "333333333333331e",
    "V": "33333333331e1e0c",
    "W": "636363636b7f7763",
    "X": "33331e0c0c1e3333",
    "Y": "3333331e0c0c0c0c",
    "Z": "3f03060c1830303f",
    "a": "00001e031f33331f",
    "b": "30303e333333333e",
    "c": "00001f303030301f",
    "d": "03031f333333331f",
    "e": "00001e333f30301f",
    "f": "070c0c1e0c0c0c0c",
    "g": "00001f333333331f031e",
    "h": "30303e3333333333",
    "i": "0300030303030303",
    "j": "0300030303030303030e",
    "k": "303033363c3c3633",
    "l": "0606060606060603",
    "m": "00007edbdbdbdbdb",
    "n": "00003e3333333333",
    "o": "00001e333333331e",
    "p": "00003e333333333e3030",
    "q": "00001f333333331f0303",
    "r": "00001b1e18181818",
    "s": "00001f301e03033e",
    "t": "0c0c1f0c0c0c0c07",
    "u": "000033333333331f",
    "v": "00003333331e1e0c",
    "w": "00006363636b7f36",
    "x": "0000331e0c0c1e33",
    "y": "000033333333331f031e",
    "z": "00003f060c18303f",
    "0": "1e3333333333331e",
    "1": "0c1c0c0c0c0c0c3f",
    "2": "1e3303030e1c303f",
    "3": "3e03031e0303033e",
    "4": "060e1e36363f0606",
    "5": "3f30303e0303033e",
    "6": "1e30303e3333331e",
    "7": "3f0306060c0c1818",
    "8": "1e33331e3333331e",
    "9": "1e3333331f03031e",
    ".": "0000000000000303",
    ",": "000000000000060603",
    "?": "1e3303060c000c0c",
    "!": "0303030303000303",
    "+": "00000c0c3f0c0c00",
    "-": "000000001f",
    "×": "0000331e0c1e33",
    "%": "316b360c186cd686",
    "'": "030303",
    "/": "0303060c0c183030",
    ":": "00030300000303",
    "•": "0000060f0f06",
    "›": "000406030604",
    "‹": "0002060c0602",
    "→": "000004067f0604",
    "(": "0306060606060603",
    ")": "0603030303030306",
    "&": "1c36361c3b36361b",
    "#": "12123f12123f1212",
    "…": "000000000000dbdb",
    "°": "06090906",
    "=": "00001f001f",
    " ": "",
}
for alt, ref in {
    "’": "'",
    "‘": "'",
    "−": "-",
    "–": "-",
    "·": "•",
    "—": "-",
    "<": "‹",
    ">": "›",
}.items():
    patterns[alt] = patterns[ref]

builder = FontBuilder(1200, isTTF=True)
glyphs, metrics, cmap = {}, {}, {}
for ch, rows in {None: "3f3333333333333f", **patterns}.items():
    name = ".notdef" if not ch else f"uni{ord(ch):04X}"
    if ch:
        cmap[ord(ch)] = name
    pen = TTGlyphPen(None)
    bits = bytes.fromhex(rows)
    width = max((r.bit_length() for r in bits), default=2)
    for y, b in enumerate(bits):
        row = f"{b:0{width}b}0"
        start = 0
        for x, pixel in enumerate(row):
            if pixel == "1" and (x == 0 or row[x - 1] == "0"):
                start = x
            if pixel == "0" and x and row[x - 1] == "1":
                lo, hi = (7 - y) * 100, (8 - y) * 100
                pen.moveTo((start * 100, lo))
                pen.lineTo((start * 100, hi))
                pen.lineTo((x * 100, hi))
                pen.lineTo((x * 100, lo))
                pen.closePath()
    metrics[name] = ((4 if ch == " " else width + 1) * 100, 0)
    glyphs[name] = pen.glyph()
builder.setupGlyphOrder(list(glyphs))
builder.setupCharacterMap(cmap)
builder.setupGlyf(glyphs)
builder.setupHorizontalMetrics(metrics)
builder.setupHorizontalHeader(ascent=900, descent=-300)
builder.setupNameTable(
    {
        "familyName": "Wharf",
        "styleName": "Regular",
        "fullName": "Wharf Regular",
        "psName": "Wharf-Regular",
    }
)
builder.setupOS2(
    sTypoAscender=900, sTypoDescender=-300, usWinAscent=900, usWinDescent=300
)
builder.setupPost()
builder.font.recalcTimestamp = False
builder.font["head"].created = builder.font["head"].modified = 3790000000
builder.save(Path(__file__).resolve().parents[1] / "assets/fonts/Wharf.ttf")
