"""Lanternwake | building sprites and launcher icon. Run with Python and Pillow from any directory.

Each sprite is 64 by 96 native pixels. (32,72) is the centre of its cell.
Pass a path ending in .png to also make an enlarged proof sheet there.
"""

from pathlib import Path
import random
import sys
from PIL import Image, ImageDraw

DEST = Path(__file__).resolve().parents[1] / "assets" / "buildings"
INK = "#20253e"
LIGHT = "#fff9d6"


def ramp(values):
    return [INK] + ["#" + c for c in values.split()]


W = ramp("472c3c 744145 a25943 d98752 ffb86d ffdb92")
S = ramp("343452 484961 62657a 8a8f96 b9b7ad e1d7b9")
C = ramp("554055 805158 b97558 deab78 ffdb9c fff2c6")
R = ramp("612f49 a63440 d94635 f76b32 ff9946 ffd06b")
B = ramp("2f3257 41427b 406497 428cbe 53bcd1 9de4de")
T = ramp("233852 23526a 23757a 279f8d 54c194 a0e09e")
G = ramp("26354a 295155 377658 699943 a8c943 d6ed65")
Y = ramp("732e33 b3552b eb8e2d ffb831 ffdd56 fff396")
V = ramp("3b284e 70365c a43960 d95369 ff7467 ffa373")
A = ramp("462558 67348a 8548c8 ab69f0 e4a2ff fce7ff")
I = ramp("233566 294da8 2b89df 43d8fa 9ffaff efffff")
K = ramp("272642 303759 365370 497491 70a2ac a6cdca")


def rect(x, y, w, h, color, edge=None):
    canvas.rectangle((x, y, x + w - 1, y + h - 1), color, edge)


def dot(x, y, color):
    canvas.point((x, y), color)


def line(color, *coords, width=1):
    canvas.line(coords, fill=color, width=width)


def poly(color, *coords, edge=INK):
    canvas.polygon(coords, fill=color, outline=edge)


def oval(x, y, w, h, color, edge=INK):
    canvas.ellipse((x, y, x + w - 1, y + h - 1), color, edge)


def rng(*args):
    return rand.randint(*args)


def post(x, y, h, mat=W, w=4):
    rect(x, y, w, h, mat[2], INK)
    rect(x + 1, y + 1, 1, h - 2, mat[4])
    rect(x + 1, y + 1, w - 2, 1, mat[5])
    rect(x, y + h - 4, w, 2, mat[1])
    dot(x + 1, y + h - 4, mat[5])


def beam(x, y, w, mat=W):
    rect(x, y, w, 4, mat[2], INK)
    rect(x + 1, y + 1, w - 3, 1, mat[4])
    rect(x + 2, y + 1, w // 4, 1, mat[5])
    for i in range(3, w - 1, 7):
        dot(x + i, y + 2, mat[1])


def brick(x, y, w, h, mat=S, pitch=7):
    rect(x, y, w, h, mat[1], INK)
    for j in range(y + 1, y + h - 2, 4):
        for i in range(x + 1 - 3 * ((j - y) // 4 % 2), x + w - 2, pitch):
            left, right = max(x + 1, i), min(i + pitch - 1, x + w - 1)
            n = (4 if i < x + w // 3 else 3 if i < x + w * 3 // 4 else 2) + rng(-1, 0)
            if right <= left:
                continue
            rect(left, j, right - left, min(y + h - 1 - j, 3), mat[n])
            rect(left, j, right - left, 1, mat[n + 1])
            if rng(0, 1):
                dot(left, j, mat[n + 2])


def siding(x, y, w, h, mat=C):
    rect(x, y, w, h, mat[3], INK)
    for j in range(y + 1, y + h - 2, 3):
        rect(x + 1, j, w - 2, 2, mat[5])
        rect(x + w - 6, j, 5, 2, mat[4])
        rect(x + 2, j, rng(2, w // 2), 1, mat[6])
    rect(x + 1, y + 1, w - 2, 2, mat[2])


def pot(x, y, mat=G):
    rect(x - 3, y - 5, 7, 6, R[2], INK)
    rect(x - 2, y - 4, 2, 3, R[4])
    oval(x - 4, y - 9, 6, 6, mat[3])
    oval(x, y - 8, 5, 5, mat[2])
    rect(x - 3, y - 7, 2, 2, mat[4])
    dot(x - 2, y - 7, mat[6])
    rect(x + 1, y - 6, 2, 1, mat[4])
    dot(x + 3, y - 9, V[5])


def crate(x, y):
    rect(x, y - 8, 10, 9, W[3], INK)
    line(W[1], x + 1, y - 6, x + 8, y - 1, width=2)
    line(W[5], x + 1, y - 7, x + 8, y - 1)
    line(W[2], x + 1, y - 2, x + 8, y - 7, width=2)
    line(W[4], x + 1, y - 1, x + 8, y - 7)
    rect(x + 1, y - 7, 8, 1, W[5])
    rect(x + 1, y - 6, 1, 6, W[4])


def barrel(x, y):
    oval(x, y - 11, 10, 12, W[2])
    rect(x + 1, y - 9, 7, 8, W[3])
    for dx in (2, 5):
        rect(x + dx, y - 8, 1, 7, W[4])
    for dy in (-7, -3):
        rect(x, y + dy, 10, 2, K[1])
        rect(x + 1, y + dy, 6, 1, K[4])
        dot(x + 2, y + dy, S[6])
    oval(x, y - 12, 10, 5, W[5])
    oval(x + 2, y - 11, 6, 3, W[2], None)


def vines(x, y):
    for dx, dy in [(0, 0), (-2, 4), (2, 3), (-1, 8), (5, 1)]:
        oval(x + dx, y + dy, 5, 5, G[2], G[1])
        rect(x + dx + 1, y + dy + 1, 2, 2, G[4])
        dot(x + dx + 1, y + dy + 1, G[5])
    dot(x + 1, y + 6, Y[4])
    dot(x + 4, y + 2, Y[6])


def flag(x, y, col=R, size=10):
    post(x - 1, y - 13, 14, w=3)
    poly(
        col[3],
        x + 1,
        y - 12,
        x + 5,
        y - 13,
        x + size,
        y - 11,
        x + size + 2,
        y - 12,
        x + size - 1,
        y - 8,
        x + size,
        y - 6,
        x + 5,
        y - 7,
        x + 1,
        y - 5,
    )
    line(col[5], x + 2, y - 11, x + 5, y - 12, x + size - 1, y - 10)
    rect(x + 2, y - 10, 2, 2, Y[6])
    oval(x - 2, y - 16, 5, 5, Y[4])
    dot(x - 1, y - 15, LIGHT)


def chimney(x, y, h=14):
    brick(x, y - h, 7, h, C, 4)
    beam(x - 1, y - h - 1, 9, R)
    rect(x + 1, y - h - 2, 4, 2, INK)


def win(x, y):
    rect(x, y, 7, 9, W[1], INK)
    rect(x + 1, y + 1, 5, 5, Y[3])
    rect(x + 1, y + 2, 4, 4, Y[5])
    rect(x + 1, y + 3, 2, 3, LIGHT)
    rect(x + 3, y + 1, 1, 6, W[2])
    rect(x + 1, y + 3, 5, 1, W[2])
    rect(x - 1, y + 7, 9, 2, W[2])
    rect(x, y + 7, 6, 1, W[5])


def door(x, y, mat=W):
    rect(x - 5, y - 13, 11, 14, mat[1], INK)
    rect(x - 4, y - 14, 9, 2, mat[3], INK)
    for i in (-3, -1, 1):
        rect(x + i, y - 11, 2, 11, mat[3])
        rect(x + i, y - 9, 1, 8, mat[4])
    rect(x - 3, y - 12, 6, 4, Y[4], mat[1])
    rect(x - 2, y - 11, 2, 2, Y[6])
    dot(x + 2, y - 5, Y[5])
    beam(x - 6, y, 13, S)


def roof(x, y, w, h, mat=R):
    # y is the eave. Staggered tiles with bright, slightly scalloped lips.
    top = y - h
    a = w // 6
    poly(mat[1], x + a, top, x + w - a - 1, top, x + w - 1, y - 2, x + w - 1, y + 2, x, y + 2, x, y - 2)
    for j in range(h - 1):
        inv = h - 1 - j
        inset = 1 + (a * inv) // h
        for i in range(inset, w - inset):
            u = i + ((j // 4) % 2) * 3
            n = 4 if i < w // 2 else 3 if i < w * 4 // 5 else 2
            n += (u // 6 * 7 + j // 4 * 5) % 3 == 1
            if j % 4 == 0:
                n -= 2
            if u % 6 == 0:
                n -= 1
            if j % 4 == 3 and u % 6 in (1, 2, 3):
                n += 1
            dot(x + i, top + 1 + j, mat[max(1, min(n, 6))])
    beam(x + a - 2, top - 2, w - 2 * a + 4, mat)
    rect(x + 1, y, w - 2, 1, mat[2])
    rect(x + 1, y, w // 3, 1, mat[5])
    line(mat[6], x + a, top + 2, x + 1, y - 1)
    line(mat[4], x + w - a - 1, top + 2, x + w - 2, y - 1)


def gable(x, y, rad=9, mat=R):
    top = y - rad
    poly(C[4], x - rad + 1, y + 1, x, top, x + rad - 1, y + 1, x + rad - 1, y + 4, x - rad + 1, y + 4)
    rect(x - 4, top + 6, 9, rad - 2, C[5])
    for dx in (-1, 1):
        line(INK, x, top - 2, x + dx * (rad + 2), y, width=4)
        line(mat[3 if dx > 0 else 5], x, top - 2, x + dx * (rad + 2), y, width=2)
        rect(x + dx * (rad + 1) - 1, y - 1, 3, 3, mat[2], INK)
    oval(x - 3, y - 4, 7, 7, W[2])
    oval(x - 2, y - 3, 5, 5, Y[5], W[1])
    dot(x - 1, y - 2, LIGHT)
    rect(x - 6, y + 4, 13, 1, W[3])


def cottage(t):
    w = 28 + 4 * t
    x = 32 - w // 2
    eave = 68 - 3 * t
    brick(x - 1, 78, w + 2, 8)
    siding(x, eave - 1, w, 18 + 3 * t)
    for i in (x, 32 + w // 2 - 4):
        post(i, eave, 82 - eave)
    if t > 1:
        for i in (x + 9, x + w - 13):
            post(i, eave + 1, 81 - eave)
    for i in (x + 4, x + w - 11):
        win(i, 70)
    door(32, 82, T)
    chimney(x + w - 12, eave - 10, 11 + t)
    roof(x - 3, eave, w + 6, 12 + 2 * t)
    if t >= 2:
        gable(32, eave, 7 + t)
        pot(x + 2, 86)
    if t == 3:
        flag(22, eave - 18, T)
        pot(50, 86)
        roof(23, 70, 19, 5, T)
        vines(12, 60)
        vines(46, 59)
    if t == 1:
        oval(27, 54, 9, 8, W[1])
        oval(29, 55, 5, 6, Y[5])
        rect(31, 56, 1, 4, W[2])


def logs(x, y, rows):
    for j in range(rows):
        for i in range(rows - j):
            a, b = x + 6 * i + 3 * j, y - j * 5
            rect(a - 1, b - 6, 10, 7, W[2], INK)
            rect(a, b - 5, 7, 2, W[4])
            oval(a + 4, b - 6, 7, 7, W[5])
            dot(a + 7, b - 3, W[2])


def wood(t):
    x, y = 10, 67 - t * 3
    rect(10, 77, 41, 8, W[1], INK)
    siding(x + 2, y, 24, 84 - y, W)
    for j in range(y + 3, 81, 4):
        rect(x + 1, j, 4, 4, W[4], W[1])
        rect(x + 22, j, 4, 4, W[4], W[1])
    door(24, 82)
    if t > 1:
        chimney(14, y - 9, 20)
        post(45, y + 1, 82 - y)
        roof(27, y + 7, 26, 11, W)
    roof(9, y, 30, 13 + 2 * t, G)
    gable(24, y, 10, W)
    if t >= 2:
        vines(11, y + 1)
    if t == 3:
        flag(29, y - 18, R, 8)
        logs(9, 86, 2)
    logs(29 if t < 3 else 26, 86, 3 if t < 3 else 4)
    if t == 1:
        logs(9, 86, 1)


def catch(x, y):
    poly(
        B[4],
        x - 2,
        y,
        x + 2,
        y + 1,
        x,
        y + 3,
        x + 2,
        y + 6,
        x,
        y + 10,
        x - 2,
        y + 8,
        x - 2,
        y + 5,
        x - 1,
        y + 3,
    )
    rect(x - 1, y + 5, 1, 4, C[6])
    dot(x, y + 7, INK)


def fish(t):
    y = 64 - 3 * t
    beam(9, 81, 46)
    beam(9, 84, 44)
    siding(11, y, 22, 82 - y, T)
    door(24, 82)
    win(13, 68)
    post(10, 76, 12)
    post(49, 76, 12)
    for x in (32, 47):
        post(x, y - 1, 83 - y)
    if t > 1:
        beam(31, y + 3, 22)
        catch(42, y + 6)
        catch(48, y + 5)
        chimney(15, y - 10, 12)
    beam(30, 67, 23)
    for i in range(3):
        catch(35 + i * 6, 70)
    if t == 3:
        roof(27, y - 1, 27, 10, B)
        flag(44, y - 11, R, 7)
    roof(8, y, 29, 14, B)
    # A striped buoy.
    oval(17, y - 7, 12, 12, R[3])
    rect(21, y - 6, 4, 10, C[6])
    rect(18, y - 3, 10, 4, C[6])
    oval(20, y - 4, 6, 6, T[1])
    if t > 1:
        oval(10, 76, 9, 10, B[4])
        oval(13, 78, 6, 7, B[2])
        line(C[6], 11, 79, 16, 82, 16, 84)
        line(C[6], 13, 77, 17, 80)
        barrel(43, 87)
    if t == 3:
        crate(34, 87)


def rock(x, y, a):
    poly(S[3], x - a, y, x - a, y - a, x - 1, y - a * 2, x + a, y - a - 1, x + a, y, x, y + 1)
    poly(
        S[5],
        x - a + 1,
        y - a,
        x - 1,
        y - a * 2 + 2,
        x + 1,
        y - a,
        x - 1,
        y - 2,
        x - a + 1,
        y - 1,
        edge=None,
    )
    line(S[6], x - a + 1, y - a, x - 1, y - 2 * a + 2)


def stone(t):
    y = 65 - t * 3
    for x in range(16, 48, 8):
        rock(x, 76, rng(5, 8))
    brick(9, 72, 45, 13, S, 9)
    post(19, y - 7, 84 - y + 7, w=6)
    post(32, y + 2, 82 - y - 2, w=6)
    beam(17, y + 4, 26)
    beam(14, y - 4, 36)
    line(INK, 22, y - 4, 35, y + 5, width=4)
    line(W[4], 22, y - 4, 35, y + 5, width=2)
    line(W[1], 45, y - 2, 45, 71, width=2)
    line(W[5], 45, y - 2, 45, 71)
    oval(42, y - 5, 7, 7, Y[3])
    rock(45, 76, 5)
    beam(38, 75, 14)
    if t >= 2:
        brick(9, y - 1, 20, 83 - y)
        rect(14, 66, 10, 14, INK)
        roof(8, y + 1, 24, 12, K)
        if t == 3:
            flag(22, y - 12, Y, 8)
            roof(25, y, 29, 10, K)
            chimney(13, y - 8, 13)
            win(16, 65)
    for x in (14, 21, 31):
        rock(x, rng(84, 87), rng(4, 6))
    if t >= 2:
        crate(42, 87)
    if t == 3:
        barrel(35, 87)


def dome(x, y, r, m):
    canvas.pieslice((x - r, y - r, x + r, y + r), 180, 360, m[2], INK)
    canvas.pieslice((x - r + 1, y - r + 1, x + r - 5, y + r - 1), 180, 360, m[3])
    oval(x - r + 3, y - r + 2, r, r - 2, m[4], None)
    oval(x - r + 5, y - r + 3, r // 2, r // 3, m[5], None)
    for k in (-1, 0, 1):
        line(m[2], x, y - r + 1, x + k * r // 2, y - r // 2, x + k * 3 * r // 4, y)
        line(m[5], x - 1, y - r + 2, x - 1 + k * r // 2, y - r // 2, x - 1 + k * 3 * r // 4, y - 1)
    beam(x - r - 1, y - 1, 2 * r + 2, Y)


def school(t):
    y = 66 - 4 * t
    brick(14, 76, 36, 9)
    siding(17, y, 30, 81 - y)
    if t >= 2:
        brick(10, 70, 44, 14)
        roof(8, 70, 48, 7, B)
        for x in (13, 44):
            win(x, 73)
    if t == 3:
        for x in (11, 45):
            pot(x + 3, 86)
    door(32, 82, B)
    for x in (18, 42):
        post(x, y, 83 - y, K)
    for x in (22, 38):
        rect(x, y + 2, 3, 80 - y, K[2])
        rect(x, y + 3, 1, 78 - y, K[5])
    if t > 1:
        oval(27, y + 3, 10, 10, B[2])
        poly(
            Y[5],
            32,
            y + 4,
            33,
            y + 7,
            36,
            y + 8,
            33,
            y + 9,
            32,
            y + 11,
            31,
            y + 9,
            28,
            y + 8,
            31,
            y + 7,
            edge=None,
        )
    dome(32, y, 13 + t, A if t == 3 else B)
    # brass telescope
    line(INK, 34, y - 6, 49, y - 17, width=7)
    line(Y[3], 34, y - 6, 49, y - 17, width=5)
    line(Y[5], 33, y - 7, 48, y - 18, width=2)
    oval(44, y - 23, 11, 13, Y[3])
    oval(47, y - 22, 8, 11, B[2])
    rect(49, y - 20, 3, 3, I[5])
    dot(52, y - 16, LIGHT)
    oval(27, y - 9, 10, 10, Y[4])
    oval(30, y - 6, 4, 4, Y[2])


def garden(t):
    rect(10, 59, 44, 26, W[2], INK)
    beam(9, 57, 46)
    for x in range(10, 54, 10):
        post(x, 54, 9)
    for j in range(3):
        for i in range(5):
            x, y = 14 + 9 * i, 65 + 8 * j
            oval(x - 3, y - 3, 8, 6, W[1], None)
            if j + i > 3 + t:
                dot(x, y - 2, W[4])
                continue
            oval(x - 4, y - 6, 7, 6, G[3])
            oval(x, y - 7, 5, 7, G[4])
            line(G[6], x - 3, y - 5, x - 1, y - 4)
            dot(x + 2, y - 6, G[6])
            if j > 0:
                oval(x - 3, y - 4, 7, 6, R[4] if j == 1 else Y[4])
                dot(x - 1, y - 3, Y[6])
                rect(x, y - 5, 1, 2, G[2])
    beam(9, 83, 46)
    for x in (9, 29, 51):
        post(x, 79, 9)
    if t > 1:
        post(29, 43, 25)
        beam(21, 53, 20)
        poly(R[4], 26, 52, 35, 52, 37, 62, 31, 60, 25, 62)
        oval(26, 44, 10, 11, Y[4])
        dot(29, 50, INK)
        dot(33, 50, INK)
        oval(27, 41, 9, 7, Y[3])
        beam(23, 45, 16, Y)
    if t == 3:
        for x in (15, 47):
            post(x, 47, 16)
            for j in (0, 1):
                oval(x - 3, 48 + j * 7, 8, 8, G[4])
                oval(x, 50 + j * 7, 6, 6, R[3])
                dot(x + 2, 52 + j * 7, Y[6])


def inn(t):
    y = 63 - 4 * t
    brick(11, 77, 42, 8)
    siding(12, y, 40, 81 - y, C)
    for x in (11, 22, 38, 49):
        post(x, y, 82 - y)
    door(32, 82)
    for x in (15, 41):
        win(x, 71)
    if t > 1:
        beam(11, 66, 42)
        for x in (15, 28, 41):
            win(x, 57)
    if t == 3:
        roof(8, 70, 48, 7, V)
        flag(21, y - 18, Y, 8)
    chimney(39, y - 12, 12)
    roof(8, y, 48, 14 + t, V)
    gable(32, y, 10, V)
    beam(38, y + 4, 17)
    line(INK, 47, y + 5, 47, y + 11)
    oval(40, y + 9, 15, 15, W[2])
    oval(42, y + 11, 11, 11, Y[4], W[4])
    rect(44, y + 13, 6, 7, Y[2])
    rect(45, y + 14, 2, 5, Y[5])
    rect(44, y + 13, 6, 2, LIGHT)
    rect(50, y + 15, 2, 4, Y[2])
    if t >= 2:
        pot(12, 86)
        barrel(40, 87)
    if t == 3:
        vines(11, y)
        vines(46, y)


def market(t):
    y = 63 - t * 3
    for x in (13, 47):
        post(x, y - 7, 90 - y)
    if t > 1:
        beam(12, 65, 39)
        for x in range(16, 49, 7):
            oval(x, 60, 5, 6, [G, Y, R][x % 3][4])
    siding(12, 73, 40, 12, W)
    beam(10, 73, 44)
    for x in range(14, 49, 6):
        oval(x, 69, 6, 6, [G, Y, R][x // 6 % 3][4])
        dot(x + 2, 70, LIGHT)
    poly(W[1], 13, y - 11, 51, y - 11, 53, y + 4, 11, y + 4)
    for i in range(7):
        x = 11 + 6 * i
        m = R if i % 2 == 0 else C
        a = x + 3 - i
        poly(
            m[4],
            a,
            y - 11,
            a + 5,
            y - 11,
            x + 6,
            y + 3,
            x + 6,
            y + 5,
            x + 4,
            y + 7,
            x + 1,
            y + 7,
            x,
            y + 5,
            x,
            y + 3,
        )
        line(m[6], a + 1, y - 10, x + 1, y + 2, width=2)
        rect(x + 1, y + 3, 5, 2, m[3])
    beam(12, y - 14, 40)
    for x in (13, 47):
        post(x, 75, 10)
    line(W[2], 16, 82, 46, 82)
    rect(25, 76, 14, 7, C[5], W[1])
    oval(26, 76, 6, 6, Y[4], W[3])
    line(Y[1], 34, 78, 36, 78, 34, 80, 36, 80)
    if t == 3:
        flag(32, y - 13, T)
        barrel(45, 87)
        crate(37, 87)
    if t > 1:
        pot(12, 86)
        for x in (10, 49):
            oval(x, y + 6, 6, 9, Y[4])
            rect(x + 2, y + 7, 2, 5, Y[6])


def cylinder(x, y, w, h, m):
    a = x - w // 2
    oval(a, y + h - 7, w, 9, m[1])
    rect(a, y, w, h - 3, m[1], INK)
    for u, v, n in ((1, w - 3, 2), (2, w * 3 // 4, 3), (3, w // 2, 4), (5, w // 4, 5)):
        rect(a + u, y + 1, v, h - 2, m[n])
    oval(a, y - 4, w, 9, m[4])


def lamp(t):
    if t > 1:
        for x in (10, 40):
            brick(x, 70, 14, 15)
            roof(x - 2, 70, 18, 7, R)
            win(x + 3, 73)
    brick(16, 74, 32, 12)
    for y in range(42, 82):
        a = 8 + (y - 42) // 8
        m = R if 49 <= y <= 57 or 68 <= y <= 75 else C
        rect(32 - a, y, 2 * a + 1, 1, INK)
        rect(33 - a, y, 2 * a - 1, 1, m[2])
        rect(33 - a, y, 2 * a - 4, 1, m[4])
        rect(34 - a, y, a + 1, 1, m[5])
        rect(35 - a, y, a // 2, 1, m[6])
    for x, y in [(25, 47), (36, 54), (27, 60), (26, 67), (23, 71), (36, 72), (23, 78), (40, 79)]:
        m = R if 49 <= y <= 57 or 68 <= y <= 75 else C
        rect(x, y, 3, 1, m[4 if x < 32 else 3])
        rect(x + 2, y - 1, 2, 1, m[5 if x < 32 else 4])
    door(32, 83, B)
    for y in (48, 59):
        oval(29, y, 6, 8, W[2])
        rect(31, y + 2, 2, 5, Y[5])
    m = Y if t == 3 else K
    if t == 3:
        flag(45, 62, B, 7)
        flag(19, 62, B, 7)
    cylinder(32, 41, 22, 6, K)
    rect(21, 24, 23, 17, Y[2], INK)
    rect(23, 25, 19, 14, Y[4])
    rect(25, 26, 15, 12, Y[5])
    for x in (22, 27, 36, 41):
        rect(x, 25, 2, 15, W[2])
        rect(x, 26, 1, 13, Y[3])
    oval(29, 26, 7, 12, LIGHT, None)
    for x in range(16, 50, 5):
        rect(x, 36, 2, 7, INK)
        dot(x, 36, m[5])
    line(m[2], 16, 36, 27, 36)
    line(m[2], 37, 36, 47, 36)
    line(m[5], 16, 36, 21, 36)
    beam(15, 40, 36, m)
    beam(19, 23, 27, m)
    poly(R[2], 17, 23, 25, 17, 32, 9, 39, 17, 47, 23)
    poly(R[4], 20, 22, 31, 12, 34, 22, edge=None)
    line(R[6], 23, 21, 30, 14, width=2)
    line(R[3], 28, 21, 32, 13)
    rect(22, 23, 12, 1, R[6])
    oval(29, 6, 7, 7, Y[4])
    dot(31, 8, LIGHT)
    if t > 1:
        line(INK, 32, 4, 32, 7)
        line(Y[4], 33, 4, 33, 6)
        for x in (16, 45):
            oval(x, 34, 5, 6, Y[5])
        for x in (12, 46):
            pot(x + 2, 87)
    if t == 3:
        beam(20, 20, 25, Y)
        oval(28, 16, 9, 8, Y[3])
        poly(Y[6], 32, 16, 33, 19, 36, 20, 33, 21, 32, 23, 31, 21, 28, 20, 31, 19, edge=None)
        for x in (9, 46):
            oval(x, 61, 9, 9, Y[3])
            oval(x + 2, 63, 5, 5, I[5])
            dot(x + 3, 64, LIGHT)


def plinth(t, accent):
    brick(14, 76, 36, 10, K)
    brick(17, 61, 30, 19)
    for x in (16, 44):
        post(x, 60, 22, W if t == 1 else K, 5)
    if t >= 2:
        for x in (12, 48):
            post(x, 70, 16, K, 5)
            oval(x - 1, 68, 7, 7, accent[4])
            dot(x + 1, 70, accent[6])
        beam(15, 76, 34, accent)
    if t == 3:
        for x in (10, 49):
            post(x, 63, 23, K, 5)
            oval(x - 1, 62, 7, 7, Y[4])
            dot(x + 1, 64, LIGHT)
        beam(14, 80, 36, Y)
    beam(15, 65, 34, K)
    beam(12, 62, 40, Y if t == 3 else S)
    oval(23, 65, 18, 18, K[1])
    oval(25, 66, 14, 16, K[3], K[4])
    poly(accent[4], 31, 67, 38, 73, 31, 80, 25, 73)
    poly(accent[6], 31, 69, 31, 76, 27, 73, edge=None)
    poly(accent[2], 31, 74, 36, 73, 31, 78, edge=None)
    line(LIGHT, 28, 72, 31, 69)
    oval(14, 56, 36, 9, K[2])
    oval(17, 56, 30, 7, accent[1], None)
    for x in (18, 44):
        rect(x, 63, 2, 1, K[5])
        if t == 3:
            rect(x - 2, 68, 6, 10, K[1], K[0])
            rect(x - 1, 69, 4, 8, accent[3])
            rect(x, 69, 1, 6, accent[6])
            rect(x - 1, 75, 2, 2, accent[4])
            rect(x - 1, 78, 4, 1, Y[4])
        elif t == 2:
            rect(x - 1, 68, 4, 7, K[2], K[1])
            rect(x, 69, 1, 5, accent[4])
        else:
            rect(x, 71, 2, 6, accent[2])
            dot(x, 71, accent[5])


def bow(t):
    brick(14, 77, 36, 9)
    for x in (18, 40):
        post(x, 56, 26, W, 7)
    for a, b in ((21, 43), (43, 21)):
        line(INK, a, 60, b, 81, width=6)
        line(W[3], a, 60, b, 81, width=4)
        line(W[5], a, 59, b, 80)
    if t >= 2:
        for x in (13, 46):
            post(x, 61, 24, S, 5)
        beam(14, 77, 35, Y if t == 3 else W)
    y = 54 - t * 3
    siding(14, y, 36, 62 - y, W)
    rect(15, y + 2, 34, 59 - y, INK)
    for x in (14, 24, 36, 46):
        post(x, y, 59 - y)
    oval(27, y + 3, 10, 10, T[3])
    rect(29, y + 7, 6, 3, INK)
    dot(30, y + 7, Y[6])
    dot(33, y + 7, Y[6])
    line(T[5], 29, y + 5, 32, y + 4)
    beam(12, 55, 40, W)
    beam(10, 58, 44, W)
    if t >= 2:
        flag(32, y - 14, R, 10)
    roof(10, y, 44, 12, T)
    gable(32, y - 1, 9, T)
    if t == 3:
        for x in (11, 48):
            post(x, 49, 13, Y)
            oval(x - 2, 44, 8, 9, Y[4])
            rect(x, 46, 3, 5, LIGHT)
    # Long pennant with chevron
    poly(T[3], 24, 55, 40, 55, 40, 71, 32, 76, 24, 71)
    rect(26, 56, 2, 15, T[4])
    line(Y[5], 25, 68, 32, 72, 39, 68, width=2)
    line(C[6], 27, 64, 32, 59, 37, 64, width=2)
    line(C[6], 32, 60, 32, 68, width=2)


def shard(x, y, r, h, dx=0, mat=I):
    p = x + dx
    poly(mat[2], x, y, x - r + dx // 2, y - h * 2 // 3, p, y - h, x + r + dx // 2, y - h * 2 // 3)
    poly(mat[4], x, y - 3, x - r + dx // 2 + 1, y - h * 2 // 3, p, y - h + 2, edge=None)
    poly(mat[5], x - r + dx // 2 + 1, y - h * 2 // 3, p, y - h + 2, x + dx // 2, y - h // 2, edge=None)
    poly(mat[3], x + r + dx // 2 - 1, y - h * 2 // 3, p, y - h + 2, x + dx // 2, y - h // 2, edge=None)
    line(mat[6], x, y - 5, x + dx // 2, y - h // 2, p, y - h + 3)
    line(mat[6], x - r + dx // 2 + 2, y - h * 2 // 3, x + dx // 2, y - h // 2)


def frost(t):
    plinth(t, I)
    if t >= 2:
        for dx in (-1, 1):
            shard(32 + dx * 6, 59, 7, 22 + t * 3, dx * 12)
    shard(32, 61, 9 + t, 26 + 4 * t)
    if t == 3:
        for dx in (-1, 1):
            shard(32 + dx * 8, 61, 5, 18, dx * 14)
    for dx in (-1, 1):
        if t == 1:
            shard(32 + dx * 5, 62, 4, 11, dx * 6)
        if t == 3:
            shard(32 + dx * 6, 62, 4, 13, dx * 3)
    for x in (18, 45):
        rect(x, 63, 3, 4, I[5])
        line(I[4], x + 1, 66, x + 1, 70)
        oval(x - 4, 60, 11, 5, I[6], None)
        line(I[4], x - 3, 63, x - 3, 67)
        dot(x, 61, I[5])
    line(I[6], 26, 43, 27, 42)
    dot(27, 44, LIGHT)


def burst(t):
    plinth(t, R)
    m = W if t == 1 else Y
    if t == 3:
        for x in (11, 44):
            cylinder(x + 4, 46, 10, 14, R)
            oval(x - 1, 43, 12, 8, Y[4])
            oval(x + 2, 45, 6, 4, R[1])
    cylinder(32, 46, 24 + t * 2, 14, m)
    cylinder(32, 47, 27 + t * 2, 5, K)
    cylinder(32, 38, 28 + t * 2, 10, m)
    for x in range(21, 46, 5):
        rect(x, 42, 1, 6, m[2])
    oval(14 - t, 28 - t * 2, 36 + t * 2, 22 + t * 2, Y[3])
    oval(16 - t, 29 - t * 2, 32 + t * 2, 18 + t * 2, Y[5], None)
    oval(18 - t, 30 - t * 2, 28 + t * 2, 16 + t * 2, K[1])
    oval(20 - t, 32 - t * 2, 24 + t * 2, 13 + t * 2, R[1], None)
    oval(21 - t, 34 - t * 2, 22 + t * 2, 11 + t * 2, R[3], None)
    oval(23 - t, 37 - t * 2, 18 + t * 2, 8 + t * 2, Y[4], None)
    oval(27 - t, 40 - t * 2, 10 + t * 2, 5 + t * 2, Y[6], None)
    line(LIGHT, 18, 32 - t, 21, 30 - t, 26, 29 - t, width=2)
    for x in (19, 39):
        oval(x, 48, 6, 6, K[5])
        dot(x + 2, 50, LIGHT)
    if t >= 2:
        poly(R[3], 26, 49, 37, 49, 37, 57, 32, 61, 26, 57)
        poly(Y[6], 32, 51, 35, 55, 32, 58, 30, 56, edge=None)


def spark(t):
    plinth(t, A)
    cylinder(32, 40, 13, 20, K)
    if t > 1:
        for x in (17, 47):
            post(x - 2, 41, 20, Y)
            oval(x - 4, 36, 9, 10, A[4])
            oval(x - 2, 38, 4, 4, LIGHT, None)
            line(A[6], x, 40, 32, 31)
    for j in range(t + 2):
        y = 56 - j * 5
        oval(20, y - 5, 24, 8, A[2])
        oval(21, y - 4, 19, 5, A[4], None)
        oval(24, y - 4, 12, 2, A[6], None)
        oval(26, y - 6, 12, 6, K[2])
    d = 16 + 4 * t
    y = 38 - 4 * t
    x = 32 - d // 2
    oval(x, y - d // 2, d, d, A[2])
    oval(x + 1, y - d // 2 + 1, d - 5, d - 4, A[4], None)
    oval(x + 3, y - d // 2 + 2, d // 2, d // 2, A[5], None)
    oval(x + 3, y - d // 2 + 3, 4, 4, LIGHT, None)
    line(A[6], 32, y - d // 2 + 2, 27, y + 1, 34, y - 1, 31, y + d // 2 - 2, width=2)
    for dx in (-1, 1):
        line(A[5], 32 + dx * 7, 53, 32 + dx * 13, 57, 32 + dx * 7, 56, 32 + dx * 11, 62)
        dot(32 + dx * 10, 55, LIGHT)
    if t == 3:
        line(A[5], 14, 34, 10, 28, 14, 28, 11, 24)
        line(A[5], 50, 30, 55, 22, 49, 24, 51, 17)


def sun(t):
    from math import cos, sin, pi

    plinth(t, Y)
    cylinder(32, 43, 13, 17, Y)
    y = 41 - t * 3
    r = 10 + t
    if t >= 2:
        for i in range(8):
            a = i * pi / 4

            def point(a, d):
                return (round(32 + d * cos(a)), round(y + d * sin(a)))

            poly(Y[4], *point(a - 0.32, r - 1), *point(a, r + 5 + t), *point(a + 0.32, r - 1))
            line(Y[6], *point(a, r), *point(a, r + 3))
    if t == 3:
        for dx in (-1, 1):
            shard(32 + dx * 12, 60, 5, 16, dx * 8, Y)
    oval(32 - r, y - r, r * 2 + 1, r * 2 + 1, Y[3])
    oval(33 - r, y - r + 1, r * 2 - 2, r * 2 - 3, Y[5], None)
    oval(35 - r, y - r + 3, r * 2 - 5, r * 2 - 5, Y[4])
    oval(36 - r, y - r + 4, r * 2 - 8, r * 2 - 9, Y[6], None)
    poly(LIGHT, 32, y - 8, 34, y - 2, 40, y, 34, y + 2, 32, y + 8, 30, y + 2, 24, y, 30, y - 2, edge=None)
    oval(27, 54, 11, 9, Y[3])
    oval(30, 56, 5, 5, I[4])
    dot(31, 57, I[6])
    for dx in (-1, 1):
        line(Y[4], 32 + dx * 3, 58, 32 + dx * 9, 58, 32 + dx * 12, 55, width=2)
        line(Y[6], 32 + dx * 4, 57, 32 + dx * 9, 57)


def icon():
    """108 dp launcher plate. Its 66 dp centre disk keeps the roof, lens and stripe."""
    global canvas, rand
    from PIL import ImageColor

    rand = random.Random(316)
    tile = Image.new("RGB", (108, 108))
    canvas = ImageDraw.Draw(tile)
    sky = ["#07142f", "#0f2551", "#173870", "#384584", "#885283", "#f06b70", "#ffb052"]
    sea = ["#ee795a", "#796492", "#295085", "#133468", "#092443"]
    for offset, gradient, step in ((0, sky, 12), (72, sea, 9)):
        for j, (a, b) in enumerate(zip(gradient, gradient[1:])):
            start = ImageColor.getrgb(a)
            stop = ImageColor.getrgb(b)
            for h in range(step):
                rect(
                    0,
                    offset + step * j + h,
                    108,
                    1,
                    tuple((u * (step - h) + v * h) // step for u, v in zip(start, stop)),
                )
    for j in range(70):
        dot(rng(0, 107), rng(0, 56), [B[4], S[5], C[5]][j % 3])
    for x, y in ((13, 29), (41, 19), (71, 24), (84, 35), (27, 39), (91, 12), (52, 8)):
        rect(x - 1, y, 3, 1, Y[5])
        rect(x, y - 2, 1, 5, Y[5])
        dot(x, y, LIGHT)
    # Moon
    for y in range(-8, 9):
        for x in range(-8, 9):
            if x * x + y * y <= 64 and (x - 4) ** 2 + (y + 3) ** 2 >= 60:
                dot(x + 28, y + 27, Y[5] if x < -5 else C[6])
    # Thick stacks of sunset clouds
    for x, y, d in [(91, 53, 10), (-2, 61, 10), (21, 63, 4), (87, 63, 3), (2, 65, 3), (101, 36, 5)]:
        for k in range(4):
            u = x + k * d
            r = rng(d, 2 * d)
            o = y + rng(-2, 2)
            oval(u - r, o - r, 2 * r, r + 3, "#ff9263", None)
            oval(u - r, o - r + 2, 2 * r, r + 3, "#d95168", None)
            oval(u - r - 3, o - r + 4, 2 * r, r + 1, "#784370", None)
            rect(u - r - 1, o, 2 * r, 3, "#624274")
    # Headlands and rippling sea
    for sign in (-1, 1):
        for x in range(35):
            h = max(0, 14 - x // 2 + rng(-1, 1))
            if h:
                rect(x if sign < 0 else 107 - x, 73 - h, 1, h, "#363663")
                rect(x if sign < 0 else 107 - x, 74 - h // 2, 1, 1 + h // 2, "#172b52")
    for y in range(74, 107, 2):
        for j in range(10):
            rect(rng(0, 105), y, rng(1, 10), 1, [B[3], K[2], B[5] if y > 83 else V[5], B[2]][rng(0, 3)])
    # Dithered amber rays wrap around the central lantern.
    for y in range(108):
        for x in range(108):
            u, v = abs(x - 54), abs(y - 47)
            gain = max(0, 1 - ((u * u + v * v) ** 0.5) / 30) ** 2
            if v <= 3 + u * 0.29:
                gain += max(0, 1.24 - u / 57) * (1.1 - v / (10 + u * 0.7))
                gain += 0.16 if (x + y) % 2 == 0 else 0.01
            if gain > 0:
                gain = min(1, gain)
                dot(
                    x,
                    y,
                    tuple(
                        round(a * (1 - gain) + b * gain)
                        for a, b in zip(tile.getpixel((x, y)), (255, 193, 53))
                    ),
                )
    # Tapered whitewash and vermilion stripes
    for y in range(60, 108):
        a = 11 + (y - 60) // 6
        mat = R if 69 <= y <= 79 or 93 <= y <= 103 else C
        rect(53 - a, y, 2 * a + 3, 1, INK)
        rect(55 - a, y, 2 * a - 1, 1, mat[1])
        rect(55 - a, y, 2 * a - 4, 1, mat[2])
        rect(55 - a, y, 2 * a - 8, 1, R[3] if mat == R else C[4])
        rect(55 - a, y, a, 1, "#f84228" if mat == R else C[5])
        rect(56 - a, y, a // 2, 1, R[4] if mat == R else C[6])
        if mat == R:
            rect(55 - a, y, 2, 1, R[5])
    for x, y in ((44, 68), (60, 74), (56, 65), (41, 88), (43, 96), (59, 84), (65, 90)):
        rect(x, y, 4, 1, R[2] if 69 <= y <= 79 else C[3])
        rect(x - 1, y - 1, 2, 1, C[4])
    for y in (65, 85):
        oval(48, y, 9, 12, C[2])
        rect(48, y + 5, 9, 9, C[2], INK)
        rect(49, y + 3, 7, 10, C[1])
        rect(50, y + 3, 4, 9, Y[4])
        rect(51, y + 4, 2, 7, LIGHT)
        rect(50, y + 6, 4, 1, W[2])
        beam(47, y + 12, 11, C)
    # Lens and sill
    rect(39, 36, 31, 23, Y[3], INK)
    rect(40, 38, 29, 19, Y[4])
    oval(40, 38, 29, 18, Y[5], None)
    for x in (39, 45, 61, 67):
        rect(x, 36, 3, 24, W[1])
        rect(x, 37, 1, 21, Y[3])
    oval(48, 39, 13, 17, Y[6], None)
    poly("#ffffff", 54, 37, 57, 44, 66, 47, 57, 50, 54, 57, 51, 50, 42, 47, 51, 44, edge=None)
    # Balcony with wrought rail
    for x in (36, 41, 46, 61, 66, 71):
        rect(x, 53, 2, 9, INK)
        dot(x, 53, Y[6])
    rect(34, 53, 41, 2, INK)
    rect(34, 53, 41, 1, Y[2])
    rect(34, 58, 41, 5, K[1], INK)
    rect(37, 59, 34, 1, K[4])
    rect(36, 59, 15, 1, Y[5])
    rect(39, 62, 31, 2, INK)
    for x in (41, 46, 59, 64):
        poly(INK, x, 62, x + 5, 62, x + 3, 66, x + 1, 66)
        dot(x + 1, 63, K[3])
    # Copper cap and wind vane
    poly(INK, 33, 37, 40, 31, 54, 19, 67, 31, 75, 37)
    poly(R[2], 36, 36, 54, 21, 72, 36, edge=None)
    poly(R[4], 37, 36, 54, 21, 53, 36, edge=None)
    line(Y[5], 38, 35, 53, 22, width=2)
    for dx in (-11, 0, 11):
        line(R[1], 54, 22, 54 + dx, 36)
        line(R[5] if dx < 0 else R[3], 53, 23, 53 + dx, 36)
    beam(34, 35, 41, R)
    rect(37, 37, 33, 1, Y[3])
    rect(43, 37, 20, 1, Y[5])
    rect(53, 12, 3, 12, INK)
    rect(54, 11, 1, 9, Y[4])
    line(Y[5], 47, 15, 62, 15)
    poly(Y[4], 45, 15, 49, 13, 49, 17, edge=None)
    poly(Y[4], 59, 15, 63, 13, 63, 17, edge=None)
    oval(50, 18, 9, 9, R[2])
    oval(51, 19, 5, 5, Y[4], None)
    rect(52, 20, 2, 2, LIGHT)
    out = DEST.parent / "art" / "icon.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    tile.resize((432, 432), Image.Resampling.NEAREST).save(out, optimize=True)


def generate():
    global canvas, rand
    sprites = [
        lamp,
        cottage,
        wood,
        fish,
        stone,
        school,
        garden,
        inn,
        market,
        bow,
        frost,
        burst,
        spark,
        sun,
    ]
    DEST.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGB", (64 * 7, 96 * 6), "#74af56")
    for i, f in enumerate(sprites):
        for t in range(1, 4):
            sprite = Image.new("RGBA", (64, 96))
            canvas = ImageDraw.Draw(sprite)
            rand = random.Random(1400 + i)
            f(t)
            name = "house" if f == cottage else f.__name__
            sprite.save(DEST / f"{name}_{t}.png", optimize=True)
            sheet.paste(sprite, ((i % 7) * 64, (i // 7 * 3 + t - 1) * 96), sprite)
    if len(sys.argv) > 1:
        sheet.resize((sheet.width * 3, sheet.height * 3), Image.Resampling.NEAREST).save(sys.argv[1])


if __name__ == "__main__":
    generate()
    icon()
