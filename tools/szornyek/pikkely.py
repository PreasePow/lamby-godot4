#!/usr/bin/env python3
"""A pikkelyek csempézhető rajza: r = magasság (a széle sötét), g = pikkelyenként más árnyalat. python3 pikkely.py KI.png"""
import sys
import numpy as np
from PIL import Image

N, COLS, ROWS = 256, 4, 6
rng = np.random.default_rng(3)
tone = rng.uniform(0, 1, (ROWS, COLS)); size = rng.uniform(.9, 1.1, (ROWS, COLS))
y, x = np.mgrid[0:N, 0:N] / N
high = np.zeros((N, N)); shade = np.zeros((N, N)); done = np.zeros((N, N), bool)
# x a testrész hossza: a pikkelyek hegye előre mutat, és ráfekszik a következő sorra. Fölül a leghátsó sor van.
for step in range(ROWS + 3, -3, -1):
    r = step % ROWS
    for c in range(-1, COLS + 1):
        cy = (c + .5 * (step % 2)) / COLS; k = size[r, c % COLS]
        u = (x - step / ROWS) * ROWS / 2.1; v = (y - cy) * COLS / 1.12 / k * 2
        v = (v + COLS / 1.12 / k) % (2 * COLS / 1.12 / k) - COLS / 1.12 / k
        edge = np.where(u < 0, 9, np.abs(v) ** 2.2 + np.clip(u, 0, 2) ** 2.4)     # lekerekített pajzs
        inside = (edge < 1) & (u >= 0)
        h = np.clip((1 - edge) * 2.4, 0, 1) ** .6 * (.62 + .38 * u) * (1 - .1 * np.abs(v) + .12 * np.exp(-(v / .13) ** 2))
        put = inside if step < 0 else inside
        high[put] = h[put]; shade[put] = tone[r, c % COLS]
Image.fromarray(np.dstack([np.clip(high, 0, 1) * 255, shade * 255, np.zeros((N, N))]).astype(np.uint8)).save(sys.argv[1])
