#!/usr/bin/env python3
"""Paint the Rooted Cave: assets/woodland/cave.webp and scripts/cave_atlas.gd.

Original artwork drawn from code: rough rock, packed earth, roots, a hillside
for the Wilds and the great serpent. The two Earth beasts are repainted from
the approved Thornback in rigs.webp. Needs numpy and Pillow only.

    python3 tools/build_cave.py
"""
import pathlib
import re
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent.parent
rng = np.random.default_rng(3107)
INK = np.array([20, 16, 17], np.float32)
SS = 4


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32)


def blur(a, sigma, wrap=False):
    """Separable Gaussian for 2D or HxWx3 arrays."""
    k = max(1, int(sigma * 3 + .5))
    x = np.arange(-k, k + 1)
    w = np.exp(-x * x / (2 * sigma * sigma))
    w /= w.sum()
    for axis in (0, 1):
        pad = [(0, 0)] * a.ndim
        pad[axis] = (k, k)
        p = np.pad(a, pad, mode="wrap" if wrap else "edge")
        out = np.zeros(a.shape, np.float32)
        for i, v in enumerate(w):
            sl = [slice(None)] * a.ndim
            sl[axis] = slice(i, i + a.shape[axis])
            out += v * p[tuple(sl)]
        a = out
    return a


def noise(h, w, sigma, r=None):
    n = blur((r or rng).normal(size=(h, w)).astype(np.float32), sigma, True)
    return n / n.std()


def grow(m, n=1):
    m = m.copy()
    for _ in range(n):
        o = m.copy()
        o[1:] |= m[:-1]
        o[:-1] |= m[1:]
        o[:, 1:] |= m[:, :-1]
        o[:, :-1] |= m[:, 1:]
        m = o
    return m


def depth_in(m, most):
    """How far inside a shape each pixel is, up to `most`."""
    d = np.zeros(m.shape, np.float32)
    cur = m.copy()
    for i in range(int(most)):
        d += cur
        cur = ~grow(~cur)
        # Alternate with a square step, so the distance stays round.
        if i % 3 == 2:
            q = ~cur
            q[1:, 1:] |= ~cur[:-1, :-1]
            q[:-1, :-1] |= ~cur[1:, 1:]
            cur = ~q
    return d


def smooth(points, closed=True, n=10):
    p = np.array(points, float)
    p = np.vstack([p[-1:], p, p[:2]]) if closed else np.vstack([p[:1], p, p[-1:]])
    out = []
    for a, b, c, d in zip(p[:-3], p[1:-2], p[2:-1], p[3:]):
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out if closed else out + [p[-1]])


class Cell:
    """A sprite: painted colour and a hard silhouette, lit from the upper left."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.c = np.zeros((h, w, 3), np.float32)
        self.a = np.zeros((h, w), bool)
        self.grain = noise(h, w, 1.0)
        self.blot = noise(h, w, 7)

    def mask(self, pts, curve=True):
        pts = smooth(pts) if curve else np.array(pts, float)
        im = Image.new("L", (self.w * SS, self.h * SS))
        ImageDraw.Draw(im).polygon([tuple(p) for p in pts * SS], fill=255)
        return np.array(im.resize((self.w, self.h), Image.BOX)) > 127

    def stroke_mask(self, pts, width, curve=True):
        pts = smooth(pts, False) if curve and len(pts) > 2 else np.array(pts, float)
        im = Image.new("L", (self.w * SS, self.h * SS))
        d = ImageDraw.Draw(im)
        widths = width if hasattr(width, "__len__") else [width, width]
        for i, p in enumerate(pts):
            r = np.interp(i / max(1, len(pts) - 1), np.linspace(0, 1, len(widths)), widths) * SS / 2
            x, y = p * SS
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
            if i:
                d.line([tuple(pts[i - 1] * SS), (x, y)], fill=255, width=max(1, int(r * 2)))
        return np.array(im.resize((self.w, self.h), Image.BOX)) > 120

    def fill(self, m, color, soft=7, depth=.36, outline=True, grain=.05, blot=.06, steps=6):
        if not m.any():
            return m
        if outline:
            ring = grow(m) & ~m
            self.c[ring] = INK
            self.a |= ring
        d = blur(depth_in(m, soft), 1.3)
        gy, gx = np.gradient(d)
        ys = np.where(m.any(1))[0]
        fall = (np.arange(self.h) - ys[0]) / max(1, ys[-1] - ys[0])
        light = gx * .62 + gy * .95 - .26 * (fall[:, None] - .42)
        light = np.round(light * steps) / steps
        k = np.clip(1 + depth * light + grain * self.grain + blot * self.blot, .38, 1.6)
        lit = hexc(color)[None, None] * k[..., None]
        lit[..., 2] += (1 - k) * 12
        self.c[m] = lit[m]
        self.a |= m
        return m

    def shape(self, pts, color, curve=True, **kw):
        return self.fill(self.mask(pts, curve), color, **kw)

    def stroke(self, pts, color, width, curve=True, **kw):
        return self.fill(self.stroke_mask(pts, width, curve), color, **kw)

    def oval(self, x, y, rx, ry, color, **kw):
        t = np.linspace(0, 2 * np.pi, 40, endpoint=False)
        return self.shape(np.stack([x + rx * np.cos(t), y + ry * np.sin(t)], 1), color, curve=False, **kw)

    def rock(self, pts, color, facets=5, **kw):
        """A broken boulder: planes of light rather than one round shade."""
        m = self.shape(pts, color, curve=False, soft=9, depth=.42, **kw)
        ys, xs = np.where(m)
        r = np.random.default_rng(len(ys) + int(xs.sum()))
        cx, cy = r.uniform(xs.min(), xs.max(), facets), r.uniform(ys.min(), ys.max(), facets)
        near = np.argmin((xs[:, None] - cx) ** 2 + ((ys[:, None] - cy) * 1.3) ** 2, 1)
        lift = 1.14 - .30 * (cy - ys.min()) / max(1, np.ptp(ys)) - .10 * (cx - xs.min()) / max(1, np.ptp(xs))
        self.c[ys, xs] *= lift[near][:, None]
        ids = np.full(m.shape, -1)
        ids[ys, xs] = near
        edge = np.zeros(m.shape, bool)
        edge[:, 1:] |= (ids[:, 1:] != ids[:, :-1]) & m[:, 1:] & m[:, :-1]
        edge[1:] |= (ids[1:] != ids[:-1]) & m[1:] & m[:-1]
        self.c[edge] *= .74
        return m

    def tint(self, m, color, k):
        self.c[m] = self.c[m] * (1 - k) + hexc(color) * k

    def image(self, sat=.86):
        grey = self.c.mean(2, keepdims=True)
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., :3] = np.clip(grey + (self.c - grey) * sat, 0, 255)
        out[..., 3] = self.a * 255
        return out


def blob(cx, cy, rx, ry, n=9, rough=.16, seed=0, flat=None):
    r = np.random.default_rng(seed)
    pts = []
    for i in range(n):
        a = i * 2 * np.pi / n + r.uniform(-.12, .12)
        k = 1 + r.uniform(-rough, rough)
        y = cy + ry * k * np.sin(a)
        pts.append((cx + rx * k * np.cos(a), min(y, flat) if flat else y))
    return pts


# --- Tiles -------------------------------------------------------------------
def opaque(im):
    out = np.zeros(im.shape[:2] + (4,), np.uint8)
    out[..., :3] = np.clip(im, 0, 255)
    out[..., 3] = 255
    return out


def voronoi(h, w, n, r, stretch=1.0, wrap_y=True):
    """Tiling cells: nearest id, and how far from the border between two."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    # Warp, so no edge is ever a ruler line.
    xx = xx + noise(h, w, 9, r) * 3.2 + noise(h, w, 2.6, r) * 1.0
    yy = yy + noise(h, w, 9, r) * 3.2 + noise(h, w, 2.6, r) * 1.0
    px, py = r.uniform(0, w, n), r.uniform(0, h, n)
    best = np.full((h, w), 1e9, np.float32)
    second = best.copy()
    ids = np.zeros((h, w), int)
    for i in range(n):
        dx = np.abs(xx - px[i]) % w
        dx = np.minimum(dx, w - dx)
        dy = np.abs(yy - py[i])
        if wrap_y:
            dy = dy % h
            dy = np.minimum(dy, h - dy)
        d = np.hypot(dx, dy * stretch)
        closer = d < best
        second = np.where(closer, best, np.minimum(second, d))
        ids = np.where(closer, i, ids)
        best = np.minimum(best, d)
    return ids, second - best, px, py


def relief(height, k):
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * .5
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * .5
    return np.clip((gx * .6 + gy * .9) * k, -.55, .55)


def floor():
    """Packed earth: soft mounds, grit, pebbles and thin feeder roots."""
    r = np.random.default_rng(5)
    s = 256
    h = noise(s, s, 26, r) * 1.6 + noise(s, s, 9, r) * .9 + noise(s, s, 2.4, r) * .34
    k = 1 + relief(-h, .55) + .05 * noise(s, s, .8, r) + .07 * noise(s, s, 22, r)
    base = hexc("#756252")[None, None] * np.ones((s, s, 1))
    warm = np.clip(noise(s, s, 30, r) * .5 + .4, 0, 1)[..., None]
    base = base * (1 - warm * .32) + hexc("#5d5348") * warm * .32
    im = base * (np.round(k * 18) / 18)[..., None]
    for i in range(3):
        x, y, a = r.uniform(0, s), r.uniform(0, s), r.uniform(-.5, .5) + (np.pi if i % 2 else 0)
        for step in range(int(r.uniform(26, 60))):
            for w, col in ((2, "#33281f"), (1, "#8a7159")):
                for d in range(-w, w + 1):
                    im[int(y + d - (w == 1)) % s, int(x) % s] = im[int(y + d) % s, int(x) % s] * .35 + hexc(col) * .65
            x += np.cos(a) * 1.7
            y += np.sin(a) * 1.7
            a += r.normal(0, .20)
    for i in range(46):
        x, y = r.uniform(0, s, 2)
        rx = r.choice([2.2, 3, 4, 6, 9], p=[.38, .28, .18, .11, .05])
        ry = rx * r.uniform(.55, .75)
        tone = hexc(["#8b8379", "#79736c", "#968a78"][i % 3]) * r.uniform(.86, 1.08)
        for yy in range(int(-ry - 3), int(ry + 4)):
            for xx in range(int(-rx - 2), int(rx + 3)):
                u = np.hypot(xx / rx, yy / ry)
                py, px = int(y + yy) % s, int(x + xx) % s
                if u <= 1:
                    im[py, px] = tone * (1.10 - .30 * (yy / ry) * .8 - .14 * xx / rx if u < .82 else .62)
                elif np.hypot(xx / (rx + 1.4), (yy - 1.4) / (ry + 1.2)) <= 1:
                    im[py, px] *= .58
    return im


def rock_top():
    """The mass of rock seen from above, dark so that rooms read clearly."""
    r = np.random.default_rng(8)
    ids, gap, _, _ = voronoi(256, 256, 24, r)
    tone = r.uniform(.84, 1.12, 24)[ids]
    h = np.minimum(gap, 15) * .5 + noise(256, 256, 5, r) * .8 + noise(256, 256, 1.6, r) * .3
    k = tone + relief(h, .22) - .36 * np.exp(-gap / 1.7) + .04 * noise(256, 256, .8, r)
    return hexc("#4c4743")[None, None] * (np.round(k * 14) / 14)[..., None]


def face():
    """A rock face: leaning strata, cracks, and earth along the top."""
    r = np.random.default_rng(21)
    hh, ww = 160, 256
    ids, gap, px, py = voronoi(hh, ww, 26, r, 1.35, False)
    lean = r.uniform(-.13, .13, 26)
    yy, xx = np.mgrid[0:hh, 0:ww].astype(np.float32)
    tone = r.uniform(.82, 1.12, 26)[ids] + lean[ids] * ((xx - px[ids] + ww / 2) % ww - ww / 2) / 26 - .12 * (yy - py[ids]) / 30
    h = np.minimum(gap, 10) * .55 + noise(hh, ww, 4, r) * .7 + noise(hh, ww, 1.4, r) * .32
    k = tone + relief(h, .26) - .44 * np.exp(-gap / 1.5) + .045 * noise(hh, ww, .8, r)
    k *= np.interp(yy, [0, 16, 100, 159], [1.14, 1.05, .88, .62])
    im = hexc("#7a6e63")[None, None] * (np.round(k * 15) / 15)[..., None]
    im[..., 2] += (1 - k) * 10
    # A crust of soil and moss hangs over the lip.
    crust = 9 + noise(1, ww, 7, r)[0] * 3.2 + noise(1, ww, 2, r)[0] * 1.2
    soil = yy < crust[None]
    im[soil] = (hexc("#54483a") * (1 + .16 * noise(hh, ww, 1.6, r))[..., None])[soil]
    im[(yy >= crust[None]) & (yy < crust[None] + 3)] *= .55
    for i in range(26):
        x, y0 = int(r.uniform(0, ww)), int(r.uniform(3, 13))
        for j in range(int(r.uniform(3, 9))):
            im[y0 + j, (x + r.integers(-3, 4)) % ww] = hexc(["#6d7a4a", "#59683f", "#7f8a58"][i % 3])
    return im


# --- Roots and stones ----------------------------------------------------------
BARK = ["#6e5642", "#7d634b", "#5c4839"]


def root(f, pts, w0, w1, color, twigs=0, seed=0):
    f.stroke(pts, color, [w0, (w0 + w1) * .56, w1], soft=max(2, int(w0 * .45)), depth=.55, grain=.09)
    p = smooth(pts, False)
    lit = p + [-w0 * .17, -w0 * .10]
    m = f.stroke_mask(lit[: int(len(lit) * .8)], max(1, w0 * .13), False)
    f.tint(m, "#a98e6e", .55)
    r = np.random.default_rng(seed)
    for _ in range(twigs):
        i = r.integers(len(p) // 5, len(p) - 2)
        d = p[i + 1] - p[i - 1]
        d /= np.hypot(*d) + 1e-6
        side = np.array([-d[1], d[0]]) * r.choice([-1, 1])
        a = p[i]
        n = r.uniform(12, 30)
        f.stroke([a, a + side * n * .5 + d * n * .4, a + side * n * .7 + d * n], color, [w1 * .9, w1 * .5, 1.2], soft=2, depth=.4)


def curtain():
    f = Cell(256, 184)
    r = np.random.default_rng(14)
    for i in range(27):
        x = 10 + i * 9.1 + r.uniform(-7, 7)
        end = r.uniform(140, 181)
        pts = [(x, -8), (x + r.normal(0, 11), 44), (x + r.normal(0, 17), 98), (x + r.normal(0, 21), end)]
        root(f, pts, r.uniform(7, 15), r.uniform(1.6, 3.5), BARK[i % 3], 2, i)
    for i, y in enumerate((52, 96, 132)):
        root(f, [(4, y), (70, y + 15 - i * 12), (150, y - 11), (252, y + 9)], 9, 6, BARK[(i + 1) % 3], 3, 50 + i)
    return f.image()


def hanging(seed, w=96, h=190):
    f = Cell(w, h)
    r = np.random.default_rng(seed)
    for i in range(5):
        x = w * (.2 + .15 * i) + r.uniform(-5, 5)
        end = h * r.uniform(.5, .97)
        root(f, [(x, -8), (x + r.normal(0, 8), end * .4), (x + r.normal(0, 13), end * .75), (x + r.normal(0, 16), end)], r.uniform(5, 11), 1.6, BARK[i % 3], 2, seed * 9 + i)
    im = f.image()
    # They come out of the soil above rather than starting at a cut edge.
    im[..., 3] = (im[..., 3] * np.clip(np.arange(h) / 26, 0, 1)[:, None]).astype(np.uint8)
    return im


def floor_root(seed):
    f = Cell(200, 84)
    r = np.random.default_rng(seed)
    for i in range(3):
        root(f, [(-6, 40 + i * 9 + r.normal(0, 5)), (60, 22 + i * 14 + r.normal(0, 7)), (128, 44 + i * 9 + r.normal(0, 9)), (190, 26 + i * 18)], 12 - i * 2, 2.4, BARK[i], 3, seed + i)
    im = f.image()
    im[..., 3] = (im[..., 3] * np.clip(np.arange(200) / 40, 0, 1)[None, :]).astype(np.uint8)
    return im


GREY = ["#7d746a", "#6f675f", "#8a8075"]


def slab():
    """A great flat stone, fallen across a passage."""
    f = Cell(208, 150)
    f.rock([(6, 146), (3, 58), (22, 20), (74, 8), (138, 13), (188, 26), (204, 66), (201, 146)], GREY[0], 9)
    m = f.mask([(12, 58), (28, 26), (76, 15), (136, 20), (183, 32), (194, 60), (120, 48), (60, 46)], False)
    f.c[m] *= 1.13
    for pts in ([(58, 12), (66, 52), (54, 88), (62, 144)], [(66, 52), (96, 70), (104, 104)], [(150, 18), (142, 62), (158, 98)]):
        f.tint(f.stroke_mask(pts, 2.2), "#2b2624", .85)
    # Worn into it by something very large, passing for a very long time.
    for k in range(3):
        f.tint(f.stroke_mask([(16, 112 + k * 9), (70, 104 + k * 9), (132, 113 + k * 9), (196, 102 + k * 9)], 2.4), "#453e39", .6)
    return f.image()


def plate():
    f = Cell(128, 72)
    f.rock([(6, 40), (18, 14), (62, 5), (108, 12), (123, 38), (106, 60), (58, 68), (17, 60)], "#928779", 6)
    top = f.mask([(12, 36), (22, 16), (62, 9), (104, 15), (117, 36), (102, 50), (58, 57), (20, 50)], False)
    f.c[top] *= 1.12
    f.tint(f.stroke_mask([(38, 22), (52, 34), (46, 48)], 1.8), "#3b3431", .8)
    f.tint(f.stroke_mask([(84, 18), (78, 32), (92, 44)], 1.6), "#3b3431", .7)
    return f.image()


def lip():
    f = Cell(80, 64)
    f.rock([(3, 60), (2, 26), (14, 9), (40, 3), (66, 9), (78, 28), (76, 60)], GREY[1], 5)
    f.tint(f.stroke_mask([(30, 8), (38, 30), (30, 58)], 1.8), "#2b2624", .8)
    return f.image()


def boulder(seed, w=84, h=76):
    f = Cell(w, h)
    f.rock(blob(w / 2, h / 2, w * .42, h * .44, 11, .10, seed, h - 5), GREY[seed % 3], 7)
    return f.image()


def stalagmite(seed):
    f = Cell(72, 116)
    r = np.random.default_rng(seed)
    for x, w, t in sorted([(24, 16, 26), (48, 14, 48), (36, 22, 6)], key=lambda q: -q[2]):
        t += r.uniform(-4, 8)
        f.rock([(x - w, 112), (x - w * .62, 70 + t * .3), (x - w * .22, t + 14), (x, t), (x + w * .28, t + 16), (x + w * .66, 74 + t * .3), (x + w, 112)], GREY[(seed + int(w)) % 3], 5)
    return f.image()


def rubble(w, h, n, seed):
    f = Cell(w, h)
    r = np.random.default_rng(seed)
    rocks = []
    for i in range(n):
        u = r.uniform(-1, 1)
        size = r.uniform(.09, .17) * w
        rocks.append((h * (.93 - (1 - u * u) * r.uniform(0, .62)), w / 2 + u * (w * .49 - size * 1.2), size))
    for i, (y, x, s) in enumerate(sorted(rocks)):
        f.rock(blob(x, min(y, h - s * .62 - 3), s, s * .72, 9, .16, seed * 31 + i, h - 3), GREY[i % 3], 5)
    return f.image()


def basin():
    """A wide natural hollow, worn smooth, with a cracked dry bed."""
    f = Cell(240, 116)
    f.rock([(4, 62), (18, 30), (62, 10), (124, 4), (186, 12), (226, 34), (237, 66), (214, 94), (150, 111), (82, 111), (24, 96)], "#867a6c", 13)
    rim = f.mask([(22, 60), (36, 36), (74, 20), (124, 15), (176, 21), (208, 38), (218, 62), (198, 80), (146, 91), (88, 91), (40, 82)])
    f.fill(rim, "#4a3d32", soft=12, depth=-.50, outline=False)
    bed = f.mask([(48, 62), (62, 44), (100, 34), (142, 34), (182, 46), (194, 62), (170, 76), (124, 81), (74, 77)])
    f.fill(bed, "#6a5644", soft=6, depth=.2, outline=False)
    r = np.random.default_rng(6)
    for i in range(11):
        x, y = r.uniform(66, 180), r.uniform(44, 72)
        f.tint(f.stroke_mask([(x, y), (x + r.normal(0, 14), y + r.normal(0, 6)), (x + r.normal(0, 24), y + r.normal(0, 9))], 1.5), "#33291f", .8)
    return f.image()


def lamp(broken):
    f = Cell(56, 76)
    if broken:
        f.shape([(12, 70), (44, 70), (42, 62), (14, 62)], "#8f6a3e", curve=False, soft=4)
        for pts in ([(14, 62), (16, 34)], [(40, 62), (37, 40)]):
            f.stroke(pts, "#7a5a36", 3.2, False, soft=2)
        f.shape([(16, 62), (20, 44), (27, 56), (32, 40), (38, 62)], "#9fb0ac", curve=False, soft=3)
        f.shape([(2, 72), (8, 62), (12, 72)], "#9fb0ac", curve=False, soft=2)
    else:
        f.shape([(12, 72), (44, 72), (42, 63), (14, 63)], "#8f6a3e", curve=False, soft=4)
        f.shape([(15, 62), (12, 32), (20, 24), (36, 24), (44, 32), (41, 62)], "#e2b65c", soft=8)
        f.shape([(24, 56), (20, 44), (28, 34), (36, 44), (32, 56)], "#ffe9a8", curve=False, outline=False)
        for x in (15, 28, 41):
            f.tint(f.stroke_mask([(x, 62), (x * .8 + 5.6, 26)], 2.2, False), "#4a3624", .95)
        f.shape([(18, 25), (38, 25), (33, 14), (23, 14)], "#8f6a3e", curve=False, soft=4)
        f.stroke([(22, 14), (20, 5), (28, 1), (36, 5), (34, 14)], "#6a4c30", 2.6, soft=2)
    return f.image()


# --- The great serpent -----------------------------------------------------------
def tube(f, pts, widths, base, belly, side=1, scale=9.0, seed=2):
    """Paint a thick body along a path, tail first, with scales and belly plates."""
    path = smooth(pts, False, 26)
    seg = np.hypot(*np.diff(path, axis=0).T)
    along = np.concatenate([[0], np.cumsum(seg)])
    n = int(along[-1] / 1.1)
    s = np.linspace(0, along[-1], n)
    x, y = np.interp(s, along, path[:, 0]), np.interp(s, along, path[:, 1])
    rad = np.interp(s / along[-1], np.linspace(0, 1, len(widths)), widths)
    tx, ty = np.gradient(x), np.gradient(y)
    norm = np.hypot(tx, ty)
    tx, ty = tx / norm, ty / norm
    H, W = f.h, f.w
    S = np.full((H, W), -1.0, np.float32)
    V = np.zeros((H, W), np.float32)
    NX, NY = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
    R = np.ones((H, W), np.float32)
    for i in range(n):
        r = rad[i]
        x0, x1 = max(0, int(x[i] - r - 2)), min(W, int(x[i] + r + 3))
        y0, y1 = max(0, int(y[i] - r - 2)), min(H, int(y[i] + r + 3))
        if x0 >= x1 or y0 >= y1:
            continue
        yy, xx = np.mgrid[y0:y1, x0:x1]
        dx, dy = xx + .5 - x[i], yy + .5 - y[i]
        u, v = dx * tx[i] + dy * ty[i], -dx * ty[i] + dy * tx[i]
        m = (np.abs(u) < 1.6) & (np.abs(v) <= r)
        S[y0:y1, x0:x1][m] = s[i]
        V[y0:y1, x0:x1][m] = v[m] / r
        NX[y0:y1, x0:x1][m] = -ty[i] * v[m] / r
        NY[y0:y1, x0:x1][m] = tx[i] * v[m] / r
        R[y0:y1, x0:x1][m] = r
    m = S >= 0
    ring = grow(m) & ~m
    f.c[ring] = INK
    f.a |= ring | m
    nz = np.sqrt(np.clip(1 - NX ** 2 - NY ** 2, 0, 1))
    light = np.clip(-NX * .42 - NY * .70 + nz * .58, -.4, 1)
    # Rows of overlapping scales, wrapped around the body.
    a = np.arcsin(np.clip(V, -1, 1)) * side
    rowsz = np.clip(R / 34, .55, 1.2) * scale
    p, q = S / rowsz, a * R / rowsz * 1.15
    row = np.floor(p)
    qq = q + (row % 2) * .5
    fx, fy = p - row, np.abs(qq - np.round(qq))
    edge = np.clip(1 - np.abs(np.hypot(fx * .95, fy * 1.5) - .80) * 5.5, 0, 1)
    k = .52 + .74 * light + .10 * (1 - fx) - .26 * edge
    r2 = np.random.default_rng(seed)
    patch = noise(H, W, 9, r2)
    col = hexc(base)[None, None] * (1 + .10 * patch)[..., None]
    under = m & (a > .62)
    plates = np.clip(1 - np.abs((S / (rowsz * 1.05)) % 1 - .1) * 7, 0, 1)
    col = np.where(under[..., None], hexc(belly)[None, None], col)
    k = np.where(under, .60 + .66 * light - .30 * plates, k)
    # Dark saddles down the back.
    saddle = (np.sin(S / (rowsz * 7.5) * 2 * np.pi) > .42) & ~under & (a > -1.0)
    col = np.where((saddle & m)[..., None], col * .70, col)
    k = np.round(np.clip(k, .22, 1.45) * 13) / 13
    out = col * k[..., None]
    out[..., 2] += (1 - k) * 12
    f.c[m] = out[m]
    # Ink where one coil passes in front of another, and a shadow just behind.
    jump = np.zeros((H, W), bool)
    for ax in (0, 1):
        d = np.abs(np.diff(S, axis=ax)) > 14
        if ax == 0:
            jump[1:] |= d & m[1:] & m[:-1]
        else:
            jump[:, 1:] |= d & m[:, 1:] & m[:, :-1]
    shade = blur(jump.astype(np.float32), 3.2) * 2.6
    f.c[m] *= (1 - np.clip(shade, 0, .42))[m][:, None]
    f.c[grow(jump) & m] = INK
    return m


def serpent_head(f, x, y, s, base, belly, eye):
    """A heavy, browed head facing right; (x, y) is where the neck joins."""
    P = lambda pts: [(x + a * s, y + b * s) for a, b in pts]
    f.shape(P([(-20, 16), (4, 20), (34, 24), (56, 22), (60, 28), (34, 34), (2, 33), (-18, 27)]), belly, soft=6)
    f.shape(P([(-28, -10), (-14, -27), (12, -33), (36, -25), (60, -8), (74, 6), (74, 17), (60, 22), (30, 20), (0, 22), (-22, 22)]), base, soft=13, depth=.46)
    m = f.mask(P([(-26, -10), (-12, -25), (12, -31), (36, -23), (60, -7), (50, -6), (20, -14), (-4, -10)]))
    f.c[m] *= 1.14
    # Brow ridge, horn stubs, nostril and jaw line.
    f.shape(P([(8, -24), (24, -30), (44, -20), (50, -10), (34, -14), (18, -15)]), base, curve=False, soft=5, depth=.5)
    for hx, hy, l in ((-10, -24, 24), (-20, -15, 20), (2, -29, 18)):
        f.shape(P([(hx - 5, hy + 4), (hx - 14 - l * .5, hy - l * .55), (hx + 6, hy - 3)]), "#a59a86", curve=False, soft=4)
    f.tint(f.stroke_mask(P([(74, 14), (52, 17), (28, 15), (4, 18), (-12, 14)]), 2.2 * s), "#171313", .95)
    f.oval(x + 66 * s, y + 3 * s, 2.6 * s, 1.9 * s, "#1a1514", outline=False, depth=0)
    f.oval(x + 32 * s, y - 6 * s, 8.6 * s, 6.4 * s, "#1b1617", outline=False, depth=0)
    f.oval(x + 32 * s, y - 6 * s, 6.4 * s, 4.6 * s, eye, outline=False, depth=.12)
    return x + 32 * s, y - 6 * s


def warden():
    f = Cell(500, 380)
    base, belly = "#8d9184", "#c9bda0"
    r = np.random.default_rng(4)
    # Tail, two resting coils, then a neck that rises out of them.
    pts = [(14, 330), (52, 352), (112, 356), (196, 352), (292, 350), (366, 332), (374, 296), (314, 276), (214, 276), (132, 284), (104, 258),
           (150, 234), (238, 234), (312, 222), (334, 176), (304, 128), (300, 84), (338, 56), (372, 58)]
    tube(f, pts, [3, 12, 22, 29, 34, 37, 38, 38, 37, 35, 33, 30, 27, 25], base, belly, 1, 10)
    # Plates of old stone have grown along the back.
    for x, y, s in ((210, 316, 22), (262, 310, 26), (318, 300, 20), (156, 326, 16), (206, 208, 17), (252, 204, 20), (292, 190, 15), (300, 146, 13), (276, 108, 11), (282, 82, 10)):
        f.rock(blob(x, y, s, s * .72, 7, .2, int(x)), "#8a8073", 4)
    serpent_head(f, 376, 58, 1.18, base, belly, "#d9dccf")
    for i in range(60):
        x, y = r.uniform(40, 420), r.uniform(60, 350)
        if f.a[int(y), int(x)]:
            f.oval(x, y, r.uniform(1.4, 3.6), r.uniform(1, 2.2), ["#6f7a4c", "#5d6a42"][i % 2], outline=False, depth=0)
    return f.image(.8)


def column(coiled):
    """The cracked column that holds the roof, alone or held together."""
    f = Cell(280, 360)
    f.rock([(66, 350), (88, 268), (100, 180), (92, 92), (62, 30), (84, 14), (112, 22), (140, 7), (172, 19), (198, 10), (220, 32), (192, 90), (180, 178), (192, 266), (218, 350)], GREY[1], 15)
    for pts in ([(120, 20), (134, 84), (118, 142), (150, 198), (128, 262), (146, 340)], [(134, 84), (168, 106), (176, 140)], [(150, 198), (180, 214)], [(118, 142), (104, 170)]):
        f.tint(f.stroke_mask(pts, [5, 3.4, 2]), "#1d1918", .95)
    if coiled:
        base, belly = "#5f8f8c", "#b9cfae"
        # Only the front of each turn is seen; the rest is behind the rock.
        for i, (y, w, lean) in enumerate(((318, 118, 16), (262, 100, 20), (206, 90, 20), (152, 88, 18))):
            tube(f, [(140 - w, y - 16), (140 - w * .72, y + 6), (140 - w * .2, y + lean), (140 + w * .35, y + lean - 5), (140 + w * .80, y - 4), (140 + w, y - 24)], [20, 27, 29, 29, 26, 19], base, belly, 1, 10, 3 + i)
        tube(f, [(228, 128), (206, 102), (160, 94), (112, 96), (74, 74), (86, 42), (128, 34)], [18, 24, 24, 23, 21, 19, 18], base, belly, 1, 9, 9)
        serpent_head(f, 128, 36, .92, base, belly, "#f2d27a")
        tube(f, [(30, 300), (14, 324), (30, 344), (62, 346), (92, 338)], [16, 14, 11, 7, 3], base, belly, 1, 8, 12)
    return f.image()


# --- The hillside in the Wilds ------------------------------------------------------
def hill():
    f = Cell(480, 330)
    r = np.random.default_rng(19)
    body = [(6, 322), (18, 262), (40, 196), (92, 132), (150, 88), (228, 58), (308, 66), (372, 104), (426, 168), (456, 236), (474, 322)]
    f.shape(body, "#6d665d", soft=14)
    rocks = []
    for i in range(74):
        x, y = r.uniform(24, 458), r.uniform(84, 312)
        s = r.uniform(20, 42) * (.72 + .5 * y / 320)
        x = np.clip(x, s * 1.2 + 4, 476 - s * 1.2)
        rocks.append((y, x, s))
    inside = f.mask(body)
    for i, (y, x, s) in enumerate(sorted(rocks)):
        if inside[int(min(y - s * .4, 329)), int(x)] and inside[int(min(329, y)), int(np.clip(x - s * .7, 0, 479))] and inside[int(min(329, y)), int(np.clip(x + s * .7, 0, 479))]:
            f.rock(blob(x, min(y, 318 - s * .5), s, s * .70, 9, .15, 700 + i, 322), GREY[i % 3], 6)
    # Turf lies over the crown and runs down between the stones.
    turf = f.mask([(22, 252), (40, 192), (92, 128), (150, 84), (228, 54), (308, 62), (372, 100), (430, 166), (452, 226), (420, 206), (398, 172), (352, 160), (318, 124), (262, 134), (222, 112), (176, 146), (134, 148), (104, 190), (62, 206)])
    ragged = turf & (blur(turf.astype(np.float32), 5) + noise(330, 480, 3.4, r) * .16 > .55)
    f.fill(ragged, "#4d5f38", soft=10, depth=.34, outline=False, grain=.13, blot=.12)
    for i in range(420):
        x, y = r.uniform(20, 460), r.uniform(54, 250)
        if ragged[int(y), int(x)]:
            h = r.uniform(5, 11)
            f.tint(f.stroke_mask([(x, y), (x + r.normal(0, 3), y - h)], 1.5, False), ["#75884a", "#5f7440", "#8a9455", "#3f5232"][i % 4], .85)
            f.a[max(0, int(y - h)):int(y), int(x)] = True
    # The cave mouth: a leaning arch, black inside, at ground level.
    f.shape([(150, 328), (152, 262), (174, 208), (214, 182), (262, 184), (304, 212), (322, 262), (326, 328)], "#544c45", soft=9)
    hole = f.shape([(168, 330), (170, 264), (190, 220), (222, 200), (258, 202), (290, 224), (305, 266), (308, 330)], "#14100f", soft=2, depth=0, grain=0, blot=0)
    glow = np.clip((np.mgrid[0:330, 0:480][0] - 262) / 68, 0, 1)
    f.c[hole] += (hexc("#4f4335")[None, None] * glow[..., None] * .9)[hole]
    for i, (x, y, s) in enumerate(((142, 304, 26), (334, 300, 30), (120, 316, 18), (358, 314, 20), (160, 234, 17), (318, 236, 18), (206, 190, 16), (274, 190, 17), (240, 183, 18))):
        f.rock(blob(x, y, s, s * .78, 9, .14, 40 + i, 325), GREY[(i + 1) % 3], 6)
    for i, pts in enumerate(([(100, 96), (128, 158), (138, 228), (118, 318)], [(384, 118), (356, 178), (344, 244), (368, 322)], [(214, 66), (196, 120), (182, 176), (164, 214)], [(300, 74), (306, 130), (296, 178), (316, 222)], [(238, 62), (246, 120), (236, 170), (244, 190)])):
        root(f, pts, 13 - i, 4, BARK[i % 3], 3, 80 + i)
    return f.image()


# --- Beasts repainted from the approved Thornback --------------------------------------
def beast(kind):
    parts = (ROOT / "scripts/rig_atlas.gd").read_text()
    x, y, w, h = map(int, re.search(r'"thornback":\[Rect2\((\d+),(\d+),(\d+),(\d+)\)', parts).groups())
    src = np.array(Image.open(ROOT / "assets/woodland/rigs.webp").convert("RGBA"))[y:y + h, x:x + w].astype(np.float32)
    f = Cell(w, h)
    f.a = src[..., 3] > 127
    f.c = src[..., :3].copy()
    grey = f.c.mean(2, keepdims=True)
    if kind == "rootbound":
        f.c = grey * .55 + f.c * .45
        f.c *= np.array([1.10, .98, .82])
        for i, pts in enumerate(([(70, 118), (106, 96), (142, 130), (188, 92), (232, 128), (272, 110)], [(94, 170), (124, 128), (170, 160), (208, 128), (252, 158)], [(60, 212), (82, 176), (112, 186), (128, 150)], [(214, 190), (232, 160), (262, 176), (278, 142)], [(120, 74), (156, 62), (190, 82), (236, 74)])):
            root(f, pts, 11 - i, 3, ["#8a7257", "#a08767", "#77624b"][i % 3], 3, 300 + i)
        return f.image(.9)
    # Stoneback: the leaves are gone and the hill itself has grown on.
    f.c = (grey * .82 + f.c * .18) * np.array([.98, .93, .86]) * .95
    for i, (x, y, s) in enumerate(((258, 116, 24), (236, 88, 27), (206, 66, 31), (172, 58, 27), (150, 84, 28), (192, 96, 34), (228, 122, 28), (264, 140, 20), (142, 112, 21), (174, 40, 17), (212, 38, 18), (122, 96, 17))):
        f.rock(blob(x, y, s, s * .82, 9, .16, 900 + i), GREY[i % 3], 6)
    r = np.random.default_rng(3)
    for i in range(46):
        x, y = r.uniform(120, 274), r.uniform(28, 128)
        if f.a[int(y), int(x)]:
            f.oval(x, y, r.uniform(2, 5), r.uniform(1.2, 2.8), ["#7c8a50", "#65743f", "#94a062"][i % 3], outline=False, depth=0)
    for pts in ([(66, 206), (74, 190), (70, 172)], [(100, 232), (108, 206), (102, 184)], [(244, 206), (254, 186), (250, 166)]):
        f.tint(f.stroke_mask(pts, 2.6), "#d9a45a", .85)
    return f.image(.9)


def pack(cells, width):
    x = y = 2
    row = 0
    places = {}
    sheet = np.zeros((2600, width, 4), np.uint8)
    for name, im in sorted(cells.items(), key=lambda kv: -kv[1].shape[0]):
        h, w = im.shape[:2]
        if x + w + 4 > width:
            x, y, row = 2, y + row + 4, 0
        sheet[y:y + h, x:x + w] = im
        if name in ("floor", "rock", "face"):
            # Bleed the tiling edges so filtering never shows a seam.
            sheet[y - 1, x:x + w], sheet[y + h, x:x + w] = im[-1], im[0]
            sheet[y:y + h, x - 1], sheet[y:y + h, x + w] = im[:, -1], im[:, 0]
        places[name] = (x, y, w, h)
        x += w + 4
        row = max(row, h)
    return sheet[:y + row + 2], places


if __name__ == "__main__":
    cells = {
        "floor": opaque(floor()), "rock": opaque(rock_top()), "face": opaque(face()),
        "curtain": curtain(), "hang0": hanging(3), "hang1": hanging(8), "floor_root": floor_root(11),
        "slab": slab(), "plate": plate(), "lip": lip(), "boulder": boulder(4), "stone": boulder(8, 60, 54), "wedge": boulder(12, 48, 40),
        "stal0": stalagmite(2), "stal1": stalagmite(5), "rubble": rubble(250, 140, 24, 6), "rockfall": rubble(210, 170, 26, 9),
        "basin": basin(), "lamp": lamp(False), "lamp_broken": lamp(True),
        "warden": warden(), "column": column(False), "column_held": column(True), "hill": hill(),
        "rootbound": beast("rootbound"), "stoneback": beast("stoneback"),
    }
    sheet, places = pack(cells, 1024)
    # Colour bleeds under the clear edges so filtering never darkens them.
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
    out = ROOT / "assets/woodland/cave.webp"
    Image.fromarray(sheet).save(out, quality=90, method=6, exact=True)
    code = "extends RefCounted\n## Generated by tools/build_cave.py. Do not edit by hand.\nconst PARTS = {\n"
    code += "".join('\t"%s":Rect2(%d,%d,%d,%d),\n' % ((n,) + r) for n, r in places.items()) + "}\n"
    (ROOT / "scripts/cave_atlas.gd").write_text(code)
    print(sheet.shape, out.stat().st_size)
