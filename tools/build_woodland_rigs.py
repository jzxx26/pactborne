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
    low = rgb.min(2).astype(int)
    spread = rgb.max(2).astype(int) - low
    # Backdrop left behind sign and stall openings.
    for x0, y0, x1, y1 in ((295, 526, 314, 576), (320, 528, 334, 548), (418, 568, 460, 606)):
        box = np.zeros_like(mask)
        box[y0:y1, x0:x1] = True
        mask[box & (low > 165) & (spread < 26)] = False
    # Tree cells: pale specks between leaves are backdrop, never foliage. Give
    # them the colour of the nearest leaf (the root stone, lower down, is real).
    leaves = np.zeros_like(mask)
    leaves[:300, :3 * CELL] = True
    pale = leaves & mask & (low > 105) & (spread < 48)
    pale = cv2.dilate(pale.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool) & leaves
    rgb = np.where(pale[..., None], nearest_fill(rgb, mask & ~pale), rgb).astype(np.uint8)
    smooth = cv2.morphologyEx(mask.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)).astype(bool)
    mask = np.where(leaves, smooth, mask)
    out = np.zeros_like(src)
    for i in range(12):  # per cell: colour must never bleed between sprites
        x, y = i % 4 * CELL, i // 4 * CELL
        s = np.s_[y:y + CELL, x:x + CELL]
        out[s] = soft_matte(rgb[s], mask[s])
    save(out, "props.webp")
    return out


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


A = 1.25  # world units per art pixel for the generated river props
BRIDGE_AT = (1228, 748)  # world position of the bridge image's top-left


def bridge():
    """Arched timber footbridge, split into a deck and a near railing so the
    hero can walk between them. Procedural; matches scripts/world.gd BRIDGE_*."""
    rng = np.random.default_rng(11)
    W, H = 168, 156
    INK = np.array([24, 18, 14])
    back = np.zeros((H, W, 4), np.uint8)
    front = np.zeros((H, W, 4), np.uint8)
    x0, x1 = 4, W - 4
    far, near = round((796 - BRIDGE_AT[1]) / A), round((908 - BRIDGE_AT[1]) / A)

    def lift(x):
        return int(round(8 * np.sin(np.pi * np.clip((x - x0) / (x1 - x0), 0, 1))))

    def put(img, x, y, col):
        if 0 <= x < W and 0 <= y < H:
            img[y, x] = (*np.clip(col, 0, 255).astype(int), 255)

    def stone(img, x, y, w, h):
        tone = np.array([104, 98, 92]) * rng.uniform(.82, 1.1)
        for yy in range(h):
            for xx in range(w):
                if (xx in (0, w - 1)) and (yy in (0, h - 1)):
                    continue
                c = tone * (1.25 if yy == 1 else .62 if yy >= h - 2 else 1) + rng.normal(0, 4)
                if xx in (0, w - 1) or yy in (0, h - 1):
                    c = INK
                elif yy < 3 and rng.random() < .3:
                    c = np.array([96, 108, 52])
                put(img, x + xx, y + yy, c)

    def post(img, x, base, h, w=6):
        for yy in range(h + 1):
            for xx in range(-1, w + 1):
                shade = [.75, 1.22, 1.1, .95, .8, .62][min(5, max(0, xx) * 6 // w)]
                c = np.array([122, 88, 56]) * shade + rng.normal(0, 4)
                if xx in (-1, w):
                    c = INK
                put(img, x + xx, base - h + yy, c)
        for xx in range(-2, w + 2):  # chamfered cap
            put(img, x + xx, base - h - 1, INK if xx in (-2, w + 1) else np.array([176, 134, 88]))
            put(img, x + xx, base - h, INK if xx in (-2, w + 1) else np.array([142, 104, 66]))
            if -2 < xx < w + 1:
                put(img, x + xx, base - h - 2, INK)

    def rail(img, base, up, thick):
        for x in range(x0, x1):
            y = base - lift(x) - up
            grain = rng.normal(0, 3)
            put(img, x, y - 1, INK)
            for t in range(thick):
                put(img, x, y + t, np.array([134, 98, 62]) * [1.28, 1.0, .74, .6][min(3, t * 4 // thick)] + grain)
            put(img, x, y + thick, INK)

    # Piles and curved braces standing in the water below the near edge.
    for px in (38, 80, 122):
        post(back, px, near + 21 - lift(px) // 2, 18, 7)
    # Deck planks run across the direction of travel.
    x = x0
    while x < x1:
        w = min(int(rng.integers(6, 9)), x1 - x)
        tone = np.array([124, 95, 66]) * rng.uniform(.84, 1.10) + rng.normal(0, 4, 3)
        t0, t1 = far - int(rng.integers(0, 2)), near + int(rng.integers(-1, 1))
        streak = rng.normal(0, 5, w)
        for xx in range(w):
            l = lift(x + xx)
            slope = 1 + .10 * np.cos(np.pi * (x + xx - x0) / (x1 - x0))
            run = 0.0
            for y in range(t0, t1):
                if rng.random() < .10:
                    run = rng.normal(0, 7)
                v = (y - far) / (near - far)
                wear = 1 + .16 * np.exp(-((v - .5) / .22) ** 2)  # foot traffic
                edge = .74 if v < .07 else .88 if v > .95 else 1  # rail shadow
                c = tone * slope * wear * edge + streak[xx] + run
                if xx == w - 1:
                    c = tone * .36
                elif xx == 0:
                    c = c * 1.14
                put(back, x + xx, y - l, c)
        for ny in (t0 + 4, t1 - 5):
            put(back, x + w // 2 - 1, ny - lift(x + w // 2), np.array([46, 40, 38]))
        if rng.random() < .28:  # chipped plank end
            for k in range(int(rng.integers(1, 3))):
                put(back, x + int(rng.integers(1, w)), t1 - 1 - k - lift(x), INK)
        x += w
    # Moss creeps in from the shaded sides.
    m = cv2.GaussianBlur(rng.random((H, W)).astype(np.float32), (0, 0), 2.4)
    for x in range(x0, x1):
        for y in range(far, near):
            d = min(y - far, near - y, (x - x0) * 1.5, (x1 - x) * 1.5)
            if m[y, x] > .52 + d * .006 and rng.random() < .7:
                put(back, x, y - lift(x), np.array([84, 98, 48]) * rng.uniform(.75, 1.2))
    # Side beam: the visible thickness that lifts the deck off the water.
    for x in range(x0, x1):
        y = near - lift(x)
        sag = int(round(5 * abs(2 * (x - x0) / (x1 - x0) - 1) ** 2))
        g = rng.normal(0, 3)
        put(back, x, y, INK)
        for t in range(1, 8 + sag):
            put(back, x, y + t, np.array([98, 70, 46]) * (1.25 if t == 1 else .9 if t < 5 else .6) + g)
        put(back, x, y + 8 + sag, INK)
    for px in range(12, W - 8, 24):  # beam ends
        for yy in range(5):
            for xx in range(5):
                rim = xx in (0, 4) or yy in (0, 4)
                put(back, px + xx, near + 2 + yy - lift(px), INK if rim else np.array([150, 114, 74]) * rng.uniform(.8, 1.1))
    # Stone abutments anchor both ends to the banks.
    for side in (0, 1):
        for row in range(3):
            for k in range(2):
                bx = 1 + k * 9 + (row % 2) * 3 if side == 0 else W - 22 + k * 9 + (row % 2) * 3
                stone(back, bx, near + 1 + row * 6, 10, 7)
        for k in range(2):
            stone(back, 1 + k * 9 if side == 0 else W - 20 + k * 9, far - 7, 10, 8)
    posts = (5, 42, 81, 120, W - 11)
    for px in posts:
        post(back, px, far + 2 - lift(px), 21)
    rail(back, far, 17, 4)
    rail(back, far, 8, 3)
    for px in posts:
        post(front, px, near + 5 - lift(px), 25)
    rail(front, near, 18, 4)
    rail(front, near, 8, 3)
    for px in posts:  # posts sit in front of the near rail
        post(front, px, near + 5 - lift(px), 25)
    for img, px, base in ((front, posts[0], near + 5), (front, posts[-1], near + 5)):
        for yy in range(9):  # lanterns on the near gateposts
            for xx in range(8):
                rim = xx in (0, 7) or yy in (0, 8)
                put(img, px - 1 + xx, base - 36 + yy, np.array([58, 44, 34]) if rim else np.array([255, 206, 112]) - abs(xx - 3.5) * 16)
        for xx in range(4):
            put(img, px + 1 + xx, base - 37, INK)
    return [cv2.resize(i, None, fx=3, fy=3, interpolation=cv2.INTER_NEAREST) for i in (back, front)]


def reeds():
    rng = np.random.default_rng(5)
    img = np.zeros((44, 34, 4), np.uint8)
    for k in range(15):
        x, h = rng.uniform(9, 25), int(rng.integers(16, 40))
        bend = (x - 17) * .5 + rng.normal(0, 2.5)
        tone = np.array([104, 122, 58]) * rng.uniform(.55, 1.15)
        for i in range(h):
            u = i / h
            xx, yy = int(round(x + bend * u * u)), 42 - i
            if 0 <= xx < 33:
                img[yy, xx] = (*np.clip(tone * (.6 + .6 * u), 0, 255).astype(int), 255)
                if u < .55:
                    img[yy, xx + 1] = (*np.clip(tone * .5, 0, 255).astype(int), 255)
        if k % 4 == 0 and h > 24:
            for i in range(7):
                img[42 - h - 1 + i, min(32, max(1, xx)):min(32, max(1, xx)) + 2] = (112 - i * 5, 70 - i * 3, 40, 255)
    return cv2.resize(img, None, fx=3, fy=3, interpolation=cv2.INTER_NEAREST)


def russet(props):
    """Autumn copy of the broadleaf, echoing the arena painting's red maples."""
    img = props[17:353, 2 * CELL + 24:2 * CELL + 336].copy()
    hsv = cv2.cvtColor(img[..., :3], cv2.COLOR_RGB2HSV).astype(np.float32)
    h, sat, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    leaf = np.clip((h - 21) / 5, 0, 1) * np.clip((110 - h) / 12, 0, 1)
    leaf[250:] = 0  # keep mossy roots green
    hsv[..., 0] = h + leaf * (np.clip(3 + (v - 60) * .055, 2, 13) - h)
    hsv[..., 1] = sat + leaf * (np.clip(sat * 1.05 + 25, 0, 205) - sat)
    hsv[..., 2] = v * (1 - .06 * leaf)
    img[..., :3] = cv2.cvtColor(np.clip(hsv, 0, 255).astype(np.uint8), cv2.COLOR_HSV2RGB)
    return img


fixed = repair_props()
parts = hero_parts()
entries = [(k, v, bbox(v)) for k, v in parts.items()]
steps = step_frames()
for i, frame in enumerate(steps):
    entries.append((("down" if i < 4 else "up") + str(i % 4), frame, bbox(frame)))
for name, img in zip(("thornback", "cinderback", "sentinel", "construct"), beast_variants()):
    entries.append((name, img, (0, 0, img.shape[1], img.shape[0])))
entries.append(("snake", clean(cell(9)), bbox(clean(cell(9)))))
entries.append(("hydra", clean(cell(10)), bbox(clean(cell(10)))))
deck, railing = bridge()
for name, img in (("bridge", deck), ("bridge_front", railing), ("reeds", reeds()), ("russet", russet(fixed))):
    entries.append((name, img, (0, 0, img.shape[1], img.shape[0])))
rects = pack(entries, 1280, "rigs.webp")
with open("scripts/rig_atlas.gd", "w") as fh:
    fh.write("extends RefCounted\n## Generated by tools/build_woodland_rigs.py. Do not edit by hand.\n")
    fh.write("## name: [atlas rectangle, position of its top-left in the source cell]\nconst PARTS = {\n")
    for k, (x, y, w, h, ox, oy) in rects.items():
        fh.write(f'\t"{k}":[Rect2({x},{y},{w},{h}),Vector2({ox},{oy})],\n')
    fh.write("}\n")
