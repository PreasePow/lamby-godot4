"""A barlang falának festett sziklafelülete: assets/world/barlang_szikla.png (csempézhető).
R = festett árnyalat (élek, rétegek, repedések), G, B = a felület dőlése (x, fölfelé), A = mélység (repedés 0, kiugró 1)."""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

N = 2048
rng = np.random.default_rng(31)
Y, X = np.meshgrid((np.arange(N, dtype=np.float32) + .5) / N, (np.arange(N, dtype=np.float32) + .5) / N, indexing="ij")


def blur(a, s):
    return gaussian_filter(a, s, mode="wrap")


def noise(cells, squash=1.0, octaves=4):
    out = np.zeros((N, N), np.float32)
    for o in range(octaves):
        n = cells * 2 ** o
        grid = rng.standard_normal((max(2, int(n * squash)), n)).astype(np.float32)
        out += map_coordinates(grid, [Y * grid.shape[0], X * grid.shape[1]], order=3, mode="grid-wrap") * .5 ** o
    return out / out.std()


def crag(count, wide, steep, warp):
    """Ferde lapok fölső burka: faragott tömbök, köztük éles völgyek."""
    wx, wy = noise(4) * warp, noise(4) * warp
    top = np.full((N, N), -9., np.float32)
    under = top.copy()
    who = np.zeros((N, N), np.int16)
    side = int(np.ceil(np.sqrt(count)))
    for i in range(side * side):
        cx, cy = ((i % side) + rng.uniform(.05, .95)) / side, ((i // side) + rng.uniform(.05, .95)) / side
        dx = (X + wx - cx + .5) % 1 - .5
        dy = (Y + wy - cy + .5) % 1 - .5
        turn = rng.normal(0, .35)
        a, b = dx * np.cos(turn) + dy * np.sin(turn), -dx * np.sin(turn) + dy * np.cos(turn)
        far = (np.abs(a) / wide) ** 2.6 + np.abs(b) ** 2.6 * 1.0
        far = far ** (1 / 2.6) * side
        h = rng.uniform(-.22, .22) + (a * rng.normal(0, steep) + b * rng.normal(.25, steep)) * side - far * .8 - far ** 3 * .25
        new = h > top
        under = np.where(new, top, np.maximum(under, h))
        top = np.where(new, h, top)
        who = np.where(new, i, who)
    return top, top - under, who


big, gap, who = crag(36, 1.75, .30, .020)
small, gap2, who2 = crag(300, 1.5, .34, .010)
strata = noise(3, 4., 4)
grain = noise(24, 1.6, 5)
# Repedések: a tömbök határán, helyenként elhalva; és kisebb hajszálrepedések.
deep = np.exp(-(gap / .035) ** 1.2)
deep *= np.clip(.75 + .35 * noise(5), .15, 1.)
hair = np.exp(-(gap2 / .030) ** 1.2) * np.clip(noise(4) * .9 - .1, 0., 1.)
height = 1.15 * big + .30 * small + .035 * strata + .011 * grain - .16 * blur(deep, 3) - .07 * blur(hair, 1.5)
height = blur(height.astype(np.float32), 1.3)
soft = blur(height, 26)
gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * N / 2
gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * N / 2
nx, ny = -gx * .085, gy * .085
long = np.sqrt(1 + nx * nx + ny * ny)
nx, ny = nx / long, ny / long
# A festés: lapos ecsetfoltok tömbönként, világos fölső élek, sötét hasadékok.
tones = rng.uniform(-1, 1, 4000).astype(np.float32)
strokes = noise(5, 9., 5)
up = np.clip(ny, 0, 1)
ridge = np.clip((height - blur(height, 7)) * 16, -1, 1)
tone = .50 + .055 * tones[who] + .040 * tones[who2 + 100] + .034 * strokes + .012 * grain + .05 * np.tanh(strata)
tone += .17 * up + .20 * np.clip(ridge, 0, 1) - .15 * np.clip(-ridge, 0, 1) + .10 * np.tanh((height - soft) * 3)
tone -= .42 * blur(deep, 1.6) + .20 * blur(hair, 1.2)
# Néhány széles árnyalat, mint a festékrétegek.
step = np.round(tone * 9) / 9
tone = np.clip(tone * .62 + blur(step, 1.4) * .38, .02, 1)
cave = np.clip(.62 + (height - soft) * .9 - .6 * blur(deep, 2), 0, 1)
pic = np.stack([tone, nx * .5 + .5, ny * .5 + .5, np.maximum(cave, 2 / 255)], -1)
Image.fromarray((np.clip(pic, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(sys.argv[1] if len(sys.argv) > 1 else "assets/world/barlang_szikla.png")
