#!/usr/bin/env python3
"""A bolt zenéjéhez használt, felvett hangok előkészítése a mintak/ mappába.

Honnan: https://github.com/sgossner/VSCO-2-CE (zongora, nagybőgő, cintányér) és https://github.com/sfzinstruments/karoryfer.swirly-drums
(seprűs dob), mindkettő CC0. A részletek: mintak/README.md. A trombita és a szaxofon a ../boss_music/mintak mappából jön.
Futtatás: python3 mintak.py VSCO_MAPPA SWIRLY_MAPPA   (numpy, scipy, soundfile kell hozzá)
"""
import glob, os, sys
import numpy as np, soundfile as sf
from scipy.signal import resample_poly

SR = 44100
KI = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'mintak')
V, D = sys.argv[1].rstrip('/') + '/', sys.argv[2].rstrip('/') + '/Samples/'


def ment(nev, f, hossz=None, st=False, melyseg='PCM_24', norm=False, vag=False):
    y, sr = sf.read(f)
    y = y if st or y.ndim == 1 else y.mean(1)
    if sr != SR:
        g = np.gcd(sr, SR); y = resample_poly(y, SR // g, sr // g, axis=0)
    if vag:                                   # a csend levágása a hang elejéről
        h = np.abs(y) if y.ndim == 1 else np.abs(y).max(1)
        y = y[max(0, int(np.argmax(h > h.max() * .12)) - int(.004 * SR)):]
    if hossz and len(y) > hossz * SR:
        y = y[:int(hossz * SR)]; n = int(.05 * SR); r = np.linspace(1, 0, n); y[-n:] *= r if y.ndim == 1 else r[:, None]
    if norm:
        y = y / np.abs(y).max() * .9
    sf.write(os.path.join(KI, nev + '.flac'), y, SR, subtype=melyseg)


for dy in (1, 2):
    for n in range(16, 38, 2):                # 53–95-ös billentyűk, négy félhangonként
        ment(f'zongora{dy}_{21 + 2 * n}', f'{V}Keys/Upright Piano/Player_dyn{dy}_rr1_{n:03d}.wav', 5, True, 'PCM_16', True, True)
for m, n in [(27.96, 'E0'), (29.85, 'F#0'), (30.79, 'G0'), (34.05, 'A#0'), (36.11, 'C1'), (38.08, 'D1'), (39.62, 'E1'), (42.14, 'F#1'), (44.03, 'G#1'), (45.24, 'A1'), (52.02, 'E2')]:
    for r in (1, 2):
        ment(f'bogo_{m:.2f}_{r}', f'{V}Strings/Solo Contrabass/Pizz/BKCtbss_Pizz_{n}_v1_rr{r}.wav', 3.6, False, 'PCM_16', True)
ment('cintanyer_hullam', V + 'Percussion/susCymb1-cresc-Long_v1.wav', None, True, 'PCM_24', True)
for nev, minta, hossz in [('simit3', 'snare_stir/stir_dl3_rr*.wav', None), ('simit2', 'snare_stir/stir_dl2_rr*.wav', None), ('lab', 'hat_foot/hh_foot_vl3_rr*.wav', 1.2),
                          *[(f'ride{v}', f'ride/ride_vl{v}_rr*.wav', 3.2) for v in (8, 9, 10)], *[(f'pergo{v}', f'snare_main/snare_hit_vl{v}_rr*_btm.wav', 1.0) for v in (8, 9, 10)]]:
    for k, f in enumerate(sorted(glob.glob(D + minta))):
        ment(f'{nev}_{k + 1}', f, hossz)
print(len(os.listdir(KI)), 'fájl')
