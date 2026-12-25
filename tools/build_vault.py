#!/usr/bin/env python3
"""Paint the buried vault: assets/woodland/vault.webp and scripts/vault_atlas.gd.

Original artwork drawn from code, sharing the painter in build_people.py.
Needs numpy and opencv-python.
"""
import pathlib
import cv2
import numpy as np
import build_people as bp

ROOT = pathlib.Path(__file__).resolve().parent.parent
rng = np.random.default_rng(4107)


def noise(h, w, sigma, wrap=True):
    n = rng.normal(size=(h, w)).astype(np.float32)
    k = int(sigma * 4) | 1
    pad = k
    n = np.pad(n, pad, mode="wrap")
    n = cv2.GaussianBlur(n, (0, 0), sigma)[pad:-pad, pad:-pad]
    return n / n.std()


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32)


def blocks(h, w, rects, base, joint=2.2, soft=5.0, wear=1.0):
    """Cut stones with bevelled, chipped edges. Rects may wrap around."""
    out = np.zeros((h, w, 3), np.float32) + np.array([15, 16, 21], np.float32)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    rough = noise(h, w, 2.2) * 1.0 + noise(h, w, 7) * 1.5
    grain, blotch = noise(h, w, .8), noise(h, w, 14)
    for x, y, bw, bh in rects:
        dx = np.abs((xx - (x + bw / 2) + w / 2) % w - w / 2)
        dy = np.abs((yy - (y + bh / 2) + h / 2) % h - h / 2)
        sx = ((xx - (x + bw / 2) + w / 2) % w - w / 2) / (bw / 2)
        sy = ((yy - (y + bh / 2) + h / 2) % h - h / 2) / (bh / 2)
        corner = np.minimum(bw / 2 - dx, bh / 2 - dy)
        d = np.minimum(corner, (bw / 2 - dx + bh / 2 - dy) * .62) - joint + rough * .55 * wear
        m = d > 0
        bevel = np.clip(1 - d / soft, 0, 1)
        light = (-sx * .35 - sy * .65) * bevel
        tone = base * (1 + rng.normal(0, .075)) + rng.normal(0, 3, 3)
        k = 1 + .42 * light + .045 * grain + .055 * blotch - .22 * bevel ** 3
        k = np.round(k * 16) / 16
        out[m] = (tone[None, None] * k[..., None])[m]
    # Hairline cracks.
    for _ in range(int(9 * wear)):
        p = np.array([rng.uniform(0, w), rng.uniform(0, h)])
        a = rng.uniform(0, 6.28)
        for _ in range(int(rng.uniform(8, 26))):
            q = p + np.array([np.cos(a), np.sin(a)]) * 3
            a += rng.normal(0, .5)
            cv2.line(out, tuple(int(v) for v in p), tuple(int(v) for v in q), (32, 33, 40), 1)
            p = q
    return out


def floor():
    rects, y = [], 0
    # Broad worn slabs, so the ground never reads as another wall.
    for hh, cuts in ((86, (100, 156)), (84, (148, 108)), (86, (84, 98, 74))):
        x = int(rng.integers(0, 90))
        left = 256
        for ww in cuts:
            rects.append((x, y, ww, hh))
            x += ww
            left -= ww
        y += hh
    return blocks(256, 256, rects, hexc("#70737a"), joint=1.3, soft=3.2, wear=.8)


def wall():
    rects, y = [], 22
    for hh in (40, 44, 54):
        x, left = int(rng.integers(0, 50)), 256
        while left > 0:
            ww = int(min(left, rng.integers(60, 100)))
            if left - ww < 46:
                ww = left
            rects.append((x, y, ww, hh))
            x += ww
            left -= ww
        y += hh
    im = blocks(160, 256, rects, hexc("#5a5d68"))
    cap = blocks(160, 256, [(i * 64, 0, 64, 22) for i in range(4)], hexc("#7c7f86"))
    im[:22] = cap[:22]
    fall = np.linspace(1.08, .72, 138)[:, None, None]
    im[22:] *= fall
    im[22:28] *= .62
    return im


def engrave(im, draw, glow=False):
    """Cut a drawing into stone: dark groove, lit lower lip."""
    h, w = im.shape[:2]
    big = np.zeros((h * 4, w * 4), np.uint8)
    draw(big)
    m = cv2.resize(big, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    lip = np.roll(np.roll(m, 1, 0), 1, 1)
    out = im * (1 + .55 * np.clip(lip - m, 0, 1)[..., None])
    return out * (1 - .66 * m[..., None]), m


def curve(big, pts, width, n=14, closed=False):
    p = bp.smooth(pts, closed, n)
    cv2.polylines(big, [np.round(p * 4).astype(np.int32)], closed, 255, int(width * 4), cv2.LINE_AA)


def dot(big, x, y, r, fill=True, width=2):
    cv2.circle(big, (int(x * 4), int(y * 4)), int(r * 4), 255, -1 if fill else int(width * 4), cv2.LINE_AA)


def frame(big, w, h):
    cv2.rectangle(big, (8 * 4, 30 * 4), ((w - 8) * 4, (h - 10) * 4), 255, 8, cv2.LINE_AA)


def serpent(big, x, y, s, flip=1, width=4.5):
    pts = [(-44, 16), (-34, 22), (-22, 14), (-10, 22), (4, 16), (10, 2), (4, -12), (10, -22), (22, -22)]
    p = [(x + flip * a * s, y + b * s) for a, b in pts]
    curve(big, p, width * s)
    dot(big, p[-1][0] + flip * 2 * s, p[-1][1], 5 * s)


def mural_pourers(im):
    def d(big):
        frame(big, 256, 160)
        for i, x in enumerate((36, 88, 140)):
            # A robed figure tilting a jar over a sleeping beast.
            curve(big, [(x - 9, 104), (x - 7, 74), (x, 62), (x + 7, 74), (x + 9, 104)], 3)
            dot(big, x, 54, 6)
            curve(big, [(x + 5, 74), (x + 14, 70), (x + 21, 66)], 2.6)
            cv2.ellipse(big, (int((x + 24) * 4), int(64 * 4)), (24, 18), 30, 0, 360, 255, -1, cv2.LINE_AA)
            for k in range(4):
                dot(big, x + 27 + (k % 2), 74 + k * 8, 1.7 - k * .15)
            curve(big, [(x + 12, 122), (x + 18, 112), (x + 30, 110), (x + 41, 116), (x + 43, 124)], 4)
            if i == 0:
                curve(big, [(x + 22, 52), (x + 25, 44), (x + 27, 52)], 2)
            if i == 1:
                curve(big, [(x + 19, 50), (x + 23, 46), (x + 27, 50), (x + 31, 46)], 2)
        serpent(big, 214, 108, .62)
        # The space around it, left empty on purpose.
        for a in np.linspace(3.5, 5.9, 9):
            dot(big, 214 + 36 * np.cos(a), 112 + 40 * np.sin(a), 1.5)
    return engrave(im.copy(), d)


def mural_guard(im):
    def d(big):
        frame(big, 256, 160)
        dot(big, 92, 92, 36, False, 3)
        dot(big, 92, 92, 24, False, 2)
        t = np.linspace(.3, 5.6, 14)
        curve(big, [(92 + 47 * np.cos(a), 92 + 44 * np.sin(a)) for a in t], 5)
        dot(big, 92 + 49 * np.cos(5.75), 92 + 44 * np.sin(5.75), 6)
        # Stone beast, facing outward.
        curve(big, [(176, 124), (176, 98), (190, 84), (214, 84), (228, 94), (230, 124)], 5)
        curve(big, [(214, 86), (228, 74), (238, 80), (234, 92)], 4.5)
        curve(big, [(190, 122), (191, 106)], 4)
        curve(big, [(216, 122), (215, 106)], 4)
        for k in range(4):
            curve(big, [(184 + k * 9, 84), (181 + k * 9, 70 - k % 2 * 6)], 2.6)
    return engrave(im.copy(), d)


def relief(im):
    """Many-headed serpent over a web of small marks, 384 x 160."""
    marks = [(40, 120), (70, 66), (106, 128), (278, 128), (312, 62), (346, 118), (232, 132), (152, 134), (330, 92), (54, 92)]

    def d(big):
        frame(big, 384, 160)
        curve(big, [(150, 128), (176, 134), (204, 126), (208, 106), (190, 96)], 9)
        for i, (x, y) in enumerate([(128, 60), (156, 46), (190, 40), (224, 46), (254, 60)]):
            curve(big, [(190, 100), (190 + (x - 190) * .45, 86), (x, y + 14), (x + (6 if x >= 190 else -6), y)], 5.5)
            dot(big, x + (8 if x >= 190 else -8), y - 1, 5.5)
        for i, (x, y) in enumerate(marks):
            dot(big, x, y, 6, False, 2)
        for a, b in [(0, 9), (9, 1), (1, 2), (2, 7), (6, 3), (3, 5), (5, 8), (8, 4)]:
            curve(big, [marks[a], marks[b]], 1.4)
        # One mark stands alone, with a small egg inside it.
        dot(big, 344, 52, 11, False, 2.4)
        cv2.ellipse(big, (344 * 4, 52 * 4), (14, 19), 0, 0, 360, 255, -1, cv2.LINE_AA)
    return engrave(im.copy(), d)


class Cell(bp.Figure):
    def __init__(self, w, h):
        bp.W, bp.H = w, h
        bp.GRAIN = noise(h, w, 1.1) * .9
        super().__init__()

    def paint(self):
        grey = self.c.mean(2, keepdims=True)
        out = np.zeros(self.c.shape[:2] + (4,), np.uint8)
        out[..., :3] = np.clip(grey + (self.c - grey) * .8, 0, 255)[..., ::-1]
        out[..., 3] = self.a * 255
        return out


def brazier():
    f = Cell(96, 112)
    f.shape([(34, 104), (62, 104), (58, 96), (54, 60), (42, 60), (38, 96)], "#5b5e66", curve=False)
    f.shape([(28, 111), (68, 111), (66, 101), (30, 101)], "#6c6f77", curve=False)
    f.shape([(12, 38), (84, 38), (74, 60), (58, 70), (38, 70), (22, 60)], "#7b563a")
    f.shape([(8, 32), (88, 32), (88, 42), (8, 42)], "#a57647", curve=False)
    f.oval(48, 34, 36, 7, "#241c1b", depth=.1)
    for x, y in ((30, 34), (42, 37), (55, 34), (66, 36), (48, 31)):
        f.oval(x, y, 6, 3.5, "#41312a")
    for x in (22, 48, 74):
        f.oval(x, 50, 3, 3, "#c79a58")
    return f.paint()


def thorns():
    f = Cell(256, 176)
    r = np.random.default_rng(12)
    stems = []
    for i in range(30):
        x = r.uniform(12, 244)
        top = r.uniform(10, 74) + abs(x - 128) * .16
        pts = [(x, 174)]
        for k in range(1, 5):
            pts.append((np.clip(x + r.normal(0, 26), 8, 248), 174 - (174 - top) * k / 4))
        stems.append((r.uniform(4.5, 10), pts))
    stems.sort(key=lambda s: -s[0] * .2 + r.uniform(0, 2))
    for w, pts in stems:
        p = bp.smooth(pts, False, 9)
        f.line(p, "#140f12", w + 3.4)
        f.line(p, ["#5c463c", "#6d5344", "#4c3b38"][r.integers(3)], w)
        f.line(p + [-w * .22, -.5], "#93755d", max(1.0, w * .26))
        for q in range(4, len(p) - 1, 5):
            t = p[q + 1] - p[q]
            n = np.array([-t[1], t[0]]) / (np.hypot(*t) + 1e-6) * r.choice([-1, 1])
            b = p[q]
            tip = b + n * (w * .5 + r.uniform(8, 13)) + t * .8
            f.shape([b - t * .7, tip, b + t * .7], "#8a705c", curve=False, depth=.3)
    return f.paint()


def door():
    f = Cell(208, 168)
    base = blocks(168, 208, [(0, 0, 208, 24), (0, 24, 30, 48), (0, 72, 30, 48), (0, 120, 30, 48), (178, 24, 30, 48), (178, 72, 30, 48), (178, 120, 30, 48), (30, 24, 74, 144), (104, 24, 74, 144)], hexc("#6a6e78"))

    def d(big):
        dot(big, 104, 96, 38, False, 3)
        dot(big, 104, 96, 27, False, 2)
        serpent(big, 108, 98, .52)
        for a in np.linspace(0, 2 * np.pi, 12, endpoint=False):
            dot(big, 104 + 33 * np.cos(a), 96 + 33 * np.sin(a), 1.8)
    im, _ = engrave(base, d)
    f.c[:] = im
    f.a[:] = True
    return f.paint()


def chest():
    f = Cell(112, 92)
    f.shape([(10, 42), (102, 42), (98, 88), (14, 88)], "#6c4a34", curve=False)
    f.shape([(8, 44), (12, 22), (30, 12), (82, 12), (100, 22), (104, 44)], "#80583c")
    for x in (24, 88):
        f.shape([(x - 5, 14), (x + 5, 14), (x + 5, 87), (x - 5, 87)], "#8d8f93", curve=False)
    f.shape([(8, 40), (104, 40), (104, 48), (8, 48)], "#8d8f93", curve=False)
    f.shape([(47, 38), (65, 38), (65, 58), (56, 63), (47, 58)], "#c89a4e", curve=False)
    f.oval(56, 49, 3, 4, "#241c1b", outline=False)
    return f.paint()


def camp():
    f = Cell(224, 120)
    f.shape([(8, 92), (30, 80), (104, 86), (112, 104), (90, 116), (16, 112)], "#4f5d53")
    f.shape([(6, 90), (20, 76), (38, 80), (40, 98), (18, 106)], "#7a8268")
    f.line([(48, 88), (54, 112)], "#38443d", 2)
    f.line([(74, 88), (80, 112)], "#38443d", 2)
    f.shape([(128, 44), (212, 44), (208, 108), (132, 108)], "#74543a", curve=False)
    f.shape([(124, 32), (216, 32), (212, 48), (128, 48)], "#3a2a22", curve=False)
    for x, y in ((140, 38), (156, 34), (173, 38), (189, 34), (203, 39), (148, 42), (181, 43)):
        f.shape([(x, y - 12), (x + 8, y - 2), (x, y + 8), (x - 8, y - 2)], "#24212b", curve=False, depth=.9)
        f.line([(x - 4, y - 4), (x, y - 9)], "#7d7894", 1.2)
    for y in (62, 80, 97):
        f.line([(131, y), (209, y)], "#3d2b20", 2)
    # The maker's mark, scraped away.
    for i in range(7):
        f.line([(152 + i * 5, 68 + i % 3 * 2), (160 + i * 5, 80 - i % 2 * 3)], "#b08a63", 1.6)
    f.shape([(108, 80), (122, 80), (124, 104), (106, 104)], "#7b6a48", curve=False)
    f.shape([(110, 84), (120, 84), (121, 100), (109, 100)], "#23262c", curve=False)
    f.line([(108, 80), (115, 70), (122, 80)], "#9b8658", 2)
    return f.paint()


def basin():
    f = Cell(176, 104)
    f.shape([(40, 100), (136, 100), (126, 74), (50, 74)], "#5d6069", curve=False)
    f.shape([(6, 40), (170, 40), (150, 74), (118, 88), (58, 88), (26, 74)], "#747883")
    f.oval(88, 38, 84, 20, "#8a8e97")
    f.oval(88, 38, 70, 14, "#1f2026", depth=.2)
    for x in np.linspace(34, 142, 7):
        f.line([(x, 62), (x + 5, 70), (x, 78)], "#40434c", 2)
    return f.paint()


def pillar():
    f = Cell(88, 208)
    f.shape([(8, 204), (80, 204), (76, 184), (12, 184)], "#747883", curve=False)
    f.shape([(18, 184), (70, 184), (68, 34), (20, 34)], "#646873", curve=False, soft=16)
    f.shape([(8, 34), (80, 34), (84, 12), (4, 12)], "#7e828b", curve=False)
    for y in (70, 112, 150):
        f.line([(20, y), (68, y + 1)], "#363a43", 2)
    for x in (32, 44, 56):
        f.line([(x, 40), (x, 180)], "#50545e", 1.4)
    return f.paint()


def opaque(im):
    out = np.zeros(im.shape[:2] + (4,), np.uint8)
    out[..., :3] = np.clip(im, 0, 255)[..., ::-1]
    out[..., 3] = 255
    return out


face = wall()
wide = np.hstack([face, face])[:, :384]
relief_im, lines = relief(wide)
cells = {
    "floor": opaque(floor()), "wall": opaque(face), "pourers": opaque(mural_pourers(face)[0]), "guard": opaque(mural_guard(face)[0]),
    "relief": opaque(relief_im), "door": door(), "thorns": thorns(), "brazier": brazier(), "chest": chest(), "camp": camp(), "basin": basin(), "pillar": pillar(),
}
glowing = np.zeros((160, 384, 4), np.uint8)
glowing[..., :3] = 255
glowing[..., 3] = np.clip(lines * 255, 0, 255)
cells["relief_lines"] = glowing
S = 1024
sheet = np.zeros((S, S, 4), np.uint8)
x = y = row = 2
row = 0
places = {}
for name, im in sorted(cells.items(), key=lambda kv: -kv[1].shape[0]):
    h, w = im.shape[:2]
    if x + w + 4 > S:
        x, y, row = 2, y + row + 4, 0
    sheet[y:y + h, x:x + w] = im
    if name in ("floor", "wall"):
        # Bleed the tiling edges so filtering never shows a seam.
        sheet[y - 1, x:x + w], sheet[y + h, x:x + w] = im[-1], im[0]
        sheet[y:y + h, x - 1], sheet[y:y + h, x + w] = im[:, -1], im[:, 0]
    places[name] = (x, y, w, h)
    x += w + 4
    row = max(row, h)
cv2.imwrite(str(ROOT / "assets/woodland/vault.webp"), sheet[:y + row + 2], [cv2.IMWRITE_WEBP_QUALITY, 101])
code = "extends RefCounted\n## Generated by tools/build_vault.py. Do not edit by hand.\nconst PARTS = {\n"
code += "".join('\t"%s":Rect2(%d,%d,%d,%d),\n' % ((n,) + r) for n, r in places.items()) + "}\n"
(ROOT / "scripts/vault_atlas.gd").write_text(code)
print(sheet[:y + row + 2].shape, (ROOT / "assets/woodland/vault.webp").stat().st_size)
