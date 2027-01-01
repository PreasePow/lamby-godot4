#!/usr/bin/env python3
"""A mélységi békák bőrének csempézhető rajza, 4096 képpontos. python3 pikkely.py KI.png   (kell hozzá: numpy scipy Pillow; kb. 1 perc)
r = nyitottság (a barázdák mélyén sötét), g és a = a felszín lejtése x és y irányban (128 = vízszintes, +-127 = +-LEJT), b = árnyalat (128 = a festett szín).
A lejtés azért jut a g és az a csatornába, mert a videókártya tömörítése ezekben a legpontosabb.
Egy csempe 416 játékbeli képpont, hosszabb a testüknél, így sehol sem ismétlődik. x a testrész hossza: a pikkelyek hegye előre mutat."""
import os, sys
os.environ.setdefault("OMP_NUM_THREADS", "1")
import numpy as np
from scipy import fft, ndimage as nd
from PIL import Image

N, WIDE, LEJT = 4096, 416.0, 1.2
DOT = N / WIDE                      # ennyi rajzpont egy játékbeli képpont
ROWS, COLS = 96, 64
PITCH, GAP = N / ROWS, N / COLS
rng = np.random.default_rng(3)
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
wave_y, wave_x = (fft.fftfreq(N)[:, None] * N).astype(np.float32), (fft.rfftfreq(N)[None] * N).astype(np.float32)


def noise(low, high, tilt=1.0, squeeze=1.0):
    """Csempézhető zaj, low és high közötti hullámszámmal; squeeze: ennyiszer hosszabb foltok y irányban."""
    f = np.hypot(wave_y * squeeze, wave_x); wave = fft.rfft2(rng.standard_normal((N, N), np.float32))
    wave *= np.where((f >= low) & (f <= high), np.maximum(f, 1e-3) ** -tilt, 0)
    out = fft.irfft2(wave, (N, N)).astype(np.float32)
    return out / out.std()


def blur(a, wide):
    return nd.gaussian_filter(a, wide, mode="wrap", truncate=3)


def dots(count, wide, low, high, where):
    """Szétszórt kerek pöttyök (pórus, szemölcs, petty) ott, ahol a where nagy."""
    out = np.zeros((N, N), np.float32); y, x = rng.integers(0, N, (2, count))
    np.add.at(out, (y, x), rng.uniform(low, high, count) * where[y, x])
    return blur(out, wide) * (2 * np.pi * wide * wide)


def line(x0, y0, way, long, bow, wide, wobble):
    """Egy karcolás környéke: a hossza mentén s = 0..1, keresztben t rajzpont."""
    half = int(long * .5 + abs(bow) + wide * 4 + 6); gy, gx = np.mgrid[-half:half, -half:half].astype(np.float32)
    s = (gx * np.cos(way) + gy * np.sin(way)) / long + .5; t = -gx * np.sin(way) + gy * np.cos(way)
    t = t - bow * (1 - (2 * s - 1) ** 2) - wobble * np.sin(s * long / 23 + x0) - wobble * .6 * np.sin(s * long / 9.1 + y0)
    return np.ix_((np.arange(-half, half) + int(y0)) % N, (np.arange(-half, half) + int(x0)) % N), s, t


# ------------------------------------------------------------ alapbőr a pikkelyek alatt: ráncos, eres, nyálkás hártya
rough, mid = noise(50, 190, 1.9), noise(24, 110, 1.3)
big, slow = noise(5, 22, 1.4), noise(2, 7, 1.0)
folds = np.clip(1 - np.abs(noise(40, 200, 1.1, .45)), 0, 1) ** 2
veins = np.clip(1 - np.abs(noise(14, 90, 1.5)) * 7, 0, 1) * smooth(-.3, .9, mid)
high = (-.34 + .05 * folds + .035 * rough + .07 * veins).astype(np.float32)
tone = (.40 - .08 * veins + .03 * rough).astype(np.float32)
rim = np.zeros((N, N), np.float32)                          # a pikkelyek pereme

# ------------------------------------------------------------ pikkelyek: eltolt sorok, lágyan torzított rácson
r, c = (a.ravel() for a in np.meshgrid(np.arange(ROWS), np.arange(COLS), indexing="ij")); many = len(r)
px = (r + .5) * PITCH; py = (c + .5 * (r % 2) + .25) * GAP
at = lambda f, x, y: f[np.mod(y, N).astype(int), np.mod(x, N).astype(int)]
push_x, push_y = blur(noise(4, 12, 1.5), 30) * 34, blur(noise(4, 12, 1.5), 30) * 34
# Ahol a rács széthúzódik, ott nagyobbak a pikkelyek.
grow = np.sqrt(np.clip(1 + (at(push_x, px + 40, py) - at(push_x, px - 40, py)) / 80, .4, 2) * np.clip(1 + (at(push_y, px, py + 40) - at(push_y, px, py - 40)) / 80, .4, 2))
bx = px + at(push_x, px, py) + rng.normal(0, 1.9, many); by = py + at(push_y, px, py) + rng.normal(0, 2.3, many)
plate = (rng.random(many) < .05) & (at(slow, px, py) > -.5)                                                      # csontos lemezek a többi közt
size = np.clip(grow, .68, 1.45) * rng.uniform(.93, 1.08, many) * np.where(plate, 1.45, 1.0)
turn = np.radians(rng.normal(0, 4, many) + .30 * at(push_y, px + 300, py)); lost = rng.random(many) < .004
hue, lift, sharp = rng.normal(0, 1, many), rng.uniform(.75, 1.25, many), rng.uniform(1.9, 2.5, many)
ridge, ring, lean = rng.random(many) ** 2, rng.uniform(3.4, 5.2, many), rng.normal(0, .11, many)
chips, seed = rng.random(many), rng.integers(0, N, (many, 2))
order = [(x + s, i) for i, x in enumerate(bx) for s in (-N, 0, N) if -140 * size[i] < x + s < N + 40]
for x, i in sorted(order, reverse=True):                    # a hátrébb ülő fekszik fölül
    if lost[i]: continue
    long, half = PITCH * 2.08 * size[i], GAP * .545 * size[i] * (1 + .05 * np.clip(hue[i], -1, 1))
    x0, x1 = max(0, int(x - .35 * long)), min(N, int(x + max(long * 1.1, half * 1.2)) + 3)
    if x1 <= x0: continue
    xs = np.arange(x0, x1); ys = np.arange(int(by[i] - half * 1.5) - 3, int(by[i] + half * 1.5) + 4); gx = xs - x; gy = (ys - by[i])[:, None]
    u = (gx * np.cos(turn[i]) + gy * np.sin(turn[i])) / long; w = (-gx * np.sin(turn[i]) + gy * np.cos(turn[i])) / half - lean[i] * u
    spot = np.ix_(ys % N, xs); far = np.ix_((ys + seed[i, 0]) % N, (xs + seed[i, 1]) % N); jag = rough[far]
    edge = (np.abs(w) ** 2.3 + np.clip(u, 0, 2) ** sharp[i]) ** (1 / 2.2) + .007 * jag       # 0 = töve, 1 = pereme
    for q in range(int(chips[i] < .09) + int(chips[i] < .02)):    # letört perem
        o = seed[i, q] / N * 2.2 - 1.1; wide = .08 + .13 * (seed[i, 1 - q] % 97) / 97
        edge = np.maximum(edge, 1 + .9 * (wide - np.hypot(w - np.sin(o) * .98, (u - np.cos(o) * .98) * 1.3)) + .03 * jag)
    inside = (edge < 1) & (u > -.3)
    bevel = 1 - (1 - np.clip((1 - edge) / .24, 0, 1)) ** 2
    rings = np.sin((edge + .035 * mid[far]) * 2 * np.pi * ring[i]) * smooth(.35, .60, edge) * (1 - smooth(.84, .93, edge))
    rays = np.sin(np.arctan2(w, u + .35) * 27 + 1.2 * jag) * smooth(.45, .9, edge)
    keel = np.exp(-(w / .10) ** 2) * smooth(.15, .5, u) * (1 - smooth(.80, .96, u)) * (ridge[i] + .5 * plate[i])
    up = (.06 + .95 * np.clip(u, 0, 1) * lift[i] + bevel * (.22 + .26 * (1 - w ** 2)) + .15 * keel + .020 * rings + .008 * rays + .006 * jag) * (1 + .35 * plate[i])
    shade = .5 + .055 * hue[i] + .04 * plate[i] + .026 * rings + .010 * rays + .04 * keel + .17 * (np.clip(u, 0, 1) - .6) + .07 * smooth(.62, .90, edge) + .014 * jag
    for field, own in ((high, up), (tone, shade), (rim, 1 - bevel)): field[spot] = np.where(inside, own, field[spot])

# ------------------------------------------------------------ szemölcsök, pórusok, hegek
warts = dots(900, 5.0, .5, 1.3, smooth(.1, 1.0, big)) + dots(260, 9.0, .5, 1.1, smooth(.2, 1.1, -slow)); warts = 1 - np.exp(-warts * 1.3)
pores = 1 - np.exp(-1.4 * dots(15000, 2.0, .3, 1.0, smooth(-.6, .6, mid)))
high += .34 * warts - .10 * pores; tone += .05 * warts - .11 * pores
marks = []
for _ in range(16):                                         # karomnyomok: párhuzamos, beforrt vágások
    x0, y0 = rng.integers(0, N, 2); way = rng.uniform(.5, 2.6); long = rng.uniform(170, 430)
    for q in range(rng.integers(2, 5)):
        marks.append((x0 - np.sin(way) * q * 34 + rng.normal(0, 8), y0 + np.cos(way) * q * 34, way + rng.normal(0, .05), long * rng.uniform(.6, 1.05), long * .09, rng.uniform(4.5, 7.5), 2.0, 1.0))
for _ in range(190):                                        # friss, vékony karcok
    marks.append((*rng.integers(0, N, 2), rng.uniform(0, np.pi), rng.uniform(26, 130), rng.normal(0, 7), rng.uniform(1.3, 2.4), .8, .5))
cut, lips, pale = (np.zeros((N, N), np.float32) for _ in range(3))
for x0, y0, way, long, bow, wide, wobble, deep in marks:
    spot, s, t = line(x0, y0, way, long, bow, wide, wobble); on = deep * ((s > 0) & (s < 1)); w = wide * np.sin(np.clip(s, 0, 1) * np.pi).clip(0, 1) ** .6 + 1e-3
    for field, own in ((cut, np.exp(-(t / w) ** 2)), (lips, np.exp(-((np.abs(t) - 1.9 * w) / (.9 * w)) ** 2)), (pale, np.exp(-(t / (1.5 * w)) ** 2))):
        field[spot] = np.maximum(field[spot], own * on)
scar = np.clip(pale * 1.5, 0, 1)
high += (blur(high, 7) * .8 - high) * .55 * scar - .36 * cut + .12 * lips
tone += (.62 + .02 * rough - tone) * .5 * scar

# ------------------------------------------------------------ nagy foltok, pettyek
own = big + .30 * mid + .16 * rough
spots = smooth(.55, 1.05, own) * (.55 + .45 * smooth(-.5, .9, slow)); light = smooth(.75, 1.5, -own)
fleck = smooth(.35, .7, dots(2600, 5.5, .5, 1.2, smooth(-.2, .8, slow)) + .10 * rough)
tone += -.050 * veins - .205 * spots + .085 * light - .10 * fleck * (1 - spots) + .035 * slow.clip(-2, 2)

# ------------------------------------------------------------ nyitottság, lejtés, mentés
deepness = sum(a * np.clip(blur(high, s) - high, 0, None) for a, s in ((.9, 3.0), (1.3, 9.0), (1.5, 20.0)))
open_ = np.exp(-1.7 * deepness) * (1 - .45 * rim ** 3) * (.90 + .14 * smooth(-.1, .9, high)) / .94
high = blur(high, 1.8)
dx, dy = ((np.roll(high, -1, a) - np.roll(high, 1, a)) * .5 * DOT for a in (1, 0))
soft = np.maximum(1, np.hypot(dx, dy) / LEJT); dx /= soft; dy /= soft
tone += .5 - tone.mean()
print("lejtés szórása %.3f %.3f  árnyalat %.3f+-%.3f  nyitottság %.3f+-%.3f" % (dx.std(), dy.std(), tone.mean(), tone.std(), open_.mean(), open_.std()))
def pack(a, step):
    """Kerekítés step árnyalatonként, és csak akkor vált, ha a balra lévő értéktől érdemben eltér: így kisebb a fájl. A nulla lejtés pontosan 128."""
    a = np.clip(a * 255, 0, 255); near = 128 + np.round((a - 128) / step) * step; last = near[:, -64]
    for x in range(-63, N): near[:, x] = last = np.where(np.abs(a[:, x] - last) > step * .6, near[:, x], last)
    return np.clip(near, 0, 255).astype(np.uint8)


skin = np.dstack([pack(np.minimum(blur(open_, 1.2), .97), 12), pack(.502 + .498 * dx / LEJT, 5), pack(blur(tone, 1.5), 7), pack(.502 + .498 * dy / LEJT, 5)])
Image.fromarray(skin).save(sys.argv[1], compress_level=9)
print(sys.argv[1], os.path.getsize(sys.argv[1]) // 1024, "kB")
