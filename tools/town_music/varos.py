#!/usr/bin/env python3
"""A város zenéje a 193-as felvétel dallamából: zongora, marimba, klarinét, nagydob. Futtatás: python3 varos.py  (numpy, scipy, soundfile, mido, ffmpeg)
Kimenet: varos.ogg, varos.mp3, varos.mid. A minták: a lamby-godot4 tools/shop_music/mintak mappája (VSCO 2 CE, CC0)."""
import glob, os, subprocess, sys
import numpy as np, soundfile as sf, mido
from scipy.signal import butter, sosfilt, resample, fftconvolve

HERE = os.path.dirname(os.path.abspath(__file__))
M = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'shop_music', 'mintak', '')
SR, BPM = 44100, 120
E8 = 30 / BPM                                   # egy nyolcad (mp)
rng = np.random.default_rng(193)
NAMES = {n: i for i, n in enumerate('C C# D Eb E F F# G Ab A Bb B'.split())}


def n(s):                                       # 'Eb4' -> 63
    return NAMES[s[:-1]] + 12 * (int(s[-1]) + 1)


EV = []                                         # (hangszer, kezdet nyolcadban, hossz nyolcadban, hang, erő)
def put(ins, t, d, p, v): EV.append((ins, float(t), float(d), n(p) if isinstance(p, str) else p, v))
def both(t, d, p, v=.6, up=12):                 # a dallam: klarinét, alatta zongora
    put('klar', t, d, p, v); put('zong', t, d, p, v * .62)
def roll(t, ps, v=.4, d=8):                     # puha zongoraakkord, alulról megtörve
    for i, p in enumerate(ps): put('zong', t + i * .07, d, p, v * (1 if i else 1.05))
def mar(t, ps, v=.35, step=1):
    for i, p in enumerate(ps):
        if p: put('mar', t + i * step, 2, p, v * (1.12 if i % 4 == 0 else .92))
def drum(t, v=.5): put('dob', t, 4, 36, v)

TH2, MARK = [], []
THEME = []                                      # a felvételről leírt hangok helye: ellenőrzéshez
def theme(t, d, p, v=.6, who='both'):
    THEME.append((t, n(p))); TH2.append((float(t), float(d), n(p), v))
    if who == 'both': both(t, d, p, v)
    elif who == 'zong': put('zong', t, d, p, v); put('zong', t, d, n(p) - 12, v * .55)
    else: put(who, t, d, p, v)

T = 0
# ---- I. Páros ütések, mint a felvételen: „bum bum". 25 ütem
pairs = ['C4', 'C4', 'C4', 'Eb4', 'Eb4', 'Eb4', 'Eb4']
chord = [('C3', 'G3'), ('C3', 'Ab3'), ('Ab2', 'Eb3'), ('C3', 'G3'), ('Eb3', 'G3'), ('Ab2', 'Eb3'), ('G2', 'Bb3')]
ans = [['G4', 'Eb5', 'C5', 'G4'], ['Ab4', 'Eb5', 'C5', 'Ab4'], ['Ab4', 'C5', 'Eb5', 'C5'], ['G4', 'C5', 'Eb5', 'G5'], ['G4', 'Bb4', 'Eb5', 'Bb4'], ['Ab4', 'C5', 'Eb5', 'C5'], ['G4', 'Bb4', 'D5', 'Bb4']]
for b in range(7):
    t = T + 8 * b
    for k in (0, 2): theme(t + k, 2.6, pairs[b], .50 + .05 * (k == 0), 'zong' if b < 3 else 'both')
    for p in chord[b]: put('zong', t, 7, p, .30)
    mar(t + 4, ans[b], .28); drum(t, .42)
L = [('F4', 2), ('F4', 2), ('D4', 2), ('D4', 2), ('F4', 2), ('F4', 2), ('C4', 2), ('Eb4', 2), ('Bb3', 2), ('Bb3', 2), ('C4', 2), ('D4', 2), ('Eb4', 2), ('F4', 2), ('F#4', 2), ('G4', 2),
     ('Ab4', 4), ('Ab4', 4), ('G4', 4), ('G4', 4), ('G4', 4), ('G4', 4), ('Ab4', 4), ('Ab4', 4), ('Bb4', 2), ('D5', 2), ('Eb5', 2), ('D5', 2), ('C5', 2), ('Bb4', 2), ('A4', 2), ('Ab4', 2)]
t = T + 56
for i, (p, d) in enumerate(L):
    theme(t, d * 1.02, p, .52 + .10 * np.sin(np.pi * i / len(L))); t += d
H = [('Bb2', 'F3', 'Bb3'), ('Bb2', 'F3'), ('G2', 'D3', 'G3'), ('C3', 'G3'), ('F2', 'C3', 'Ab3'), ('C3', 'G3', 'Eb4'), ('Eb3', 'Bb3'), ('F2', 'C3', 'F3'), ('G2', 'D3', 'Bb3'), ('Ab2', 'Eb3', 'C4')]
Q = [['F4', 'Bb4', 'D5', 'Bb4'] * 2, ['F4', 'Bb4', 'D5', 'Bb4', 'Ab4', 'C5', 'Eb5', 'C5'], None, None, ['C5', 'F5', 'Ab4', 'C5', 'F5', 'C5', 'Ab4', 'C5'], ['Eb5', 'C5', 'G4', 'C5', 'Eb5', 'C5', 'G4', 'C5'],
     ['Eb5', 'Bb4', 'G4', 'Bb4', 'Eb5', 'Bb4', 'G4', 'Bb4'], ['F5', 'C5', 'Ab4', 'C5', 'F5', 'C5', 'Ab4', 'C5'], None, None]
for b in range(10):
    t = T + 56 + 8 * b
    roll(t, H[b], .32, 7.5)
    if b == 1: put('zong', t + 4, 4, 'Ab2', .30)
    if b == 9: put('zong', t + 4, 2, 'F3', .26); put('zong', t + 6, 2, 'D3', .28); put('zong', t + 6, 2, 'F3', .24)
    if Q[b]: mar(t, Q[b], .23)
    drum(t, .36 + .02 * b)
    if b in (3, 8): drum(t + 4, .30)
P2 = ['E4'] * 4 + ['B3'] * 4
C2 = [('C3', 'G3'), ('A2', 'C4'), ('C3', 'G3'), ('A2', 'C4'), ('G2', 'D3', 'G3'), ('G2', 'F3'), ('G2', 'D3', 'G3'), ('G2', 'F3')]
A2 = [['G4', 'C5', 'E5', 'C5'], ['A4', 'C5', 'E5', 'C5'], ['G5', 'E5', 'C5', 'G4'], ['A4', 'E5', 'C5', 'A4'], ['D5', 'B4', 'G4', 'B4'], ['F5', 'D5', 'B4', 'G4'], ['D5', 'G5', 'D5', 'B4'], ['F5', 'D5', 'B4', 'D5']]
for b in range(8):
    t = T + 136 + 8 * b
    for k in (0, 2): theme(t + k, 2.6, P2[b], .46, 'both' if b % 4 < 2 else 'zong')
    for p in C2[b]: put('zong', t, 7, p, .27)
    mar(t + 4, A2[b], .26); drum(t, .36)
T += 25 * 8

MARK.append(T)
# ---- II. Ahol a felvételen csak koppintás van: a marimba magában, a dobbal és egy-egy zongorahanggal. 8 ütem
base = [('C3', 'C4 G4 C5 Eb5 G4 C5 Eb5 C5'), ('Ab2', 'C4 Ab4 C5 Eb5 Ab4 C5 Eb5 C5'), ('F2', 'C4 F4 Ab4 C5 F4 Ab4 C5 Ab4'), ('G2', 'B3 F4 G4 B4 D5 B4 G4 F4')] * 2
hits = [[0, 5], [0], [0, 3], [0, 4]] * 2
for b, (bass, pat) in enumerate(base):
    t = T + 8 * b; ps = pat.split()
    if b >= 4: ps = ps[:5] + [ps[3], ps[4], ps[5]]
    mar(t, ps, .33 + .03 * (b >= 4)); roll(t, [bass, n(bass) + 12], .28, 7.8)
    for h in hits[b]: drum(t + h, .42 if h == 0 else .28)
    if b >= 4: put('zong', t + 4, 4, ['G4', 'Eb4', 'Ab4', 'G4'][b - 4], .25)
T += 64

MARK.append(T)
# ---- III. Páros hangok föl, aztán lépésenként le. 9 ütem
P3 = ['G3', 'Ab3', 'Ab3', 'G3', 'G4', 'F4', 'Eb4', 'D4']
C3 = [('C3', 'Eb3'), ('F2', 'C3'), ('D3', 'F3'), ('G2', 'D3'), ('C3', 'Eb3', 'C4'), ('Bb2', 'F3', 'D4'), ('Ab2', 'Eb3', 'C4'), ('G2', 'D3', 'B3')]
A3 = [['C4', 'Eb4', 'G4', 'C5'], ['C4', 'F4', 'Ab4', 'C5'], ['D4', 'F4', 'Ab4', 'D5'], ['B3', 'D4', 'G4', 'B4'], ['C5', 'Eb5', 'G5', 'Eb5'], ['D5', 'F5', 'D5', 'Bb4'], ['C5', 'Eb5', 'C5', 'Ab4'], ['B4', 'D5', 'B4', 'G4']]
for b in range(8):
    t = T + 8 * b
    for k in (0, 2): theme(t + k, 2.5, P3[b], .52, 'both')
    for p in C3[b]: put('zong', t, 7, p, .28)
    mar(t + 4, A3[b], .27); drum(t, .38)
t = T + 64
theme(t, 3.4, 'F3', .46, 'zong'); theme(t + 3, 4.5, 'G3', .46, 'zong'); drum(t, .34); mar(t + 5, ['B3', 'D4', 'F4'], .24)
T += 72

MARK.append(T)
# ---- IV. A futamok: G7, aztán a hullám háromszor. 6 ütem
for i, (p, d) in enumerate([('G3', 1), ('D4', 1), ('G4', 1), ('G4', 1), ('F4', 1), ('D4', 1), ('B3', 3)]): theme(T + i, d * 1.05, p, .55)
theme(T + 9, 5, 'B3', .48); roll(T, ['G2', 'F3'], .30, 8); roll(T + 8, ['G2', 'D3', 'F3'], .26, 8); drum(T, .36)
W = ['C4 G4 Ab4 G4 F4 Eb4', 'C4 F4 G4 Ab4 Ab4 G4 F4 Eb4', 'B3 F4 G4 Ab4 Ab4 G4 F4 Eb4']
for t, w in zip((T + 18, T + 24, T + 32), W):
    for i, p in enumerate(w.split()): theme(t + i, 1.05 if i < len(w.split()) - 1 else 2.4, p, .50 + .08 * np.sin(np.pi * i / 7))
    for i in range(0, 6, 2): put('mar', t + i, 2, n(w.split()[i]) + 12, .24)
roll(T + 16, ['C3', 'G3'], .28, 8); roll(T + 24, ['F2', 'C3', 'Ab3'], .29, 8); roll(T + 32, ['G2', 'D3', 'F3'], .30, 7.5); roll(T + 40, ['C3', 'G3', 'Eb4'], .30, 8)
mar(T + 41, ['C5', 'Eb5', 'G5', 'Eb5', 'C5', 'G4', 'C5'], .24)
for k in (16, 24, 32, 40): drum(T + k, .36)
T += 48

MARK.append(T)
# ---- V. Két kérdés, lefutás, két kérdés. 6 ütem
def q(t, a, v=.5):
    for k, d, p in a: theme(t + k, d, p, v)
q(T, [(0, 2, 'G3'), (2, 2.6, 'G3'), (5, 1, 'Eb3'), (6, 1, 'G3'), (7, 2, 'Bb3')]); q(T + 8, [(1, 1, 'G3'), (2, 1, 'B3'), (3, 2, 'D4'), (5, 1, 'D4'), (6, 2, 'C4')])
q(T + 16, [(0, 2, 'G3'), (2, 2.6, 'G3'), (5, 1, 'D3'), (6, 1, 'G3'), (7, 1, 'D4')]); q(T + 24, [(i, 1.05, p) for i, p in enumerate('Ab4 G4 F4 E4 Eb4 D4 C4 B3'.split())], .58)
q(T + 32, [(0, 2, 'F3'), (2, 2.6, 'G3'), (5, 1, 'D3'), (6, 1, 'D3'), (7, 1.6, 'F3')]); q(T + 40, [(1, 1, 'F3'), (2, 1, 'Ab3'), (3, 2, 'D4'), (5, 1, 'B3'), (6, 2, 'D4')])
for b, h in enumerate([('Eb3', 'Bb3'), ('G2', 'D3'), ('G2', 'F3'), ('F2', 'C3', 'Ab3'), ('G2', 'B3'), ('D3', 'Ab3')]):
    roll(T + 8 * b, h, .27, 7.5); drum(T + 8 * b, .34)
for b, a in enumerate([['Bb4', 'Eb5'], ['D5', 'G5'], ['B4', 'F5'], ['C5', 'Ab4'], ['D5', 'B4'], ['F5', 'D5']]): put('mar', T + 8 * b + 4, 3, a[0], .26); put('mar', T + 8 * b + 6.0, 3, a[1], .22)
T += 48

MARK.append(T)
# ---- VI. Fölfelé futó törések, háromnegyedben. 6 + 1 + 1 ütem
ARP = ['Eb3 F3 Ab3 C4 Eb4', 'D3 F3 Ab3 B3 D4', 'F3 Ab3 B3 D4 G4', 'Ab3 C4 Eb4 F4 Ab4', 'D4 F4 G4 Ab4 B4', 'B3 F4 G4 Ab4 B4']
BAS = ['F2', 'G2', 'G2', 'F2', 'G2', 'G2']
for a, w in enumerate(ARP):
    t = T + 6 * a
    for i, p in enumerate(w.split()):
        last = i == 4
        theme(t + i, 2.1 if last else 2.6, p, .44 + .025 * a + .03 * i, 'zong1')
        put('mar', t + i, 2, n(p) + 12 * (a < 4), .22 + .012 * a)
    put('klar', t + 3.0, 3.1, n(w.split()[3]), .34 + .02 * a) if a < 2 else put('klar', t + 4, 2.1, w.split()[4], .44 + .02 * a)
    put('zong', t, 5.8, BAS[a], .30); drum(t, .30 + .02 * a)
T += 36
for i, p in enumerate(['D4', 'Eb4', 'F4', 'G4']): theme(T + 2 * i, 2.05 if i < 3 else 7, p, .56)
roll(T, ['G2', 'D3', 'F3', 'B3'], .32, 14); drum(T, .40); mar(T + 9, ['B4', 'D5', 'F5', 'D5', 'B4', 'G4'], .22)
T += 16
MARK.append(T)
# ---- VII. Hármasok: a marimba lép, a klarinét egyre feljebb felel; zárlat
TRI = ['G3 Ab3 B3', 'F3 G3 D4', 'F3 G3 F4', 'G3 B3 G4', 'B3 D4 G4', 'Ab3 C4 Ab4']
for a, w in enumerate(TRI):
    t = T + 6 * a; x, y, z = w.split()
    for i, p in ((0, x), (1, y)): theme(t + i, 2, p, .40, 'zong1'); put('mar', t + i, 2, n(p), .36)
    theme(t + 2, 3.6, z, .50 + .02 * a, 'both'); put('mar', t + 2, 3, n(z) + 12, .20)
    put('zong', t, 5.8, ['G2', 'G2', 'G2', 'G2', 'G2', 'F2'][a], .30); put('zong', t + 2, 4, ['F3', 'B3', 'B3', 'D4', 'F3', 'C4'][a], .22); drum(t, .32)
T += 36
for k, d, p in [(0, 2, 'F4'), (2, 3, 'F4'), (5, 1, 'Eb4'), (6, 2, 'D4'), (8, 2, 'C4'), (10, 8, 'C4')]: theme(T + k, d * 1.02, p, .56)
roll(T, ['F2', 'C3', 'Ab3'], .31, 5); roll(T + 5, ['G2', 'D3', 'F3', 'B3'], .29, 3); roll(T + 8, ['C3', 'G3', 'Eb4'], .32, 14); drum(T, .38); drum(T + 8, .42)
mar(T + 12, ['G4', 'C5', 'Eb5', 'G5', 'Eb5', 'C5', 'G4'], .24); mar(T + 20, ['C5', None, 'G4', None], .19)
T += 24

LEN = int(round(T * E8 * 48000))                # pontosan ismétlődő hossz
N = int(round(LEN * SR / 48000)); print('hossz %.3f mp, %d nyolcad' % (T * E8, T))

def load(pat):
    out = {}
    for f in sorted(glob.glob(M + pat)):
        y, _ = sf.read(f); out[float(os.path.basename(f)[:-5].split('_')[1])] = y if y.ndim == 2 else np.stack([y, y], 1)
    return out
S = {'zong1': load('zongora1_*'), 'zong2': load('zongora2_*'), 'mar': load('marimba_*'), 'k2': load('klar2_*'), 'k3': load('klar3_*')}
DOB = [sf.read(M + f'nagydob_{r}.flac')[0] for r in (1, 2)]
def lp(y, f, o=2): return sosfilt(butter(o, f, 'low', fs=SR, output='sos'), y, axis=0)
def hp(y, f, o=2): return sosfilt(butter(o, f, 'high', fs=SR, output='sos'), y, axis=0)
def pitched(bank, p):
    k = min(bank, key=lambda a: abs(a - p)); y = bank[k]; r = 2 ** ((p - k) / 12)
    x = np.arange(0, len(y) - 1, r); i = x.astype(int); fr = (x - i)[:, None]
    return y[i] * (1 - fr) + y[i + 1] * fr
TAIL = 9 * SR
# ---- Elnyújtott zongora: ugyanaz az eljárás, mint a bolt zenéjében a nyújtott trombitánál (boss_music/mintas.py: atnyul) és a megnyújtott cintányérnál.
# A zongora hangja magától elhal, ezért a felvétel csengő részét előbb a színképéből megnyújtjuk, és csak utána csúszik egyik hang a másikba.
def nyujt(y, mp=9, W=16384):
    H_ = W // 4; w = np.hanning(W); k = int(mp * SR / H_); out = np.zeros((k * H_ + W, 2))
    for i in range(k):
        a = int((.30 + 1.0 * (.5 - .5 * np.cos(2 * np.pi * i / k))) * SR); F = np.abs(np.fft.rfft(y[a:a + W] * w[:, None], axis=0))
        ph = rng.uniform(0, 2 * np.pi, len(F)); e = np.exp(1j * np.stack([ph, ph + rng.uniform(-.8, .8, len(F))], 1))
        g = np.fft.irfft(F * e, axis=0) * w[:, None]; out[i * H_:i * H_ + W] += g / (np.sqrt((g ** 2).mean()) + 1e-9)
    out = out[W:-W]; return out / np.sqrt((out ** 2).mean()) * .1
HUZ = {k: nyujt(y) for k, y in S['zong1'].items()}
S3 = lambda z: np.clip(z, 0, 1) ** 2 * (3 - 2 * np.clip(z, 0, 1))
def ivek(hangok):                               # öt félhangnál nagyobb ugrásnál vagy szünetnél új ív
    out = []
    for e in sorted(hangok):
        if out and abs(e[2] - out[-1][-1][2]) <= 5 and e[0] - out[-1][-1][0] - out[-1][-1][1] < .25: out[-1].append(e)
        else: out.append([e])
    return out
def huzott(iv, csusz=.17, be=.16, ki=.55):
    """Egy ív (kezdet, hossz, hang, erő): közeli hangra átcsúszik, távolabbira gyorsan vált, és csak az utolsó félhangot simítja rá."""
    a0 = iv[0][0] - be * .6; nn = int((iv[-1][0] + iv[-1][1] + ki - a0) * SR); t = np.arange(nn) / SR + a0; m = np.full(nn, float(iv[0][2])); e = np.full(nn, iv[0][3])
    for p, q_ in zip(iv, iv[1:]):
        I = q_[2] - p[2]; c = min(csusz, .6 * q_[1]); v_ = I if abs(I) <= 2.2 else np.sign(I) * .8; z = t - q_[0] + c * .45
        m += (I - v_) * S3(z / .045) + v_ * S3(z / c); e += (q_[3] - p[3]) * S3(z / .12)
        if I == 0: e -= .25 * p[3] * np.exp(-((t - q_[0] + .02) / .05) ** 2)
    y = np.zeros((nn, 2)); g = [iv[0][0]] + [q_[0] for q_ in iv[1:]] + [1e9]
    for i, n_ in enumerate(iv):                 # hangonként a legközelebbi felvétel, egyenlő erejű átmenettel
        w = np.sqrt((1 if i == 0 else S3((t - g[i] + .06) / .12)) * (1 - (S3((t - g[i + 1] + .06) / .12) if i + 1 < len(iv) else 0))) * np.ones(nn); k = np.flatnonzero(w > 1e-4)
        if len(k) == 0: continue
        b = min(HUZ, key=lambda a: abs(a - n_[2])); x = HUZ[b]; pos = rng.uniform(0, 2) * SR + np.cumsum(2 ** ((m[k] - b) / 12)); L_ = len(x) - 2; pos = L_ - np.abs(np.mod(pos, 2 * L_) - L_); j = pos.astype(int); f = (pos - j)[:, None]
        y[k] += (x[j] * (1 - f) + x[np.minimum(j + 1, L_)] * f) * w[k][:, None]
    return a0, y * (e * S3((t - a0) / be) * S3((t[-1] - t) / ki))[:, None]
bus = {k: np.zeros((N + TAIL, 2)) for k in ('zong', 'huz', 'para', 'mar', 'klar', 'dob')}
PAN = {'zong': -.12, 'mar': .34, 'klar': .10, 'dob': 0}
def swell(t):                                   # lassú lélegzés, hogy ne legyen gépies
    return 1 + .05 * np.sin(2 * np.pi * t / (T * E8) * 3)
kl = sorted([e for e in EV if e[0] == 'klar'], key=lambda e: e[1]); gap = {}
for a, b in zip(kl, kl[1:]): gap[a] = b[1] - (a[1] + a[2])
prev = {b: a for a, b in zip(kl, kl[1:])}
for e in EV:
    ins, t, d, p, v = e
    key = 'zong' if ins.startswith('zong') else ins
    at = t * E8 + rng.normal(0, .006 if key != 'klar' else .004) + .012; dur = d * E8; v = v * swell(t * E8) * rng.uniform(.95, 1.05)
    if key == 'zong':
        a, b = pitched(S['zong1'], p), pitched(S['zong2'], p); L_ = min(len(a), len(b)); mix = np.clip((v - .30) * 1.6, 0, .6)
        y = (a[:L_] * (1 - mix) + b[:L_] * mix) * v ** 1.25
        y = lp(y, 2400 + 7500 * v); rel = .22
    elif key == 'mar':
        y = lp(pitched(S['mar'], p), 1500 + 6000 * v) * v ** 1.2; n_ = int(.004 * SR); y[:n_] *= np.linspace(0, 1, n_)[:, None]; rel = .5; dur = 1.6
    elif key == 'dob':
        y = lp(DOB[int(t) % 2], 170) * v * 1.5; n_ = int(.006 * SR); y = y.copy(); y[:n_] *= np.linspace(0, 1, n_)[:, None]; rel = .5; dur = 1.5
    else:
        a, b = pitched(S['k2'], p), pitched(S['k3'], p); L_ = min(len(a), len(b)); m = np.clip((v - .45) * 1.2, 0, .35)
        y = (a[:L_] * (1 - m) + b[:L_] * m) * v; tied = e in prev and prev[e][1] + prev[e][2] >= t - .01 and prev[e][3] != p
        att = .045 if tied else .075; same = e in prev and prev[e][3] == p
        x = np.arange(len(y)) / SR; env = np.clip(x / att, 0, 1) ** 1.3 * (.86 + .14 * np.sin(np.pi * np.clip(x / max(dur, .3), 0, 1)))
        y = lp(y * env[:, None], 2600 + 2400 * v); dur = min(dur, (len(y) / SR) - .15); rel = .09 if not same else .07
    k = min(len(y), int((dur + rel) * SR)); y = y[:k].copy(); r = min(k, int(rel * SR)); y[-r:] *= (np.cos(np.linspace(0, np.pi, r)) * .5 + .5)[:, None]
    g = PAN[key]; y = y * [np.cos((g + 1) * np.pi / 4) * 1.414, np.sin((g + 1) * np.pi / 4) * 1.414]
    i = int(at * SR); bus[key][i:i + k] += y[:len(bus[key]) - i]
def rak(k, a0, y, pan=0.):
    y = y * [np.cos((pan + 1) * np.pi / 4) * 1.414, np.sin((pan + 1) * np.pi / 4) * 1.414]; i = int(a0 * SR)
    if i < 0: bus[k][N + i:N] += y[:-i]; y = y[-i:]; i = 0      # a hurok elejére érkező hang a végén kezd szólni
    y = y[:N + TAIL - i]; bus[k][i:i + len(y)] += y
TE = sorted(TH2); TE = [(t * E8, d * E8 * 1.0, p, v) for t, d, p, v in TE]
TE = [(a, max(d, min(b[0] - a, 1.3)) if b else d, p, v) for (a, d, p, v), b in zip(TE, TE[1:] + [None])]
for iv in ivek(TE):
    a0, y = huzott(iv); rak('huz', a0, lp(y, 3600), -.25)
    a0, y = huzott([(a, d, p + 12, v * .30) for a, d, p, v in iv], .22, .35, .9); rak('huz', a0, lp(y, 5000), .35)
# Pára: két lassan csúszó szólam az akkordokból, mindig a legközelebbi akkordhangra; mellé a nóna, ettől lebeg.
AK = {}
for ins, t, d, p, v in EV:
    if ins == 'zong' and p < 64 and d >= 3: AK.setdefault(round(t / 4) * 4, set()).add(p % 12)
for lo, hi, m, g, pan in ((67, 78, 72, .30, -.5), (60, 70, 67, .34, .5)):
    L_ = []; ts = sorted(AK)
    for a, b in zip(ts, ts[1:] + [T]):
        if b - a < 4: continue
        pcs = set(AK[a]) | ({2} if {0, 3} <= AK[a] and lo > 64 else set()); m = min((x for x in range(lo, hi + 1) if x % 12 in pcs), key=lambda x: (abs(x - m), x)); L_.append((a * E8, (b - a) * E8, m, g * (1 + .25 * np.sin(2 * np.pi * a / T * 2 - 1))))
    for iv in ivek(L_): a0, y = huzott(iv, .9, 1.4, 2.2); rak('para', a0, lp(y, 1700), pan)
# Visszafelé beúszó zongora a részek elé.
for t in MARK:
    y = pitched(S['zong1'], 60 if t % 48 else 67)[:int(2.4 * SR)][::-1] * (np.linspace(0, 1, int(2.4 * SR)) ** 2)[:, None]; y[-900:] *= np.linspace(1, 0, 900)[:, None]
    rak('para', t * E8 - 2.4, lp(y, 1500) * .22)
GAIN = {'zong': 1.0, 'mar': 1.0, 'klar': 2.35, 'dob': .9, 'huz': 1.1, 'para': .55}; GAIN.update(eval(os.environ.get('GAIN', '{}'))); SEND = {'huz': .5, 'para': .8, 'zong': .24, 'mar': .48, 'klar': .40, 'dob': .14}
x = np.arange(int(4.2 * SR)) / SR; ir = rng.normal(size=(len(x), 2)) * np.exp(-x * 1.75)[:, None] * np.clip(x / .02, 0, 1)[:, None]; ir = hp(lp(ir, 3600), 260); ir /= np.sqrt((ir ** 2).sum(0))
mixd = np.zeros((N, 2)); stems = {}
for k, b in bus.items():
    b = hp(b, {'zong': 45, 'mar': 120, 'klar': 110, 'dob': 32, 'huz': 130, 'para': 180}[k]) * GAIN[k]
    w = np.stack([fftconvolve(b[:, c], ir[:, c])[:len(b)] for c in (0, 1)], 1) * SEND[k] * .9
    y = b + w; loop = y[:N].copy(); loop[:TAIL] += y[N:N + TAIL]; stems[k] = loop; mixd += loop
if __name__ == '__main__':
    os.makedirs(HERE + '/tmp', exist_ok=True)
    rms = {k: 20 * np.log10(np.sqrt((s ** 2).mean()) + 1e-9) for k, s in stems.items()}; print({k: round(a, 1) for k, a in rms.items()})
    # Hangerő: -18 LUFS, puha csúcsvédelem; a hurok két körben megy át rajta, hogy a varrat is folytonos maradjon.
    out = resample(np.concatenate([mixd, mixd]), LEN * 2)[LEN // 2:LEN // 2 + LEN]; out = np.roll(out, LEN // 2, 0)
    out = out + .5 * hp(np.concatenate([out, out]), 2800, 1)[LEN:]   # kis levegő fölülre
    for _ in range(3):
        sf.write(HERE + '/tmp/m.wav', np.concatenate([out, out]), 48000, subtype='FLOAT')
        r = subprocess.run(['ffmpeg', '-hide_banner', '-i', HERE + '/tmp/m.wav', '-af', 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr
        I = float(r.split('I:')[-1].split()[0]); pk = float(r.split('Peak:')[-1].split()[0]); print('LUFS', I, 'TP', pk)
        out = out * 10 ** ((-18 - I) / 20); c = .70; a = np.abs(out); out = np.where(a > c, np.sign(out) * (c + (.84 - c) * np.tanh((a - c) / (.84 - c))), out)
    sf.write(HERE + '/tmp/vege.wav', out, 48000, subtype='PCM_24'); np.savez(HERE + '/tmp/theme.npz', th=np.array(THEME), e8=E8)
    meta = ['-metadata', 'title=Város', '-metadata', 'comment=Dallam: PreasePow. Hangminták: VSCO 2 CE (CC0)']
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', HERE + '/tmp/vege.wav', *meta, '-c:a', 'libvorbis', '-b:a', '192k', HERE + '/varos.ogg'])
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', HERE + '/tmp/vege.wav', *meta, '-c:a', 'libmp3lame', '-b:a', '192k', HERE + '/varos.mp3'])
    for k, s in stems.items(): sf.write(HERE + f'/tmp/stem_{k}.flac', np.clip(s / 2, -1, 1), SR)
    mf = mido.MidiFile(ticks_per_beat=480); tr = mido.MidiTrack(); mf.tracks.append(tr); tr.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(BPM))); tr.append(mido.MetaMessage('key_signature', key='Cm'))
    for c, (k, prog, nm) in enumerate([('zong', 0, 'Zongora'), ('mar', 12, 'Marimba'), ('klar', 71, 'Klarinét'), ('dob', 47, 'Nagydob')]):
        ch = 9 if k == 'dob' else c; tr = mido.MidiTrack(); mf.tracks.append(tr); tr.append(mido.MetaMessage('track_name', name=nm.encode('ascii', 'ignore').decode())); L_ = []
        if k != 'dob': tr.append(mido.Message('program_change', channel=ch, program=prog))
        for ins, t, d, p, v in EV:
            if ins.startswith(k): L_ += [(int(t * 240), 1, int(p), min(127, int(20 + v * 130))), (int((t + d) * 240) - 4, 0, int(p), 0)]
        now = 0
        for a, on, p, v in sorted(L_): tr.append(mido.Message('note_on', channel=ch, note=p, velocity=v if on else 0, time=max(0, a - now))); now = max(now, a)
    mf.save(HERE + '/varos.mid')
