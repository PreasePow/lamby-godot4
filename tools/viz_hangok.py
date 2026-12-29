"""A víz hangjai: víz alatti zúgás, csobbanás, kiugrás, karcsapás. Minden számított, nincs benne idegen felvétel.

Futtatás: python3 tools/viz_hangok.py   (numpy, scipy és ffmpeg kell hozzá)
"""
import pathlib
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/audio/sfx"
rng = np.random.default_rng(11)


def band(x, low, high, order=2):
    if low and high:
        sos = butter(order, [low, high], "bandpass", fs=SR, output="sos")
    elif high:
        sos = butter(order, high, "lowpass", fs=SR, output="sos")
    else:
        sos = butter(order, low, "highpass", fs=SR, output="sos")
    return sosfilt(sos, x)


def bubble(freq, rise, length):
    """Egy vízben pattanó buborék: lecsengő, közben emelkedő hang."""
    t = np.arange(int(SR * length)) / SR
    sweep = freq * (1 + rise * t / length)
    tone = np.sin(2 * np.pi * np.cumsum(sweep) / SR)
    return tone * np.exp(-t / (length * 0.28)) * np.minimum(1, t / 0.0015)


def put(track, sound, at, gain, pan=0.0, wrap=False):
    """Beleteszi a hangot a sztereó sávba. A pan -1 (bal) és 1 (jobb) között van."""
    start = int(at * SR)
    for side, level in enumerate((np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4))):
        where = np.arange(start, start + len(sound))
        if wrap:
            np.add.at(track[side], where % track.shape[1], sound * gain * level)
        else:
            ok = where < track.shape[1]
            track[side][where[ok]] += sound[ok] * gain * level


def underwater(length=14.0):
    """Körbeérő víz alatti zúgás: mély morajlás, lassú hullámzás, tompa buborékok."""
    n = int(SR * length)
    freqs = np.fft.rfftfreq(n, 1 / SR)
    out = np.zeros((2, n))
    t = np.arange(n) / n
    for side in range(2):
        for low, high, gain, beats in ((45, 120, 0.85, 2), (110, 260, 0.8, 3), (240, 620, 0.6, 5)):
            # A spektrumból épített zaj magától körbeér.
            shape = np.exp(-0.5 * ((np.log2(np.maximum(freqs, 1) / np.sqrt(low * high))) / (np.log2(high / low) * 0.42)) ** 2)
            noise = np.fft.irfft(shape * np.exp(2j * np.pi * rng.random(len(freqs))), n)
            noise /= np.abs(noise).max()
            swell = 0.66 + 0.34 * np.sin(2 * np.pi * (beats * t + rng.random()))
            out[side] += noise * gain * swell
        for cycles, gain in ((round(58 * length), 0.16), (round(87 * length), 0.1), (round(116.5 * length), 0.06)):
            out[side] += gain * np.sin(2 * np.pi * (cycles * t + rng.random())) * (0.6 + 0.4 * np.sin(2 * np.pi * (t + rng.random())))
    for group in range(9):
        at = rng.random() * length
        pan = rng.uniform(-0.7, 0.7)
        base = rng.uniform(210, 520)
        for k in range(rng.integers(2, 7)):
            sound = bubble(base * rng.uniform(0.85, 1.5), rng.uniform(0.15, 0.5), rng.uniform(0.05, 0.14))
            put(out, sound, at + k * rng.uniform(0.05, 0.13), rng.uniform(0.1, 0.26), pan, wrap=True)
    return out


def splash_in(length=1.7):
    """Beleugrik: csattanás, a víz összecsapódik fölötte, aztán pezsgés."""
    n = int(SR * length)
    t = np.arange(n) / SR
    out = np.zeros((2, n))
    for side in range(2):
        noise = rng.standard_normal(n)
        out[side] += band(noise, 250, 3800) * np.exp(-t / 0.055) * 0.9
        out[side] += band(rng.standard_normal(n), 500, 5200) * np.exp(-t / 0.26) * np.minimum(1, t / 0.02) * 0.42
        out[side] += band(rng.standard_normal(n), 90, 480) * np.exp(-((t - 0.17) / 0.12) ** 2) * 1.5
    gulp = np.sin(2 * np.pi * np.cumsum(85 + 190 * np.clip((t - 0.06) / 0.2, 0, 1) ** 1.5) / SR)
    gulp *= np.exp(-((t - 0.15) / 0.075) ** 2)
    out += gulp * 0.75
    for k in range(95):
        at = 0.05 + rng.exponential(0.3)
        if at < length - 0.1:
            freq = rng.uniform(420, 2600)
            put(out, bubble(freq, rng.uniform(0.1, 0.7), rng.uniform(0.02, 0.07)), at, rng.uniform(0.06, 0.24) * np.exp(-at / 0.8), rng.uniform(-0.8, 0.8))
    return out


def splash_out(length=1.5):
    """Kiugrik: a víz felszakad, lezúdul róla, aztán csepeg."""
    n = int(SR * length)
    t = np.arange(n) / SR
    out = np.zeros((2, n))
    for side in range(2):
        rise = np.clip(t / 0.13, 0, 1) ** 1.6 * np.exp(-np.maximum(0, t - 0.13) / 0.11)
        out[side] += band(rng.standard_normal(n), 300, 1700) * rise * 0.95
        out[side] += band(rng.standard_normal(n), 1500, 7000) * np.clip(t / 0.16, 0, 1) ** 2 * np.exp(-np.maximum(0, t - 0.16) / 0.3) * 0.26
    for k in range(130):
        at = 0.1 + rng.exponential(0.34)
        if at < length - 0.06:
            put(out, bubble(rng.uniform(900, 4200), rng.uniform(0.1, 0.5), rng.uniform(0.012, 0.045)), at, rng.uniform(0.05, 0.2) * np.exp(-at / 0.9), rng.uniform(-0.8, 0.8))
    return out


def stroke(length=0.75):
    """Karcsapás a víz alatt: puha, tompa suhanás pár buborékkal."""
    n = int(SR * length)
    t = np.arange(n) / SR
    out = np.zeros((2, n))
    shape = np.sin(np.pi * np.clip(t / 0.5, 0, 1)) ** 1.7
    for side in range(2):
        out[side] += band(rng.standard_normal(n), 130, 620) * shape
    for k in range(7):
        put(out, bubble(rng.uniform(260, 760), rng.uniform(0.2, 0.6), rng.uniform(0.04, 0.09)), rng.uniform(0.12, 0.6), rng.uniform(0.12, 0.3), rng.uniform(-0.5, 0.5))
    return out


def save(name, sound, peak, loop=False):
    if not loop:
        # A legvégén elhalkul, hogy ne pattanjon.
        fade = int(SR * 0.12)
        sound[:, -fade:] *= np.linspace(1, 0, fade)
    sound = sound / np.abs(sound).max() * peak
    path = OUT / f"{name}.ogg"
    data = (sound.T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", str(path)], input=data, check=True)
    rms = 20 * np.log10(np.sqrt((sound ** 2).mean()))
    print(f"{path.name}: {sound.shape[1] / SR:.2f} s, átlag {rms:.1f} dB, csúcs {20 * np.log10(peak):.1f} dB")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    save("viz_alatt_loop", underwater(), 0.6, loop=True)
    save("viz_csobbanas", splash_in(), 0.85)
    save("viz_kiugras", splash_out(), 0.7)
    save("viz_karcsapas", stroke(), 0.55)
