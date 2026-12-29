"""A gondolatbuborék szívének rajza. (A kéz: models/pluss/forras/kez.py)
Futtatás a repó gyökeréből: python3 tools/sziv_rajz.py  (kell hozzá: pillow, numpy)"""
import numpy as np
from PIL import Image

HEART = (237, 92, 115)
SCALE, FINE = 26, 2  # képpont / egység, és ennyiszeres mintavétel


def grid(box):
    k = SCALE * FINE
    xs = np.arange(box[0], box[2], 1 / k)
    ys = np.arange(box[1], box[3], 1 / k)
    return np.meshgrid(xs, ys)


def save(layers, shape, path):
    rgb = np.zeros((*shape, 3))
    alpha = np.zeros(shape)
    for mask, color in layers:
        rgb[mask] = color
        alpha[mask] = 1
    h, w = shape[0] // FINE * FINE, shape[1] // FINE * FINE
    cut = lambda a: a[:h, :w].reshape(h // FINE, FINE, w // FINE, FINE, -1).mean((1, 3))
    soft = cut(alpha[..., None])
    color = cut(rgb * alpha[..., None]) / np.maximum(soft, 1e-6)
    Image.fromarray(np.dstack([color, soft * 255]).round().astype('uint8')).save(path)
    print(path, w // FINE, h // FINE)


x, y = grid((-6, -6, 6, 6))
t = np.linspace(0, 2 * np.pi, 721)
px, py = 16 * np.sin(t) ** 3 / 3.4, -(13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)) / 3.4
inside = np.zeros(x.shape, bool)
for i in range(len(t) - 1):
    cross = (py[i] > y) != (py[i + 1] > y)
    if cross.any():
        inside ^= cross & (x < (px[i + 1] - px[i]) * (y - py[i]) / (py[i + 1] - py[i] + 1e-12) + px[i])
save([(inside, HEART)], x.shape, 'assets/lamby/sziv.png')
