#!/usr/bin/env python3
"""Paint Chapter Four: assets/woodland/academy.webp and scripts/academy_atlas.gd.

Original artwork drawn from code: the academy's front, its students and their
beasts, the Trial Hall, the Steeple Ram and the Proctor. The two wings of the
academy and the wound construct are repainted from art already in the game.
Needs numpy and Pillow only.

    python3 tools/build_academy.py
"""
import pathlib
import re
import numpy as np
from PIL import Image
import build_cave as bc
from build_cave import Cell, INK, blur, noise, grow, depth_in, smooth, hexc, voronoi, relief, opaque, blob, pack

ROOT = pathlib.Path(__file__).resolve().parent.parent
bc.rng = np.random.default_rng(4404)
COPPER = "#b5713f"
BRASS = "#c9a04e"
SLATE = "#59616e"
GLASS = "#a9d8e6"


# --- People and their beasts -----------------------------------------------------
class Figure(Cell):
    """The townsfolk's look: rounded shading, soft grain, a muted warm palette."""

    def __init__(self, w=160, h=264):
        super().__init__(w, h)
        self.fine = noise(h, w, 1.1)

    def fill(self, m, color, soft=7, depth=.34, outline=True, tone=1.0, **_):
        if not m.any():
            return m
        if outline:
            ring = grow(m) & ~m
            self.c[ring] = INK
            self.a |= ring
        d = blur(depth_in(m, soft), 1.6)
        gy, gx = np.gradient(d)
        ys = np.where(m.any(1))[0]
        fall = (np.arange(self.h) - ys[0]) / max(1, ys[-1] - ys[0])
        light = gx * .62 + gy * .95 + self.fine * .08 - .22 * (fall[:, None] - .4)
        k = np.clip(1 + depth * np.round(light * 5) / 5, .45, 1.5) * tone
        lit = hexc(color)[None, None] * k[..., None]
        lit[..., 2] += (1 - k) * 16
        self.c[m] = lit[m]
        self.a |= m
        return m

    def line(self, pts, color, width=1.0, clip=None, alpha=1.0):
        m = self.stroke_mask(pts, width * 1.15, len(pts) > 2)
        if clip is not None:
            m &= clip
        self.c[m] = self.c[m] * (1 - alpha) + hexc(color) * alpha
        self.a |= m

    def image(self, sat=.74):
        grey = self.c.mean(2, keepdims=True)
        c = (grey + (self.c - grey) * sat) * np.array([.90, .86, .80], np.float32)
        c += self.fine[..., None] * 1.8 * (c > 40)
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., :3] = np.clip(c, 0, 255)
        out[..., 3] = self.a * 255
        return out


def dim(color, k):
    return "#%02x%02x%02x" % tuple(int(np.clip(v * k, 0, 255)) for v in hexc(color))


def boots(f, color, y=254):
    for x in (62, 98):
        s = -1 if x < 80 else 1
        f.shape([(x - 10, y - 30), (x + 10, y - 30), (x + 11, y - 8), (x + 12 + 3 * s, y - 2), (x, y), (x - 12 + 3 * s, y - 2), (x - 11, y - 8)], color)


def legs(f, color):
    f.shape([(59, 188), (78, 188), (76, 232), (53, 232)], color)
    f.shape([(82, 188), (101, 188), (107, 232), (84, 232)], color)


def face(f, skin, iris, brow, kind=1.0, cy=74, lids=0.0, freckles=False):
    f.shape([(73, 92), (87, 92), (88, 104), (80, 110), (72, 104)], skin, depth=.2)
    m = f.shape([(56, cy - 22), (80, cy - 30), (104, cy - 22), (106, cy - 2), (99, cy + 14), (88, cy + 23), (80, cy + 25), (72, cy + 23), (61, cy + 14), (54, cy - 2)], skin, soft=9, depth=.20)
    for x in (54, 106):
        f.oval(x, cy + 1, 4, 6, skin, depth=.2)
    for s in (-1, 1):
        x = 80 + s * 12
        f.oval(x, cy + 3, 4.4, 6.2, "#f2ece0", outline=False, depth=0)
        f.oval(x - s * .4, cy + 3.6, 3.6, 5.6, iris, outline=False, depth=.1)
        f.oval(x - s * .4, cy + 4.2, 1.9, 3.4, "#1a1318", outline=False, depth=0)
        f.oval(x - 1.6, cy + 1, 1.2, 1.5, "#ffffff", outline=False, depth=0)
        if lids:
            f.shape([(x - 6, cy - 5), (x + 6, cy - 5), (x + 6, cy - 2 + lids * 2.4), (x - 6, cy - 2 + lids * 2.4)], skin, curve=False, outline=False, depth=0)
        y = cy - 1 + lids * 2.2
        f.line([(x - 6, y), (x, y - 3.2 + lids), (x + 6, y)], "#1c1418", 2.0)
        f.line([(x - s * 6, cy - 9.5 + 1.4 * kind), (x, cy - 11), (x + s * 6, cy - 9.5 + kind)], brow, 2.1)
        if freckles:
            for dx, dy in ((2, 10), (5.5, 9), (4, 12.5), (-1, 11.5)):
                f.oval(x + s * dx, cy + dy, 1, .9, dim(skin, .68), outline=False, depth=0)
    f.line([(80, cy + 8), (81.5, cy + 11), (79.5, cy + 12)], dim(skin, .66), 1.1)
    f.line([(75, cy + 17.2), (80, cy + 17.2 + 1.7 * kind), (85, cy + 17.2 - (1.6 if kind < 0 else 0))], "#7b3a36", 1.6)
    return m


def strands(f, m, dark, light, lines):
    for i, pts in enumerate(lines):
        f.line(pts, light if i % 3 == 0 else dark, 1.2, clip=m, alpha=.55)


def folds(f, m, color, xs, top, low, spread=1.35):
    for x in xs:
        f.line([(x, top), (80 + (x - 80) * 1.12, (top + low) / 2), (80 + (x - 80) * spread, low)], color, 1.6, clip=m, alpha=.55)


def sleeves(f, color, skin, cuff=None, glove=None):
    for s in (-1, 1):
        x = 80 + s * 32
        f.shape([(80 + s * 20, 105), (x + s * 5, 114), (x + s * 8, 144), (x + s * 5, 172), (x - s * 7, 172), (x - s * 8, 142), (80 + s * 18, 124)], color)
        f.oval(x, 181, 6, 7, glove or skin, depth=.25)
        if cuff:
            f.shape([(x - s * 8, 163), (x + s * 7, 161), (x + s * 6, 175), (x - s * 7, 176)], cuff)


def pin(f, x=66, y=116):
    """The academy's copper pin: a small bell."""
    f.shape([(x - 5, y + 5), (x - 3.4, y - 3), (x, y - 6), (x + 3.4, y - 3), (x + 5, y + 5)], "#d08a4c", depth=.5, soft=4)
    f.oval(x, y + 6, 1.8, 1.6, "#f0c080", outline=False)


def tova():
    f = Figure()
    skin = "#c98f66"
    boots(f, "#6b4a33")
    legs(f, "#4c4652")
    coat = f.shape([(57, 104), (103, 104), (108, 146), (114, 186), (117, 210), (98, 216), (84, 186), (76, 186), (62, 216), (43, 210), (46, 186), (52, 146)], "#c08f3c")
    folds(f, coat, "#7c5620", [61, 69, 92, 100], 150, 212)
    f.shape([(70, 108), (90, 108), (88, 150), (80, 154), (72, 150)], "#e6dcc6", depth=.24)
    sleeves(f, "#cc9b46", skin, "#8a5f2c")
    # A falconer's glove, worn nearly through at the knuckles.
    f.shape([(104, 146), (121, 144), (121, 170), (117, 190), (107, 191), (103, 172)], "#6b4630", depth=.45)
    f.line([(104, 150), (121, 148)], "#d9b16a", 2.2)
    for y in (158, 166, 174):
        f.line([(106, y), (119, y - 1)], "#4a2f20", 1.3, alpha=.7)
    f.shape([(53, 152), (107, 152), (108, 162), (80, 166), (52, 162)], "#5a3b29")
    f.shape([(74, 151), (86, 151), (86, 165), (74, 165)], "#d0a04a", curve=False)
    f.line([(50, 160), (44, 182), (52, 192)], "#5a3b29", 2.6)
    f.shape([(40, 180), (58, 180), (59, 198), (41, 198)], "#7a5236", curve=False)
    # A long dark scarf, blown to one side and left there.
    f.shape([(100, 104), (122, 116), (134, 142), (130, 168), (120, 160), (114, 138), (98, 122)], "#34506a")
    for k in range(4):
        f.line([(121 + k * 3, 163 + k), (121 + k * 3, 171 + k)], "#4d6f8c", 1.5)
    f.shape([(52, 99), (80, 109), (108, 99), (111, 111), (94, 121), (80, 124), (66, 121), (49, 111)], "#3d5d7a")
    f.line([(56, 106), (80, 115), (104, 106)], "#24394d", 1.6, alpha=.7)
    face(f, skin, "#6f8f86", "#8a6a3a", kind=1.2, freckles=True)
    plait = f.shape([(56, 74), (48, 90), (45, 112), (50, 132), (57, 140), (61, 124), (60, 104), (63, 88)], "#d8b468")
    for y in range(92, 136, 9):
        f.line([(46, y + 3), (54, y), (62, y + 4)], "#94702f", 1.6, clip=plait, alpha=.8)
    f.line([(48, 131), (60, 132)], "#3d5d7a", 3.4)
    hair = f.shape([(52, 80), (46, 62), (51, 42), (64, 29), (84, 25), (104, 33), (115, 52), (111, 74), (106, 84), (104, 64), (97, 50), (86, 58), (78, 46), (68, 58), (60, 60), (57, 72)], "#dcb86c", depth=.44)
    strands(f, hair, "#9a7434", "#f6dfa2", [[(82, 27), (66, 38), (54, 62)], [(86, 27), (80, 40), (72, 54)], [(90, 28), (104, 44), (109, 66)], [(84, 27), (92, 40), (94, 52)], [(78, 27), (60, 42), (52, 60)]])
    # Two strands that the wind has given up on.
    f.line([(84, 27), (92, 17), (103, 17)], "#1a1414", 4)
    f.line([(84, 27), (92, 18), (102, 18)], "#dcb86c", 2.2)
    pin(f, 66, 128)
    return f.image()


def osric():
    f = Figure()
    skin = "#e2c0a4"
    boots(f, "#26232a")
    legs(f, "#33363f")
    coat = f.shape([(56, 103), (104, 103), (109, 146), (117, 194), (121, 226), (99, 231), (86, 192), (80, 178), (74, 192), (61, 231), (39, 226), (43, 194), (51, 146)], "#2f5a4a")
    folds(f, coat, "#17332a", [60, 68, 93, 101], 150, 226)
    f.shape([(68, 106), (92, 106), (90, 158), (80, 164), (70, 158)], "#ece6d8", depth=.22)
    for y in (120, 132, 144):
        f.oval(80, y, 2.1, 2.1, "#c9a04e", outline=False)
    sleeves(f, "#376957", skin, "#c9a04e", "#efe9dc")
    for s in (-1, 1):
        f.line([(80 + s * 11, 106), (80 + s * 13, 150), (80 + s * 9, 176)], "#c9a04e", 2.2)
        f.shape([(80 + s * 17, 101), (80 + s * 34, 105), (80 + s * 40, 117), (80 + s * 26, 120)], "#284d40", depth=.5)
        f.line([(80 + s * 20, 114), (80 + s * 38, 116)], "#c9a04e", 1.7)
    f.shape([(60, 100), (80, 110), (100, 100), (98, 114), (88, 120), (80, 116), (72, 120), (62, 114)], "#f4efe4", depth=.2)
    f.shape([(75, 113), (85, 113), (83, 124), (77, 124)], "#8a2f3a")
    face(f, skin, "#5f7f5a", "#2b2026", kind=-.3, lids=.7)
    hair = f.shape([(55, 72), (51, 54), (57, 37), (72, 27), (92, 27), (107, 38), (110, 56), (106, 72), (104, 58), (98, 46), (84, 41), (70, 44), (60, 54), (57, 64)], "#2c2630", depth=.5)
    strands(f, hair, "#14101a", "#6b6478", [[(64, 36), (80, 31), (98, 40)], [(60, 42), (78, 35), (102, 46)], [(58, 50), (74, 39), (94, 42)], [(68, 31), (86, 28), (104, 40)]])
    pin(f, 97, 126)
    return f.image()


def pell():
    f = Figure()
    skin = "#a8744f"
    boots(f, "#57422f")
    legs(f, "#5f5a4a")
    tunic = f.shape([(55, 106), (105, 106), (112, 150), (116, 190), (114, 204), (80, 210), (46, 204), (44, 190), (48, 150)], "#77865f")
    folds(f, tunic, "#47543a", [62, 71, 90, 98], 158, 206)
    sleeves(f, "#83936a", skin, "#5d6b48")
    f.shape([(52, 158), (108, 158), (109, 168), (80, 172), (51, 168)], "#6a4b34")
    # A satchel meant for somebody a good deal bigger.
    f.line([(100, 108), (76, 144), (44, 184)], "#5a3e2b", 3.6)
    f.shape([(24, 172), (62, 168), (66, 206), (46, 214), (26, 208)], "#8c643f")
    f.shape([(22, 171), (63, 167), (62, 188), (44, 193), (25, 189)], "#a37748")
    f.shape([(28, 172), (34, 150), (42, 152), (40, 172)], "#e6dcc2", depth=.2)
    f.shape([(40, 170), (44, 156), (53, 158), (52, 170)], "#d9cba6", depth=.2)
    # Half of Pell is scarf.
    scarf = f.shape([(46, 96), (80, 103), (114, 96), (119, 112), (108, 124), (80, 130), (52, 124), (41, 112)], "#b6563f", soft=9)
    for x in range(50, 114, 10):
        f.line([(x, 98), (x - 3, 126)], "#e0b98a", 2.0, clip=scarf, alpha=.75)
    tail = f.shape([(88, 120), (106, 118), (110, 158), (104, 176), (92, 175), (90, 150)], "#b6563f")
    for y in (132, 145, 158):
        f.line([(88, y), (110, y - 2)], "#e0b98a", 2.0, clip=tail, alpha=.75)
    face(f, skin, "#5b4630", "#3a2820", kind=2.2)
    for x, y, r in [(55, 66, 9), (52, 53, 10), (58, 40, 11), (70, 31, 11), (84, 28, 12), (98, 34, 11), (107, 46, 11), (108, 60, 9), (66, 47, 9), (79, 43, 10), (93, 47, 9)]:
        f.oval(x, y, r, r * .95, "#6d4a30", depth=.6, soft=6)
        f.line([(x - r * .5, y - r * .1), (x - r * .1, y - r * .5), (x + r * .4, y - r * .3)], "#b18455", 1.4, alpha=.7)
    pin(f, 72, 142)
    return f.image()


def extra(which):
    f = Figure()
    one = which == 0
    skin = "#8a5a3e" if one else "#deb090"
    boots(f, "#3d3230")
    legs(f, "#4b4653" if one else "#514b42")
    main, dark = ("#7a4a6a", "#472840") if one else ("#5d6b7c", "#364250")
    coat = f.shape([(57, 104), (103, 104), (108, 146), (114, 190), (117, 214), (80, 220), (43, 214), (46, 190), (52, 146)], main)
    folds(f, coat, dark, [62, 71, 90, 98], 152, 214)
    f.line([(80, 112), (80, 214)], dark, 2.0, clip=coat, alpha=.7)
    sleeves(f, dim(main, 1.1), skin, dark)
    f.shape([(53, 154), (107, 154), (108, 163), (80, 167), (52, 163)], "#4a3428")
    f.shape([(57, 100), (80, 110), (103, 100), (105, 112), (80, 121), (55, 112)], "#d8cdb6" if one else "#b9a06a")
    face(f, skin, "#4f3b2a" if one else "#6d8aa0", "#1e171c" if one else "#9c5a30", kind=.8 if one else 1.6)
    if one:
        hair = f.shape([(48, 92), (45, 62), (54, 38), (72, 27), (92, 28), (108, 40), (115, 64), (112, 92), (104, 94), (104, 62), (92, 50), (72, 50), (57, 62), (57, 94)], "#241d28", depth=.5)
        strands(f, hair, "#100c14", "#5f5468", [[(80, 29), (62, 44), (52, 82)], [(84, 29), (102, 44), (109, 82)], [(82, 29), (80, 42), (74, 50)]])
    else:
        hair = f.shape([(54, 68), (50, 52), (57, 36), (68, 30), (76, 22), (86, 29), (98, 27), (104, 38), (111, 50), (107, 68), (102, 56), (90, 50), (78, 54), (66, 50), (58, 58)], "#b9662f", depth=.45)
        strands(f, hair, "#7a3d18", "#e79a58", [[(74, 26), (64, 38), (56, 54)], [(84, 30), (92, 40), (104, 54)], [(80, 28), (80, 42), (78, 52)]])
    pin(f, 66, 130)
    return f.image()


def pigeon_body():
    """A kestrel, seen from the side and facing right. The wings are separate."""
    f = Figure(150, 96)
    f.shape([(4, 60), (34, 46), (52, 50), (50, 62), (34, 68), (8, 72)], "#8f9db0", depth=.4)
    for k in range(3):
        f.line([(8, 62 + k * 3), (42, 52 + k * 4)], "#3c4453", 1.4, alpha=.8)
    f.shape([(4, 60), (13, 56), (14, 71), (6, 72)], "#2b2f3a", outline=False, depth=.2)
    f.shape([(40, 50), (66, 36), (94, 34), (112, 44), (110, 60), (92, 70), (66, 70), (46, 64)], "#b8703c", soft=11, depth=.42)
    belly = f.shape([(62, 60), (88, 54), (110, 52), (108, 62), (90, 71), (66, 70)], "#ecd9b4", outline=False, depth=.3)
    r = np.random.default_rng(6)
    for _ in range(34):
        x, y = r.uniform(50, 108), r.uniform(40, 68)
        if f.a[int(y), int(x)]:
            f.line([(x, y), (x - 3.4, y + 1.5)], "#4a2a1c", 1.7, alpha=.85)
    f.oval(112, 36, 17, 16, "#8b9bb4", soft=9, depth=.42)
    f.shape([(104, 42), (122, 40), (124, 50), (110, 54)], "#ecdfc6", outline=False, depth=.2)
    f.line([(119, 41), (116, 50)], "#2b2f3a", 2.6)
    f.shape([(126, 33), (136, 36), (138, 45), (131, 42), (125, 42)], "#3d4250", depth=.5)
    f.shape([(124, 34), (130, 34), (129, 40), (124, 40)], "#e9b64a", outline=False, depth=.2)
    f.oval(119, 33, 4.6, 4.6, "#e9b64a", outline=False, depth=0)
    f.oval(119.4, 33, 3.5, 3.7, "#17131a", outline=False, depth=0)
    f.oval(118, 31.6, 1.2, 1.2, "#ffffff", outline=False, depth=0)
    for x in (78, 88):
        f.line([(x, 69), (x - 2, 80), (x + 5, 84)], "#1a1414", 4)
        f.line([(x, 69), (x - 2, 79), (x + 4, 83)], "#e0aa44", 2.2)
    return f.image(.82)


def pigeon_wing():
    """Raised wing; its shoulder is at (84, 108)."""
    f = Figure(130, 120)
    for i in range(7):
        a = -2.62 + i * .17
        tip = (84 + np.cos(a) * (104 - i * 4), 108 + np.sin(a) * (104 - i * 4))
        m = ((84 + tip[0]) / 2, (108 + tip[1]) / 2)
        n = np.array([-np.sin(a), np.cos(a)]) * 9
        f.shape([(84, 108), (m[0] + n[0], m[1] + n[1]), tip, (m[0] - n[0], m[1] - n[1])], "#3e434f", depth=.5, soft=4)
    cover = f.shape([(92, 112), (72, 110), (40, 84), (34, 62), (56, 52), (78, 50), (96, 74), (100, 98)], "#b8703c", depth=.45, soft=9)
    for x, y in ((50, 66), (62, 62), (74, 62), (58, 76), (70, 74), (82, 74), (70, 88), (82, 88)):
        f.line([(x, y), (x + 5, y + 4)], "#4a2a1c", 2.6, clip=cover, alpha=.85)
    return f.image(.82)


def lynx():
    f = Figure(150, 150)
    fur = "#b9bcc4"
    f.shape([(104, 138), (128, 132), (136, 118), (142, 122), (138, 138), (120, 146), (100, 146)], fur)
    body = f.shape([(44, 146), (46, 104), (58, 78), (80, 70), (102, 84), (118, 112), (120, 146)], fur, soft=14, depth=.4)
    f.shape([(84, 146), (82, 122), (96, 106), (116, 114), (122, 134), (118, 147)], dim(fur, .95), soft=10)
    for x in (50, 68):
        f.shape([(x - 7, 112), (x + 8, 110), (x + 8, 140), (x + 10, 147), (x - 11, 147), (x - 8, 138)], dim(fur, 1.05), soft=6)
    r = np.random.default_rng(3)
    for _ in range(60):
        x, y = r.uniform(50, 116), r.uniform(82, 140)
        if body[int(y), int(x)]:
            f.line([(x, y), (x + 3, y + 2)], "#737884", 2.0, alpha=.6)
    f.shape([(34, 74), (38, 92), (54, 102), (72, 96), (80, 78)], "#e4e2dc", depth=.3)
    for s, x in ((-1, 40), (1, 72)):
        f.shape([(x - 10, 46), (x - 2 + s * 5, 14), (x + 10, 42)], fur, curve=False)
        f.shape([(x - 4, 42), (x - 1 + s * 4, 24), (x + 5, 40)], "#8a6f72", curve=False, outline=False)
        f.line([(x - 2 + s * 5, 16), (x - 2 + s * 8, 4)], "#17141a", 3.0)
    f.shape([(28, 62), (34, 42), (56, 34), (78, 42), (84, 62), (74, 80), (56, 88), (38, 80)], fur, soft=12, depth=.36)
    f.shape([(42, 70), (56, 64), (70, 70), (66, 82), (56, 86), (46, 82)], "#f0ede6", outline=False, depth=.2)
    for x in (43, 69):
        f.oval(x, 59, 6, 4.6, "#17141a", outline=False, depth=0)
        f.oval(x, 59, 4.8, 3.6, "#e2c64a", outline=False, depth=0)
        f.oval(x, 59, 1.3, 3.4, "#17141a", outline=False, depth=0)
    f.shape([(51, 68), (61, 68), (56, 74)], "#6a4448", curve=False, outline=False)
    for pts in ([(50, 40), (52, 50)], [(56, 38), (56, 48)], [(62, 40), (60, 50)]):
        f.line(pts, "#5d626e", 2.2)
    f.shape([(40, 90), (56, 99), (74, 92), (76, 100), (56, 108), (38, 98)], "#c9a04e", depth=.5)
    f.shape([(51, 102), (61, 102), (60, 114), (52, 114)], "#e9c97a", curve=False)
    return f.image(.8)


def tortoise():
    f = Figure(130, 84)
    skin = "#8d8a5c"
    for x in (34, 86):
        f.shape([(x - 10, 58), (x + 12, 58), (x + 13, 80), (x - 11, 80)], skin, depth=.35)
    f.shape([(100, 50), (114, 40), (126, 42), (128, 54), (118, 62), (100, 64)], skin, depth=.35)
    f.oval(118, 48, 2.6, 2.8, "#17131a", outline=False, depth=0)
    f.oval(117.4, 47, .9, .9, "#ffffff", outline=False, depth=0)
    f.line([(127, 56), (116, 57)], "#4c4a30", 1.4)
    f.shape([(8, 62), (2, 66), (12, 70)], skin)
    shell = f.shape([(10, 64), (18, 36), (40, 18), (66, 14), (90, 24), (104, 46), (106, 64), (58, 70)], "#7b6240", soft=14, depth=.44)
    for x, y, s in ((40, 40, 15), (66, 34, 17), (90, 46, 13), (28, 56, 11), (56, 58, 13), (80, 60, 12)):
        pts = [(x + s * np.cos(k * np.pi / 3), y + s * .76 * np.sin(k * np.pi / 3)) for k in range(6)]
        m = f.mask(pts, False) & shell
        f.fill(m, "#9a7d50", outline=False, soft=5, depth=.5)
    for x, y in ((36, 20), (50, 13), (64, 11), (78, 15)):
        f.oval(x, y, 9, 5, "#6f8a45", depth=.4)
    for x in (46, 60, 71):
        f.line([(x, 12), (x + 2, 1)], "#4f7038", 2.0)
        f.oval(x + 2, 2.6, 2.4, 2.2, "#f0d9e2", outline=False, depth=0)
    return f.image(.85)


# --- The academy -------------------------------------------------------------------
def courses(f, m, color, rows, seed, wide=26, joint=.62):
    """Lay cut stone over an area: uneven blocks, light from the upper left."""
    r = np.random.default_rng(seed)
    f.fill(m, color, soft=8, depth=.16, blot=.03)
    ys, xs = np.where(m)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    tall = (y1 - y0) / rows
    for i in range(rows):
        a, b = int(y0 + i * tall), int(y0 + (i + 1) * tall)
        x = x0 - r.uniform(0, wide)
        while x < x1:
            w = wide * r.uniform(.7, 1.35)
            p, q = int(max(x, x0)), int(min(x + w, x1))
            if q - p > 1:
                block = np.zeros_like(m)
                block[a:b, p:q] = True
                block &= m
                f.c[block] *= r.uniform(.84, 1.12) * np.array([1 + r.normal(0, .02), 1, 1 + r.normal(0, .03)])
                for sl, k in (((slice(a, a + 2), slice(p, q)), 1.20), ((slice(b - 2, b), slice(p, q)), .78), ((slice(a, b), slice(p, p + 2)), 1.10), ((slice(a, b), slice(q - 2, q)), .84)):
                    e = np.zeros_like(m)
                    e[sl] = True
                    f.c[e & m] *= k
                edge = np.zeros_like(m)
                edge[b - 1:b, p:q] = True
                edge[a:b, q - 1:q] = True
                f.c[edge & m] *= joint
            x += w


def bell(f, x, y, s, color=BRASS, swing=0):
    """A bell hanging from (x, y); s is its height."""
    P = lambda pts: [(x + a * s + swing * b * s, y + b * s) for a, b in pts]
    f.oval(x + swing * s * .98, y + s * .98, s * .11, s * .10, dim(color, .7))
    f.shape(P([(-.14, .06), (.14, .06), (.26, .22), (.32, .55), (.50, .88), (.50, .95), (-.50, .95), (-.50, .88), (-.32, .55), (-.26, .22)]), color, soft=max(4, int(s * .2)), depth=.55)
    f.tint(f.stroke_mask(P([(-.46, .84), (0, .87), (.46, .84)]), max(1.4, s * .035)), dim(color, .55), .8)
    f.tint(f.stroke_mask(P([(-.27, .30), (0, .32), (.27, .30)]), max(1.2, s * .03)), dim(color, .6), .7)
    f.tint(f.stroke_mask(P([(-.18, .18), (-.22, .5), (-.34, .82)]), max(1.4, s * .05)), dim(color, 1.45), .6)


def hall_front():
    """Two wings borrowed from the lab, with a stone bell tower between them."""
    w, h = 620, 520
    f = Cell(w, h)
    props = Image.open(ROOT / "assets/woodland/props.webp").convert("RGBA")
    lab = np.array(props.crop((362 + 23, 362 + 39, 362 + 23 + 305, 362 + 39 + 284))).astype(np.float32)
    # Everything left of the workbench: roof, gable and door.
    wing = lab[:, :236].copy()
    wing[170:, 214:] = 0
    wing[:86, 200:] = 0
    wing[86:100, 218:] = 0
    top = h - 8 - wing.shape[0]
    for flip, x in ((False, 26), (True, w - 26 - wing.shape[1])):
        im = wing[:, ::-1] if flip else wing
        a = im[..., 3] > 127
        view = f.c[top:top + im.shape[0], x:x + im.shape[1]]
        view[a] = im[..., :3][a] * (.94 if flip else 1.0)
        f.a[top:top + im.shape[0], x:x + im.shape[1]] |= a
    cx = w / 2
    # The tower's sides, buttresses and a broad stair.
    tower = f.mask([(cx - 78, h - 22), (cx - 74, 150), (cx + 74, 150), (cx + 78, h - 22)], False)
    courses(f, tower, "#8b8782", 17, 5, 30)
    for s in (-1, 1):
        b = f.mask([(cx + s * 70, h - 20), (cx + s * 66, 236), (cx + s * 82, 222), (cx + s * 90, 236), (cx + s * 98, h - 20)], False)
        courses(f, b, "#77736f", 13, 8 + s, 24)
    belt = f.mask([(cx - 86, 262), (cx - 84, 248), (cx + 84, 248), (cx + 86, 262)], False)
    f.fill(belt, "#a29c92", soft=5, depth=.4)
    cornice = f.mask([(cx - 88, 156), (cx - 82, 138), (cx + 82, 138), (cx + 88, 156)], False)
    f.fill(cornice, "#a29c92", soft=5, depth=.45)
    # The belfry, open on this side.
    arch = [(cx - 40, 240)] + [(cx + 40 * np.cos(a), 196 + 32 * np.sin(a)) for a in np.linspace(np.pi, 2 * np.pi, 16)] + [(cx + 40, 240)]
    f.fill(f.mask(arch, False), "#1a1b24", soft=2, depth=0, grain=.02, blot=0)
    rim = [(cx + (p[0] - cx) * 1.16, 204 + (p[1] - 204) * 1.16) for p in arch]
    m = f.mask(rim, False) & ~grow(f.mask(arch, False), 2)
    courses(f, m, "#a8a196", 4, 12, 18)
    f.stroke([(cx - 38, 178), (cx + 38, 178)], "#5f4430", 7, False)
    bell(f, cx, 178, 50)
    # Slate roof, copper ridge and the rod that the storms come for.
    roof = f.mask([(cx - 98, 142), (cx, 28), (cx + 98, 142)], False)
    f.fill(roof, "#56617a", soft=8, depth=.3)
    r = np.random.default_rng(2)
    for i in range(10):
        y = 40 + i * 10.4
        half = (y - 28) / 114 * 98
        for k in np.arange(-half, half, 12):
            x = cx + k + (i % 2) * 6
            s = f.mask([(x, y), (x + 11, y), (x + 11, y + 12), (x + 5.5, y + 14), (x, y + 12)], False) & roof
            f.c[s] *= r.uniform(.84, 1.16)
            e = f.stroke_mask([(x, y + 12), (x + 5.5, y + 14), (x + 11, y + 12)], 1.4, False) & roof
            f.c[e] *= .5
    for s in (-1, 1):
        f.stroke([(cx + s * 2, 27), (cx + s * 100, 143)], COPPER, 7, False, soft=3, depth=.6)
    f.stroke([(cx, 30), (cx, 3)], COPPER, [6, 4, 3], False, soft=2)
    f.oval(cx, 24, 7, 7, BRASS, depth=.6)
    f.oval(cx, 5, 4, 4, BRASS, depth=.6)
    # The copper line runs down the wall, all the way to the ground.
    f.stroke([(cx + 60, 146), (cx + 62, 246), (cx + 62, 300), (cx + 63, h - 24)], "#a5683b", 4, False, soft=2, depth=.5)
    for y in (200, 290, 360, 430):
        f.oval(cx + 62, y, 5, 4, BRASS, depth=.5)
    # Doors tall enough for somebody's beast.
    door = [(cx - 42, h - 30)] + [(cx + 42 * np.cos(a), 352 + 46 * np.sin(a)) for a in np.linspace(np.pi, 2 * np.pi, 18)] + [(cx + 42, h - 30)]
    frame = [(cx + (p[0] - cx) * 1.30, 400 + (p[1] - 400) * 1.13) for p in door]
    courses(f, f.mask(frame, False), "#a8a196", 9, 15, 20)
    wood = f.fill(f.mask(door, False), "#6b4630", soft=5, depth=.3)
    for x in np.arange(cx - 42, cx + 42, 10.5):
        f.c[f.stroke_mask([(x, 300), (x, h)], 1.5, False) & wood] *= .55
    for y in (372, 424, 470):
        f.fill(f.stroke_mask([(cx - 41, y), (cx + 41, y)], 6, False) & wood, "#8a8f98", soft=3, depth=.5)
    f.c[f.stroke_mask([(cx, 300), (cx, h)], 2.6, False) & wood] *= .25
    for s in (-1, 1):
        f.oval(cx + s * 9, 438, 4.4, 5, BRASS, depth=.6)
    # A round window above, with a bell in leaded glass.
    f.oval(cx, 280, 24, 24, "#a8a196", depth=.5)
    f.oval(cx, 280, 19, 19, "#ffc766", depth=.15)
    for k in range(4):
        a = k * np.pi / 4
        f.tint(f.stroke_mask([(cx - 19 * np.cos(a), 280 - 19 * np.sin(a)), (cx + 19 * np.cos(a), 280 + 19 * np.sin(a))], 2, False), "#4a3424", .95)
    f.oval(cx, 280, 6, 6, "#4a3424", outline=False)
    for i, (half, y) in enumerate(((60, h - 31), (72, h - 20), (84, h - 9))):
        f.fill(f.mask([(cx - half, y), (cx + half, y), (cx + half + 3, y + 11), (cx - half - 3, y + 11)], False), ["#a29c94", "#96908a", "#8a847e"][i], soft=4, depth=.5)
    for s in (-1, 1):
        x = cx + s * 58
        f.fill(f.mask([(x - 15, 268), (x + 15, 268), (x + 15, 352), (x, 366), (x - 15, 352)], False), "#3d5470", soft=5, depth=.35)
        f.tint(f.stroke_mask([(x - 12, 346), (x, 358), (x + 12, 346)], 2, False), "#d3a552", .9)
        bell(f, x, 288, 26, "#d3a552")
        f.stroke([(x - 18, 267), (x + 18, 267)], COPPER, 4, False, soft=2)
    # Ivy has started on one corner.
    for i in range(150):
        u = r.uniform(0, 1)
        x, y = cx - 96 + r.normal(0, 7) + u * 8, h - 24 - u * 190
        f.oval(x, y, r.uniform(2.5, 5), r.uniform(2, 4), ["#6f8446", "#56703a", "#8a9a52"][i % 3], outline=i % 4 == 0, depth=.4, soft=3)
    return f.image(.9)


def notice():
    f = Cell(96, 110)
    for x in (18, 78):
        f.stroke([(x, 24), (x, 108)], "#6b4a33", 7, False, soft=3)
    f.shape([(8, 20), (88, 20), (88, 74), (8, 74)], "#7d5a3c", curve=False, soft=4)
    f.shape([(4, 22), (48, 6), (92, 22), (88, 27), (48, 13), (8, 27)], "#56617a", curve=False, soft=3)
    f.shape([(18, 30), (52, 28), (53, 66), (19, 67)], "#e8dcc0", curve=False, depth=.15, soft=3)
    f.shape([(58, 32), (80, 31), (80, 56), (58, 57)], "#d9cba6", curve=False, depth=.15, soft=3)
    for i in range(5):
        f.tint(f.stroke_mask([(23, 36 + i * 6), (48 - i % 2 * 8, 35.5 + i * 6)], 1.5, False), "#6b5d48", .8)
    for i in range(3):
        f.tint(f.stroke_mask([(62, 38 + i * 6), (76, 37.6 + i * 6)], 1.5, False), "#6b5d48", .8)
    return f.image()


# --- The Trial Hall ------------------------------------------------------------------
def tile():
    """Dark slate flags with copper let into some of the joints."""
    r = np.random.default_rng(31)
    s = 252
    im = np.zeros((s, s, 3), np.float32)
    n = noise(s, s, 1.0, r) * .030 + noise(s, s, 9, r) * .05
    for i in range(3):
        for j in range(3):
            x, y = j * 84, i * 84
            tone = hexc(["#57606d", "#4d5662", "#626a74"][(i * 2 + j) % 3]) * r.uniform(.93, 1.07)
            yy, xx = np.mgrid[0:84, 0:84].astype(np.float32)
            edge = np.minimum(np.minimum(xx, 83 - xx), np.minimum(yy, 83 - yy))
            k = np.clip(1 + .10 * (42 - yy) / 42 + .05 * (42 - xx) / 42, .8, 1.2)
            k = np.where(edge < 5, np.where((yy < 5) | (xx < 5), 1.24, .76), k)
            k = np.where(edge < 2, .34, k)
            im[y:y + 84, x:x + 84] = tone * k[..., None]
    for _ in range(9):
        x, y = r.uniform(0, s, 2)
        a = r.uniform(0, 6.28)
        for step in range(int(r.uniform(14, 44))):
            im[int(y) % s, int(x) % s] *= .62
            im[(int(y) + 1) % s, int(x) % s] *= 1.12
            x += np.cos(a)
            y += np.sin(a)
            a += r.normal(0, .25)
    return im * (1 + n)[..., None]


def wall(window):
    """Pale dressed stone over a brass rail, with or without tall glass."""
    f = Cell(252, 168)
    m = np.ones((168, 252), bool)
    courses(f, m, "#8f8d90", 6, 41 if window else 40, 42)
    f.c[:10] *= np.linspace(1.35, 1.1, 10)[:, None, None]
    band = np.zeros_like(m)
    band[116:126] = True
    f.fill(band, "#a5713e", soft=4, depth=.6, outline=False)
    f.c[114:116] = INK
    f.c[126:128] = INK
    skirt = np.zeros_like(m)
    skirt[128:168] = True
    f.fill(skirt, "#545b68", soft=6, depth=.25, outline=False)
    for x in range(0, 252, 42):
        f.c[128:168, x:x + 2] *= .4
        f.c[128:168, x + 2:x + 4] *= 1.25
        f.oval(x + 21, 121, 3, 3, "#dca55c", outline=False, depth=.6)
    f.c[160:168] *= .6
    if window:
        for cx in (42, 126, 210):
            arch = [(cx - 24, 108)] + [(cx + 24 * np.cos(a), 36 + 26 * np.sin(a)) for a in np.linspace(np.pi, 2 * np.pi, 16)] + [(cx + 24, 108)]
            f.fill(f.mask([(cx + (p[0] - cx) * 1.22, 66 + (p[1] - 66) * 1.13) for p in arch], False), "#a9a6a6", soft=5, depth=.5)
            glass = f.fill(f.mask(arch, False), "#5f7f98", soft=3, depth=.1)
            yy = np.mgrid[0:168, 0:252][0]
            f.c[glass] *= (1.25 - .5 * (yy - 10) / 98)[glass][:, None]
            for k in (-8, 8):
                f.tint(f.stroke_mask([(cx + k, 8), (cx + k, 108)], 2.4, False) & glass, "#2c2a30", .95)
            for y in (36, 60, 84):
                f.tint(f.stroke_mask([(cx - 24, y), (cx + 24, y)], 2.4, False) & glass, "#2c2a30", .95)
    return f.c.copy()


def gate():
    """Brass bars in a stone frame. Drawn as a whole, then lowered or raised."""
    f = Cell(208, 168)
    f.shape([(4, 6), (204, 6), (204, 24), (4, 24)], "#a5713e", curve=False, soft=5, depth=.6)
    f.shape([(4, 146), (204, 146), (204, 164), (4, 164)], "#a5713e", curve=False, soft=5, depth=.6)
    for x in range(14, 208, 20):
        f.stroke([(x, 22), (x, 148)], "#c08a4c", 8, False, soft=4, depth=.7)
    f.shape([(4, 78), (204, 78), (204, 92), (4, 92)], "#a5713e", curve=False, soft=5, depth=.6)
    f.oval(104, 85, 22, 22, "#8f5a30", depth=.5)
    bell(f, 104, 70, 28, "#e0b25e")
    return f.image(.9)


def count_arch():
    """The arch that rings once for everything a beast carries."""
    f = Cell(300, 280)
    for s in (-1, 1):
        p = f.mask([(150 + s * 96, 276), (150 + s * 96, 110), (150 + s * 140, 110), (150 + s * 140, 276)], False)
        courses(f, p, "#96949a", 7, 50 + s, 30)
        f.shape([(150 + s * 90, 276), (150 + s * 92, 262), (150 + s * 144, 262), (150 + s * 146, 276)], "#a9a7aa", curve=False, soft=5)
        f.stroke([(150 + s * 118, 112), (150 + s * 118, 262)], COPPER, 6, False, soft=3, depth=.6)
    outer = [(6, 116)] + [(150 + 144 * np.cos(a), 116 + 104 * np.sin(a)) for a in np.linspace(np.pi, 2 * np.pi, 28)] + [(294, 116)]
    inner = [(246, 116)] + [(150 + 96 * np.cos(a), 116 + 60 * np.sin(a)) for a in np.linspace(2 * np.pi, np.pi, 28)] + [(54, 116)]
    courses(f, f.mask(outer + inner, False), "#96949a", 5, 55, 34)
    f.tint(f.stroke_mask([(150 + 120 * np.cos(a), 116 + 82 * np.sin(a)) for a in np.linspace(np.pi, 2 * np.pi, 28)], 5, False), COPPER, .95)
    bell(f, 150, 54, 50)
    return f.image(.9)


def plate():
    f = Cell(120, 76)
    f.oval(60, 40, 56, 32, "#7c6248", depth=.5, soft=6)
    f.oval(60, 37, 50, 28, "#b27b45", depth=.45, soft=7)
    f.tint(f.stroke_mask([(60 + 38 * np.cos(a), 37 + 20 * np.sin(a)) for a in np.linspace(0, 6.3, 40)], 2.2, False), "#6d4526", .9)
    bell(f, 60, 24, 26, "#dcae60")
    return f.image(.9)


def post():
    """Copper post with a glass head, waiting for a spark."""
    f = Cell(72, 132)
    f.shape([(8, 128), (12, 112), (60, 112), (64, 128)], "#6b7280", curve=False, soft=5, depth=.5)
    f.stroke([(36, 114), (36, 52)], COPPER, [15, 11, 12], False, soft=5, depth=.65)
    for y in range(60, 110, 8):
        f.stroke([(27, y), (45, y + 2)], "#d08f58", 4, False, soft=2, depth=.5)
    f.oval(36, 48, 15, 6, BRASS, depth=.5)
    f.oval(36, 28, 19, 20, "#8fb7c6", depth=.35, soft=8)
    f.oval(29, 21, 5, 6, "#eafaff", outline=False, depth=0)
    f.stroke([(36, 46), (36, 26)], "#d08f58", 3, False, soft=1)
    f.oval(36, 8, 6, 5, BRASS, depth=.5)
    return f.image(.9)


def jar():
    f = Cell(84, 132)
    f.shape([(8, 128), (12, 114), (72, 114), (76, 128)], "#6b7280", curve=False, soft=5, depth=.5)
    f.shape([(16, 116), (13, 54), (24, 38), (60, 38), (71, 54), (68, 116)], "#9fc4d0", soft=10, depth=.34)
    foil = f.mask([(16, 116), (14, 76), (70, 76), (68, 116)], False)
    f.fill(foil, "#b27b45", soft=8, depth=.5, outline=False)
    f.tint(f.stroke_mask([(22, 54), (20, 74)], 5), "#f2fcff", .8)
    f.shape([(22, 40), (24, 26), (60, 26), (62, 40)], "#7a5236", curve=False, soft=4)
    f.stroke([(42, 28), (42, 12)], COPPER, 5, False, soft=2)
    f.oval(42, 9, 8, 7, BRASS, depth=.6)
    return f.image(.9)


def vane():
    """Frame of the wind wheel; its blades turn in code around (80, 62)."""
    f = Cell(160, 190)
    for s in (-1, 1):
        f.stroke([(80 + s * 46, 186), (80 + s * 12, 66)], "#5f6672", [11, 8], False, soft=4, depth=.5)
    f.stroke([(44, 150), (116, 150)], "#5f6672", 8, False, soft=3, depth=.5)
    f.stroke([(80, 62), (80, 186)], COPPER, 7, False, soft=3, depth=.6)
    f.shape([(28, 188), (32, 176), (128, 176), (132, 188)], "#737a86", curve=False, soft=5)
    return f.image(.9)


def tube():
    """The brass end of a speaking tube, bolted to the wall."""
    f = Cell(70, 120)
    f.stroke([(36, -6), (36, 62), (30, 84)], BRASS, [13, 13, 13], soft=5, depth=.6)
    f.shape([(20, 78), (38, 76), (60, 96), (54, 114), (20, 116), (4, 102)], BRASS, soft=7, depth=.55)
    f.oval(31, 104, 20, 10, "#2a2024", depth=.1)
    for y in (16, 48):
        f.stroke([(22, y), (50, y)], "#8f6a34", 6, False, soft=2)
    return f.image(.9)


def pit():
    """The hollow bell in the middle of the building, mouth up."""
    f = Cell(280, 130)
    f.oval(140, 76, 134, 50, "#6b7280", depth=.5, soft=8)
    f.oval(140, 70, 120, 42, "#a5713e", depth=.6, soft=8)
    f.oval(140, 68, 104, 34, "#3a3038", depth=-.4, soft=10)
    f.oval(140, 76, 70, 20, "#8f5a30", depth=.3, soft=8)
    for k in range(4):
        a = -np.pi / 2 + (k - 1.5) * .5
        f.oval(140 + 127 * np.cos(a) * .99, 73 + 46 * np.sin(a), 6, 4.6, "#e0b25e", depth=.6)
    return f.image(.9)


def glass_bits():
    f = Cell(170, 74)
    r = np.random.default_rng(9)
    for i in range(19):
        x, y, s = r.uniform(16, 154), r.uniform(20, 62), r.uniform(6, 15)
        a = r.uniform(0, 6.28)
        pts = [(x + s * np.cos(a + k * 2.1) * (1 + .4 * (k == 0)), y + s * .6 * np.sin(a + k * 2.1)) for k in range(3)]
        f.shape(pts, ["#9cc3d2", "#c4e2ea", "#7ba5b8"][i % 3], curve=False, soft=3, depth=.5)
    f.stroke([(20, 56), (84, 30), (150, 44)], "#4a4f5a", 6, False, soft=3)
    f.stroke([(62, 64), (92, 22)], "#4a4f5a", 5, False, soft=3)
    return f.image()


def stair_door():
    """Shut, chained, and not for today."""
    f = Cell(190, 190)
    arch = [(20, 186)] + [(95 + 75 * np.cos(a), 84 + 74 * np.sin(a)) for a in np.linspace(np.pi, 2 * np.pi, 20)] + [(170, 186)]
    courses(f, f.mask([(95 + (p[0] - 95) * 1.18, 110 + (p[1] - 110) * 1.10) for p in arch], False), "#a09ea2", 8, 70, 24)
    d = f.fill(f.mask(arch, False), "#3c4250", soft=7, depth=.35)
    f.c[f.stroke_mask([(95, 0), (95, 190)], 3, False) & d] *= .3
    for x, y in [(x, y) for x in (40, 68, 122, 150) for y in (74, 104, 134, 164)]:
        f.oval(x, y, 3.6, 3.6, "#7d8492", outline=False, depth=.6)
    for pts in ([(26, 86), (95, 122), (166, 84)], [(26, 154), (95, 124), (166, 152)]):
        p = smooth(pts, False, 9)
        for i, q in enumerate(p):
            f.oval(q[0], q[1], 6 if i % 2 else 4, 3.4 if i % 2 else 5, "#8a8f98", depth=.5, soft=3)
    f.shape([(80, 112), (110, 112), (110, 142), (80, 142)], BRASS, curve=False, soft=6, depth=.55)
    f.oval(95, 124, 4, 4, "#1d171a", outline=False)
    f.shape([(93, 124), (97, 124), (99, 136), (91, 136)], "#1d171a", curve=False, outline=False)
    return f.image(.85)


def bench():
    f = Cell(150, 70)
    for x in (20, 130):
        f.shape([(x - 8, 40), (x + 8, 40), (x + 10, 66), (x - 10, 66)], "#5d4230", curve=False, soft=4)
    f.shape([(4, 24), (146, 24), (149, 42), (1, 42)], "#8a6242", curve=False, soft=5)
    f.tint(f.stroke_mask([(8, 31), (142, 31)], 1.6, False), "#5d4230", .7)
    return f.image()


# --- The Steeple Ram -------------------------------------------------------------------
def ram():
    """Same stance as the Thornback, so it moves on the same rig. Faces left."""
    f = Cell(304, 256)
    r = np.random.default_rng(12)
    dark, leg = "#3b3f54", "#4b4c5c"
    for x, far in ((120, True), (240, True), (88, False), (212, False)):
        c = dim(leg, .72) if far else leg
        y = 232 if far else 243
        f.shape([(x - 15, 150), (x + 17, 150), (x + 12, 190), (x + 11, y - 12), (x - 9, y - 12), (x - 11, 190)], c, soft=7)
        f.shape([(x - 12, y - 14), (x + 12, y - 14), (x + 15, y), (x - 16, y)], "#23222c", curve=False, soft=4)
        f.stroke([(x - 10, y - 15), (x + 11, y - 15)], "#c98c4e", 3.4, False, soft=2)
    f.shape([(262, 112), (284, 104), (294, 122), (280, 140), (262, 136)], dark)
    f.shape([(70, 120), (92, 74), (150, 54), (214, 58), (262, 84), (276, 126), (262, 168), (210, 188), (140, 188), (90, 176)], dark, soft=18)
    # Fleece like the underside of a storm: big soft lumps, lit from above.
    lumps = []
    for _ in range(330):
        a, k = r.uniform(0, 6.28), np.sqrt(r.uniform(0, 1))
        lumps.append((120 + 62 * k * np.sin(a), 172 + 106 * k * np.cos(a), r.uniform(9, 19)))
    for y, x, s in sorted(lumps, key=lambda q: q[0] + q[2] * .6):
        up = np.clip((y - 58) / 124, 0, 1)
        tone = np.array(hexc("#a6abc4")) * (1 - up) + np.array(hexc("#3a3e56")) * up
        f.fill(f.mask(blob(x, y, s, s * .8, 9, .10, int(x * 7 + y))), "#%02x%02x%02x" % tuple(int(v) for v in tone * r.uniform(.9, 1.1)), soft=6, depth=.55, outline=r.uniform() < .35)
    # Neck and a long stern face, lowered.
    f.shape([(104, 92), (78, 104), (58, 120), (62, 156), (88, 172), (116, 160)], "#5d6178", soft=12)
    for x, y, s in ((96, 100, 15), (88, 124, 16), (98, 146, 15), (76, 152, 12)):
        f.fill(f.mask(blob(x, y, s, s * .85, 9, .1, int(x))), "#767b96", soft=6, depth=.55)
    f.shape([(74, 116), (52, 118), (34, 138), (16, 164), (12, 180), (24, 188), (42, 178), (62, 162), (78, 142)], "#8d8896", soft=10, depth=.45)
    f.shape([(12, 176), (14, 170), (26, 176), (24, 187), (16, 186)], "#3a343e", soft=4)
    f.tint(f.stroke_mask([(14, 183), (28, 180), (40, 172)], 2), "#211c24", .9)
    f.shape([(60, 126), (48, 128), (44, 136), (56, 138)], "#2a2530", outline=False, depth=0)
    f.oval(51, 133, 5, 3.6, "#9fe6ff", outline=False, depth=0)
    # Horns wound twice round, ridged, with copper worn into the grooves.
    for cx, cy, s, c in ((96, 84, 1.0, "#8f8494"), (80, 96, 1.16, "#b9a98f")):
        t = np.linspace(-.9, 8.0, 64)
        rad = np.interp(t, [-.9, 8.0], [40, 7]) * s
        pts = np.stack([cx + 6 + rad * np.cos(t + 3.5), cy + 10 + rad * .92 * np.sin(t + 3.5)], 1)
        f.fill(f.stroke_mask(pts, list(np.linspace(27, 7, 9) * s), False), c, soft=8, depth=.62)
        for i in range(2, 60, 3):
            d = pts[min(i + 1, 63)] - pts[i - 1]
            d /= np.hypot(*d) + 1e-6
            n = np.array([-d[1], d[0]]) * np.interp(i, [0, 63], [12, 3]) * s
            f.tint(f.stroke_mask([pts[i] - n, pts[i] + n], 2.0, False), "#8a5226" if i % 2 else "#5b5148", .75)
    f.shape([(104, 112), (122, 104), (130, 112), (118, 122), (106, 122)], "#6d6878", soft=4)
    return f.image(.9)


# --- Constructs ------------------------------------------------------------------------
def wound():
    """A training construct that somebody has wrapped in copper and never unwrapped."""
    parts = (ROOT / "scripts/rig_atlas.gd").read_text()
    x, y, w, h = map(int, re.search(r'"construct":\[Rect2\((\d+),(\d+),(\d+),(\d+)\)', parts).groups())
    src = np.array(Image.open(ROOT / "assets/woodland/rigs.webp").convert("RGBA"))[y:y + h, x:x + w].astype(np.float32)
    f = Cell(w, h)
    f.a = src[..., 3] > 127
    grey = src[..., :3].mean(2, keepdims=True)
    f.c = (grey * .85 + src[..., :3] * .15) * np.array([.62, .68, .80])
    body = f.a.copy()
    for i, x in enumerate(range(118, 250, 9)):
        pts = [(x, 92 + abs(x - 184) * .10), (x - 10, 130), (x - 4, 172 - abs(x - 184) * .08)]
        m = f.stroke_mask(pts, 5.4) & body
        f.fill(m, ["#c27b45", "#a96636", "#d08f58"][i % 3], soft=3, depth=.7)
    for x, y in ((150, 82), (186, 70), (222, 80)):
        f.oval(x, y - 6, 15, 17, "#9fc4d0", depth=.35, soft=8)
        f.fill(f.mask([(x - 14, y), (x + 14, y), (x + 12, y + 12), (x - 12, y + 12)], False), "#b27b45", soft=4, depth=.5)
        f.oval(x, y - 24, 5, 4, BRASS, depth=.5)
        f.tint(f.stroke_mask([(x - 7, y - 14), (x - 8, y - 4)], 3), "#f2fcff", .8)
    f.tint(f.stroke_mask([(150, 58), (168, 46), (186, 46), (204, 46), (222, 56)], 2.6), "#1b1616", 1)
    for pts in ([(74, 196), (92, 204), (110, 198)], [(70, 214), (90, 222), (108, 216)], [(228, 196), (246, 202), (262, 196)]):
        m = f.stroke_mask(pts, 5) & body
        f.fill(m, "#c27b45", soft=3, depth=.6)
    return f.image(.95)


# --- The Proctor -------------------------------------------------------------------------
def proctor_body():
    """A cast figure shaped like a long coat. It has no feet; it runs on the floor's lines."""
    f = Cell(230, 320)
    base = "#547468"
    f.shape([(44, 314), (48, 298), (182, 298), (186, 314)], "#6b5038", curve=False, soft=5, depth=.6)
    f.shape([(40, 44), (76, 24), (115, 20), (154, 24), (190, 44), (186, 96), (176, 150), (178, 220), (184, 300), (115, 308), (46, 300), (52, 220), (54, 150), (44, 96)], base, soft=20, depth=.55)
    # Folds cast into the metal.
    for a, b in ((84, 62), (102, 96), (128, 134), (146, 168)):
        f.tint(f.stroke_mask([(a, 130), (a + (b - a) * .3, 200), (b, 300)], [2, 3, 4]), "#2f4a44", .75)
        f.tint(f.stroke_mask([(a + 4, 134), (a + 4 + (b - a) * .3, 202), (b + 5, 298)], [1.4, 2, 2.4]), "#8fb8a4", .5)
    front = f.shape([(96, 40), (134, 40), (132, 130), (138, 296), (92, 296), (98, 130)], "#4c5764", curve=False, soft=7, depth=.4)
    # Every student who ever passed: scored in fives, down to the hem.
    for row in range(13):
        y = 52 + row * 18
        for k in range(4):
            f.tint(f.stroke_mask([(101 + k * 6.6, y), (101 + k * 6.6, y + 11)], 1.8, False), "#c7a25a", .9)
        f.tint(f.stroke_mask([(98, y + 9), (128, y + 2)], 1.8, False), "#c7a25a", .9)
    f.shape([(50, 140), (115, 148), (180, 140), (180, 156), (115, 165), (50, 156)], COPPER, curve=False, soft=5, depth=.6)
    for s in (-1, 1):
        # Square plates over the shoulders, riveted on.
        f.shape([(115 + s * 30, 16), (115 + s * 88, 26), (115 + s * 106, 52), (115 + s * 96, 66), (115 + s * 34, 50)], dim(base, .82), curve=False, soft=8, depth=.7)
        f.stroke([(115 + s * 36, 48), (115 + s * 94, 62)], COPPER, 5, False, soft=2, depth=.6)
        for k in range(3):
            f.oval(115 + s * (48 + k * 18), 32 + k * 5, 3, 3, BRASS, depth=.5)
    f.shape([(84, 24), (115, 36), (146, 24), (140, 8), (115, 2), (90, 8)], COPPER, soft=6, depth=.6)
    r = np.random.default_rng(5)
    for _ in range(90):
        x, y = r.uniform(50, 180), r.uniform(70, 300)
        if f.a[int(y), int(x)] and not front[int(y), int(x)]:
            f.oval(x, y, r.uniform(2, 6), r.uniform(2, 9), ["#7fb09c", "#4b6e62", "#93703f"][_ % 3], outline=False, depth=0)
    return f.image(.85)


def proctor_arm():
    """Shoulder at (30, 22); the hand closes at (30, 150)."""
    f = Cell(62, 172)
    f.shape([(12, 20), (30, 4), (50, 20), (48, 70), (44, 92), (16, 92), (12, 70)], "#6b9486", soft=9, depth=.55)
    f.shape([(16, 88), (44, 88), (42, 138), (18, 138)], "#557a6e", soft=8, depth=.55)
    f.stroke([(14, 90), (46, 90)], COPPER, 7, False, soft=3, depth=.6)
    f.shape([(14, 134), (46, 134), (47, 156), (36, 166), (22, 166), (13, 156)], "#b27b45", soft=7, depth=.6)
    for x in (23, 31, 39):
        f.tint(f.stroke_mask([(x, 146), (x, 164)], 1.8, False), "#5c3b22", .85)
    return f.image(.85)


def proctor_rod():
    """The pointer. Held at (22, 96); its tip is at (22, 4)."""
    f = Cell(44, 220)
    f.stroke([(22, 210), (22, 14)], "#4a4048", [8, 7, 6], False, soft=3, depth=.6)
    for y in (60, 124, 170):
        f.stroke([(17, y), (27, y)], BRASS, 6, False, soft=2, depth=.6)
    f.shape([(22, 1), (31, 14), (22, 34), (13, 14)], "#d08f58", curve=False, soft=5, depth=.6)
    f.oval(22, 210, 8, 7, BRASS, depth=.6)
    return f.image(.9)


def proctor_head():
    """A bell, with two slits where somebody thought it ought to have eyes."""
    f = Cell(150, 150)
    f.stroke([(75, 14), (75, 2)], COPPER, 9, False, soft=3)
    f.oval(75, 136, 12, 10, "#7b4b28", depth=.6)
    f.shape([(54, 20), (96, 20), (112, 42), (118, 84), (142, 118), (142, 130), (8, 130), (8, 118), (32, 84), (38, 42)], "#c39345", soft=18, depth=.62)
    for pts, w in (([(12, 116), (75, 122), (138, 116)], 4), ([(36, 46), (75, 50), (114, 46)], 3.4), ([(33, 78), (75, 83), (117, 78)], 2.4)):
        f.tint(f.stroke_mask(pts, w), "#6f4a22", .85)
    f.tint(f.stroke_mask([(48, 28), (42, 60), (26, 108)], 7), "#f0cf86", .55)
    for s in (-1, 1):
        f.shape([(75 + s * 8, 62), (75 + s * 27, 57), (75 + s * 27, 66), (75 + s * 8, 70)], "#14161c", curve=False, soft=2, depth=0)
    for k in range(4):
        f.oval(75 + (k - 1.5) * 17, 101, 4.4, 4.4, "#4a3018", depth=-.3, soft=3)
    f.tint(f.stroke_mask([(100, 22), (104, 44), (98, 58), (106, 74)], 2.2), "#4b3418", .8)
    return f.image(.9)


CELLS = {
    "hall": hall_front, "tova": tova, "osric": osric, "pell": pell, "extra0": lambda: extra(0), "extra1": lambda: extra(1),
    "pigeon": pigeon_body, "wing": pigeon_wing, "lynx": lynx, "tortoise": tortoise, "notice": notice,
    "floor": lambda: opaque(tile()), "wall": lambda: opaque(wall(False)), "window": lambda: opaque(wall(True)),
    "gate": gate, "arch": count_arch, "plate": plate, "post": post, "jar": jar, "vane": vane, "tube": tube, "pit": pit,
    "glass": glass_bits, "stair": stair_door, "bench": bench,
    "ram": ram, "wound": wound, "proctor": proctor_body, "proctor_arm": proctor_arm, "proctor_rod": proctor_rod, "proctor_head": proctor_head,
}


def build_icons():
    """Add Jolt and Talk to the action icons, leaving the painted ones alone."""
    path = ROOT / "assets/ui/icons.webp"
    sheet = np.array(Image.open(path).convert("RGBA"))[:, :12 * 128]
    LIGHT = np.array([-.55, -.70, .46])

    def paint(img, mask, ramp, depth=5.0, outline=True):
        if outline:
            rim = grow(mask) & ~mask
            img[rim] = (22, 17, 20, 255)
        h = blur(depth_in(mask, depth), .8)
        gy, gx = np.gradient(h)
        n = np.dstack([-gx, -gy, np.full_like(gx, .75)])
        lit = (n / np.linalg.norm(n, axis=2, keepdims=True) @ LIGHT) * .5 + .5
        step = np.clip(((lit - .30) / .66 * len(ramp)).astype(int), 0, len(ramp) - 1)
        img[mask] = np.dstack([np.array(ramp)[step], np.full(mask.shape, 255)])[mask]

    c = Cell(40, 40)
    jolt = np.zeros((40, 40, 4), np.uint8)
    paint(jolt, c.mask([(24, 1), (6, 22), (17, 23), (11, 39), (34, 16), (22, 16), (31, 2)], False), [(54, 44, 120), (84, 84, 190), (120, 150, 236), (172, 214, 255), (238, 250, 255)], 6)
    paint(jolt, c.mask([(22, 7), (13, 19), (20, 20), (16, 30), (27, 18), (19, 18), (25, 7)], False), [(220, 244, 255), (255, 255, 255)], 2, False)
    talk = np.zeros((40, 40, 4), np.uint8)
    SKIN = [(146, 120, 86), (196, 170, 124), (232, 212, 168), (250, 238, 206), (255, 252, 236)]
    t = np.linspace(0, 2 * np.pi, 40)
    bubble = c.mask(np.stack([20 + 17 * np.cos(t), 16.5 + 13 * np.sin(t)], 1), False) | c.mask([(9, 24), (20, 28), (8, 38)], False)
    paint(talk, bubble, SKIN, 7)
    for x in (12, 20, 28):
        paint(talk, c.mask(np.stack([x + 2.5 * np.cos(t), 16.5 + 2.5 * np.sin(t)], 1), False), [(92, 66, 44)], 1, False)
    turn = np.zeros((40, 40, 4), np.uint8)
    COP = [(92, 50, 28), (146, 86, 44), (196, 128, 70), (232, 174, 108), (255, 224, 168)]
    a = np.linspace(-.6, 3.9, 40)
    paint(turn, c.stroke_mask(np.stack([20 + 13 * np.cos(a), 20 + 13 * np.sin(a)], 1), 6, False), COP)
    paint(turn, c.mask([(23, 3), (37, 7), (33, 19)], False), COP)
    paint(turn, c.mask(np.stack([20 + 4.6 * np.cos(t), 20 + 4.6 * np.sin(t)], 1), False), [(60, 62, 120), (150, 190, 250), (240, 250, 255)])
    out = np.zeros((128, 15 * 128, 4), np.uint8)
    out[:, :12 * 128] = sheet
    for k, im in enumerate((jolt, talk, turn)):
        out[4:124, (12 + k) * 128 + 4:(12 + k) * 128 + 124] = im.repeat(3, 0).repeat(3, 1)
    Image.fromarray(out).save(path, lossless=True)


if __name__ == "__main__":
    import sys
    only = sys.argv[1:]
    cells = {n: make() for n, make in CELLS.items() if not only or n in only}
    if only:
        for n, im in cells.items():
            Image.fromarray(im).save(f"/tmp/{n}.png")
        sys.exit()
    sheet, places = pack(cells, 1280)
    solid = sheet[..., 3] > 0
    for _ in range(3):
        ring = grow(solid) & ~solid
        acc = np.zeros(sheet.shape[:2] + (3,), np.float32)
        n = np.zeros(sheet.shape[:2], np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            s = np.roll(solid, (dy, dx), (0, 1))
            acc += np.roll(sheet[..., :3], (dy, dx), (0, 1)) * s[..., None]
            n += s
        sheet[ring, :3] = (acc / np.maximum(n, 1)[..., None])[ring]
        solid |= ring
    out = ROOT / "assets/woodland/academy.webp"
    Image.fromarray(sheet).save(out, quality=90, method=6, exact=True)
    code = "extends RefCounted\n## Generated by tools/build_academy.py. Do not edit by hand.\nconst PARTS = {\n"
    code += "".join('\t"%s":Rect2(%d,%d,%d,%d),\n' % ((n,) + r) for n, r in places.items()) + "}\n"
    (ROOT / "scripts/academy_atlas.gd").write_text(code)
    build_icons()
    print(sheet.shape, out.stat().st_size)
