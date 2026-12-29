#!/usr/bin/env python3
"""A házak és a talaj felületeinek rajza. Futtatás: python3 tools/feluletek.py

Kimenet (512 x 512, minden irányban illeszkednek):
  assets/world/feluletek.png  piros = vakolat, zöld = fa (az erezet vízszintes), kék = kő és cserép
  assets/world/talaj.png      piros = gyep, zöld = kavicsos föld, kék = repedezett szikla
A 0.5 a változatlan szín, ennél sötétebb sötétít, világosabb világosít.
"""
from pathlib import Path

import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(12)


def noise(x, y):
    """Körbeérő sima zaj, x és y irányban ennyi cellával, 0..1 között."""
    grid = rng.random((y, x))
    u = np.arange(N) / N * x
    v = np.arange(N) / N * y
    i, j = u.astype(int), v.astype(int)
    f, g = u - i, v - j
    f, g = f * f * (3 - 2 * f), (g * g * (3 - 2 * g))[:, None]
    row = lambda k: grid[k % y][:, i % x] * (1 - f) + grid[k % y][:, (i + 1) % x] * f
    return row(j) * (1 - g) + row(j + 1) * g


def spread(a, low=2, high=98):
    lo, hi = np.percentile(a, [low, high])
    return np.clip((a - lo) / (hi - lo), 0, 1)


def stamp(page, x, y, long, wide, angle, power):
    """Lágy szélű simítónyom, a lap szélén átfordulva."""
    r = int(max(long, wide)) + 2
    ys, xs = np.mgrid[-r:r + 1, -r:r + 1]
    u = xs * np.cos(angle) + ys * np.sin(angle)
    v = -xs * np.sin(angle) + ys * np.cos(angle) + 0.006 * u * u
    d = np.clip(1.15 - np.sqrt((u / long) ** 2 + (v / wide) ** 2), 0, 1)
    page[(ys + y) % N, (xs + x) % N] += power * np.minimum(d * 3.5, 1) * (0.7 + 0.3 * np.sign(v))


def crack(page, x, y, angle, steps, power):
    for i in range(steps):
        angle += rng.normal(0, 0.28)
        x += np.cos(angle) * 1.5
        y += np.sin(angle) * 1.5
        fade = min(1.0, (steps - i) / 14, (i + 2) / 8)
        page[int(y) % N, int(x) % N] -= power * fade
        page[int(y + 1) % N, int(x) % N] += power * 0.35 * fade


def plaster():
    page = 0.5 + 0.12 * (spread(noise(3, 3) * 0.6 + noise(7, 7) * 0.4) - 0.5)
    for _ in range(420):
        stamp(page, *rng.integers(0, N, 2), rng.uniform(16, 44), rng.uniform(5, 13), rng.normal(0.35, 0.5), rng.choice([-1, 1]) * rng.uniform(0.015, 0.04))
    page += 0.05 * (noise(170, 170) - 0.5) + 0.05 * (noise(80, 80) - 0.5)
    for _ in range(7):
        crack(page, *rng.integers(0, N, 2), rng.uniform(0, 6.3), int(rng.uniform(40, 110)), 0.17)
    return page


def wood():
    # Az erezet a csomók körül kitér, ezért a zajt elcsúsztatott magasságban olvassa.
    ys, xs = np.mgrid[0:N, 0:N].astype(float)
    bend = 16 * (noise(3, 4) - 0.5) + 5 * (noise(8, 8) - 0.5)
    knots = np.zeros((N, N))
    for _ in range(5):
        kx, ky = rng.integers(0, N, 2)
        dx = (xs - kx + N / 2) % N - N / 2
        dy = (ys - ky + N / 2) % N - N / 2
        near = np.exp(-(dx / 34) ** 2 - (dy / 15) ** 2)
        bend += np.sign(dy + 0.01) * 14 * near
        knots += np.exp(-(dx / 11) ** 2 - (dy / 6) ** 2)
    at = ((ys + bend) % N).astype(int)
    lines = noise(4, 90) * 0.5 + noise(7, 200) * 0.3 + noise(3, 34) * 0.4
    page = 0.5 + 0.5 * (spread(lines[at, xs.astype(int)]) - 0.55)
    split = spread(noise(5, 62))[at, xs.astype(int)]
    page -= 0.32 * np.clip((split - 0.86) * 7, 0, 1)
    return page - 0.36 * np.clip(knots, 0, 1) + 0.04 * (noise(200, 200) - 0.5)


def stone():
    page = 0.5 + 0.22 * (spread(noise(9, 9) * 0.5 + noise(22, 22) * 0.3 + noise(50, 50) * 0.2) - 0.5)
    page += 0.12 * (noise(150, 150) - 0.5)
    pits = spread(noise(61, 61) * 0.55 + noise(103, 103) * 0.45)
    page -= 0.2 * np.clip((pits - 0.86) * 7, 0, 1)
    return page + 0.1 * np.clip((0.1 - pits) * 10, 0, 1)


def stroke(page, x, y, long, angle, bend, wide, power):
    """Egy fűszál: a tövétől a hegyéig elvékonyodó, ívelt vonás."""
    steps = int(long * 1.4)
    for i in range(steps):
        u = i / steps
        a = angle + bend * u
        x += np.cos(a) * long / steps
        y -= np.sin(a) * long / steps
        w = wide * (1 - u) ** 0.7
        r = int(w) + 1
        for dx in range(-r, r + 1):
            cover = np.clip(w - abs(dx) + 0.5, 0, 1)
            if cover > 0:
                j, i2 = int(y) % N, int(x + dx) % N
                page[j, i2] = page[j, i2] * (1 - cover) + (0.5 + power * (0.35 + 0.65 * u)) * cover


def turf():
    page = 0.36 + 0.12 * spread(noise(12, 12) * 0.6 + noise(30, 30) * 0.4)
    # Csomókban, a sötétebbek alul, a világosabbak fölül.
    for layer in range(3):
        for _ in range(330):
            cx, cy = rng.integers(0, N, 2)
            tone = [-0.16, 0.03, 0.2][layer] + rng.uniform(-0.05, 0.07)
            for _ in range(rng.integers(4, 8)):
                stroke(page, cx + rng.normal(0, 5), cy + rng.normal(0, 3), rng.uniform(13, 27), rng.normal(np.pi / 2, 0.42), rng.normal(0, 0.7), rng.uniform(1.0, 1.9), tone)
    return page


def earth():
    page = 0.48 + 0.2 * (spread(noise(7, 7) * 0.5 + noise(19, 19) * 0.3 + noise(47, 47) * 0.2) - 0.5) + 0.1 * (noise(140, 140) - 0.5)
    ys, xs = np.mgrid[-14:15, -14:15].astype(float)
    for _ in range(420):
        x, y = rng.integers(0, N, 2)
        a, long, wide = rng.uniform(0, np.pi), rng.uniform(1.6, 7.5) ** 1.1, rng.uniform(0.6, 0.9)
        u = (xs * np.cos(a) + ys * np.sin(a)) / long
        v = (-xs * np.sin(a) + ys * np.cos(a)) / (long * wide)
        d = np.sqrt(u * u + v * v)
        inside = np.clip((1.05 - d) * long * 0.8, 0, 1)
        # Fölülről kap fényt, alul árnyékos.
        light = 0.5 + rng.uniform(-0.1, 0.13) + 0.17 * np.clip(-ys / long, -1, 1)
        j, i = (ys.astype(int) + y) % N, (xs.astype(int) + x) % N
        shade = np.clip((1.45 - np.sqrt(u * u + (v - 0.2) ** 2)) * 1.6, 0, 1) * 0.16
        page[j, i] = (page[j, i] - shade * (1 - inside)) * (1 - inside) + light * inside
    return page


def crag():
    """Hegyi szikla: ferde kőrétegek, szabálytalan törések, helyenként hasadékok."""
    ys, xs = np.mgrid[0:N, 0:N].astype(float)
    bend = 46 * (noise(4, 4) - 0.5) + 16 * (noise(13, 13) - 0.5)
    at = ((ys + bend) % N).astype(int)
    col = xs.astype(int)
    layers = noise(3, 21) * 0.55 + noise(5, 52) * 0.3 + noise(9, 110) * 0.15
    bands = spread(layers[at, col])
    # Lépcsős rétegek: lapos sávok, köztük éles perem.
    steps = np.floor(bands * 6) / 6
    edge = bands * 6 - np.floor(bands * 6)
    page = 0.42 + 0.17 * steps + 0.05 * edge
    page -= 0.16 * np.clip(1 - edge * 7, 0, 1) * (0.35 + 0.65 * noise(11, 11))
    page += 0.1 * (spread(noise(24, 24) * 0.6 + noise(61, 61) * 0.4) - 0.5) + 0.08 * (noise(160, 160) - 0.5)
    for _ in range(26):
        x, y = rng.integers(0, N, 2)
        way = rng.choice([-1, 1]) * rng.uniform(0.9, 1.5)
        crack(page, x, y, way, int(rng.uniform(25, 80)), rng.uniform(0.14, 0.26))
    return page


def main():
    page = np.dstack([plaster(), wood(), stone()])
    ground = np.dstack([turf(), earth(), crag()])
    for name, picture in (("feluletek", page), ("talaj", ground)):
        path = Path(__file__).resolve().parent.parent / f"assets/world/{name}.png"
        Image.fromarray((np.clip(picture, 0, 1) * 255).astype("uint8")).save(path)
        print(path, path.stat().st_size // 1024, "kB")


if __name__ == "__main__":
    main()
