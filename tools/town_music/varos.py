#!/usr/bin/env python3
"""A város zenéje a 193-as felvétel dallamából: zongora, marimba, klarinét, vonósok, basszusgitár, sopraninofurulya, nagydob. Futtatás: python3 varos.py              a kész zene: varos.*
          python3 varos.py nelkule      furulya nélkül: varos_furulya_nelkul.*   (numpy, scipy, soundfile, mido, ffmpeg)
Kimenet: varos.ogg, varos.mp3, varos.mid. A minták: a lamby-godot4 tools/shop_music/mintak mappája (VSCO 2 CE, CC0)."""
import glob, os, subprocess, sys
import numpy as np, soundfile as sf, mido
from scipy.signal import butter, sosfilt, resample, fftconvolve

HERE = os.path.dirname(os.path.abspath(__file__))
M = os.path.join(HERE, '..', 'shop_music', 'mintak', '')
# (a minták a tools/shop_music/mintak mappában vannak)
SR, BPM = 44100, 120
FURULYA = 'nelkule' not in sys.argv[1:]
NEV = 'varos' if FURULYA else 'varos_furulya_nelkul'
E8 = 30 / BPM                                   # egy nyolcad (mp)
def ido(t):                                     # lélegző tempó: pár századmásodpercet siet és késik, a hurok hossza pontos marad
    return t * E8 + .11 * np.sin(2 * np.pi * (t - 20) / 544 * 4) + .035 * np.sin(2 * np.pi * (t + 6) / 544 * 17) - .11 * np.sin(2 * np.pi * -20 / 544 * 4) - .035 * np.sin(2 * np.pi * 6 / 544 * 17)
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
DALLAM = set()                                  # a dallam eseményeinek sorszáma
THEME = []                                      # a felvételről leírt hangok helye: ellenőrzéshez
def theme(t, d, p, v=.6, who='both'):
    THEME.append((t, n(p))); TH2.append((float(t), float(d), n(p), v))
    k0 = len(EV)
    if who == 'both': both(t, d, p, v)
    elif who == 'zong': put('zong', t, d, p, v); put('zong', t, d, n(p) - 12, v * .55)
    else: put(who, t, d, p, v)
    DALLAM.update(range(k0, len(EV)))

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

# ==== RÉTEGEK: az első ötven másodperc egyesével épül föl; a végén (1:45-től) a régi kíséret helyére új, mozgó kíséret lép ====
RETEG = {                                       # hangszerenként: (nyolcad, szorzó)
    'zong': [(0, .55), (56, .60), (136, .74), (192, .88), (200, 1), (428, 1), (436, 1.3), (514, 1.3), (528, .80), (544, .50)],
    'huz': [(0, 1.30), (56, 1.05), (120, .85), (200, 1), (432, 1), (474, 1.15), (520, 1), (544, 1.30)],
    'para': [(0, 1.5), (200, 1), (428, 1), (433, 0), (518, 0), (526, 1.1), (544, 1.5)],
    'mar': [(0, 0), (27, 0), (27.9, .32), (56, .46), (136, .62), (184, .80), (199.9, 1), (518, 1), (522, .75), (544, .45)],
    'klar': [(0, 0), (54, 0), (55.8, .60), (110, .74), (136, .70), (170, .62), (200, 1), (430, 1), (440, 1.35), (474, 1.40), (500, 1.30), (520, .92), (544, .70)],
    'kar': [(0, 0), (86, 0), (106, .42), (136, .62), (199, .72), (232, 1), (428, 1), (433, 0), (517, 0), (522, .55), (544, .12)],
    'szolo': [(0, 0), (138, 0), (139.8, .62), (184, .80), (200, 1), (424, 1), (426, 0), (518, 0), (519.8, .85), (544, .60)],
    'cspizz': [(0, 0), (166, 0), (167.9, .50), (199.9, .5), (480, .5), (483, 0), (544, 0)],
    'dob': [(0, 0), (183, 0), (183.9, .42), (191.9, .62), (199.9, 1), (518, 1), (519.9, .7), (544, .7)]}
RETEG['furulya'] = [(0, 1), (544, 1)]
RETEG['basszus'] = [(0, 0), (167, 0), (167.9, .45), (184, .62), (199.9, 1), (500, 1), (520, .8), (530, .6), (544, .4)]
def reteg(k, t): a = RETEG[k]; return float(np.interp(t, [x[0] for x in a], [x[1] for x in a]))
def sulya(i, e):                                # egy-egy régi esemény súlya: a kíséret az elején szellős, a végén átadja a helyét
    ins, t = e[0], e[1]
    if i in DALLAM: return 1.
    if ins == 'zong': return 0. if t < 24 or 432 <= t < 520 else .45 if t < 56 else .75 if t < 136 else 1.
    if ins == 'mar' and 476 <= t < 484: return 0.
    return 1.
SULY = [sulya(i, e) for i, e in enumerate(EV)]
# Az emelkedés: a G-orgonapont helyett lépkedő basszus (Asz–G–F–Esz–D–H), a tetőn Asz–B–Esz-dúr fordulat, onnan vissza haza
AK2 = [(432, 6, 'Ab2', 'Eb3 Ab3 C4'), (438, 6, 'G2', 'F3 Ab3 B3'), (444, 6, 'F2', 'D3 G3 B3'), (450, 6, 'Eb2', 'C3 F3 Ab3'), (456, 6, 'D2', 'D3 F3 Ab3 B3'), (462, 3, 'G2', 'D3 F3 B3'), (465, 3, 'B2', 'F3 G3'),
       (468, 4, 'Ab2', 'Eb3 Ab3 C4'), (472, 2, 'Bb2', 'D3 F3 Bb3'), (474, 6, 'Eb2', 'Bb2 Eb3 G3 Bb3'), (480, 2, 'B2', 'D3 G3'), (482, 2, 'G2', 'F3 B3'),
       (484, 6, 'G2', 'D3 F3 B3'), (490, 6, 'F2', 'D3 G3 B3'), (496, 6, 'Eb2', 'Bb2 Eb3 G3'), (502, 6, 'D2', 'B2 D3 G3'), (508, 6, 'G2', 'D3 F3'), (514, 6, 'Ab2', 'C3 F3')]
IV2 = lambda t: float(np.interp(t, [420, 432, 456, 468, 474, 486, 500, 514, 520], [.5, .58, .78, .94, 1.10, .98, .80, .52, .42]))   # az emelkedés íve
EV2, VON2 = [], {k: [] for k in ('szolo', 'csello', 'bracsa', 'hegedu', 'cspizz', 'furulya')}
def put2(ins, t, d, p, v): EV2.append((ins, float(t), float(d), n(p) if isinstance(p, str) else p, v))
for t, d, b, f in AK2:
    g = IV2(t); B = n(b); F = [n(x) for x in f.split()]
    for i, p in enumerate([B] + ([B + 12] if B + 12 < F[0] else []) + F): put2('zong', t + i * .06, d * .98, p, .40 * g)
    VON2['csello'].append((t, d, B if B >= 36 else B + 12, .80 * g))
    for k in range(0, int(d), 2): VON2['cspizz'].append((t + k, 1.4, [B + 12 if B < 41 else B, F[-1] - 12 if F[-1] - 12 > 40 else F[-1], F[0]][k // 2 % 3], (.55 if k == 0 else .38) * g))
    if t < 514:                                 # a marimba lüktetése: mély alap az ütemrészeken, közte fölcsillanó akkordhangok
        for k in range(int(d)): put2('mar', t + k, 2, (F[k // 2 % len(F)] if k % 2 == 0 else F[(k + 1) % len(F)] + 12), (.30 if k % 2 == 0 else .22) * g)
for nev, sor in (('bracsa', '432 C4 438 B3 444 D4 450 C4 456 B3 462 B3 465 D4 468 C4 472 D4 474 Eb4 478 D4 479 Eb4 480 D4 484 B3 490 D4 496 Eb4 502 D4 508 B3 514 C4'),
                 ('hegedu', '432 Eb4 436 F4 438 F4 442 Ab4 444 G4 448 B4 450 Ab4 453 C5 456 B4 460 C5 462 D5 466 B4 468 C5 470 Eb5 472 F5 474 G5 478 Ab5 479 Bb5 480 G5 482 F5 484 D5 488 F5 490 D5 494 F5 496 Eb5 500 F5 502 D5 506 B4 508 B4 514 C5')):
    w = sor.split(); L_ = [(float(w[i]), w[i + 1]) for i in range(0, len(w), 2)] + [(520., None)]
    for (a, p), (b, _) in zip(L_, L_[1:]): VON2[nev].append((a, b - a, n(p), (.62 if nev == 'bracsa' else .72) * IV2(a)))
# Ellenszólam a szólóhegedűn: a dallam kitartott hangjai alatt mozdul, a csúcsig hullámokban emelkedik, aztán ugyanúgy ereszkedik haza
w = ('427 D5 2 429 F5 1 430 Ab5 2 432 G5 3 435 F5 1 436 Eb5 1 437 C5 1 438 D5 3 441 F5 1 442 Ab5 1 443 B5 1 444 G5 3 447 F5 1 448 G5 1 449 B5 1 450 C6 3 453 Bb5 1 454 Ab5 1 455 G5 1 456 F5 2 458 G5 1 459 Ab5 1 460 B5 1 461 C6 1 '
     '462 D6 3 465 C6 1 466 B5 1 467 G5 1 468 Ab5 2 470 C6 2 472 D6 2 474 Eb6 4 478 D6 1 479 C6 1 480 B5 2 482 D6 2 484 B5 3 487 Ab5 1 488 G5 1 489 F5 1 490 G5 3 493 F5 1 494 G5 1 495 Ab5 1 496 Bb5 3 499 Ab5 1 500 G5 1 501 F5 1 '
     '502 G5 3 505 F5 1 506 D5 1 507 B4 1 508 D5 3 511 C5 1 512 B4 1 513 G4 1 514 C5 4 518 Ab4 2').split()
for i in range(0, len(w), 3): VON2['szolo'].append((float(w[i]), float(w[i + 2]), n(w[i + 1]), .50 * IV2(float(w[i])) + .04))
for t, d, b, f in AK2:                          # nagydob: az ütem elején, és egyre élőbb a csúcsig
    if d == 6: put2('dob', t, 4, 36, .34 * IV2(t)); t < 508 and put2('dob', t + 3, 4, 36, .26 * IV2(t))
    if 444 <= t < 500 and d == 6: put2('dob', t + 5, 4, 36, .20 * IV2(t))
for t, v in ((468, .40), (470, .30), (472, .44), (474, .40), (477, .30), (480, .40), (482, .28), (483, .28)): put2('dob', t, 4, 36, v)
for k, p in enumerate(['G3', 'C4', 'D4', 'Eb4', 'F4', 'G4']): put2('mar', 194 + k, 2, p, .20 + .03 * k)     # fölvezetés a 0:50-es megérkezéshez

# ==== VONÓSOK ====
# Szólóhegedű: a klarinét szüneteiben felel, a csúcsokon oktávval fölötte énekel. (kezdet, hossz, hang, erő); | = új vonó
VON = {'szolo': [], 'cspizz': []}
def szolo(t0, sor, v):
    for it in sor.split():
        p, a, d = it.split(':'); VON['szolo'].append((t0 + float(a), float(d), n(p), v))
szolo(0, 'G5:20:3 Eb5:23:1 C5:24:7', .26)                                                   # egy távoli előhang
szolo(0, 'D5:36:2 Eb5:38:2 F5:40:3 Eb5:43:1 D5:44:2 Bb4:46:2 C5:48:6', .34)
szolo(56, 'Bb4:4:2 D5:6:2 F5:8:4 Eb5:12:3 D5:15:1 D5:16:4 F5:20:3 Eb5:23:1 Eb5:24:4 D5:28:2 C5:30:2', .32)
szolo(56, 'C5:32:5 C#5:37:1 C5:38:2 C5:40:4 D5:44:2 Eb5:46:2 G5:48:6 F5:54:2 F5:56:4 G5:60:2 Ab5:62:2', .42)
szolo(56, 'D5:64:2 F5:66:2 G5:68:2 F5:70:2 Eb5:72:4 C5:76:2 B4:78:2', .52)
szolo(136, 'C5:4:2 D5:6:2 E5:8:4 D5:12:2 C5:14:2 E5:16:4.5 F5:20.5:.5 E5:21:1 D5:22:2 C5:24:5 D5:29:1 E5:30:2 D5:32:8 F5:40:4 E5:44:2 D5:46:2 B4:48:12', .42)
szolo(232, 'G4:0:4 C5:4:2 D5:6:2 Eb5:8:5 F5:13:.5 Eb5:13.5:.5 D5:14:2 C5:16:4 Ab4:20:2 C5:22:2 B4:24:6', .40)
szolo(296, 'Eb5:4:2 D5:6:2 D5:12:2 C5:14:2 C5:20:2 Bb4:22:2 B4:28:3 C5:31:.5 B4:31.5:.5 B4:32:6', .42)
szolo(368, 'B4:0:1 F5:1:1 G5:2:1 Ab5:3:1 Ab5:4:1 G5:5:1 F5:6:1 Eb5:7:2 D5:9:2 C5:11:4', .36)
szolo(408, 'Ab5:0:1 G5:1:1 F5:2:1 E5:3:1 Eb5:4:1 D5:5:1 C5:6:1 B4:7:2 D5:9:3 C5:12:1 B4:13:2', .42)
szolo(444, 'D5:0:5 Eb5:5:1 Eb5:6:6 D5:12:6 F5:18:6 D5:24:2 Eb5:26:2 F5:28:2 G5:30:7 F5:37:1 D5:38:2', .44)
szolo(496, 'F5:2:4 G5:8:4 G5:14:4 Ab5:20:4 C5:24:5 C5:29:1 B4:30:2 G4:32:2 C5:34:4 D5:38:2 Eb5:40:7', .44)
# A vonóskar szólamai az akkordokból: cselló, brácsa, hegedű. Mindig a legközelebbi hangra lép; ahol a lépés nagyobb, átmenőhang köti össze.
SUR = lambda t: float(np.interp(t, [0, 24, 56, 88, 120, 136, 168, 200, 232, 264, 296, 328, 336, 352, 376, 384, 408, 420, 432, 468, 476, 484, 500, 520, 530, 544],
                                   [.10, .22, .34, .60, .78, .46, .40, .16, .26, .40, .52, .36, .28, .40, .46, .34, .58, .40, .30, .62, .58, .28, .42, .60, .52, .10]))
AKK = {}
for ins, t, d, p, v in EV:
    if ins == 'zong' and p < 64 and d >= 3: AKK.setdefault(round(t / 2) * 2, []).append(p)
AKK = {t: a for t, a in AKK.items() if t % 8 in (0, 4) or t >= 432}
SKALA = {0, 2, 3, 5, 7, 8, 10, 11}
ts = sorted(AKK)
for nev, lo, hi, m, g in (('csello', 38, 53, 48, 1.0), ('bracsa', 55, 66, 60, .72), ('hegedu', 62, 76, 67, .80)):
    L_ = []
    for a, b in zip(ts, ts[1:] + [T]):
        if b - a < 2: continue
        pcs = {p % 12 for p in AKK[a]}
        if nev == 'csello': pc = min(AKK[a]) % 12; m = min((x for x in range(lo, hi + 1) if x % 12 == pc), key=lambda x: abs(x - m))
        else: m = min((x for x in range(lo, hi + 1) if x % 12 in pcs and not (nev == 'bracsa' and x % 12 == min(AKK[a]) % 12 and len(pcs) > 2)), key=lambda x: (abs(x - m), x))
        L_.append([a, b - a, m])
    ki = []
    for i, (a, d, m) in enumerate(L_):
        kov = L_[i + 1][2] if i + 1 < len(L_) else None
        if kov is not None and 3 <= abs(kov - m) <= 5 and d >= 6:
            at_ = [x for x in range(min(m, kov) + 1, max(m, kov)) if x % 12 in SKALA]
            if at_: q_ = at_[len(at_) // 2]; ki += [(a, d - 1.5, m), (a + d - 1.5, 1.5, q_)]; continue
        ki.append((a, d, m))
    VON[nev] = [(a, d, m, SUR(a) * g) for a, d, m in ki]
# Pengetett csellók: halk lépések, ahol lüktetés kell
for a, b in zip(ts, ts[1:] + [T]):
    if a % 8 or a >= 432: continue
    al = min(AKK[a]); al += 12 if al < 41 else 0; f = sorted({p % 12 for p in AKK[a]} - {al % 12}); q5 = al + ((f[-1] - al) % 12) if f else al + 12
    lep = {True: [(0, al), (4, q5)]}[True] if a < 200 else [(0, al), (3, q5), (5, al + 12)] if a < 264 else [(0, al), (5, q5)] if a < 336 else [(0, al), (3, q5), (6, al + 12)]
    if a < 24 or 120 <= a < 136: continue
    for k, p in lep: VON['cspizz'].append((a + k, 1.5, p if p < 64 else p - 12, .46 if k == 0 else .34))
for a in range(6):
    for k, p in ((0, 43 if a < 5 else 41), (3, 50 if a < 5 else 48)): VON['cspizz'].append((484 + 6 * a + k, 1.5, p, .42 if k == 0 else .32))
for k in (8, 10, 12): VON['cspizz'].append((520 + k, 1.5, {8: 48, 10: 55, 12: 60}[k], .34))
# A város apró mozdulatai: a dob kettőse a csúcsok előtt
for t in (118, 134, 262, 334, 406, 474): drum(t, .22); drum(t + 1, .17)

# ==== SOPRANINOFURULYA: magas, játékos feleletek a dallam szüneteiben, apró díszítésekkel; a harmadik hullámot két oktávval fölötte viszi ====
VON['furulya'] = []
FUR = '''182 D6 .5 182.5 Eb6 .5 183 D6 .8 205 C6 .5 205.5 D6 .5 206 Eb6 1 207 C6 .6 213 Eb6 .5 213.5 F6 .5 214 Eb6 1 215 C6 .6 219 Ab5 .5 219.5 C6 .5 220 F6 1.5 222 Eb6 .5 222.5 D6 .5 223 C6 .6
228 B5 .6 229 D6 .6 230 G6 .4 230.4 Ab6 .3 230.7 G6 1.3 260 D6 .5 260.5 Eb6 .5 261 D6 .6 262 B5 .6 263 G5 .6 270 C6 .45 271 C6 .45 278 Ab5 .45 279 C6 .45 286 D6 .45 287 F6 .45 292 G5 .5 292.5 B5 .5 293 D6 .5 293.5 F6 .5 294 G6 1.4
319 Eb6 .5 319.5 D6 .5 332 D6 .5 332.5 F6 .5 333 G6 .5 333.5 F6 .5 334 D6 1 335 B5 .6 346 G6 .5 346.5 F6 .5 347 D6 .5 347.5 B5 .5 348 G5 1.2 368 B5 1 369 F6 1 370 G6 1 371 Ab6 1 372 Ab6 1 373 G6 1 374 F6 1 375 Eb6 1.5
379 G6 .35 379.35 Ab6 .35 379.7 G6 1.2 381 Eb6 .6 382 C6 1.2 420 D6 .45 421 D6 .45 431 F6 .5 431.5 Ab6 .5 448 B5 .5 448.5 D6 .5 449 G6 .7 454 C6 .5 454.5 Eb6 .5 455 F6 .7 460 B5 .5 460.5 D6 .5 461 F6 .7 466 D6 .5 466.5 F6 .5 467 Ab6 .8
468 D6 2 470 Eb6 2 472 F6 2 474 G6 2.6 476.6 Ab6 .35 476.95 G6 .35 477.3 Ab6 .35 477.65 G6 .35 478 Ab6 .35 478.35 G6 1.6 480 G6 .5 481 F6 .5 482 D6 1 488 D6 .5 489 B5 .5 494 F6 .5 495 D6 .5 500 Bb5 .5 501 Eb6 .5 506 D6 .5 506.5 Eb6 .5 507 D6 .7
538 Eb6 .5 538.5 F6 .5 539 Eb6 .5 540 C6 1.6'''.split()
if FURULYA:
    for i in range(0, len(FUR), 3): t = float(FUR[i]); VON['furulya'].append((t, float(FUR[i + 2]) * .92, n(FUR[i + 1]), .46 if 468 <= t < 484 else .34 if 368 <= t < 377 else .24 if t < 200 or t > 530 else .40))

# ==== BASSZUSGITÁR: lazán, kicsit késve, kísértethangokkal, tompa koppanásokkal és rácsúszással ====
rb = np.random.default_rng(5)
AL = [(t, 8 if t < 432 else None, min(a) % 12, {p % 12 for p in a}) for t, a in sorted(AKK.items()) if t % 8 == 0 and 168 <= t < 432] + [(t, d, n(b) % 12, {n(x) % 12 for x in f.split()} | {n(b) % 12}) for t, d, b, f in AK2] + \
     [(520, 5, 5, {5, 0, 8}), (525, 3, 7, {7, 2, 5}), (528, 8, 0, {0, 3, 7})]
BASS, elo = [], 36                              # (kezdet, hossz, hang, erő, fajta, rácsúszás félhangban)
gy = []
for t, d, pc, pcs in AL: elo = min((x for x in range(29, 42) if x % 12 == pc), key=lambda x: (abs(x - elo) + (3 if x < 31 else 0))); gy.append((t, d, elo, pcs))
for i, (t, d, R, pcs) in enumerate(gy):
    kov = gy[i + 1][2] if i + 1 < len(gy) else R; q5 = R + 7 if (R + 7) % 12 in pcs else next((R + x for x in (6, 8, 5, 9) if (R + x) % 12 in pcs), R + 12); q3 = next((R + x for x in (3, 4) if (R + x) % 12 in pcs), q5)
    at_ = kov + (rb.choice([-1, 2, -2]) if kov != R else rb.choice([-2, -1, 7])); at_ = at_ if 28 <= at_ <= 50 else kov + 2
    def b(k, h, p, v=.6, f='', cs=0): BASS.append((t + k, h, int(p), v * rb.uniform(.86, 1.1), f, cs))
    if t < 184: b(0, 7.2 if t < 176 else 3.6, R, .50, '', -5 if t == 168 else 0); t >= 176 and b(5, 1.6, q5, .38, '', -2); continue
    if t < 200: b(0, 3, R, .55); b(3.5, .3, R, .30, 'g'); b(4, 1.3, q5, .44, '', -1); b(7, .9, at_, .42, '', 2); continue
    if t >= 520: b(0, d * .9, R, .50, '', -2 if t == 528 else 0); continue
    if d == 8:
        m_ = [0, 1, 2, 1, 0, 2, 1, 3][int(t // 8) % 8]
        if m_ == 0: b(0, 2.3, R, .66); b(3, .3, R, .34, 'g'); b(3.5, .3, R, .28, 'g'); b(4, 1, q5, .52, '', -2); b(5.5, .3, R, .32, 'g'); b(6, .8, R + 12, .50); b(7, .9, at_, .48, '', 1)
        elif m_ == 1: b(0, 1.3, R, .64); b(2, .3, R, .34, 'g'); b(3, 1.2, R, .52); b(5, 1.3, q5, .50, '', -1); b(6.5, .3, q5, .28, 'g'); b(7, .9, at_, .46)
        elif m_ == 2: b(0, 3.2, R, .66, '', -2); b(4.5, .3, R, .30, 'g'); b(5, .9, q3, .48); b(6, .8, q5, .50); b(7, .9, at_, .50, '', -1)
        else: b(0, .8, R, .62); b(1, .3, R, .30, 'g'); b(1.5, 1.2, R, .48); b(3, .8, R + 12, .52, '', -3); b(4, .3, R, .32, 'g'); b(5, 1, q5, .50); b(6, .7, q3, .44); b(7, .9, at_, .48, '', 2)
    else:
        g = .78 + .25 * IV2(t); b(0, min(d, 2) * .85, R, .66 * g, '', -2 if t == 474 else 0)
        if d >= 4: b(2, .3, R, .32 * g, 'g'); b(3, .9, q5, .54 * g, '', -1)
        if d == 6: b(4, .8, R + 12 if R + 12 <= 50 else q5, .50 * g); t % 12 == 0 and b(4.5, .3, R, .28 * g, 'g'); b(5, .9, at_, .50 * g, '', rb.choice([0, 1, -1]))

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
bus = {k: np.zeros((N + TAIL, 2), 'f4') for k in ('zong', 'huz', 'para', 'mar', 'klar', 'dob', 'kar', 'szolo', 'cspizz', 'furulya', 'zong2', 'mar2', 'dob2', 'kar2', 'szolo2', 'cspizz2', 'furulya2', 'basszus')}
PAN = {'zong': -.12, 'mar': .34, 'klar': .10, 'dob': 0}
def swell(t):                                   # lassú lélegzés, hogy ne legyen gépies
    return 1 + .05 * np.sin(2 * np.pi * t / (T * E8) * 3)
rng2 = np.random.default_rng(145)
kl = sorted([e for e in EV if e[0] == 'klar'], key=lambda e: e[1]); gap = {}
for a, b in zip(kl, kl[1:]): gap[a] = b[1] - (a[1] + a[2])
prev = {b: a for a, b in zip(kl, kl[1:])}
EL = [(e, w_, '') for e, w_ in zip(EV, SULY)] + [(e, 1., '2') for e in sorted(EV2, key=lambda x: x[1])]
for e, w_, uj in EL:
    ins, t, d, p, v = e
    if uj and rng is not rng2: rng0, rng = rng, rng2              # az új részek saját véletlene, hogy a többi pontosan ugyanaz maradjon
    key = 'zong' if ins.startswith('zong') else ins
    at = ido(t) + rng.normal(0, .006 if key != 'klar' else .004) + .012; dur = d * E8; v = v * swell(t * E8) * rng.uniform(.95, 1.05)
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
    i = int(at * SR); bus[key + uj][i:i + k] += y[:len(bus[key]) - i] * w_
rng = rng0
def rak(k, a0, y, pan=0.):
    y = y * [np.cos((pan + 1) * np.pi / 4) * 1.414, np.sin((pan + 1) * np.pi / 4) * 1.414]; i = int(a0 * SR)
    if i < 0: bus[k][N + i:N] += y[:-i]; y = y[-i:]; i = 0      # a hurok elejére érkező hang a végén kezd szólni
    y = y[:N + TAIL - i]; bus[k][i:i + len(y)] += y
TE = sorted(TH2); TE = [(ido(t), d * E8 * 1.0, p, v) for t, d, p, v in TE]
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
        pcs = set(AK[a]) | ({2} if {0, 3} <= AK[a] and lo > 64 else set()); m = min((x for x in range(lo, hi + 1) if x % 12 in pcs), key=lambda x: (abs(x - m), x)); L_.append((ido(a), ido(b) - ido(a), m, g * (1 + .25 * np.sin(2 * np.pi * a / T * 2 - 1))))
    for iv in ivek(L_): a0, y = huzott(iv, .9, 1.4, 2.2); rak('para', a0, lp(y, 1700), pan)
# Visszafelé beúszó zongora a részek elé.
for t in MARK:
    y = pitched(S['zong1'], 60 if t % 48 else 67)[:int(2.4 * SR)][::-1] * (np.linspace(0, 1, int(2.4 * SR)) ** 2)[:, None]; y[-900:] *= np.linspace(1, 0, 900)[:, None]
    rak('para', ido(t) - 2.4, lp(y, 1500) * .22)
# ---- Vonósok megszólaltatása: a bolt nyújtott trombitájának szabályai (atnyul), igazi vonósfelvételekkel
from scipy.signal import filtfilt
VM = HERE + '/mintak/'
VB = {k: sorted((float(f[:-5].split('_')[-1]), sf.read(f)[0]) for f in glob.glob(VM + k + '_*.flac')) for k in ('csello', 'bracsa', 'hegedu', 'szolo', 'cspizz')}
# Valódi sopranino nincs a szabad készletekben: a szopránfurulya felvételei egy kvarttal följebb (ennyivel kisebb a sopranino a szopránnál).
VB['furulya'] = sorted((m_ + 5, resample(x, int(len(x) / 2 ** (5 / 12)))) for m_, x in ((float(f[:-5].split('_')[-1]), sf.read(f)[0]) for f in glob.glob(VM + 'szoprfur_*.flac')))
def vonos(iv, tar, csusz, be, ki, vib=0., duzzad=.3):
    o = .05; a0 = iv[0][0] - o; nn = int((iv[-1][0] + iv[-1][1] + ki - a0) * SR); t = np.arange(nn) / SR + a0; m = np.full(nn, float(iv[0][2])); e = np.full(nn, iv[0][3]); du = np.ones(nn); vb = np.zeros(nn)
    for i, (a, d, h, g) in enumerate(iv):
        u = t - a; be_ = (u >= 0) & (u < d + (ki if i == len(iv) - 1 else 0))
        if d > .42: du += be_ * duzzad * (np.sin(np.pi * np.clip(u / d, 0, 1) * .85 + .25) - .6)     # a hosszú hang kinyílik, aztán visszaenged
        vb = np.maximum(vb, be_ * (d > .45) * S3((u - .25) / .5))
        if i:
            p = iv[i - 1]; I = h - p[2]; c = min(csusz, .7 * d, .7 * p[1]); v_ = I if abs(I) <= 2.2 else np.sign(I) * .8; z_ = u + c * .45
            m += (I - v_) * S3(z_ / .045) + v_ * S3(z_ / c); e += (g - p[3]) * S3((u + .1) / .25)
            if I == 0: e -= .45 * g * np.exp(-((u + .02) / .04) ** 2)                                # ismételt hangnál vonóváltás
    sm = lambda x, f: filtfilt(*butter(1, f, fs=SR), x)
    lel = 1 + .07 * sm(rng.standard_normal(nn), 1.2) * 180; lel = np.clip(lel, .8, 1.2)              # a kar ereje sosem egyenletes
    sz = 2 * np.pi * np.cumsum(5.1 + .35 * np.sin(t * .9)) / SR; m = m + vib * vb * np.sin(sz) + .02 * np.sin(t * 2.3 + iv[0][2])
    y = np.zeros((nn, 2)); g = [q_[0] for q_ in iv] + [1e9]; elozo = None
    for i, q_ in enumerate(iv):
        XF = min(.09, .5 * q_[1], .5 * iv[i - 1][1] if i else 1); w = np.ones(nn) * (t >= g[0] - o)
        if i: w = S3((t - g[i] + XF * .55) / XF)
        if i + 1 < len(iv): w = w * (1 - S3((t - g[i + 1] + XF * .55) / XF))
        k = np.flatnonzero(w > 0)
        if len(k) == 0: continue
        b, x = min(tar, key=lambda a: abs(a[0] - q_[2])); ut = np.cumsum(2 ** ((m[k] - b) / 12)); tol = .004 * SR
        if i and elozo is not None:                                                               # a két felvétel rezgése egybeessen, ne oltsák ki egymást
            c = min(len(ut), int(XF * SR)); per = SR / (440 * 2 ** ((b - 69) / 12)); mono = x.mean(1); cel = elozo[k[:c]].mean(1)
            tol = max(.45 * SR + np.arange(0, per * 1.05, 3), key=lambda p_: float(np.dot(np.interp(p_ + ut[:c], np.arange(len(x)), mono), cel)))
        pos = tol + ut; lo_, hi_ = .9 * SR, len(x) - .25 * SR; tul = np.mod(pos - lo_, 2 * (hi_ - lo_)); pos = np.where(pos < hi_, pos, lo_ + np.where(tul < hi_ - lo_, tul, 2 * (hi_ - lo_) - tul))
        j = pos.astype(int); f = (pos - j)[:, None]; z_ = x[j] * (1 - f) + x[np.minimum(j + 1, len(x) - 1)] * f
        teljes = np.zeros((nn, 2)); teljes[k] = z_; elozo = teljes; y[k] += z_ * w[k][:, None]
    er = np.sqrt(np.maximum(sm((y ** 2).mean(1), 6), 0)) + 1e-6; koz = np.median(er[(e > .02)]); y *= (np.clip(koz / er, .5, 2.) ** .7)[:, None]
    e = np.maximum(e, 0) * du * lel * S3((t - a0 - o * .5) / be) * S3((t[-1] - t) / ki)
    f = np.clip(e / .6, 0, 1)[:, None] * .7 + .3; y = y * f + lp(y, 1400, 1) * (1 - f)                 # halkan sötétebb
    return a0, y * e[:, None] * 2.2
def emberi(l, sz): return [(ido(a) + rng.normal(0, sz), d * E8, p, v * rng.uniform(.93, 1.07)) for a, d, p, v in sorted(l)]
def osszeer(l):                                  # a hang a következőig tart, ha az rögtön jön
    return [(a, b[0] - a if b and -.1 < b[0] - a - d < .2 else d, p, v) for (a, d, p, v), b in zip(l, l[1:] + [None])]
def vonosok(VON, uj=''):
    for iv in ivek(osszeer(emberi(VON['szolo'], .012))): a0, y = vonos(iv, VB['szolo'], .16, .14, .30, .10, .42); rak('szolo' + uj, a0, hp(y, 180), .28)
    for nev, pan, g in (('csello', .38, 1.25), ('bracsa', .18, .9), ('hegedu', -.42, 1.0)):
        for iv in ivek(osszeer(emberi(VON[nev], .018))): a0, y = vonos(iv, VB[nev], .24, .45, .8, 0, .34); rak('kar' + uj, a0, y * g, pan)
    for a, d, p, v in emberi(VON['cspizz'], .009):
        b, x = min(VB['cspizz'], key=lambda q_: abs(q_[0] - p)); y = pitched({b: x}, p) * v ** 1.2; y[:60] *= np.linspace(0, 1, 60)[:, None]; rak('cspizz' + uj, a, y * .5, .34)
    for iv in ivek(osszeer(emberi(VON['furulya'], .006))):
        a0, y = vonos(iv, VB['furulya'], .06, .03, .07, .07, .22); rak('furulya' + uj, a0, hp(y, 600), -.30)
vonosok(VON); rng = rng2; vonosok(VON2, '2')
BB = {k: {float(f[:-5].split('_')[-1]): np.stack([sf.read(f)[0]] * 2, 1) for f in glob.glob(VM + k + '_*.flac')} for k in ('bassz1', 'bassz2', 'bassz3', 'bghost1', 'bghost2', 'brel')}
for a, d, p, v, f, cs in BASS:
    kes = (.020 + rb.normal(0, .010) + (.022 if rb.random() < .18 else 0)) if not f else rb.normal(.004, .012)      # a leütés mögött jár, de sosem ugyanannyival
    at = ido(a) + .012 + kes; dur = d * E8 * rb.uniform(.88, 1.04)
    bk = BB[f'bghost{rb.integers(1, 3)}' if f else f'bassz{rb.integers(1, 4)}']; b = min(bk, key=lambda x: abs(x - p)); x = bk[b]; nn = int((dur + .09) * SR)
    m = p + rb.normal(0, .03) + cs * (1 - S3(np.arange(nn) / SR / (.06 + .022 * abs(cs)))); pos = np.cumsum(2 ** ((m - b) / 12)); pos = pos[pos < len(x) - 2]; j = pos.astype(int); fr = (pos - j)[:, None]
    y = (x[j] * (1 - fr) + x[j + 1] * fr) * v ** 1.15 * (.55 if f else 1); y = lp(y, 500 + 2600 * v, 1); ki = min(len(y), int(.07 * SR)); y[-ki:] *= np.linspace(1, 0, ki)[:, None]
    rak('basszus', at, np.tanh(y * 1.4) / 1.4, -.06)
    if not f and d > .7: z_ = BB['brel'][b] * .5 * v; rak('basszus', at + dur, z_, -.06)
GAIN = {'basszus': .55, 'furulya': .62, 'kar': .50, 'szolo': 1.0, 'cspizz': 2.2, 'zong': 1.0, 'mar': 1.0, 'klar': 2.7, 'dob': .9, 'huz': 1.1, 'para': .55}; GAIN.update(eval(os.environ.get('GAIN', '{}'))); SEND = {'basszus': .07, 'furulya': .62, 'kar': .42, 'szolo': .46, 'cspizz': .30, 'huz': .5, 'para': .8, 'zong': .24, 'mar': .48, 'klar': .40, 'dob': .14}
x = np.arange(int(4.2 * SR)) / SR; ir = rng.normal(size=(len(x), 2)) * np.exp(-x * 1.75)[:, None] * np.clip(x / .02, 0, 1)[:, None]; ir = hp(lp(ir, 3600), 260); ir /= np.sqrt((ir ** 2).sum(0))
mixd = np.zeros((N, 2)); rms = {}; os.makedirs(HERE + '/tmp', exist_ok=True)
TK = np.interp(np.arange(N + TAIL) / SR, [ido(x) for x in range(0, 545, 2)], np.arange(0, 545, 2))      # minden minta nyolcadban
TAV = np.interp(TK, [0, 60, 200, 510, 544], [1.9, 1.5, 1, 1, 1.9])[:, None]                          # messziről jön, és messzire ér
IVE = np.interp(TK, [0, 56, 84, 110, 140, 184, 200, 420, 468, 476, 500, 520, 530, 544], [.46, .50, .56, .64, .74, .88, 1, 1, 1.04, 1.07, 1.0, .84, .68, .48])[:, None]
for k2 in list(bus):
    b = bus.pop(k2)
    k = k2.rstrip('2'); b = b * IVE * {'kar2': .66, 'zong2': .85, 'cspizz2': .5}.get(k2, 1)
    if k2 == k: b = b * np.interp(TK, *zip(*RETEG[k]))[:, None]
    b = hp(b, {'zong': 45, 'mar': 120, 'klar': 110, 'dob': 32, 'huz': 130, 'para': 180, 'kar': 60, 'szolo': 180, 'cspizz': 60, 'furulya': 600, 'basszus': 36}[k]) * GAIN[k]
    w = np.stack([fftconvolve((b * TAV)[:, c], ir[:, c])[:len(b)] for c in (0, 1)], 1) * SEND[k] * .9
    y = b + w; loop = y[:N].copy(); loop[:TAIL] += y[N:N + TAIL]; mixd += loop; rms[k2] = round(20 * np.log10(np.sqrt((loop ** 2).mean()) + 1e-9), 1); sf.write(HERE + f'/tmp/stem_{k2}.flac', np.clip(loop / 2, -1, 1), SR)
if __name__ == '__main__':
    os.makedirs(HERE + '/tmp', exist_ok=True)
    print({k: float(a) for k, a in rms.items()})
    # Hangerő: -18 LUFS, puha csúcsvédelem; a hurok két körben megy át rajta, hogy a varrat is folytonos maradjon.
    out = resample(np.concatenate([mixd, mixd]), LEN * 2)[LEN // 2:LEN // 2 + LEN]; out = np.roll(out, LEN // 2, 0)
    out = out + 1.1 * hp(np.concatenate([out, out]), 2200, 1)[LEN:]   # kis levegő fölülre
    for _ in range(3):
        sf.write(HERE + '/tmp/m.wav', np.concatenate([out, out]), 48000, subtype='FLOAT')
        r = subprocess.run(['ffmpeg', '-hide_banner', '-i', HERE + '/tmp/m.wav', '-af', 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr
        I = float(r.split('I:')[-1].split()[0]); pk = float(r.split('Peak:')[-1].split()[0]); print('LUFS', I, 'TP', pk)
        out = out * 10 ** ((-18 - I) / 20); c = .70; a = np.abs(out); out = np.where(a > c, np.sign(out) * (c + (.84 - c) * np.tanh((a - c) / (.84 - c))), out)
    sf.write(HERE + '/tmp/vege.wav', out, 48000, subtype='PCM_24'); np.savez(HERE + '/tmp/theme.npz', th=np.array(THEME), e8=E8)
    meta = ['-metadata', 'title=Város', '-metadata', 'comment=Dallam: PreasePow. Hangminták: VSCO 2 CE, VCSL, Karoryfer Black And Blue Basses (CC0)']
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', HERE + '/tmp/vege.wav', *meta, '-c:a', 'libvorbis', '-b:a', '192k', f'{HERE}/{NEV}.ogg'])
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', HERE + '/tmp/vege.wav', *meta, '-c:a', 'libmp3lame', '-b:a', '192k', f'{HERE}/{NEV}.mp3'])
    mf = mido.MidiFile(ticks_per_beat=480); tr = mido.MidiTrack(); mf.tracks.append(tr); tr.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(BPM))); tr.append(mido.MetaMessage('key_signature', key='Cm'))
    for c, (k, prog, nm) in enumerate([('zong', 0, 'Zongora'), ('mar', 12, 'Marimba'), ('klar', 71, 'Klarinét'), ('dob', 47, 'Nagydob'), ('furulya', 74, 'Sopraninofurulya'), ('basszus', 33, 'Basszusgitar'), ('szolo', 40, 'Szolohegedu'), ('hegedu', 48, 'Hegeduk'), ('bracsa', 48, 'Bracsak'), ('csello', 48, 'Csellok'), ('cspizz', 45, 'Csello pizzicato')]):
        if k == 'furulya' and not FURULYA: continue
        ch = 9 if k == 'dob' else c + (c >= 9); tr = mido.MidiTrack(); mf.tracks.append(tr); tr.append(mido.MetaMessage('track_name', name=nm.encode('ascii', 'ignore').decode())); L_ = []
        if k != 'dob': tr.append(mido.Message('program_change', channel=ch, program=prog))
        if k == 'basszus': VON[k] = [(a, d, p, v * .9) for a, d, p, v, f, cs in BASS]; VON2[k] = []
        regi = [e for e, w_ in zip(EV, SULY) if w_ > 0] if k not in VON else [(k, *e) for e in VON[k]]
        rk = 'kar' if k in ('csello', 'bracsa', 'hegedu') else k
        regi = [(*e[:4], e[4] * reteg(rk, e[1])) for e in regi if e[0].startswith(k) and reteg(rk, e[1]) > .03]
        for ins, t, d, p, v in regi + (EV2 if k not in VON else [(k, *e) for e in VON2[k]]):
            if ins.startswith(k): L_ += [(int(t * 240), 1, int(p), min(127, int(20 + v * 130))), (int((t + d) * 240) - 4, 0, int(p), 0)]
        now = 0
        for a, on, p, v in sorted(L_): tr.append(mido.Message('note_on', channel=ch, note=p, velocity=v if on else 0, time=max(0, a - now))); now = max(now, a)
    mf.save(f'{HERE}/{NEV}.mid')
