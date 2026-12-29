#!/usr/bin/env python3
"""Az ereszcsatornából kifolyó víz hangja: assets/audio/sfx/csorgas_loop.ogg. Minden számított, nincs benne idegen felvétel.

A csobogás apró buborékok zenéje: mindegyik egy rövid, fölfelé csúszó, gyorsan elhaló hang. Alatta halk
zúgás a cső üregéből és sistergés a kőlapról. Futtatás: python3 tools/csorgas_hang.py   (numpy, scipy, ffmpeg)
"""
import pathlib
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
LONG = 9.0
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/audio/sfx/csorgas_loop.ogg"
rng = np.random.default_rng(12)


def band(x, low, high, order=2):
    return sosfilt(butter(order, [low, high], "bandpass", fs=SR, output="sos"), x)


def bubble():
    # Kis buborék magasan, nagy mélyen szól, és a nagyobb tovább cseng.
    f = float(np.exp(rng.normal(np.log(1050), 0.5)))
    f = min(max(f, 330), 4200)
    length = min(0.16, 34.0 / f + 0.012)
    n = int(SR * length)
    t = np.arange(n) / SR
    rise = rng.uniform(0.05, 0.5)
    sound = np.sin(2 * np.pi * (f * t + f * rise * t * t / (2 * length)))
    return sound * np.exp(-t / (length * 0.24)) * np.minimum(1, t * 1500) * (1000 / f) ** 0.35


def main():
    n = int(SR * LONG)
    # A folyás ereje lassan ingadozik.
    slow = np.interp(np.arange(n), np.linspace(0, n, 40), rng.uniform(0.6, 1.0, 40))
    left, right = np.zeros(n), np.zeros(n)
    for channel in (left, right):
        channel += slow * (0.11 * band(rng.normal(0, 1, n), 260, 900, 1) + 0.05 * band(rng.normal(0, 1, n), 2200, 8000, 1))
    for _ in range(int(LONG * 175)):
        sound = bubble() * 0.16 * rng.lognormal(-0.4, 0.8)
        at = rng.integers(0, n)
        pan = rng.uniform(0.3, 0.7)
        where = (at + np.arange(len(sound))) % n
        left[where] += sound * np.sqrt(1 - pan) * slow[at]
        right[where] += sound * np.sqrt(pan) * slow[at]
    track = np.stack([left, right], 1)
    fade = SR
    up = np.sin(np.linspace(0, np.pi / 2, fade))[:, None]
    head = track[:fade] * up + track[-fade:] * np.cos(np.linspace(0, np.pi / 2, fade))[:, None]
    track = np.concatenate([head, track[fade:-fade]])
    track = np.tanh(track / np.abs(track).max() * 1.8)
    track = track / np.abs(track).max() * 0.7
    raw = (track * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", str(OUT)], input=raw, check=True)
    print(OUT.name, round(len(track) / SR, 2), "mp", OUT.stat().st_size // 1024, "kB")


if __name__ == "__main__":
    main()
