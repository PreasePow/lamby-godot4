#!/usr/bin/env python3
"""A szaxofon és a trombita valódi, felvett hangjainak előkészítése a mintak/ mappába.

Honnan: https://github.com/sfzinstruments/MTG.SoloSax (tenorszaxofon, CC BY 4.0) és https://github.com/sgossner/VSCO-2-CE
(trombita tompítóval, CC0). A licencek és a készítők: mintak/README.md.
Futtatás: python3 mintak.py MTG_MAPPA VSCO_MAPPA   (a két letöltött tárolóval; numpy, scipy, soundfile, librosa kell hozzá)
"""
import glob, os, re, sys
import librosa, numpy as np, soundfile as sf
from scipy.signal import resample_poly

SR = 44100
KI = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'mintak')


def betolt(f, hossz):
    y, sr = sf.read(f)
    y = y if y.ndim == 1 else y.mean(1)
    if sr != SR:
        g = np.gcd(sr, SR); y = resample_poly(y, SR // g, sr // g)
    e = np.sqrt(np.convolve(y ** 2, np.ones(441) / 441, 'same'))
    kezd = max(0, int(np.argmax(e > .06 * e.max())) - int(.012 * SR))
    y = y[kezd:kezd + int(hossz * SR)]
    y[-int(.05 * SR):] *= np.linspace(1, 0, int(.05 * SR))
    return y


def ment(nev, y):
    y = y / np.sqrt((y[int(.12 * SR):int(1.0 * SR)] ** 2).mean()) * .1
    y = y * min(1, .97 / np.abs(y).max())
    f0 = librosa.yin(y[int(.3 * SR):int(1.1 * SR)].astype('f4'), fmin=80, fmax=1500, sr=SR)
    hang = float(np.median(librosa.hz_to_midi(f0)))
    sf.write(f'{KI}/{nev}_{hang:.2f}.flac', y, SR, subtype='PCM_16')
    return hang


if __name__ == '__main__':
    mtg, vsco = sys.argv[1:3]; os.makedirs(KI, exist_ok=True)
    for regi in glob.glob(KI + '/*.flac'): os.remove(regi)
    minta = glob.glob(mtg + '/*/Samples/')[0]
    for ero in 'fp':
        for n in range(10, 34):                     # 53..76: F3-tól E5-ig
            ment(f'ten_{ero}', betolt(f'{minta}ten_{ero}_{n:02d}.flac', 2.8))
    for n in range(2, 8):
        y = betolt(f'{minta}ten_b_{n:02d}.flac', 1.0); sf.write(f'{KI}/levego_{n}.flac', y / np.abs(y).max() * .5, SR, subtype='PCM_16')
    for f in sorted(glob.glob(vsco + '/Brass/Trumpet/harmonM-sus/*_v1_*.wav')): ment('tr_h', betolt(f, 5.0))
    for f in sorted(glob.glob(vsco + '/Brass/Trumpet/susvib/*_v1_*.wav')): ment('tr_v', betolt(f, 4.5))
    print(len(os.listdir(KI)), 'fájl')
