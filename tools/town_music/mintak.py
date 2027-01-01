#!/usr/bin/env python3
"""Vonósok a VSCO 2 CE-ből, barokk szopránfurulya a VCSL-ből (https://github.com/sgossner/VCSL), basszusgitár a Karoryfer Black And Blue Basses készletből
(https://github.com/sfzinstruments/karoryfer.black-and-blue-basses), mind CC0, a mintak/ mappába: python3 mintak.py VSCO_MAPPA VCSL_MAPPA BASSZUS_MAPPA
  Név: hangszer_magasság.flac (mért magasság)."""
import glob, os, sys, re
import numpy as np, soundfile as sf
from scipy.signal import resample_poly
V, KI, SR = sys.argv[1] + '/Strings/', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'mintak'), 44100
os.makedirs(KI, exist_ok=True); NM = {n: i for i, n in enumerate('C C# D D# E F F# G G# A A# B'.split())}
def ment(nev, minta, lo, hi, mp, okt=0, hang=True):
    for f in sorted(glob.glob(minta if minta[0] == '/' else V + minta)):
        a = re.search(r'_([A-G]#?)(\d)_', os.path.basename(f)); h = NM[a[1]] + 12 * (int(a[2]) + 1) + okt
        if not lo <= h <= hi: continue
        y, sr = sf.read(f); y = np.stack([y, y], 1) if y.ndim == 1 else y
        if sr != SR: g = np.gcd(sr, SR); y = resample_poly(y, SR // g, sr // g)
        e = np.abs(y).max(1); y = y[max(0, int(np.argmax(e > .05 * e.max())) - 300):][:int(mp * SR)]; y[-2000:] *= np.linspace(1, 0, 2000)[:, None]
        s = y[int(.05 * SR if not hang else .8 * SR):int((.6 if not hang else 3) * SR)].mean(1); n = 1 << 19; S = np.abs(np.fft.rfft(s * np.hanning(len(s)), n))
        pont = lambda p: sum(np.log(S[max(1, int(round(440 * 2 ** ((p - 69) / 12) * k / SR * n)) - 6):int(round(440 * 2 ** ((p - 69) / 12) * k / SR * n)) + 7].mean() + 1e-7) for k in range(1, 7))
        m = max(np.arange(h - .7, h + .71, .02), key=pont); y = y / np.abs(y).max() * .9 if not hang else y / np.sqrt((y[int(.5 * SR):int(2.5 * SR)] ** 2).mean()) * .1
        sf.write(f'{KI}/{nev}_{m:.2f}.flac', np.clip(y, -.99, .99), SR, subtype='PCM_16'); print(nev, h, round(m, 2), os.path.basename(f))
ment('csello', 'Cello Section/susvib/*_v1_1.wav', 36, 68, 5, 12)
ment('bracsa', 'Viola Section/susvib/*_v1_1.wav', 52, 76, 5, 12)
ment('hegedu', 'Violin Section/susVib/*_v1.wav', 59, 87, 5, 12)
ment('szolo', 'Solo Violin/Arco Vib/*_p.wav', 55, 86, 5, 0)
ment('cspizz', 'Cello Section/pizzT/*_v1_RR1.wav', 36, 62, 1.6, 12, False)
A = os.path.abspath(sys.argv[2]) + '/Aerophones/Edge-blown Aerophones/Baroque Soprano Recorder/'
ment('szoprfur', A + 'Sustain/*_Main.wav', 60, 97, 2.5, 12)
# Öthúros elektromos basszusgitár ujjal pengetve, kísértethangokkal és húrzörejjel
B = os.path.abspath(sys.argv[3]) + '/Samples/darkblack/'
for nev, h in (('e2', 28), ('g2', 31), ('bb2', 34), ('db3', 37), ('e3', 40), ('g3', 43), ('bb3', 46), ('db4', 49)):
    for mappa, jel, ki, mp in (('reg', 'mp_rr1', 'bassz1', 3.5), ('reg', 'mp_rr2', 'bassz2', 3.5), ('reg', 'mp_rr3', 'bassz3', 3.5), ('ghost', 'ghost_p_rr1', 'bghost1', .5), ('ghost', 'ghost_p_rr2', 'bghost2', .5), ('rel', 'rel_rr1', 'brel', .4)):
        y, sr = sf.read(f'{B}{mappa}/darkblack_{nev}_{jel}.wav'); y = y if y.ndim == 1 else y.mean(1)
        if sr != SR: g = np.gcd(sr, SR); y = resample_poly(y, SR // g, sr // g)
        e = np.abs(y); y = y[max(0, int(np.argmax(e > .08 * e.max())) - 120):][:int(mp * SR)]; k = min(2000, len(y)); y[-k:] *= np.linspace(1, 0, k)
        if ki != 'brel': y = y / np.abs(y).max() * .9
        sf.write(f'{KI}/{ki}_{h}.00.flac', y, SR, subtype='PCM_16')
