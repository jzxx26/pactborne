#!/usr/bin/env python3
"""Launcher icons from the project's own art: Fire-form Nox under the arena moon."""
import re
import numpy as np
import cv2
from PIL import Image

S = 432
parts = open("scripts/rig_atlas.gd").read()
x, y, w, h = map(int, re.search(r'"hydra":\[Rect2\((\d+),(\d+),(\d+),(\d+)\)', parts).groups())
nox = Image.open("assets/woodland/rigs.webp").convert("RGBA").crop((x, y, x + w, y + h))
yy, xx = np.mgrid[:S, :S].astype(np.float32)
sky = np.zeros((S, S, 3), np.float32)
v = (yy / S)[..., None]
sky[:] = np.array([20, 40, 62]) * (1 - v) + np.array([9, 18, 28]) * v
moon = np.hypot(xx - S / 2, yy - S * .47)
sky += np.clip(1 - moon / 210, 0, 1)[..., None] ** 2 * np.array([190, 92, 34])
disc = np.clip(118 - moon, 0, 1)[..., None]
face = np.array([246, 196, 118]) - np.clip((yy - xx * .3 - 90) / 300, 0, 1)[..., None] * np.array([40, 74, 66])
sky = sky * (1 - disc) + face * disc
back = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8)).convert("RGBA")
front = Image.new("RGBA", (S, S))
k = 246 / w  # inside Android's 66% adaptive safe circle
big = nox.resize((int(w * k), int(h * k)), Image.LANCZOS)
a = np.array(big)[..., 3]
at = ((S - big.width) // 2, int(S * .52 - big.height / 2))
halo = np.zeros((S, S), np.uint8)
halo[at[1]:at[1] + big.height, at[0]:at[0] + big.width] = a
halo = cv2.GaussianBlur(cv2.dilate(halo, np.ones((7, 7), np.uint8)), (0, 0), 3)
front.alpha_composite(Image.fromarray(np.dstack([np.full((S, S), 14), np.full((S, S), 14), np.full((S, S), 20), halo]).astype(np.uint8)))
front.alpha_composite(big, at)
back.convert("RGB").save("assets/ui/icon_background.png")
front.save("assets/ui/icon_foreground.png")
full = back.copy()
full.alpha_composite(front)
full = full.crop((54, 54, S - 54, S - 54)).resize((512, 512), Image.LANCZOS)
mask = np.zeros((512, 512), np.uint8)
cv2.rectangle(mask, (96, 0), (415, 511), 255, -1); cv2.rectangle(mask, (0, 96), (511, 415), 255, -1)
for c in ((96, 96), (415, 96), (96, 415), (415, 415)): cv2.circle(mask, c, 96, 255, -1, cv2.LINE_AA)
full.putalpha(Image.fromarray(mask))
full.save("assets/ui/icon.png")
full.resize((192, 192), Image.LANCZOS).save("assets/ui/icon_192.png")
