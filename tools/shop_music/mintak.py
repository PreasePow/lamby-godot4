#!/usr/bin/env python3
"""A bolt zenéjéhez használt, felvett hangok előkészítése a mintak/ mappába.

Honnan: https://github.com/sgossner/VSCO-2-CE (zongora, nagybőgő, cintányér) és https://github.com/sfzinstruments/karoryfer.swirly-drums
(seprűs dob), https://github.com/sfzinstruments/karoryfer.war-tuba (tuba),
https://github.com/sgossner/VCSL (tapsok), mind CC0. A részletek: mintak/README.md. A trombita és a szaxofon a ../boss_music/mintak mappából jön.
Futtatás: python3 mintak.py VSCO_MAPPA SWIRLY_MAPPA TUBA_MAPPA VCSL_MAPPA   (numpy, scipy, soundfile kell hozzá)
"""
import glob, os, sys
import numpy as np, soundfile as sf
from scipy.signal import resample_poly

SR = 44100
KI = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'mintak')
V, D, W = sys.argv[1].rstrip('/') + '/', sys.argv[2].rstrip('/') + '/Samples/', sys.argv[3].rstrip('/') + '/Samples/'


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
# nagybőgő: ahol van erősebb pengetés (v3), ott az, mert annak hallani a húrját is
for m, n, v in [(27.97, 'E0', 3), (29.96, 'F#0', 3), (31.0, 'G0', 3), (34.04, 'A#0', 3), (35.98, 'C1', 3), (38.10, 'D1', 1), (40.02, 'E1', 3), (42.00, 'F#1', 1), (44.08, 'G#1', 1),
                (45.15, 'A1', 1), (49.03, 'C#2', 1), (52.02, 'E2', 1), (55.98, 'G#2', 1), (58.98, 'B2', 1)]:
    for r in (1, 2):
        ment(f'bogo_{m:.2f}_{r}', f'{V}Strings/Solo Contrabass/Pizz/BKCtbss_Pizz_{n}_v{v}_rr{r}.wav', 3.6, False, 'PCM_16', True, True)
ment('cintanyer_hullam', V + 'Percussion/susCymb1-cresc-Long_v1.wav', None, True, 'PCM_24', True)
for nev, minta, hossz in [('simit3', 'snare_stir/stir_dl3_rr*.wav', None), ('simit2', 'snare_stir/stir_dl2_rr*.wav', None), ('lab', 'hat_foot/hh_foot_vl3_rr*.wav', 1.2),
                          *[(f'ride{v}', f'ride/ride_vl{v}_rr*.wav', 3.2) for v in (8, 9, 10)], ('labdob', 'kick_buzz/buzz_kick_with_snare_buzz_vl3_rr*.wav', .8), ('csattan', 'crash/crash_vl5_rr*.wav', 3.5), *[(f'pergo{v}', f'snare_main/snare_hit_vl{v}_rr*_btm.wav', 1.0) for v in (8, 9, 10)]]:
    for k, f in enumerate(sorted(glob.glob(D + minta))):
        ment(f'{nev}_{k + 1}', f, hossz)
for r in (1, 2):                              # a bolt órájának ketyegéséhez
    ment(f'fa_{r}', f'{V}Percussion/Claves1_Hit_v3_rr{r}_Sum.wav', .5, False, 'PCM_24', True)
    ment(f'doboz_{r}', f'{V}Percussion/LogDrumHi_MedM_v2_rr{r}_Sum.wav', .7, False, 'PCM_24', True)


def fuvos(nev, f, hang, oktav=0):
    """Mély fúvós hang: levágja az elejét, megméri a magasságát, és egy oktávval lejjebb is viheti (fagottból kontrafagott)."""
    y, sr = sf.read(f); y = y if y.ndim == 1 else y.mean(1)
    if sr != SR:
        g = np.gcd(sr, SR); y = resample_poly(y, SR // g, sr // g)
    if oktav:
        y = resample_poly(y, 2, 1)
    e = np.sqrt(np.convolve(y ** 2, np.ones(441) / 441, 'same')); y = y[max(0, int(np.argmax(e > .06 * e.max())) - 500):][:int(4.2 * SR)]
    y[-2000:] *= np.linspace(1, 0, 2000); s = y[int(.4 * SR):int(1.8 * SR)]; s = s * np.hanning(len(s)); n = 1 << 18; S = np.abs(np.fft.rfft(s, n))
    def pont(p): return sum(np.log(S[int(round(440 * 2 ** ((p - 69) / 12) * h / SR * n)) - 1:int(round(440 * 2 ** ((p - 69) / 12) * h / SR * n)) + 2].max() + 1e-6) for h in range(1, 10))
    m = max(np.arange(hang - 1.5, hang + 1.51, .02), key=pont); y = y / np.sqrt((y[int(.15 * SR):int(1.2 * SR)] ** 2).mean()) * .1
    sf.write(os.path.join(KI, f'{nev}_{m:.2f}.flac'), y * min(1, .97 / np.abs(y).max()), SR, subtype='PCM_16')


for n, m in [('f0', 29), ('g0', 31), ('a0', 33), ('b0', 35), ('c1', 36), ('d1', 38), ('e1', 40), ('f1', 41), ('g1', 43), ('a1', 45), ('b1', 47), ('c2', 48), ('d2', 50)]:
    fuvos('tuba', f'{W}{n}_sus_cnd.wav', m)
for n, m in [('A#0', 34), ('C#1', 37), ('F1', 41), ('A1', 45), ('C2', 48), ('G2', 55)]:
    fuvos('kfagott', f'{V}Woodwinds/Bassoon/sus/PSBassoon_{n}_v2_1.wav', m - 12, 1)
for r in range(1, 5):
    ment(f'taps_{r}', f'{sys.argv[4]}/Idiophones/Struck Idiophones/Claps/SoloClap_vl{r}.wav', .5, False, 'PCM_16', True, True)
for r in range(1, 7):
    ment(f'taps_{r + 4}', f'{sys.argv[4]}/Idiophones/Struck Idiophones/Claps/Clap_rr{r}.wav', .5, False, 'PCM_16', True, True)
print(len(os.listdir(KI)), 'fájl')
