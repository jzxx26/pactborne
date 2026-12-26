#!/usr/bin/env python3
"""Paint the townsfolk sprites: assets/woodland/people.webp.

Original artwork drawn from code to match the explorer's outlined, softly
shaded pixel style. Needs numpy and opencv-python. Cells are 160x264 with the
feet at (80, 254); order: Maren, Ivara, researcher, stranger.
"""
import pathlib
import cv2
import numpy as np

W, H, SS = 160, 264, 4
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/woodland/people.webp"
rng = np.random.default_rng(77)
GRAIN = cv2.GaussianBlur(rng.normal(size=(H, W)).astype(np.float32), (0, 0), 1.1) * 2.2
INK = (20, 15, 17)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def smooth(points, closed=True, n=10):
    p = np.array(points, float)
    if closed:
        p = np.vstack([p[-1:], p, p[:2]])
    else:
        p = np.vstack([p[:1], p, p[-1:]])
    out = []
    for a, b, c, d in zip(p[:-3], p[1:-2], p[2:-1], p[3:]):
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out if closed else out + [p[-1]])


class Figure:
    def __init__(self):
        self.c = np.zeros((H, W, 3), np.float32)
        self.a = np.zeros((H, W), bool)

    def mask(self, pts, curve=True):
        pts = smooth(pts) if curve else np.array(pts, float)
        big = np.zeros((H * SS, W * SS), np.uint8)
        cv2.fillPoly(big, [np.round(pts * SS).astype(np.int32)], 255)
        return cv2.resize(big, (W, H), interpolation=cv2.INTER_AREA) > 127

    def fill(self, m, color, soft=7.0, depth=.34, outline=True, tone=1.0):
        """Rounded shading lit from the upper left, in a few painted steps."""
        if outline:
            ring = cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
            self.c[ring] = INK
            self.a |= ring
        d = np.minimum(cv2.distanceTransform(np.pad(m, 1).astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1], soft)
        d = cv2.GaussianBlur(d, (0, 0), 1.6)
        gx, gy = cv2.Sobel(d, cv2.CV_32F, 1, 0) / 8, cv2.Sobel(d, cv2.CV_32F, 0, 1) / 8
        light = gx * .55 + gy * .85 + GRAIN * .10
        ys = np.where(m.any(1))[0]
        fall = (np.arange(H) - ys[0]) / max(1, ys[-1] - ys[0])
        light = np.round((light - .22 * (fall[:, None] - .4)) * 5) / 5
        k = np.clip(1.0 + depth * light, .45, 1.5) * tone
        col = np.array(rgb(color), np.float32)
        lit = col[None, None] * k[..., None]
        lit[..., 2] += (1 - k) * 16
        self.c[m] = lit[m]
        self.a |= m
        return m

    def shape(self, pts, color, curve=True, **kw):
        return self.fill(self.mask(pts, curve), color, **kw)

    def line(self, pts, color, width=1.0, clip=None, alpha=1.0):
        pts = smooth(pts, False) if len(pts) > 2 else np.array(pts, float)
        big = np.zeros((H * SS, W * SS), np.uint8)
        cv2.polylines(big, [np.round(pts * SS).astype(np.int32)], False, 255, max(1, round(width * SS)))
        m = cv2.resize(big, (W, H), interpolation=cv2.INTER_AREA) > 100
        if clip is not None:
            m &= clip
        self.c[m] = self.c[m] * (1 - alpha) + np.array(rgb(color), np.float32) * alpha
        self.a |= m

    def oval(self, x, y, rx, ry, color, **kw):
        t = np.linspace(0, 2 * np.pi, 40, endpoint=False)
        return self.shape(np.stack([x + rx * np.cos(t), y + ry * np.sin(t)], 1), color, curve=False, **kw)

    def image(self):
        out = np.zeros((H, W, 4), np.uint8)
        # Match the explorer's muted, warm palette.
        grey = self.c.mean(2, keepdims=True)
        c = (grey + (self.c - grey) * .74) * np.array([.90, .86, .80], np.float32)
        c += (GRAIN[..., None] * 2.2) * (c > 40)
        out[..., :3] = np.clip(c, 0, 255)[..., ::-1]
        out[..., 3] = self.a * 255
        return out


def boots(f, color, y=254):
    for x in (62, 98):
        s = -1 if x < 80 else 1
        f.shape([(x - 10, y - 30), (x + 10, y - 30), (x + 11, y - 8), (x + 12 + 3 * s, y - 2), (x, y), (x - 12 + 3 * s, y - 2), (x - 11, y - 8)], color)


def face(f, skin, iris, brow, age=0, kind=1.0, cy=74):
    m = f.shape([(56, cy - 22), (80, cy - 30), (104, cy - 22), (106, cy - 2), (99, cy + 14), (88, cy + 23), (80, cy + 25), (72, cy + 23), (61, cy + 14), (54, cy - 2)], skin, soft=9, depth=.20)
    for x in (54, 106):
        f.oval(x, cy + 1, 4, 6, skin, depth=.2)
    dark = tuple(int(v * .66) for v in rgb(skin))
    dark = "#%02x%02x%02x" % dark
    for s in (-1, 1):
        x = 80 + s * 12
        # Lash line, coloured iris and a catch light.
        f.oval(x, cy + 3, 4.4, 6.2, "#f2ece0", outline=False, depth=0)
        f.oval(x - s * .4, cy + 3.6, 3.6, 5.6, iris, outline=False, depth=.1)
        f.oval(x - s * .4, cy + 4.2, 1.9, 3.4, "#1a1318", outline=False, depth=0)
        f.oval(x - 1.6, cy + 1, 1.2, 1.5, "#ffffff", outline=False, depth=0)
        f.line([(x - 6, cy - 1), (x, cy - 4.2), (x + 6, cy - 1)], "#1c1418", 2.0)
        f.line([(x - s * 6, cy - 9.5 + 1.4 * kind), (x, cy - 11), (x + s * 6, cy - 9.5 + kind)], brow, 2.1)
        f.oval(x + s * 5, cy + 12, 4, 2.2, "#%02x%02x%02x" % tuple(int(a * .75 + b * .25) for a, b in zip(rgb(skin), (226, 110, 96))), outline=False, depth=0)
        if age:
            f.line([(x - 4, cy + 11), (x + 3, cy + 11.5)], dark, 1.0, alpha=.5)
    f.line([(80, cy + 8), (81.5, cy + 11), (79.5, cy + 12)], dark, 1.1)
    f.line([(75, cy + 17.2), (80, cy + 17.2 + 1.7 * kind), (85, cy + 17.2)], "#7b3a36", 1.6)
    return m


def strands(f, m, color, lines, light):
    for i, pts in enumerate(lines):
        f.line(pts, light if i % 3 == 0 else color, 1.2, clip=m, alpha=.55)


def folds(f, m, color, xs, top, low, spread=1.35):
    for x in xs:
        f.line([(x, top), (80 + (x - 80) * 1.12, (top + low) / 2), (80 + (x - 80) * spread, low)], color, 1.6, clip=m, alpha=.55)


def maren():
    f = Figure()
    skin = "#dba582"
    f.oval(80, 30, 17, 14, "#8a5140")
    boots(f, "#5d4231")
    dress = f.shape([(60, 104), (100, 104), (108, 150), (118, 200), (122, 236), (100, 242), (80, 244), (60, 242), (38, 236), (42, 200), (52, 150)], "#3f7d78")
    folds(f, dress, "#255450", [62, 70, 92, 99], 150, 240)
    # Sleeves rolled to the elbow, then bare forearms folded over the satchel strap.
    for s in (-1, 1):
        x = 80 + s * 30
        f.shape([(80 + s * 20, 106), (x + s * 6, 116), (x + s * 9, 142), (x + s * 2, 152), (x - s * 9, 148), (80 + s * 17, 124)], "#4b8f88")
        f.shape([(x + s * 6, 150), (x + s * 4, 172), (x - s * 3, 178), (x - s * 8, 172), (x - s * 7, 149)], skin, depth=.22)
        f.line([(x - s * 9, 148), (x, 152), (x + s * 8, 146)], "#e6dcc2", 3.2)
    apron = f.shape([(66, 118), (94, 118), (99, 152), (107, 224), (94, 230), (80, 231), (66, 230), (53, 224), (61, 152)], "#e4d8bb", depth=.24)
    folds(f, apron, "#b3a27f", [70, 80, 91], 162, 230, 1.3)
    f.shape([(57, 150), (103, 150), (105, 159), (80, 163), (55, 159)], "#7a5636")
    f.oval(80, 156, 5, 5, "#d6a850")
    # Leaf emblem, and a satchel of cuttings.
    f.shape([(80, 124), (88, 132), (80, 145), (72, 132)], "#6d9a55", depth=.3)
    f.line([(80, 127), (80, 143)], "#3f6638", 1.2)
    f.line([(96, 106), (72, 134), (48, 168)], "#6a4830", 3.4)
    f.shape([(34, 164), (60, 162), (63, 186), (48, 193), (34, 187)], "#8a6040")
    f.shape([(33, 163), (61, 161), (60, 173), (48, 177), (35, 174)], "#a07449")
    for x, y, h in [(38, 163, 16), (45, 161, 22), (52, 161, 18), (57, 162, 13)]:
        f.shape([(x, y), (x - 4, y - h * .6), (x, y - h), (x + 4, y - h * .6)], "#7fae5c", depth=.3)
    f.shape([(58, 100), (80, 108), (102, 100), (106, 110), (80, 122), (54, 110)], "#cdbf98")
    f.shape([(73, 92), (87, 92), (88, 104), (80, 109), (72, 104)], skin, depth=.2)
    face(f, skin, "#5d7b4a", "#6d4234", age=1, kind=1.0)
    hair = f.shape([(52, 82), (47, 62), (53, 40), (68, 29), (88, 28), (106, 38), (113, 60), (108, 82), (103, 70), (100, 57), (86, 49), (72, 54), (61, 62), (58, 74)], "#96594a", depth=.42)
    strands(f, hair, "#5b3028", [[(76, 30), (62, 42), (54, 66)], [(84, 30), (70, 42), (60, 60)], [(86, 30), (100, 40), (108, 64)], [(80, 30), (78, 42), (70, 54)], [(92, 32), (98, 46), (104, 62)]], "#c08a72")
    # Silver at the temple: she has done this for a long time.
    f.line([(58, 44), (53, 58), (54, 74)], "#cbb8ac", 2.6, clip=hair, alpha=.85)
    f.line([(64, 36), (80, 31), (96, 36)], "#d0a24e", 2.6, clip=hair)
    return f.image()


def ivara():
    f = Figure()
    skin = "#a8714f"
    tail = f.shape([(98, 40), (118, 58), (124, 96), (120, 136), (110, 152), (108, 120), (104, 84)], "#c9ccd6")
    strands(f, tail, "#8c91a3", [[(106, 52), (116, 90), (112, 146)], [(110, 58), (119, 100), (114, 138)]], "#f1f3f8")
    boots(f, "#3a2c2c")
    f.shape([(58, 190), (77, 190), (75, 232), (52, 232)], "#4a4149")
    f.shape([(83, 190), (102, 190), (108, 232), (85, 232)], "#4a4149")
    coat = f.shape([(56, 104), (104, 104), (109, 146), (120, 190), (124, 222), (102, 228), (88, 196), (80, 178), (72, 196), (58, 228), (36, 222), (40, 190), (51, 146)], "#8a3038")
    folds(f, coat, "#551b26", [60, 68, 93, 101], 152, 226)
    for s in (-1, 1):
        x = 80 + s * 33
        f.shape([(80 + s * 20, 105), (x + s * 5, 114), (x + s * 8, 142), (x + s * 5, 170), (x - s * 6, 172), (x - s * 7, 142), (80 + s * 18, 124)], "#9a3a42")
        f.shape([(x - s * 7, 158), (x + s * 7, 156), (x + s * 6, 174), (x - s * 6, 176)], "#5a3b2e")
        f.oval(x, 181, 6, 7, skin, depth=.2)
        f.shape([(80 + s * 15, 102), (x + s * 3, 104), (x + s * 10, 120), (x - s * 4, 126), (80 + s * 17, 116)], "#6d727f", depth=.5)
        f.line([(80 + s * 19, 113), (x + s * 5, 120)], "#d6b061", 1.6)
    f.shape([(68, 108), (92, 108), (90, 150), (80, 154), (70, 150)], "#33303a")
    f.shape([(54, 148), (106, 148), (108, 160), (80, 165), (52, 160)], "#4a3226")
    f.shape([(73, 148), (87, 148), (87, 163), (73, 163)], "#d6a850", curve=False)
    f.shape([(77, 152), (83, 152), (83, 159), (77, 159)], "#4a3226", curve=False, outline=False)
    # Sheathed practice blade at the hip.
    f.line([(38, 156), (30, 198), (24, 228)], "#17121a", 7.5)
    f.line([(38, 158), (30, 198), (25, 225)], "#5d6472", 4.6)
    f.line([(44, 140), (39, 156)], "#17121a", 7)
    f.line([(44, 141), (39, 155)], "#7d4d33", 4)
    f.line([(33, 153), (47, 159)], "#d6a850", 4)
    f.shape([(56, 100), (80, 112), (104, 100), (108, 108), (92, 122), (80, 126), (68, 122), (52, 108)], "#d8cdb8")
    f.shape([(73, 92), (87, 92), (88, 104), (80, 110), (72, 104)], skin, depth=.2)
    face(f, skin, "#7a8fb0", "#d3d6de", age=0, kind=.35)
    f.line([(66, 60), (68, 72), (66, 84)], "#d59b7e", 1.7)
    hair = f.shape([(53, 78), (48, 58), (55, 36), (70, 25), (92, 26), (108, 38), (112, 60), (107, 78), (104, 62), (96, 48), (90, 58), (82, 44), (70, 56), (60, 60), (57, 70)], "#d3d6e0", depth=.42)
    strands(f, hair, "#878da2", [[(82, 27), (66, 38), (55, 62)], [(86, 27), (80, 38), (72, 54)], [(90, 27), (102, 42), (107, 64)], [(84, 27), (90, 40), (91, 54)], [(78, 27), (62, 40), (53, 58)]], "#ffffff")
    f.oval(103, 40, 5, 6, "#8a3038")
    return f.image()


def researcher():
    f = Figure()
    skin = "#7f5138"
    boots(f, "#4d3b34")
    f.shape([(60, 196), (78, 196), (76, 232), (54, 232)], "#5b5348")
    f.shape([(82, 196), (100, 196), (106, 232), (84, 232)], "#5b5348")
    coat = f.shape([(58, 104), (102, 104), (107, 150), (116, 196), (119, 218), (96, 222), (84, 170), (76, 170), (64, 222), (41, 218), (44, 196), (53, 150)], "#4d6f9c")
    folds(f, coat, "#2d4468", [60, 67, 94, 100], 150, 218)
    f.shape([(68, 106), (92, 106), (90, 172), (80, 178), (70, 172)], "#e2dac6", depth=.24)
    for y in (128, 141, 154):
        f.oval(80, y, 2, 2, "#c39a4c", outline=False)
    for s in (-1, 1):
        x = 80 + s * 31
        f.shape([(80 + s * 20, 106), (x + s * 5, 115), (x + s * 7, 142), (x - s * 1, 162), (x - s * 11, 158), (x - s * 8, 138), (80 + s * 18, 124)], "#5a7fae")
        f.line([(x - s * 11, 157), (x - s * 1, 161)], "#d6b061", 2.4)
    # Notes hugged to the chest.
    f.shape([(60, 146), (96, 138), (103, 172), (67, 181)], "#8a5a3a", curve=False)
    f.shape([(63, 148), (94, 141), (100, 169), (69, 177)], "#eadfc3", curve=False, depth=.12)
    for i in range(4):
        f.line([(69 + i * 1.4, 153 + i * 6), (91 + i * 1.4, 148 + i * 6)], "#8b7d63", 1.1, alpha=.8)
    f.oval(62, 164, 6, 7, skin, depth=.2)
    f.oval(100, 160, 6, 7, skin, depth=.2)
    f.shape([(58, 101), (80, 111), (102, 101), (103, 113), (86, 120), (80, 114), (74, 120), (57, 113)], "#3d5a82")
    f.shape([(73, 92), (87, 92), (87, 104), (80, 109), (73, 104)], skin, depth=.2)
    face(f, skin, "#6b4a2c", "#241b1d", kind=1.25)
    for s in (-1, 1):
        x = 80 + s * 12
        t = np.linspace(0, 2 * np.pi, 30)
        f.line(np.stack([x + 9.4 * np.cos(t), 77.5 + 9.2 * np.sin(t)], 1), "#e0b75e", 1.7)
    f.line([(77, 76), (83, 76)], "#e0b75e", 1.6)
    curls = [(56, 66, 9), (53, 52, 10), (61, 39, 11), (74, 32, 12), (89, 32, 12), (101, 40, 11), (108, 53, 10), (105, 67, 9), (68, 48, 9), (82, 45, 9), (95, 50, 9)]
    for x, y, r in curls:
        f.oval(x, y, r, r * .95, "#352630", depth=.6, soft=6)
    for x, y, r in curls[2:]:
        f.line([(x - r * .5, y - r * .1), (x - r * .1, y - r * .5), (x + r * .4, y - r * .3)], "#7a5a62", 1.4, alpha=.7)
    # Tinted goggles for core work, pushed up out of the way.
    f.line([(52, 47), (80, 39), (109, 48)], "#17121a", 6)
    f.line([(52, 47), (80, 39), (109, 48)], "#74513a", 3.6)
    for x in (71, 90):
        f.oval(x, 41, 7.5, 6.5, "#c99d4d")
        f.oval(x, 41, 4.8, 4.0, "#7fd0d6", depth=.6)
    return f.image()


def stranger():
    f = Figure()
    skin = "#c9a58c"
    boots(f, "#2b2a30")
    coat = f.shape([(56, 102), (104, 102), (112, 150), (120, 200), (126, 244), (104, 249), (86, 214), (80, 180), (74, 214), (56, 249), (34, 244), (40, 200), (48, 150)], "#6d717b")
    folds(f, coat, "#3a3d47", [58, 67, 94, 103], 140, 246, 1.5)
    f.shape([(68, 106), (92, 106), (89, 176), (80, 184), (71, 176)], "#34323c")
    for y in (124, 140, 156):
        f.oval(80, y, 2.2, 2.2, "#aeb2ba", outline=False)
    for s in (-1, 1):
        x = 80 + s * 32
        f.shape([(80 + s * 20, 104), (x + s * 5, 113), (x + s * 8, 146), (x + s * 5, 174), (x - s * 7, 174), (x - s * 8, 142), (80 + s * 18, 124)], "#7b7f89")
        f.shape([(x - s * 8, 166), (x + s * 7, 164), (x + s * 6, 178), (x - s * 7, 179)], "#3f424c")
        f.oval(x, 184, 6, 7, "#2f2d34", depth=.3)
    # A shuttered lamp in the left hand, and spent cores on a chain.
    f.line([(48, 186), (48, 194)], "#17121a", 3)
    f.shape([(38, 194), (58, 194), (60, 222), (36, 222)], "#4b4037", curve=False)
    f.shape([(42, 199), (54, 199), (55, 217), (41, 217)], "#bfe6e0", curve=False, depth=.5)
    f.line([(48, 199), (48, 217)], "#4b4037", 1.6)
    f.line([(62, 150), (80, 158), (98, 150)], "#a3a7b0", 1.6)
    for x, y in ((68, 157), (80, 162), (92, 157)):
        f.shape([(x, y - 5), (x + 4, y), (x, y + 6), (x - 4, y)], "#201e28", curve=False, depth=.9)
    f.shape([(52, 98), (80, 112), (108, 98), (112, 90), (104, 84), (80, 96), (56, 84), (48, 90)], "#565a64")
    f.shape([(73, 92), (87, 92), (87, 104), (80, 109), (73, 104)], skin, depth=.2)
    face(f, skin, "#8fa3a0", "#5a5250", kind=.6)
    hair = f.shape([(53, 74), (50, 56), (60, 40), (80, 33), (102, 40), (111, 56), (107, 76), (104, 60), (94, 51), (78, 55), (62, 52), (57, 64)], "#a49a8c", depth=.4)
    strands(f, hair, "#6d655b", [[(80, 35), (66, 42), (56, 60)], [(86, 35), (98, 44), (107, 62)], [(82, 35), (78, 46), (70, 52)]], "#cfc7ba")
    # Wide-brimmed hat, low over the eyes.
    f.shape([(28, 52), (54, 45), (80, 43), (106, 45), (132, 52), (110, 60), (80, 62), (50, 60)], "#4d5059", depth=.4)
    f.shape([(54, 48), (58, 26), (70, 18), (90, 18), (102, 26), (106, 48), (80, 53)], "#5a5e68", depth=.45)
    f.line([(55, 45), (80, 50), (105, 45)], "#2c2b33", 4)
    return f.image()


if __name__ == "__main__":
    sheet = np.zeros((H, W * 4, 4), np.uint8)
    for i, make in enumerate((maren, ivara, researcher, stranger)):
        sheet[:, i * W:(i + 1) * W] = make()
    cv2.imwrite(str(OUT), sheet, [cv2.IMWRITE_WEBP_QUALITY, 101])
    print(OUT, OUT.stat().st_size)
