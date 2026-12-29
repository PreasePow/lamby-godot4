#!/usr/bin/env python3
"""A tyúkok tíz hangja: hatféle halk kotyogás és négyféle kotkodácsolás. Minden számított, nincs benne idegen felvétel.

A hangzást valódi tyúkhangok mért átlagaihoz igazítottam: egy "kot" 35-75 ezredmásodperc, az alaphangja 350-650 Hz,
a legerősebb része 700-1200 Hz között van, fölötte gyorsan halkul; a hangerő a hang közepe táján a legnagyobb.

Futtatás: python3 tools/tyuk_hangok.py   (numpy, scipy és ffmpeg kell hozzá)
"""
import pathlib
import subprocess

import numpy as np
from scipy.signal import butter, lfilter, sosfilt, sosfiltfilt

SR = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/audio/sfx"
rng = np.random.default_rng(12)


def resonator(x, freq, wide):
    """Egy rezonancia (a csőr és a torok ürege), időben változó középfrekvenciával is."""
    r = np.exp(-np.pi * wide / SR)
    if np.isscalar(freq):
        return lfilter([1 - r], [1, -2 * r * np.cos(2 * np.pi * freq / SR), r * r], x)
    out, a, b = np.zeros(len(x)), 0.0, 0.0
    c = 2 * r * np.cos(2 * np.pi * freq / SR)
    gain = 1 - r
    for i in range(len(x)):
        out[i] = gain * x[i] + c[i] * a - r * r * b
        b, a = a, out[i]
    return out


def voice(pitch, length, mouth, peak=0.43, rough=0.12, breath=0.05, wide=170, trill=0.0, second=0.0):
    """Egy hang. pitch: az alaphang pontjai (Hz), mouth: a fő rezonancia pontjai (Hz), peak: hol a leghangosabb (0..1)."""
    n = int(SR * length)
    t = np.linspace(0, 1, n)
    f = np.interp(t, np.linspace(0, 1, len(pitch)), pitch)
    f = sosfiltfilt(butter(1, 90, "lowpass", fs=SR, output="sos"), np.pad(f, 400, "edge"))[400:-400]
    drift = np.interp(t, np.linspace(0, 1, max(4, int(length * 90))), rng.normal(0, 1, max(4, int(length * 90))))
    f = f * (1 + 0.013 * drift)
    phase = 2 * np.pi * np.cumsum(f) / SR
    # A szirinx zöngéje: gyorsan gyengülő felhangok; a két oldala kicsit eltérhet (kettős hang).
    tone = sum(np.sin(k * phase + 0.3 * k * k) / k ** 0.75 for k in range(1, 13))
    if second > 0:
        other = 2 * np.pi * np.cumsum(f * 1.036 + 9) / SR
        tone = tone * (1 - second) + second * sum(np.sin(k * other + 0.7 * k) / k ** 0.75 for k in range(1, 13))
    # Rekedtség: félfrekvenciás lüktetés és zajos hangerő.
    grit = np.interp(t, np.linspace(0, 1, max(8, int(length * 420))), rng.normal(0, 1, max(8, int(length * 420))))
    tone *= 1 + rough * (0.8 * np.sin(phase * 0.5) + 0.6 * grit)
    source = tone + breath * rng.normal(0, 1, n) * 3
    m = np.interp(t, np.linspace(0, 1, len(mouth)), mouth)
    out = resonator(source, m, wide) + 0.42 * resonator(source, m * 1.66, wide * 1.7) + 0.3 * resonator(source, m * 2.8, wide * 3) + 0.2 * resonator(source, m * 4.2, wide * 5)
    # A torok kis ürege a legmélyebb részt visszafogja.
    out = sosfilt(butter(1, 720, "highpass", fs=SR, output="sos"), out)
    # Lágyan indul, a csúcs után hosszabban hal el, a vége elzáródik.
    rise = np.clip(t / peak, 0, 1)
    fall = np.clip((1 - t) / (1 - peak), 0, 1)
    body = np.sin(rise * np.pi / 2) ** 1.5 * np.sin(fall * np.pi / 2) ** 1.2
    if trill > 0:
        body *= 0.3 + 0.7 * np.clip(np.sin(2 * np.pi * trill * length * t - 0.6), 0, 1) ** 0.8
    out = out * body
    return out / np.abs(out).max()


def kot(high=1.0, long=1.0):
    """Rövid, tompa "kot": gyorsan felfut és visszaesik."""
    p = 455 * high * rng.uniform(0.95, 1.05)
    return voice([p * 0.8, p * 1.2, p * 1.08, p * 0.7], rng.uniform(0.052, 0.074) * long, [880 * high, 1080 * high, 960 * high], rough=0.1)


def tuk(high=1.0):
    """Egészen rövid etetőhívás."""
    p = 560 * high * rng.uniform(0.96, 1.05)
    return voice([p * 0.9, p * 1.12, p * 0.85], rng.uniform(0.036, 0.046), [980 * high, 1120 * high, 1000 * high], peak=0.38, rough=0.06)


def kerdes():
    """Elnyújtott, a végén felkapott "kóóót?"."""
    p = 430 * rng.uniform(0.96, 1.05)
    return voice([p, p * 0.96, p * 1.05, p * 1.34, p * 1.5], 0.21, [800, 850, 900, 1080, 1150], peak=0.62, rough=0.08)


def burr():
    """Megelégedett, halk pergetés."""
    p = 330 * rng.uniform(0.95, 1.05)
    return voice([p, p * 1.06, p * 0.98, p * 0.86], 0.46, [700, 760, 720], peak=0.35, rough=0.2, trill=27)


def dacs(high=1.0, long=1.0):
    """A kotkodácsolás hosszú, kiáltó szótagja: hirtelen felszalad 1000 Hz fölé, enyhe ívben kitart, a végén lehajlik."""
    p = 1090 * high * rng.uniform(0.97, 1.04)
    return voice([p * 0.55, p * 0.93, p * 1.03, p * 1.07, p * 1.06, p * 1.0, p * 0.93, p * 0.72], rng.uniform(0.32, 0.38) * long,
                 [900, 1120, 1230, 1260, 1230, 1150, 1050], peak=0.3, rough=0.5, breath=0.07, wide=300, second=0.12)


def lay(parts, tail=0.25):
    """parts: (kezdés mp-ben, hang, hangerő). Kis udvari visszhanggal."""
    track = np.zeros(int(SR * (max(at + len(s) / SR for at, s, _ in parts) + tail)))
    for at, sound, gain in parts:
        i = int(at * SR)
        track[i:i + len(sound)] += sound * gain
    dry = track.copy()
    for delay, gain in ((0.029, 0.1), (0.047, 0.07), (0.083, 0.04)):
        d = int(delay * SR)
        track[d:] += dry[:-d] * gain
    track = sosfilt(butter(2, 180, "highpass", fs=SR, output="sos"), track)
    return sosfiltfilt(butter(1, 7000, "lowpass", fs=SR, output="sos"), track)


def series(step, count, start=0.0, gains=(0.6, 0.85)):
    parts, at = [], start
    for i in range(count):
        parts.append((at, step(0.96 + 0.08 * i / max(1, count - 1)), rng.uniform(*gains)))
        at += rng.uniform(0.17, 0.25)
    return parts, at


def calls():
    yield lay([(0.0, kot(), 0.9)])
    yield lay([(0.0, kot(0.94), 0.75), (0.23, kot(1.03), 0.9)])
    yield lay([(0.0, kot(1.02), 0.8), (0.19, kot(0.95), 0.6), (0.62, kot(1.06), 0.9)])
    yield lay([(0.0, burr(), 0.8)])
    yield lay([(0.0, kot(0.92), 0.55), (0.27, kerdes(), 0.9)])
    yield lay([(i * 0.135 + rng.uniform(-0.008, 0.008), tuk(1 + 0.02 * i), 0.7 + 0.06 * (i % 3)) for i in range(5)])
    parts, at = series(kot, 4)
    yield lay(parts + [(at, dacs(), 1.0)])
    yield lay([(0.0, dacs(0.95, 1.12), 1.0), (0.62, kot(1.05), 0.55), (0.83, kot(0.96), 0.45)])
    # Riadt: rekedt felkiáltás és gyors kotyogás.
    yield lay([(0.0, dacs(1.12, 0.72), 1.0), (0.36, kot(1.16), 0.8), (0.5, kot(1.12), 0.75), (0.65, kot(1.18), 0.8), (0.82, dacs(1.08, 0.66), 0.9)])
    parts, at = series(kot, 3)
    more, end = series(kot, 2, at + 0.62)
    yield lay(parts + [(at, dacs(1.02), 0.95)] + more + [(end, dacs(0.93, 1.1), 1.0)])


def save(number, track):
    loud = 0.55 if number <= 6 else 0.75
    raw = (np.clip(track / np.abs(track).max() * loud, -1, 1) * 32767).astype("<i2").tobytes()
    path = OUT / f"tyuk_{number:02d}.ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", str(path)], input=raw, check=True)
    print(path.name, round(len(track) / SR, 2), "mp", path.stat().st_size // 1024, "kB")


if __name__ == "__main__":
    for number, track in enumerate(calls(), 1):
        save(number, track)
