#!/usr/bin/env python3
"""Az eső hangja: assets/audio/sfx/eso_loop.ogg. Minden számított, nincs benne idegen felvétel.

Halk, egyenletes suhogás, rajta több ezer apró koppanás: levélen, földön, cserépen másképp szól.
Futtatás: python3 tools/eso_hang.py   (numpy, scipy és ffmpeg kell hozzá)
"""
import pathlib
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
LONG = 11.0
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/audio/sfx/eso_loop.ogg"
rng = np.random.default_rng(3)


def band(x, low, high, order=2):
    return sosfilt(butter(order, [low, high], "bandpass", fs=SR, output="sos"), x)


def drop(low, high, length):
    n = int(SR * length)
    t = np.arange(n) / SR
    f = rng.uniform(low, high)
    # Csepp: rövid zajkoppanás, alig hallható hangmagassággal, ami kicsit felszalad.
    body = 0.55 * np.sin(2 * np.pi * (f * t + f * 0.6 * t * t / length)) + 0.45 * rng.normal(0, 1, n)
    return body * np.exp(-t / (length * 0.2)) * np.minimum(1, t * 6000)


def main():
    n = int(SR * LONG)
    left, right = np.zeros(n), np.zeros(n)
    for channel in (left, right):
        noise = rng.normal(0, 1, n)
        channel += 0.16 * band(noise, 900, 5200, 1) + 0.05 * band(noise, 3500, 9500, 1) + 0.1 * band(rng.normal(0, 1, n), 180, 700, 1)
    kinds = ((1500, 4200, 0.011, 2600, 0.24), (700, 1500, 0.022, 700, 0.34), (2600, 6500, 0.006, 2600, 0.18))
    for low, high, length, count, loud in kinds:
        for _ in range(count):
            sound = drop(low, high, length * rng.uniform(0.7, 1.5)) * loud * rng.lognormal(-0.5, 0.7)
            at = rng.integers(0, n)
            pan = rng.uniform(0.15, 0.85)
            where = (at + np.arange(len(sound))) % n
            left[where] += sound * np.sqrt(1 - pan)
            right[where] += sound * np.sqrt(pan)
    track = np.stack([left, right], 1)
    # Varrat nélküli ismétlés: a vége átúszik az elejébe.
    fade = int(SR * 1.0)
    up = np.sin(np.linspace(0, np.pi / 2, fade))[:, None]
    head = track[:fade] * up + track[-fade:] * np.cos(np.linspace(0, np.pi / 2, fade))[:, None]
    track = np.concatenate([head, track[fade:-fade]])
    track = np.tanh(track / np.abs(track).max() * 2.2)
    track = track / np.abs(track).max() * 0.7
    raw = (track * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", str(OUT)], input=raw, check=True)
    print(OUT.name, round(len(track) / SR, 2), "mp", OUT.stat().st_size // 1024, "kB")


if __name__ == "__main__":
    main()
