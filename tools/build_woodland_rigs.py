#!/usr/bin/env python3
"""Repair the woodland mattes and cut the approved sprites into animation parts.

    python3 tools/build_woodland_rigs.py SRC_PROPS SRC_ACTORS [assets/woodland]

SRC_* are the v0.3.2 atlases (git show 4031249:assets/woodland/props.webp).
Always run from those originals: re-running on repaired output erodes edges.
No new artwork is introduced; every pixel derives from the project's sprites.
Requires numpy, opencv-python and Pillow.
"""
import sys
import cv2
import numpy as np
from PIL import Image

CELL = 362
props_path, actors_path = sys.argv[1:3]
OUT = sys.argv[3] if len(sys.argv) > 3 else "assets/woodland"
CROSS = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)


def load(path):
    return np.array(Image.open(path).convert("RGBA"))


def save(img, name):
    # exact=True keeps the bled colour under transparent pixels (no halos in mips).
    Image.fromarray(img).save(f"{OUT}/{name}", quality=92, alpha_quality=100, exact=True, method=6)


def nearest_fill(rgb, known):
    """Give every unknown pixel the colour of the closest known one."""
    _, lab = cv2.distanceTransformWithLabels((~known).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    table = np.zeros((lab.max() + 1, 3), np.uint8)
    table[lab[known]] = rgb[known]
    return table[lab]


def soft_matte(rgb, mask, erode=1):
    core = cv2.erode(mask.astype(np.uint8), CROSS, iterations=erode).astype(bool)
    alpha = cv2.GaussianBlur(core.astype(np.float32), (0, 0), 0.75)
    return np.dstack([nearest_fill(rgb, core), np.clip(alpha * 255, 0, 255).astype(np.uint8)])


# Real see-through openings (component bounding-box origins in the source atlas).
OPENINGS = {(117, 799), (182, 843), (633, 482), (311, 532), (43, 604), (437, 573), (772, 604), (1015, 540)}


def repair_props():
    src = load(props_path)
    rgb, mask = src[..., :3], src[..., 3] > 0
    n, lab, stat, _ = cv2.connectedComponentsWithStats((~mask).astype(np.uint8), connectivity=4)
    for k in range(1, n):
        x, y, w, h, area = stat[k]
        if y < CELL and area < 90 or y >= CELL:
            if area > 100000:
                continue
            # Everything else was a highlight (water, cloth, lamp glass, petals)
            # that the old white key punched out by mistake.
            if (x, y) not in OPENINGS:
                mask[lab == k] = True
    out = np.zeros_like(src)
    for i in range(12):  # per cell: colour must never bleed between sprites
        x, y = i % 4 * CELL, i // 4 * CELL
        s = np.s_[y:y + CELL, x:x + CELL]
        out[s] = soft_matte(rgb[s], mask[s])
    save(out, "props.webp")


actors = load(actors_path)


def cell(i):
    x, y = i % 4 * CELL, i // 4 * CELL
    return actors[y:y + CELL, x:x + CELL].copy()


def poly(points):
    m = np.zeros((CELL, CELL), np.uint8)
    cv2.fillPoly(m, [np.array(points, np.int32)], 1)
    return m.astype(bool)


def clean(img):
    """Drop the faint grey floor smudges baked under the boots."""
    rgb, a = img[..., :3].astype(int), img[..., 3].copy()
    a[a < 120] = 0
    out = img.copy()
    out[..., 3] = a
    solid = a > 200
    out[..., :3] = nearest_fill(img[..., :3], solid)
    out[..., 3] = np.where(a > 0, a, 0)
    return out


def cut(img, region, bleed=0, only=None):
    """Extract a part; `bleed` extends it under its neighbours to hide joints."""
    solid = img[..., 3] > 0
    core = region & solid
    if only is not None:
        core &= only
    out = np.zeros_like(img)
    out[core] = img[core]
    if bleed:
        k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * bleed + 1,) * 2)
        grown = cv2.dilate(core.astype(np.uint8), k).astype(bool) & solid & ~core
        # Skip the black outline when choosing the colour to extend.
        bright = core & (img[..., :3].max(2) > 45)
        fill = nearest_fill(img[..., :3], bright)
        out[grown, :3] = fill[grown]
        out[grown, 3] = 255
    return out


def inpaint(img, hole):
    m = (hole & (img[..., 3] > 0)).astype(np.uint8)
    ring = cv2.dilate(m, np.ones((3, 3), np.uint8)) & (img[..., 3] > 0).astype(np.uint8)
    img = img.copy()
    img[..., :3] = cv2.inpaint(img[..., :3], ring, 5, cv2.INPAINT_TELEA)
    return img


def hero_parts():
    f = clean(cell(6))
    walk = clean(cell(7))
    sleeve = poly([(147, 152), (163, 147), (173, 151), (170, 168), (171, 191), (142, 193), (137, 183), (142, 166)])
    fore = poly([(146, 191), (171, 190), (171, 203), (166, 222), (158, 224), (149, 219), (146, 207)])
    sword = poly([(176, 201), (187, 202), (186, 211), (205, 221), (232, 243), (244, 262), (241, 268), (228, 265), (198, 251), (176, 232), (172, 233), (162, 230), (163, 222)])
    head = poly([(118, 40), (216, 40), (216, 110), (198, 112), (195, 123), (187, 131), (177, 130), (168, 126), (158, 122), (151, 118), (142, 119), (133, 114), (118, 112)])
    cape = poly([(110, 158), (140, 159), (150, 155), (142, 167), (136, 182), (129, 198), (126, 216), (118, 232), (112, 256), (60, 256), (60, 180), (92, 162)])
    torso = poly([(112, 116), (150, 112), (190, 128), (194, 215), (190, 223), (127, 221), (126, 200), (136, 182), (142, 167), (150, 155), (140, 159), (112, 160)]) & ~head
    thigh = poly([(127, 214), (161, 219), (161, 236), (157, 247), (122, 247), (126, 232)])
    shin = poly([(112, 238), (124, 239), (158, 245), (156, 262), (149, 266), (150, 272), (161, 281), (158, 300), (112, 300)])
    fist = poly([(189, 170), (201, 178), (214, 180), (232, 184), (232, 210), (208, 210), (189, 199)])
    under = inpaint(f, sleeve | fore | sword)
    return {
        "cape": cut(f, cape, 16),
        "head": cut(f, head, 7),
        "torso": cut(under, torso),
        "thigh": cut(inpaint(f, fore), thigh, 9),
        "shin": cut(f, shin, 4),
        "sleeve": cut(f, sleeve, 3),
        "fore": cut(f, fore, 3),
        "sword": cut(f, sword),
        "fist": cut(walk, fist, 3),
    }


def step_frames():
    """Front/back walk: one steady upper body over three real leg poses.

    The old cycle alternated whole frames, so the sword swapped hands on each
    step and the same leg always led."""
    down, down_idle = clean(cell(2)), clean(cell(0))
    up, up_idle = clean(cell(5)), clean(cell(3))

    def green(img):
        r, g, b = [img[..., i].astype(int) for i in range(3)]
        m = (g > r - 4) & (g > b + 14) & (img[..., 3] > 0)
        return cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)).astype(bool)

    def shift(img, dx, dy):
        return cv2.warpAffine(img, np.float32([[1, 0, dx], [0, 1, dy]]), (CELL, CELL), flags=cv2.INTER_NEAREST)

    def mirror(img, axis):
        return cv2.warpAffine(img, np.float32([[-1, 0, 2 * axis], [0, 1, 0]]), (CELL, CELL), flags=cv2.INTER_NEAREST)

    def over(top, bottom):
        a = top[..., 3:4].astype(np.float32) / 255
        out = bottom.copy()
        out[..., :3] = (top[..., :3] * a + bottom[..., :3] * (1 - a)).astype(np.uint8)
        out[..., 3] = np.maximum(top[..., 3], bottom[..., 3])
        return out

    def raised(part, px):
        """Extend trousers upward so the hem or cape always overlaps them."""
        out = part.copy()
        slim = cv2.erode((part[..., 3] > 0).astype(np.uint8), np.ones((1, 7), np.uint8))
        core = cv2.erode(slim, np.ones((1, 5), np.uint8))
        for i in range(1, px):
            for mask, tone in ((core, (54, 46, 48)), (slim, (20, 15, 15))):
                up = shift(mask, 0, -i) > 0
                free = (out[..., 3] == 0) & up
                out[free] = (*tone, 255)
        return out

    def tidy(img):
        n, lab, stat, _ = cv2.connectedComponentsWithStats((img[..., 3] > 0).astype(np.uint8), connectivity=8)
        for k in range(1, n):
            if stat[k, 4] < 60:
                img[lab == k] = 0
        return img

    def build(img, legs, idle, idle_legs, offset, axis, lift):
        upper = img.copy()
        upper[legs] = 0
        upper = tidy(upper)
        a = raised(cut(img, legs), 6)
        p = raised(shift(tidy(cut(idle, idle_legs)), *offset), lift)
        return [over(upper, p), over(upper, a), over(upper, mirror(a, axis))]

    d_legs = poly([(130, 244), (150, 249), (163, 246), (172, 242), (188, 247), (201, 242), (203, 262), (200, 330), (130, 330)])
    d_idle = poly([(178, 247), (262, 247), (275, 330), (178, 330)])
    u_legs = poly([(148, 242), (222, 242), (222, 330), (148, 330)]) & ~green(up)
    u_idle = poly([(100, 271), (195, 271), (205, 330), (100, 330)]) & ~green(up_idle)
    frames = [mirror(down_idle, 181)] + build(down, d_legs, down_idle, d_idle, (-46, 3), 171, 12)
    frames += [up_idle] + build(up, u_legs, up_idle, u_idle, (41, -15), 189, 17)
    return frames


def beast_variants():
    base = clean(cell(11))[24:280, 12:316]
    hsv = cv2.cvtColor(base[..., :3], cv2.COLOR_RGB2HSV).astype(np.float32)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    ember = (h < 24) & (s > 135) & (v > 120)
    leaf = (h > 24) & (h < 60) & (s > 70)

    def make(fn):
        q = [h.copy(), s.copy(), v.copy()]
        fn(*q)
        o = np.dstack(q)
        o[..., 0] %= 180
        rgb = cv2.cvtColor(np.clip(o, 0, 255).astype(np.uint8), cv2.COLOR_HSV2RGB)
        return np.dstack([rgb, base[..., 3]])

    def thorn(hh, ss, vv):  # living wood: moss instead of embers
        hh[ember] = 38; ss[ember] *= .55; vv[ember] *= .80
        vv[leaf] *= 1.10

    def cinder(hh, ss, vv):  # scorched autumn coat
        hh[leaf] = hh[leaf] * .28 + 1; ss[leaf] *= 1.08; vv[leaf] *= 1.05
        ss[ember] *= 1.1; vv[ember] *= 1.15

    def sentinel(hh, ss, vv):  # ashen stone, white-hot seams
        rest = ~ember
        ss[rest] *= .55; vv[rest] *= .92
        hh[leaf] = 4; ss[leaf] = 150
        hh[ember] = hh[ember] * .8 + 1; vv[ember] = vv[ember] * 1.25 + 12

    def construct(hh, ss, vv):  # straw and pale timber
        hh[:] = 17 + (hh - 17) * .12
        ss[:] = 70 + ss * .22
        vv[:] = np.where(vv < 34, vv, 34 + vv * 1.12)

    return [make(thorn), make(cinder), make(sentinel), make(construct)]


def pack(entries, width, name):
    x = y = row = 0
    rects, placed = {}, []
    for key, img, box in entries:
        x0, y0, x1, y1 = box
        w, h = x1 - x0, y1 - y0
        if x + w + 8 > width:
            x, y, row = 0, y + row, 0
        placed.append((x + 4, y + 4, img[y0:y1, x0:x1]))
        rects[key] = (x + 4, y + 4, w, h, x0, y0)
        x += w + 8
        row = max(row, h + 8)
    sheet = np.zeros((y + row, width, 4), np.uint8)
    for px, py, img in placed:
        sheet[py:py + img.shape[0], px:px + img.shape[1]] = img
    # Bleed colour into the gutters so mipmaps never pick up black.
    sheet[..., :3] = nearest_fill(sheet[..., :3], sheet[..., 3] > 128)
    save(sheet, name)
    return rects


def bbox(img):
    ys, xs = np.where(img[..., 3] > 0)
    return max(0, xs.min() - 2), max(0, ys.min() - 2), min(CELL, xs.max() + 3), min(CELL, ys.max() + 3)


def bridge():
    """Weathered plank deck, drawn at 2x, generated procedurally."""
    rng = np.random.default_rng(7)
    W, H, P = 230, 196, 2  # P: one art pixel = two world-texture pixels
    img = np.zeros((H, W, 4), np.uint8)
    base = np.array([112, 84, 56])
    x = 6
    while x < W - 6:
        w = int(rng.integers(11, 16))
        w = min(w, W - 6 - x)
        top, bot = 14 + int(rng.integers(0, 3)), H - 20 - int(rng.integers(0, 3))
        tone = base * rng.uniform(.80, 1.12) + rng.normal(0, 3, 3)
        grain = np.repeat(rng.normal(0, 7, (1, w)), bot - top, 0) + rng.normal(0, 3, (bot - top, w))
        plank = tone[None, None] + grain[..., None]
        plank[:, 0] *= 1.22
        plank[:, -1] *= .42
        plank[-3:] *= .6
        for _ in range(int(rng.integers(0, 3))):
            ky, kx = int(rng.integers(8, bot - top - 8)), int(rng.integers(2, max(3, w - 4)))
            plank[ky:ky + 3, kx:kx + 2] *= .55
        for ny in (10, bot - top - 12):
            plank[ny:ny + 2, w // 2 - 1:w // 2 + 1] = (52, 46, 42)
        img[top:bot, x:x + w, :3] = np.clip(plank, 0, 255)
        img[top:bot, x:x + w, 3] = 255
        x += w
    mossy = cv2.GaussianBlur(rng.random((H, W)).astype(np.float32), (0, 0), 4)
    edge = np.minimum(np.abs(np.arange(H) - 14), np.abs(np.arange(H) - (H - 22)))[:, None]
    moss = (mossy > .515 + edge * .0022) & (img[..., 3] > 0) & (rng.random((H, W)) > .25)
    img[moss, :3] = (img[moss, :3] * .35 + np.array([92, 104, 48]) * .65 * rng.uniform(.8, 1.15, (moss.sum(), 1))).astype(np.uint8)

    def rail(y, h):
        for r in range(h):
            shade = [1.35, 1.15, 1.0, .85, .55][min(4, r * 5 // h)]
            img[y + r, 2:W - 2, :3] = np.clip(np.array([104, 76, 50]) * shade + rng.normal(0, 4, (W - 4, 1)), 0, 255)
            img[y + r, 2:W - 2, 3] = 255
        img[y + h, 2:W - 2] = (18, 16, 14, 255)
        img[y - 1, 2:W - 2] = (24, 20, 16, 255)

    def post(px, y, h):
        img[y - 1:y + h + 1, px - 1:px + 11] = (18, 16, 14, 255)
        for c in range(10):
            shade = [.8, 1.25, 1.35, 1.2, 1.05, .95, .85, .75, .6, .5][c]
            img[y:y + h, px + c, :3] = np.clip(np.array([112, 82, 54]) * shade + rng.normal(0, 4, (h, 1)), 0, 255)
        img[y:y + 3, px:px + 10, :3] = (156, 122, 82)

    rail(9, 6)
    rail(H - 26, 7)
    for px in (3, 58, 112, 166, W - 14):
        post(px, 1, 20)
        post(px, H - 36, 32)
    small = img[::P, ::P]
    return cv2.resize(small, None, fx=4, fy=4, interpolation=cv2.INTER_NEAREST)


repair_props()
parts = hero_parts()
entries = [(k, v, bbox(v)) for k, v in parts.items()]
steps = step_frames()
for i, frame in enumerate(steps):
    entries.append((("down" if i < 4 else "up") + str(i % 4), frame, bbox(frame)))
for name, img in zip(("thornback", "cinderback", "sentinel", "construct"), beast_variants()):
    entries.append((name, img, (0, 0, img.shape[1], img.shape[0])))
entries.append(("snake", clean(cell(9)), bbox(clean(cell(9)))))
entries.append(("hydra", clean(cell(10)), bbox(clean(cell(10)))))
b = bridge()
entries.append(("bridge", b, (0, 0, b.shape[1], b.shape[0])))
rects = pack(entries, 1280, "rigs.webp")
with open("scripts/rig_atlas.gd", "w") as fh:
    fh.write("extends RefCounted\n## Generated by tools/build_woodland_rigs.py. Do not edit by hand.\n")
    fh.write("## name: [atlas rectangle, position of its top-left in the source cell]\nconst PARTS = {\n")
    for k, (x, y, w, h, ox, oy) in rects.items():
        fh.write(f'\t"{k}":[Rect2({x},{y},{w},{h}),Vector2({ox},{oy})],\n')
    fh.write("}\n")
