#!/usr/bin/env python3
"""A tyúkok hangjai: halk kotyogás és kotkodácsolás. Minden számított, nincs benne idegen felvétel.

Futtatás: python3 tools/tyuk_hangok.py   (numpy, scipy és ffmpeg kell hozzá)
"""
import pathlib
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt

SR = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/audio/sfx"
rng = np.random.default_rng(5)


def call(pitch, length, formants, attack=0.006, rough=0.25, breath=0.12, shape=None):
    """Egy hang: a pitch (Hz) pontjai között csúszó, felhangdús zönge, a csőr rezonanciáin átszűrve."""
    n = int(SR * length)
    t = np.linspace(0, 1, n)
    f = np.interp(t, np.linspace(0, 1, len(pitch)), pitch)
    # Kis remegés, különben gépies.
    slow = np.interp(t, np.linspace(0, 1, max(3, int(length * 60))), rng.normal(0, 1, max(3, int(length * 60))))
    f = f * (1 + 0.02 * slow)
    phase = 2 * np.pi * np.cumsum(f) / SR
    tone = sum(np.sin(phase * k + rng.random() * 0.4) / k ** 0.75 for k in range(1, 15))
    # Rekedtség: félfrekvenciás lüktetés és levegő.
    tone *= 1 + rough * np.sin(phase * 0.5) + rough * 0.5 * rng.normal(0, 1, n)
    source = tone + breath * 6 * rng.normal(0, 1, n)
    out = np.zeros(n)
    for center, wide, gain in formants:
        low, high = max(120, center - wide), center + wide
        out += gain * sosfilt(butter(2, [low, high], "bandpass", fs=SR, output="sos"), source)
    body = shape(t) if shape else np.minimum(1, t * length / attack) * np.exp(-3.4 * t) * np.minimum(1, (1 - t) * length / 0.012)
    out *= body
    return out / np.abs(out).max()


KOT = [(820, 260, 1.0), (1500, 320, 0.55), (2700, 500, 0.22)]
DACS = [(1050, 330, 1.0), (1900, 420, 0.75), (3200, 650, 0.35)]


def kot(high=1.0):
    p = 430 * high * rng.uniform(0.93, 1.07)
    return call([p * 1.18, p, p * 0.72], rng.uniform(0.07, 0.095), KOT)


def kodacs():
    p = 520 * rng.uniform(0.96, 1.06)
    swell = lambda t: np.minimum(1, t / 0.12) ** 0.7 * (1 - 0.45 * t) * np.minimum(1, (1 - t) / 0.18)
    return call([p * 0.8, p * 1.25, p * 1.52, p * 1.4, p * 0.95], rng.uniform(0.4, 0.5), DACS, rough=0.36, breath=0.11, shape=swell)


def lay(parts, length):
    """parts: (kezdés mp-ben, hang, hangerő). Kis udvari visszhanggal."""
    track = np.zeros(int(SR * length))
    for at, sound, gain in parts:
        i = int(at * SR)
        track[i:i + len(sound)] += sound[:len(track) - i] * gain
    for delay, gain in ((0.031, 0.16), (0.053, 0.1), (0.087, 0.06)):
        d = int(delay * SR)
        track[d:] += track[:-d] * gain
    return sosfiltfilt(butter(1, 6500, "lowpass", fs=SR, output="sos"), track)


def save(name, track, loud):
    track = track / np.abs(track).max() * loud
    raw = (np.clip(track, -1, 1) * 32767).astype("<i2").tobytes()
    path = OUT / f"{name}.ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", str(path)], input=raw, check=True)
    print(path.name, round(len(track) / SR, 2), "mp", path.stat().st_size // 1024, "kB")


def main():
    save("tyuk_kot_1", lay([(0.0, kot(), 0.8), (0.27, kot(0.95), 0.6)], 0.6), 0.5)
    save("tyuk_kot_2", lay([(0.0, kot(1.05), 0.7), (0.2, kot(), 0.8), (0.52, kot(0.9), 0.55)], 0.85), 0.5)
    at, parts = 0.0, []
    for i in range(4):
        parts.append((at, kot(0.95 + 0.05 * i), 0.55 + 0.08 * i))
        at += rng.uniform(0.17, 0.23)
    save("tyuk_kodacs", lay(parts + [(at, kodacs(), 1.0)], at + 0.75), 0.75)
    parts = [(0.0, kot(), 0.6), (0.19, kot(1.05), 0.7), (0.4, kodacs(), 1.0), (1.05, kot(), 0.5), (1.24, kot(1.03), 0.55), (1.45, kodacs(), 0.85)]
    save("tyuk_kodacs_2", lay(parts, 2.2), 0.75)


if __name__ == "__main__":
    main()
