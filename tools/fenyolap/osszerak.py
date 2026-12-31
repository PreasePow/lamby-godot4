#!/usr/bin/env python3
"""A lefényképezett fenyőkből rajzlap: python3 tools/fenyolap/osszerak.py MAPPA (Pillow, numpy, scipy)"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

folder, W, H = sys.argv[1], 400, 640
colors, ways, wide = np.zeros((H * 2, W * 5, 4), "u1"), np.zeros((H, W // 2 * 5, 3), "u1"), np.zeros(H)


def shrink(image, alpha, w, h):
    """Kicsinyítés az átlátszósággal súlyozva, hogy ne legyen sötét szegélye."""
    fy, fx = image.shape[0] // h, image.shape[1] // w
    a = alpha.reshape(h, fy, w, fx).mean((1, 3))
    c = (image * alpha[..., None]).reshape(h, fy, w, fx, 3).mean((1, 3)) / np.maximum(a, 1e-6)[..., None]
    # A lapon kívüli rész a legközelebbi ág színét kapja.
    near = ndimage.distance_transform_edt(a < 0.02, return_distances=False, return_indices=True)
    return c[near[0], near[1]], a


for n in range(10):
    x, y = n % 5, n // 5
    for name, sheet, w, h in (("szin", colors, W, H), ("irany", ways, W // 2, H // 2)):
        raw = np.array(Image.open(f"{folder}/{name}_{n}.png").convert("RGBA")).astype(float)
        c, a = shrink(raw[..., :3], raw[..., 3] / 255, w, h)
        sheet[y * h:(y + 1) * h, x * w:(x + 1) * w, :3] = c.round()
        if name == "szin":
            sheet[y * h:(y + 1) * h, x * w:(x + 1) * w, 3] = (a * 255).round()
            columns = np.abs(np.arange(W) + 0.5 - W / 2)
            wide = np.maximum(wide, np.where(a > 0.3, columns, 0).max(1))
Image.fromarray(colors).save("assets/world/fenyok.png", optimize=True)
Image.fromarray(ways).save("assets/world/fenyok_irany.png", optimize=True)
# A közös körvonal: ezeken a magasságokon ilyen széles (a lap felének arányában).
levels = [0, 0.09, 0.2, 0.36, 0.54, 0.72, 0.88, 1]
rows = [int(l * (H - 1)) for l in levels]
print("fentről lefelé (magasság, félszélesség):")
for i, l in enumerate(levels):
    lo, hi = rows[max(i - 1, 0)], rows[min(i + 1, len(rows) - 1)]
    print(f"  {l}: {wide[lo:hi + 1].max() / (W / 2):.3f} (itt {wide[rows[i]] / (W / 2):.3f})")
