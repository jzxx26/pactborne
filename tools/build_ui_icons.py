#!/usr/bin/env python3
"""Paint the action icons as lit pixel art: python3 tools/build_ui_icons.py [out.webp]

Each icon is a stack of flat shapes. A height field from the distance to the
shape's edge gives normals, which pick a step from a hand-chosen colour ramp.
Original procedural art. Requires numpy, opencv-python and Pillow.
"""
import sys
import cv2
import numpy as np
from PIL import Image

N = 40
INK = (22, 17, 20)
STEEL = [(58, 66, 84), (98, 112, 132), (150, 166, 182), (204, 216, 222), (246, 250, 246)]
GOLD = [(92, 54, 28), (146, 92, 40), (200, 142, 62), (236, 192, 102), (255, 236, 170)]
WOOD = [(52, 32, 24), (84, 52, 34), (120, 78, 48), (156, 108, 68), (188, 142, 94)]
BLUE = [(26, 42, 62), (38, 68, 92), (56, 100, 122), (86, 142, 156), (136, 190, 192)]
WIND = [(44, 96, 112), (76, 146, 156), (124, 196, 196), (184, 232, 224), (238, 255, 248)]
RED = [(122, 26, 22), (176, 46, 24), (224, 84, 30), (246, 128, 44), (255, 164, 70)]
FIRE = [(236, 120, 36), (248, 158, 52), (255, 196, 80), (255, 224, 126), (255, 246, 196)]
LEAF = [(30, 74, 54), (46, 116, 74), (76, 164, 98), (130, 212, 134), (208, 250, 190)]
SKIN = [(120, 70, 50), (168, 108, 76), (212, 152, 110), (240, 190, 146), (255, 220, 184)]
LIGHT = np.array([-.55, -.70, .46])


def poly(pts):
    m = np.zeros((N * 8, N * 8), np.uint8)
    cv2.fillPoly(m, [np.round(np.array(pts, float) * 8).astype(np.int32)], 255)
    return cv2.resize(m, (N, N), interpolation=cv2.INTER_AREA) > 127


def disc(x, y, r, ry=None):
    yy, xx = np.mgrid[:N, :N] + .5
    return ((xx - x) / r) ** 2 + ((yy - y) / (ry or r)) ** 2 <= 1


def stroke(pts, width):
    m = np.zeros((N * 8, N * 8), np.uint8)
    p = np.round(np.array(pts, float) * 8).astype(np.int32)
    cv2.polylines(m, [p], False, 255, int(width * 8))
    return cv2.resize(m, (N, N), interpolation=cv2.INTER_AREA) > 127


def paint(img, mask, ramp, depth=5.0, outline=True):
    m = mask.astype(np.uint8)
    if outline:
        rim = cv2.dilate(m, np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)) > m
        img[rim] = (*INK, 255)
    h = np.minimum(cv2.distanceTransform(np.pad(m, 1), cv2.DIST_L2, 5)[1:-1, 1:-1], depth)
    h = cv2.GaussianBlur(h.astype(np.float32), (0, 0), .8)
    gy, gx = np.gradient(h)
    n = np.dstack([-gx, -gy, np.full_like(gx, .75)])
    lit = (n / np.linalg.norm(n, axis=2, keepdims=True) @ LIGHT) * .5 + .5
    step = np.clip(((lit - .30) / .66 * len(ramp)).astype(int), 0, len(ramp) - 1)
    img[mask] = np.dstack([np.array(ramp)[step], np.full((N, N), 255)])[mask]


def blank():
    return np.zeros((N, N, 4), np.uint8)


def sword():
    i = blank()
    paint(i, stroke([(5, 35), (12, 28)], 4.2), WOOD)
    paint(i, disc(5.5, 34.5, 3.4), GOLD)
    paint(i, poly([(11, 24), (30, 5), (36.5, 3), (34.5, 10), (15.5, 29)]), STEEL, 3)
    for k in range(17):  # fuller
        i[27 - k, 13 + k] = (*STEEL[1], 255)
    paint(i, stroke([(7, 20), (20, 33)], 4.6), GOLD)
    return i


def shield():
    i = blank()
    outer = poly([(20, 2.5), (35, 7), (34, 21), (29, 30), (20, 37.5), (11, 30), (6, 21), (5, 7)])
    paint(i, outer, STEEL)
    paint(i, cv2.erode(outer.astype(np.uint8), np.ones((3, 3), np.uint8), iterations=3) > 0, BLUE, 7)
    paint(i, poly([(18.3, 8), (21.7, 8), (21.7, 31), (18.3, 31)]) | poly([(11, 15.5), (29, 15.5), (29, 19), (11, 19)]), GOLD, 2, False)
    paint(i, disc(20, 17.3, 5), GOLD)
    return i


def evade():
    i = blank()
    t = np.linspace(-2.55, 2.15, 40)
    paint(i, stroke([(20 + 12.5 * np.cos(a), 20.5 + 12.5 * np.sin(a)) for a in t], 5.6), WIND)
    paint(i, poly([(1.5, 13.5), (13, 3.5), (16, 18)]), WIND)
    paint(i, stroke([(14, 21), (23, 17), (28, 20)], 2.4), WIND, outline=False)
    paint(i, stroke([(17, 26), (23, 24)], 2.2), WIND, outline=False)
    return i


def ember():
    i = blank()
    paint(i, poly([(21, 1.5), (26, 10), (29.5, 8), (34, 19), (34, 27), (28, 35), (20, 38), (12, 35), (6, 27), (7, 17), (12, 11), (14, 15), (18, 9)]), RED, 7)
    paint(i, poly([(21, 12), (25, 19), (28, 18), (29, 27), (25, 33), (20, 35.5), (15, 33), (11, 27), (13, 20), (16, 22), (19, 18)]), FIRE, 6, False)
    paint(i, poly([(20.5, 23), (24, 29), (22, 33.5), (18.5, 33.5), (16.5, 29)]), [FIRE[4]], 3, False)
    return i


def heal():
    i = blank()
    paint(i, poly([(20, 2), (32, 13), (32, 26), (20, 38), (8, 26), (8, 13)]), LEAF, 9)
    paint(i, poly([(17, 11), (23, 11), (23, 17), (29, 17), (29, 23), (23, 23), (23, 29), (17, 29), (17, 23), (11, 23), (11, 17), (17, 17)]), [(214, 236, 214), (244, 255, 240), (255, 255, 255)], 2)
    return i


def door():
    i = blank()
    arch = [(20 + 14.5 * np.cos(a), 16 + 13.5 * np.sin(a)) for a in np.linspace(np.pi, 2 * np.pi, 20)]
    paint(i, poly(arch + [(34.5, 37), (5.5, 37)]), [(66, 64, 68), (94, 92, 94), (124, 120, 118), (152, 148, 142)], 4)
    inner = [(20 + 10 * np.cos(a), 17 + 9.5 * np.sin(a)) for a in np.linspace(np.pi, 2 * np.pi, 20)]
    paint(i, poly(inner + [(30, 37), (10, 37)]), WOOD, 3)
    for x in (16, 23):
        i[10:37, x] = (*WOOD[0], 255)
    paint(i, disc(20, 16.5, 4.6), FIRE, 3)
    paint(i, disc(26.5, 26, 2), GOLD, 2, False)
    return i


def lock():
    i = blank()
    t = np.linspace(np.pi, 2 * np.pi, 20)
    paint(i, stroke([(11.5, 22)] + [(20 + 8.5 * np.cos(a), 14 + 8.5 * np.sin(a)) for a in t] + [(28.5, 22)], 4.4), STEEL)
    paint(i, poly([(7, 19), (33, 19), (33, 36), (7, 36)]), GOLD, 5)
    i[24:28, 18:22] = (*INK, 255)
    i[27:32, 19:21] = (*INK, 255)
    return i


def pouch():
    i = blank()
    paint(i, poly([(14, 13), (26, 13), (34, 24), (33, 33), (26, 37.5), (14, 37.5), (7, 33), (6, 24)]), WOOD, 9)
    paint(i, poly([(11, 4), (17, 7), (20, 3.5), (23, 7), (29, 4), (26, 13), (14, 13)]), WOOD, 4)
    paint(i, stroke([(12.5, 13), (27.5, 13)], 3.4), GOLD)
    paint(i, disc(20, 26, 4.4), GOLD)
    return i


def gear():
    i = blank()
    m = disc(20, 20, 12)
    for k in range(8):
        a = k * np.pi / 4
        m |= stroke([(20, 20), (20 + 16 * np.cos(a), 20 + 16 * np.sin(a))], 6.4)
    paint(i, m & ~disc(20, 20, 5), STEEL)
    return i


def tide():
    i = blank()
    paint(i, poly([(20, 2), (27, 13), (32.5, 22), (32, 30), (27, 36), (20, 38), (13, 36), (8, 30), (7.5, 22), (13, 13)]), [(20, 62, 104), (30, 98, 146), (52, 142, 188), (104, 192, 222), (196, 238, 246)], 9)
    paint(i, stroke([(11, 25), (16, 21), (21, 25), (26, 21), (30, 24)], 2.6), [(214, 246, 250), (255, 255, 255)], 2, False)
    paint(i, stroke([(13, 31), (18, 27.5), (22, 31), (27, 28)], 2.2), [(150, 216, 234), (214, 246, 250)], 2, False)
    return i


def stone():
    """A faceted rock with two scales of light on it: Earth, held up as a shield."""
    i = blank()
    ROCK = [(64, 50, 40), (104, 82, 62), (148, 120, 88), (190, 160, 120), (228, 204, 164)]
    paint(i, poly([(9, 12), (19, 3), (30, 6), (37, 18), (34, 30), (24, 38), (11, 35), (3, 24)]), ROCK, 8)
    paint(i, poly([(11, 13), (19, 5.5), (28, 8), (22, 17), (13, 19)]), ROCK[2:], 3, False)
    paint(i, poly([(22, 17), (28, 8), (34.5, 18), (31, 27), (24, 25)]), ROCK[1:4], 3, False)
    paint(i, stroke([(13, 19), (22, 17), (24, 25), (17, 34)], 1.6), [ROCK[0]], 1, False)
    paint(i, stroke([(24, 25), (32, 28)], 1.6), [ROCK[0]], 1, False)
    paint(i, disc(11, 32, 4, 2.4) | disc(6.5, 26, 2.6, 2), LEAF[1:4], 2, False)
    return i


def small():
    """The companion, coiled small enough to fit a hand."""
    i = blank()
    SCALE = [(24, 24, 32), (42, 42, 54), (68, 68, 82), (108, 106, 118), (170, 166, 172)]
    t = np.linspace(.35, 2 * np.pi + .9, 50)
    r = np.linspace(14.5, 9.5, 50)
    paint(i, stroke([(20 + a * np.cos(b), 23 + a * .72 * np.sin(b)) for a, b in zip(r, t)], 6.0), SCALE, 4)
    paint(i, stroke([(24, 26), (18, 24), (17, 17), (22, 12)], 5.6), SCALE, 4)
    paint(i, poly([(17, 8), (25, 5), (34, 9), (35, 13), (26, 17), (18, 15)]), SCALE, 5)
    paint(i, disc(27, 10, 1.7), FIRE[2:], 1, False)
    for k in range(5):
        a = 1.1 + k * .42
        paint(i, disc(20 + 14 * np.cos(a), 24.6 + 10.4 * np.sin(a), 1.5), FIRE[:3], 1, False)
    return i


order = [sword, shield, evade, ember, heal, door, lock, pouch, gear, tide, stone, small]
S = 3
sheet = np.zeros((N * S + 8, (N * S + 8) * len(order), 4), np.uint8)
for k, make in enumerate(order):
    big = cv2.resize(make(), None, fx=S, fy=S, interpolation=cv2.INTER_NEAREST)
    x = k * (N * S + 8) + 4
    sheet[4:4 + N * S, x:x + N * S] = big
Image.fromarray(sheet).save(sys.argv[1] if len(sys.argv) > 1 else "assets/ui/icons.webp", lossless=True)
print([f.__name__ for f in order], sheet.shape)
