#!/usr/bin/env python3
"""A víz alatti zene: lebegő, kíváncsi kör a tóhoz és a víz alatti barlanghoz, apróbundos gitárral.

Futtatás:  python3 make_viz.py MAPPA      (numpy, scipy, soundfile, numba, matplotlib és ffmpeg kell hozzá)
Kimenet:   viz_zene (wav, ogg, mp3), viz_alap.ogg, viz_gitar.ogg, gitar_proba.mp3, spektrum.png

Minden hang számított, kivéve a nagybőgőt, a marimbát, a fadobot és a cintányért: azok a bolt zenéjének
CC0-s felvételei. Ha máshol vannak, a MINTAK környezeti változó mondja meg, hol.
Ugyanaz a kotta mindig ugyanazt a zenét adja."""
import math, os, subprocess, sys
import numpy as np, soundfile as sf
from numba import njit
from scipy.fft import irfft, rfft
from scipy.signal import bilinear, butter, resample, resample_poly, sosfilt, sosfreqz

ITT = os.path.dirname(os.path.abspath(__file__))
MINTAK = os.environ.get('MINTAK') or os.path.join(ITT, '..', 'shop_music', 'mintak')
SR, OS = 44100, 2; FS = SR * OS                   # a húrok kétszeres mintavétellel rezegnek, hogy a hangmagasság pontos legyen
BPM, UTEMEK = 80, 32; NEGYED = SR * 60 // BPM; N = NEGYED * 4 * UTEMEK          # 32 ütem = 96 mp = 4 233 600 minta
LENGES = .59                                      # a nyolcadpárok hosszú-rövid aránya: ettől ringatózik
HANGERO, GITAR_SZINT = -20.0, -20.8               # LUFS: a kész zene, illetve a gitár a kísérethez képest
RESZEK = [(1, 'A1 – a téma'), (9, 'A2 – a téma, ringatósabb kísérettel'), (17, 'B – lejjebb, a hal dallamával'), (25, 'A3 – a téma két húron')]
hz = lambda m: 440. * 2 ** ((np.asarray(m, float) - 69) / 12)


def ido(utem, ut):
    """Kottahely másodpercben; az ütem és az ütés is 1-től számol, a nyolcadok lengenek."""
    e = math.floor(ut - 1 + 1e-9); f = ut - 1 - e
    f = f * 2 * LENGES if f < .5 else LENGES + (f - .5) * 2 * (1 - LENGES)
    return ((utem - 1) * 4 + e + f) * 60 / BPM


# ---------------------------------------------------------------- kotta
# Akkordok ütemenként: (ütés, név, basszus, a párna hangjai, a tört akkord hangjai). A párna kikerüli a gitár hosszú hangjait.
EM, CM = (56, 59, 63, 66), (52, 56, 59, 61)
EMAJ, E69 = (1, 'Emaj9', 40, EM, (52, 56, 59, 63, 66)), (1, 'E6/9', 40, CM, (52, 56, 59, 61, 66))
FISZM, B9 = (42, (54, 57, 61, 64), (54, 57, 61, 64, 66)), (35, (54, 57, 61, 64), (54, 57, 61, 64, 66))
TEMA = [[EMAJ],
        [(1, 'F#/E', 40, (54, 58, 61, 64), (54, 58, 61, 64, 68))],
        [EMAJ],
        [(1, 'C#m7', 37, CM, (49, 52, 56, 59, 61))],
        [(1, 'Amaj9', 45, (56, 59, 61, 64), (52, 57, 59, 61, 64))],
        [(1, 'G#m7', 44, EM, (56, 59, 63, 66, 68)), (4, 'Gm7', 43, (55, 58, 62, 65), (55, 58, 62, 65, 67))],          # a G#m7 – Gm7 – F#m7 a gitárral együtt csúszik lefelé
        [(1, 'F#m7', *FISZM)],
        [(1, 'B9sus4', *B9)]]
ZARO = TEMA[:6] + [[(1, 'F#m7', *FISZM), (3, 'B9sus4', *B9)], [E69]]
KOZEP = [[(1, 'C#m9', 37, (49, 52, 56, 59), (49, 52, 56, 59, 63))],
         [(1, 'Amaj7#11', 45, (52, 56, 61, 63), (49, 52, 56, 61, 63))],
         [(1, 'C#m7', 37, (49, 52, 56, 61), (49, 52, 56))],
         [(1, 'Amaj7', 45, (49, 52, 56, 61), (49, 52, 57))],
         [(1, 'F#m7', 42, (49, 52, 57, 61), (49, 52, 57))],
         [(1, 'G#m7', 44, (51, 54, 59), (51, 54, 59, 63, 66))],
         [(1, 'Cmaj9', 36, (52, 55, 59, 62), (52, 55, 59, 62, 67))],
         [(1, 'D6/9', 38, (54, 57, 59, 64), (54, 57, 59, 64, 69))]]
AKKORD = dict(enumerate(TEMA + ZARO + KOZEP + ZARO[:2] + [[E69]] + ZARO[3:], 1))


def ring(fel, le):
    """Egy pengetés, közben fel és vissza: így ringat a téma."""
    return [(2.28, 2.5, fel), (2.84, 3.04, le)]


# A gitár: (ütem, ütés, hang, erő, hogyan). A hogyan részei, ütésben, ahol más nincs írva:
# be = mélyebbről csúszik bele (hang, mp); cs = csúszások (mettől, meddig, hová); vib = hullámzás (mettől, cent, Hz);
# hajl = ennyivel lejjebbről simul a helyére (cent, mp); hull = egy lassú hullám (mettől, meddig, cent); vege = eddig szól
DALLAM = [
    # A1: a téma
    (1, 1, 71, .95, dict(vib=(1.9, 28, 4.3))), (1, 4, 70, .76, {}), (1, 4.5, 68, .7, {}),
    (2, 1, 66, .88, dict(cs=ring(68, 66), vege=3.75)), (2, 4, 64, .68, {}), (2, 4.5, 66, .72, dict(cs=[(4.74, 5, 68)])),
    (3, 1, 68, .92, dict(vib=(1.9, 32, 4.4))), (3, 4, 66, .74, {}), (3, 4.5, 64, .68, {}),
    (4, 1, 63, .95, dict(hajl=(-42, .65), cs=[(2.3, 4.95, 73)])),
    (5, 1, 73, .88, dict(cs=ring(75, 73), vib=(3.2, 32, 4.5))), (5, 4, 71, .76, {}), (5, 4.5, 69, .72, {}),
    (6, 1, 71, .92, dict(vib=(1.8, 22, 4.2), cs=[(3.1, 4, 70)])), (6, 4, 70, .7, dict(cs=[(4.4, 5, 69)])),
    (7, 1, 69, .84, dict(vib=(1.9, 28, 4.3))), (7, 3, 68, .8, {}), (7, 4, 64, .74, {}),
    (8, 1, 66, .9, dict(hull=(1.8, 3.2, 46), vege=3.4)), (8, 4, 64, .68, {}), (8, 4.5, 66, .74, dict(cs=[(4.72, 5, 71)])),
    # A2: a nyolcadok előbbre csúsznak, és átkötve érnek a következő ütembe
    (9, 1, 71, .94, dict(vib=(1.9, 28, 4.3))), (9, 3.5, 70, .76, {}), (9, 4, 68, .74, {}),
    (9, 4.5, 66, .86, dict(cs=[(6.28, 6.5, 68), (6.84, 7.04, 66)], vege=7.6)), (10, 4, 64, .68, {}), (10, 4.5, 66, .74, {}),
    (11, 1, 68, .92, dict(be=(66, .16), vib=(1.9, 32, 4.5))), (11, 3.5, 66, .76, {}), (11, 4, 64, .72, {}),
    (11, 4.5, 63, .88, dict(hajl=(-42, .6), vib=(6.2, 24, 4.2), vege=7.3)), (12, 4, 64, .72, {}), (12, 4.5, 68, .78, dict(cs=[(4.72, 5, 73)])),
    (13, 1, 73, .94, dict(cs=ring(75, 73), vib=(3.2, 34, 4.5))), (13, 4, 71, .78, {}), (13, 4.5, 69, .74, {}),
    (14, 1, 71, .92, dict(vib=(1.8, 22, 4.3), cs=[(3.1, 4, 70)])), (14, 4, 70, .7, dict(cs=[(4.4, 5, 69)])),
    (15, 1, 69, .86, dict(vib=(1.9, 26, 4.3))), (15, 3, 68, .82, {}), (15, 4, 66, .78, {}),
    (16, 1, 68, .9, dict(be=(66, .2), vib=(1.9, 36, 4.2), vege=3.1)),
    # B: kérdés, merülés, aztán a hal dallama lassan, puhán; utána lépésenként felfelé, a fény felé
    (17, 3, 64, .8, {}), (17, 3.5, 66, .8, {}), (17, 4, 68, .86, dict(cs=[(4.74, 5, 71)])),
    (18, 1, 71, .95, dict(hull=(1.5, 2.8, 36))), (18, 3, 71, .9, dict(cs=[(3.12, 4.95, 63)])),
    (19, 1, 63, .88, {}), (19, 1.5, 61, .8, {}), (19, 2, 59, .92, dict(vib=(2.9, 32, 4.), vege=4.5)),
    (20, 1, 68, .84, dict(cs=[(1.36, 1.5, 69)])), (20, 2, 66, .8, dict(cs=[(2.36, 2.5, 68)])),
    (20, 3, 64, .8, dict(cs=[(3.36, 3.5, 66)])), (20, 4, 63, .8, dict(cs=[(4.36, 4.5, 64)])),
    (21, 1, 61, .82, dict(cs=[(1.36, 1.5, 63)])), (21, 2, 59, .82, dict(cs=[(2.36, 2.5, 61)], vib=(2.9, 24, 4.1), vege=3.7)),
    (21, 4, 59, .68, {}), (21, 4.5, 61, .74, {}),
    (22, 1, 63, .92, dict(be=(61, .18), vib=(1.9, 30, 4.3))), (22, 4, 61, .72, {}), (22, 4.5, 63, .76, {}),
    (23, 1, 64, .94, dict(vib=(1.9, 32, 4.3))), (23, 4, 62, .76, {}), (23, 4.5, 64, .8, {}),
    (24, 1, 66, .98, dict(cs=[(1.8, 3, 68)])), (24, 3, 68, .9, dict(cs=[(3.06, 4.95, 71)])),
    # A3: a téma két húron
    (25, 1, 71, .95, dict(vib=(1.9, 28, 4.3))), (25, 4, 70, .76, {}), (25, 4.5, 68, .72, {}),
    (26, 1, 66, .9, dict(cs=ring(68, 66), vege=3.7)), (26, 4, 64, .7, {}), (26, 4.5, 66, .74, {}),
    (27, 1, 68, .94, dict(be=(66, .16), vib=(1.9, 32, 4.4))), (27, 4, 66, .74, {}), (27, 4.5, 64, .7, {}),
    (28, 1, 63, .95, dict(hajl=(-42, .65), cs=[(2.3, 4.95, 73)])),
    (29, 1, 73, .92, dict(cs=ring(75, 73), vib=(3.2, 34, 4.5))), (29, 4, 71, .78, {}), (29, 4.5, 69, .74, {}),
    (30, 1, 71, .92, dict(vib=(1.8, 22, 4.3), cs=[(3.1, 4, 70)])), (30, 4, 70, .7, dict(cs=[(4.4, 5, 69)])),
    (31, 1, 69, .86, dict(vib=(1.9, 26, 4.2))), (31, 3, 68, .8, {}), (31, 4, 66, .76, {}),
    (32, 1, 64, .9, dict(hull=(1.5, 2.7, 40), vege=2.8)), (32, 4, 64, .64, {}), (32, 4.5, 66, .72, dict(cs=[(4.72, 5, 71)])),
]
# a második húr az A3-ban: ugyanaz a mozdulat egy terccel vagy kvarttal lejjebb
ALSO = [
    (25, 1, 68, .6, dict(vib=(1.9, 28, 4.3))), (25, 4, 66, .5, {}), (25, 4.5, 64, .46, {}),
    (26, 1, 61, .58, dict(cs=ring(63, 61), vege=3.7)), (26, 4, 61, .46, {}), (26, 4.5, 63, .48, {}),
    (27, 1, 64, .6, dict(be=(63, .16), vib=(1.9, 32, 4.4))), (27, 4, 63, .48, {}), (27, 4.5, 61, .46, {}),
    (28, 1, 59, .58, dict(hajl=(-42, .65), vege=2.25)),
    (30, 1, 68, .56, dict(vib=(1.8, 22, 4.3), cs=[(3.1, 4, 67)])), (30, 4, 67, .44, dict(cs=[(4.4, 5, 66)])), (31, 1, 66, .52, dict(vege=2.9)),
]
# a próba: négy külön hang, hosszú csúszás fel, hosszú csúszás le, hullámzó hang, aztán a téma eleje
PROBA = [(1, 1, 59, .85, {}), (1, 2, 64, .85, {}), (1, 3, 68, .85, {}), (1, 4, 71, .85, dict(vege=4.9)),
         (2, 1, 59, .95, dict(cs=[(1.6, 4.6, 71)], vege=5.1)), (3, 1.5, 73, .95, dict(cs=[(2.2, 4.8, 61)], vege=5.1)),
         (4, 1.5, 68, .95, dict(vib=(1.9, 44, 4.1), vege=3.8)), (4, 4, 64, .66, {}), (4, 4.5, 66, .72, dict(cs=[(4.72, 5, 71)])),
         *[(u + 4, *k) for u, *k in DALLAM if u <= 4], (9, 1, 73, .8, dict(vege=2))]


# ---------------------------------------------------------------- a húr
MENZURA, SURU = 648., 3.1                         # mm: a húr hossza és nagyjából a bundok távolsága
hely = lambda felhang: MENZURA * (1 - 2. ** (-np.asarray(felhang, float) / 12))       # félhang a nyitott húrtól -> mm
# minden félhang fel van osztva egyenlő, kb. 3 mm-es közökre: lent 12 apró bund jut egy félhangra, fent 4
BUNDOK = np.concatenate([np.linspace(hely(k), hely(k + 1), max(2, round((hely(k + 1) - hely(k)) / SURU)), endpoint=False) for k in range(24)])


@njit(fastmath=True)
def rezeg(D, g, a, be, elo):
    """A húr: egy késleltetővonal körbe-körbe. D: a kör hossza mintában, g: ennyi marad meg egy körben, a: a magas hangok fogyása,
    be: pengetés. A merevségtől a felhangok kicsit szétcsúsznak (két mindent áteresztő szűrő).
    A kör végéről indul, ezért az eleje már a végét folytatja."""
    n = len(D); M = (1 << 13) - 1; b = np.zeros(M + 1); ki = np.zeros(n, np.float32); lp = x1 = y1 = x2 = y2 = 0.; c = -.7
    for t in range(-elo, n):
        i = t % n; d = D[i]; k = int(d); f = d - k; j = t - k
        v = (-f * (f - 1) * (f - 2) / 6 * b[(j + 1) & M] + (f + 1) * (f - 1) * (f - 2) / 2 * b[j & M]
             - (f + 1) * f * (f - 2) / 2 * b[(j - 1) & M] + (f + 1) * f * (f - 1) / 6 * b[(j - 2) & M])
        lp = (1 - a[i]) * v + a[i] * lp; u = lp * g[i]
        w = c * u + x1 - c * y1; x1 = u; y1 = w; z = c * w + x2 - c * y2; x2 = w; y2 = z
        b[t & M] = z + be[i]
        if t >= 0: ki[i] = z + be[i]
    return ki


def csillapit(f, mely, magas):
    """Lecsengési időkből (mp: az alaphangé és a 3 kHz körüli hangoké) a húr két állandója, és hogy mennyi késést tesznek hozzá."""
    r = 10 ** (-3 / f * (1 / magas - 1 / mely)); K = np.maximum((1 / r ** 2 - 1) / (4 * np.sin(np.pi * 3000 / FS) ** 2), 1e-6)
    a = ((2 * K + 1) - np.sqrt(4 * K + 1)) / (2 * K); w = 2 * np.pi * f / FS
    return 10 ** (-3 / (f * mely)), a, np.arctan2(a * np.sin(w), 1 - a * np.cos(w)) / w + 4 * np.arctan(1.7 / .3 * np.tan(w / 2)) / w


def pengetes(D, ero, kemeny, hol, rng):
    """A pengető alatt háromszögben megfeszülő húr, elengedve: két szintű hullám, a pengető szélességével elsimítva, kevés kaparással."""
    n = int(round(D)); y = np.where(np.arange(n) / n < np.clip(hol, .04, .5), 1., 0.); y -= y.mean()
    k = max(3, int(FS * (.0002 + .001 * (1 - kemeny)))); w = np.hanning(k + 2)[1:-1]; y = np.convolve(np.tile(y, 3), w / w.sum(), 'same')[n:2 * n]
    z = sosfilt(butter(1, [500, 5000], 'band', fs=FS, output='sos'), rng.standard_normal(n)); return ero * (y + .04 * z / np.abs(z).max())


def sima(u):
    """Rövid mozdulat, ahogy a kéz indul és megáll."""
    u = np.clip(u, 0, 1); return u ** 3 * (10 - 15 * u + 6 * u * u)


def huzas(u, p=.16):
    """Hosszú csúszás: egyenletes kézzel, hogy a bundokat külön hallani."""
    u = np.clip(u, 0, 1); return np.where(u < p, u * u / (2 * p), np.where(u > 1 - p, 1 - p - (1 - u) ** 2 / (2 * p), u - p / 2)) / (1 - p)


def atlag(y, k):
    """Körbeérő mozgóátlag."""
    return np.convolve(np.concatenate([y[-k:], y, y[:k]]), np.ones(k) / k, 'same')[k:-k]


def gitarhur(kotta, nyitott, n, mag, mikor=ido, kemeny=.8, kopp=.026, koppan=.15, surlod=.02, fogy=2.1):
    """Egy húr végigjátszva. Az ujj a bundok között csúszik: a hang mindig egy apró bundhoz ugrik, és minden bundon picit újrakoppan."""
    m = n * OS; rng = np.random.default_rng(mag); sav = lambda: sosfilt(butter(2, [900, 4200], 'band', fs=FS, output='sos'), rng.standard_normal(m))
    E = sorted([(mikor(u, q) + .011 + rng.uniform(-.006, .007), u, h, e, k) for u, q, h, e, k in kotta], key=lambda s: s[0])
    # 1. a bal kéz: hol van az ujj a húron (x, mm), csúszik-e épp (csu), és mikor fogja le a húrt (tomp)
    x = np.zeros(m); csu = np.zeros(m, bool); tomp = np.zeros(m, np.float32); P = []
    for i, (t, u, h, e, k) in enumerate(E):
        kov = E[i + 1][0] if i + 1 < len(E) else E[0][0] + n / SR; j = np.arange(int(round(t * FS)), int(round(kov * FS))); s = j / FS
        T = lambda q: mikor(u, q); y = np.full(len(j), float(hely(h - nyitott))); c = np.zeros(len(j))
        if 'be' in k:
            p0 = float(hely(k['be'][0] - nyitott)); y = p0 + (y - p0) * sima((s - t) / k['be'][1]); csu[j[s < t + k['be'][1]] % m] = True
        for a, b, hova in k.get('cs', []):
            d = T(b) - T(a); y += (float(hely(hova - nyitott)) - y[-1]) * (huzas if d > .5 else sima)((s - T(a)) / d); csu[j[(s > T(a)) & (s < T(b))] % m] = True
        if 'vib' in k:                                            # innen centben
            a, mely, seb = k['vib']; d = s - T(a); c += mely * np.clip(d / .7, 0, 1) * np.sin(2 * np.pi * seb * np.maximum(d, 0))
            for a, b, _ in k.get('cs', []): c *= 1 - sima((s - T(a) + .12) / .12) * (1 - sima((s - T(b)) / .25))
        if 'hajl' in k: c += k['hajl'][0] * (1 - sima((s - t) / k['hajl'][1]))
        if 'hull' in k:
            a, b, mely = k['hull']; d = np.clip((s - T(a)) / (T(b) - T(a)), 0, 1); c += 1.2 * mely * np.sin(2 * np.pi * d) * np.sin(np.pi * d) ** .5
        y += c * (MENZURA - y) * math.log(2) / 1200; x[j % m] = y; P.append((int(round(t * FS)), e))
        if 'vege' in k: tomp[j[s > T(k['vege'])] % m] = 1 / .16
        tomp[np.arange(int((kov - .014) * FS), int(kov * FS)) % m] = 1 / .04          # a következő hang előtt a pengető hozzáér a húrhoz
    v = atlag(np.minimum(np.abs(np.diff(x, append=x[:1])) * FS, 900), int(.012 * FS)); ugr = np.zeros(m, bool)          # az ujj sebessége, mm/mp
    for i, _ in P: ugr[np.arange(i - 600, i + 60) % m] = True
    z = atlag(atlag(rng.standard_normal(m), 2600), 2600); x += z / z.std() * .5 * np.clip(v / 60, 0, 1) * ~ugr          # a kéz nem gép: csúszás közben kicsit remeg
    # 2. a bundok: csúszáskor lépcső, hullámzáskor a guruló ujj a bundok között is hajlít egy kicsit
    b = np.searchsorted((BUNDOK[1:] + BUNDOK[:-1]) / 2, x); valt = np.nonzero(np.diff(b, prepend=b[-1]))[0]; valt = valt[~ugr[valt]]
    q = BUNDOK[b]; q = atlag(q + np.where(csu, .15, .5) * (x - q), 70); del b, x
    for i, _ in P: q[np.arange(i - 70, i + 1) % m] = q[(i + 90) % m]
    # 3. a húr: hossz, lecsengés; rövidülő húrban sűrűsödik a rezgés
    f = float(hz(nyitott)) * MENZURA / (MENZURA - q); cs = np.clip(v / 70, 0, 1)
    g, a, kes = csillapit(f, 1 / (1 / (17. * (196 / f) ** .35) + tomp), 1 / (1 / (3.4 - fogy * cs) + tomp)); D = FS / f - kes
    r = D[(np.arange(m) - D.astype(np.int64)) % m] / D; g *= np.where(np.abs(r - 1) < .03, r, 1); be = np.zeros(m)
    for i, e in P: y = pengetes(FS / f[(i + 90) % m], e, kemeny + .25 * (e - .7), 118 / (MENZURA - q[(i + 90) % m]), rng); np.add.at(be, np.arange(i, i + len(y)) % m, y)
    # 4. bundváltáskor a húr újrakoppan: egy része a húrban zeng tovább, a többi rövid, száraz koppanás; közben halkan surlódik az ujjbegy
    w = np.diff(np.hanning(46)); w /= np.abs(w).max(); kz = np.zeros(m); i = np.arange(260); ero = np.where(csu, 1., .2)
    K = sosfilt(butter(2, [900, 4300], 'band', fs=FS, output='sos'), rng.standard_normal((12, 260)) * np.exp(-i / 75)) * np.minimum(1, i / 8); K /= np.abs(K).max(1)[:, None]
    for i in valt:
        e = np.clip(v[i] / 110, .5, 1.25) * rng.uniform(.5, 1.5) * ero[i]
        be[np.arange(i, i + 45) % m] += w * kopp * e; kz[np.arange(i, i + 260) % m] += K[rng.integers(12)] * koppan * e
    kz += sav() * surlod * cs * ero * ~ugr; elo = min(m, 12 * FS)
    # 5. a húr két síkban rezeg, egy hajszállal elhangolva: ettől él a hang; aztán két hangszedő, a hídról visszaérő hullámmal együtt
    y = .8 * rezeg(D, g, a, be, elo) + .32 * rezeg(D * 2 ** (-.28 / 1200), np.where(tomp > 0, g, g ** .62), a, be, elo); ki = kz.astype(np.float32)
    for tav, e in ((160., .72), (42., .5)):
        d = tav / MENZURA / float(hz(nyitott)) * FS; k = int(d); ki += (e * (y - (1 - d + k) * np.roll(y, k) - (d - k) * np.roll(y, k + 1))).astype(np.float32)
    return ki


@njit
def osszenyom(x, kusz, arany, fel, le, elo):
    """Kompresszor: a hosszú hangok sokáig kitartanak."""
    n = len(x); ki = np.empty_like(x); e = 0.
    for t in range(-elo, n):
        v = abs(x[t % n]); c = fel if v > e else le; e = c * e + (1 - c) * v
        if t >= 0: ki[t] = x[t] * ((e / kusz) ** (1 / arany - 1) if e > kusz else 1.)
    return ki


# ---------------------------------------------------------------- szűrők: mind körben számol, a hang vége az elejébe folyik
def korszuro(x, H): return irfft(rfft(x, axis=0) * (H if x.ndim == 1 or H.ndim > 1 else H[:, None]), len(x), axis=0)
def b_(rend, f, t, fs=SR): return butter(rend, f, t, fs=fs, output='sos')


def savok(n, *sos):
    w = np.linspace(0, np.pi, n // 2 + 1); H = np.ones(len(w), complex)
    for s in sos: H *= sosfreqz(s, w)[1]
    return H


def eq(f, dB, Q=.8):
    """Hangszínszabályzó: kiemel vagy levág egy sávot."""
    A = 10 ** (dB / 40); w = 2 * np.pi * f / SR; al = np.sin(w) / 2 / Q; c = -2 * np.cos(w)
    return np.array([[1 + al * A, c, 1 - al * A, 1 + al / A, c, 1 - al / A]]) / (1 + al / A)


def erosito(y):
    """Tekercs, kompresszor, enyhén telített csöves erősítő, aztán a hangfal sávja."""
    w = 2 * np.pi * 3500; b, a = bilinear([w * w], [1, w / 1.25, w * w], FS); y = korszuro(y.astype(float), savok(len(y), np.array([[*b, *a]])))
    y = osszenyom(y / np.percentile(np.abs(y), 99.9), .12, 4.2, math.exp(-1 / (.0022 * FS)), math.exp(-1 / (.22 * FS)), 4 * FS)
    y = np.tanh(1.5 * y + .15 * y * y); p = 64 * OS; y = resample_poly(np.concatenate([y[-p:], y, y[:p]]), 1, OS)[p // OS:-(p // OS)]
    return korszuro(y, savok(len(y), b_(2, 95, 'high'), eq(130, 1.5), eq(430, -2.5, .7), eq(2600, 4.5), b_(4, 4800, 'low')))


# ---------------------------------------------------------------- a kísérő hangszerek
def korbe(sav, y, t, g=1., pan=0.):
    """Beleteszi a hangot a körbe; ami túllóg a végén, az az elején folytatódik. pan: -1 bal, 1 jobb."""
    if y.ndim == 1: y = y[:, None] * np.array([math.cos((pan + 1) * math.pi / 4), math.sin((pan + 1) * math.pi / 4)]) * 2 ** .5
    i = int(round(t * SR)) % len(sav); y = y * g
    while len(y): k = min(len(y), len(sav) - i); sav[i:i + k] += y[:k]; y = y[k:]; i = 0


def burok(n, fel, le):
    u = np.ones(n); a, b = min(int(fel * SR), n // 2), min(int(le * SR), n // 2)
    u[:a] = np.sin(np.linspace(0, np.pi / 2, a)) ** 2; u[n - b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2; return u


def huzal(m, hossz, mely, magas, kemeny, hol, mag):
    """Egyszerű pengetett húr (hárfa, ukulele): állandó hangmagasság."""
    n = int(hossz * FS); f = np.full(n, float(hz(m))); g, a, k = csillapit(f, mely, magas); be = np.zeros(n)
    y = pengetes(FS / f[0], 1., kemeny, hol, np.random.default_rng(mag)); be[:len(y)] = y
    y = resample_poly(rezeg(FS / f - k, g, a, be, 0).astype(float), 1, OS); return y * burok(len(y), 0, .05)


def parna(sav):
    """Puha, üveges párna szinuszokból, lassan csillogó felhangokkal. Minden akkord megduzzad, aztán lassan kifújja magát."""
    rng = np.random.default_rng(21); H = [(ido(u, a[0]), a[3]) for u in AKKORD for a in AKKORD[u]]
    for i, (t, h) in enumerate(H):
        d, kov = [(H[(i + j + 1) % len(H)][0] - H[(i + j) % len(H)][0]) % (N / SR) for j in (0, 1)]; fel = min(.9, .4 * d)
        le = .35 if min(d, kov) < 1 else 2.; n = int((d + le) * SR); s = np.arange(n) / SR          # a félhanggal arrébb csúszó akkordok nem érhetnek egymásba
        u = burok(n, fel, le) * (1 - .36 * np.clip((s - fel) / d, 0, 1))
        for m in h:
            for el, pan in ((-4.5, -.75), (0, 0), (4.5, .75)):
                f = float(hz(m + el / 100)); y = np.zeros(n)
                for k in range(1, 8):
                    if k * f > 2600: break
                    csill = 1 + .4 * np.sin(2 * np.pi * rng.uniform(.07, .24) * s + rng.uniform(0, 6.3))
                    y += k ** -1.35 * (1 + .9 * np.exp(-((k * f - 720) / 300) ** 2)) * csill * np.sin(2 * np.pi * k * f * s + rng.uniform(0, 6.3))
                korbe(sav, y * u, t, .5 if pan else .7, pan)


def buborek(f, hossz, emel=.5):
    """Vízben pattanó buborék: lecsengő, közben emelkedő hang."""
    n = int(hossz * SR); u = np.arange(n) / n
    return np.sin(2 * np.pi * np.cumsum(f * (1 + emel * u ** 1.5)) / SR) * np.exp(-4.2 * u) * np.minimum(1, u * n / (.002 * SR)) * (1 - u) ** .5


def uveg(f, hossz=3.2):
    s = np.arange(int(hossz * SR)) / SR; y = np.sin(2 * np.pi * f * s + 1.1 * np.exp(-7 * s) * np.sin(2 * np.pi * 3.01 * f * s))
    return (y + .22 * np.sin(2 * np.pi * 2.76 * f * s) * np.exp(-3 * s)) * np.exp(-1.7 * s) * burok(len(s), .006, .4)


def minta(nev, hova=None, mono=True, emel=0.):
    """Felvett hang betöltése. A hova hangra a valódi hangmagasságát megmérve hangolja, az emel félhanggal tolja."""
    y, _ = sf.read(os.path.join(MINTAK, nev + '.flac')); y = y.mean(1) if mono and y.ndim > 1 else y
    if hova is not None:
        s = y[int(.04 * SR):int(1.1 * SR)]; k = 1 << 19; S = np.abs(rfft(s * np.hanning(len(s)), k)); c = float(nev.split('_')[1]) + np.arange(-60, 61) / 100
        emel = hova - c[int(np.argmax([sum(np.log(S[int(round(float(hz(q)) * h / SR * k))] + 1e-9) for h in (1, 2, 3)) for q in c]))]
    return resample(y, int(len(y) * 2 ** (-emel / 12))) if emel else y


def kiseret():
    """A kíséret kottája; minden hangszer a maga sávjára kerül."""
    S = {k: np.zeros((N, 2), np.float32) for k in KEVER}; rng = np.random.default_rng(5); tar = {}; kis = lambda a, b: rng.uniform(a, b)
    def egyszer(kulcs, csinal):                                                         # egy hangot csak egyszer számol ki
        if kulcs not in tar: tar[kulcs] = csinal()
        return tar[kulcs]
    def pont(u, q): return [a for a in AKKORD[u] if a[0] <= q][-1]                      # melyik akkord szól épp
    def harfa(u, q, m, g, pan=0., meddig=9.):                                           # meddig: itt lefogja, hogy ne szóljon bele a következő akkordba
        y = egyszer(('h', m), lambda: huzal(m, 3.4, 3.6 * (220 / float(hz(m))) ** .4, .42, .12, .38, m)); n = min(len(y), int((ido(u, meddig) - ido(u, q) + .22) * SR))
        korbe(S['harfa'], y[:n] * burok(n, 0, .2), ido(u, q) + kis(-.004, .008), g, -.32 + pan)
    def ukulele(u, q, m, g, pan): korbe(S['ukulele'], egyszer(('k', m), lambda: huzal(m, .5, .34, .12, .35, .24, m + 200) * burok(SR // 2, .001, .3)), ido(u, q) + kis(-.003, .005), g, pan)
    def marimba(u, q, m, g): k = min((41, 48, 55, 59, 65, 72, 79, 83), key=lambda s: abs(s - m)); korbe(S['marimba'], egyszer(('m', m), lambda: minta(f'marimba_{k}', m)), ido(u, q) + kis(-.004, .007), g * kis(.9, 1.1), .34)
    def bogo(u, q, m, hossz, g):
        r = 1 + (u + int(q)) % 2; y = egyszer(('b', m, r), lambda: minta(f'bogo_{"38.10" if m <= 40 else "42.00"}_{r}', m)); n = min(len(y), int(hossz * 60 / BPM * SR))
        korbe(S['bogo'], y[:n] * burok(n, .002, .09), ido(u, q) + .006, g)
    def dob(u, q, g, mely=True):                                                        # áthangolva: a két fő hangja H és Fisz körül van
        r = 1 + (u + int(2 * q)) % 2; korbe(S['dob'], egyszer(('d', mely, r), lambda: minta(f'fadob_{r}', emel=2.57) if mely else minta(f'doboz_{r}', emel=.95)), ido(u, q) + kis(-.004, .006), g, .12 if mely else -.25)
    def bub(u, q, m, g, hossz=.11, pan=None, emel=.45): korbe(S['buborek'], buborek(float(hz(m)), hossz, emel), ido(u, q) + kis(0, .01), g, kis(-.7, .7) if pan is None else pan)
    def kvint(m): return m + 7 if m < 42 else m - 5

    parna(S['parna'])
    for u in range(1, UTEMEK + 1):
        resz, v, A = (u - 1) // 8, (u - 1) % 8 + 1, AKKORD[u]; ringat = resz in (1, 3); hal = u in (19, 20, 21)          # resz: 0 = A1, 1 = A2, 2 = B, 3 = A3
        # nagybőgő: A1-ben két hosszú hang, A2-ben és A3-ban járkál, B-ben mélyen kitart; a hal dallama alatt a harci zene basszusának lassú árnyéka
        for i, (q, _, r, _, _) in enumerate(A):
            kov = A[i + 1][0] if i + 1 < len(A) else 5; kr = pont(u % UTEMEK + 1, 1)[2]
            if kov - q < 1.5: bogo(u, q, r, kov - q, .8)
            elif hal: bogo(u, 1, r, .7, .95); bogo(u, 1.75, r, .7, .7); bogo(u, 2.5, kvint(r), 1.2, .8); bogo(u, 4, r, .9, .5)
            elif resz == 2: bogo(u, 1, r, 3.3, 1.); bogo(u, 4, kvint(r), .9, .55)
            elif resz == 0:
                bogo(u, q, r, min(2.3, kov - q), 1.)
                if kov - q > 2.5: bogo(u, 3.5, kvint(r), min(1.2, kov - 3.5), .62)
            else:
                bogo(u, q, r, min(1.4, kov - q), 1.); bogo(u, q + 1.5, r, .5, .5)
                if kov - q > 2.5: bogo(u, 3, kvint(r), 1., .62)
                if kov == 5 and q == 1: bogo(u, 4.5, kr + (1 if kr + 1 in (37, 40, 42, 44, 45, 47) else 2 if kr < r else -2 if kr - 2 in (35, 37, 40, 42, 44) else -1), .5, .5)
        # hárfa: fel-le járó hullám; az A2-től csak a leütéseken, közé jön az ukulele
        for i, k in enumerate((0, 1, 2, 3, 4, 3, 2, 1)):
            q = 1 + i / 2
            if resz == 2 or resz == 0 and v % 2 == 0 and i > 4 or ringat and i % 2: continue
            harfa(u, q, pont(u, q)[4][k], (.95, .78, .7, .56, .33, .44, .52, .5)[i] * kis(.9, 1.08), .5 * math.sin(2 * math.pi * ido(u, q) / 16), min([b[0] for b in A if b[0] > q], default=5))
        for q, g in ((1.5, .8), (2.5, 1.), (3.5, .8), (4.5, .95)):
            if not ringat or u == 32 and q > 2: continue
            h = pont(u, q)[3]
            for j, m in enumerate((h[1], h[2], h[3], h[0] + 12)): ukulele(u, q + .016 * j, m, g * (1 - .1 * j), .5 if u % 2 else .3)
        if hal:                                                                         # a hal dallama alatt a harci zene kíséretének ritmusa, nagyjából fele olyan gyorsan
            for q, g in ((2, 1.), (2.75, .45), (4, 1.), (4.5, .55), (4.75, .4)):
                for j, m in enumerate({19: (56, 61, 64, 68), 20: (57, 61, 64, 68), 21: (57, 61, 64, 66)}[u][::-1 if q == 4.5 else 1]): ukulele(u, q + .016 * j, m, .8 * g * (1 - .1 * j), .4)
        # marimba: a B részben hármasával csoportosított nyolcadok, a hal dallama alatt visszahúzódik; máshol egy-egy válasz
        if resz == 2:
            for i, k, g in ((0, 0, .85), (3, 2, .85), (6, 1, .85)) if hal else ((0, 0, .95), (1, 2, .6), (3, 3, .8), (4, 1, .7), (6, 4, .8), (7, 2, .55)):
                marimba(u, 1 + i / 2, pont(u, 1)[4][k], g * (1 if u < 22 else .72))
        elif u in (10, 12, 26): marimba(u, 3.5, pont(u, 3)[4][2] + 12, .5); marimba(u, 4.5, pont(u, 3)[4][3] + 12, .42)
        # fadob és hangolt buborékok; a ringatós részekben a súlytalan nyolcadokon pezsgés
        if resz == 2: bub(u, 1, pont(u, 1)[2] + 24, .8, .15, 0.); dob(u, 1, .5)
        elif u != 32:
            bub(u, 3, pont(u, 3)[2] + 24, .52 if ringat else .48, .13, .1)
            if ringat: dob(u, 3, 1.); dob(u, 4.5, .34, False); v % 2 or dob(u, 2.5, .3, False)
            elif v % 2 == 0: dob(u, 3, .55)
            for q in (1.5, 2.5, 3.5, 4.5) if ringat else ():
                e = q in (2.5, 4.5); bub(u, q, 83 + rng.integers(0, 5), .18 if e else .13, .045, None, .25)
                for _ in range(14): d = kis(0, 1) ** 1.6 * .16; korbe(S['pezsges'], buborek(kis(3200, 8200), kis(.006, .016), .12), ido(u, q) - .02 + d, (1 - d / .2) * kis(.4, 1) * (1. if e else .7), kis(-.9, .9))
        if u % 4 == 2 or resz == 2 and not hal:                                         # pár felszálló buborék az akkordhoz illő öt hangon
            t = kis(1, 3.4); o = (64, 66, 69, 71, 74, 76, 78, 81) if u in (23, 24) else (64, 66, 68, 71, 73, 76, 78, 80); a = rng.integers(0, 3)
            for i in range(int(rng.integers(3, 6))): bub(u, t, o[a + i], .34 * kis(.6, 1), .09); t += kis(.14, .3)
    # üveghang: fénysugarak a mélyben, és egy-egy válasz a frázisok végén
    for u, q, m, g in UVEG: korbe(S['uveg'], egyszer(('u', m), lambda: uveg(float(hz(m)))), ido(u, q), g, .6 if (u + int(q)) % 2 else -.55)
    # átvezetések: minden új részt jelez valami (dobfutam, lefelé futó hárfa, felszálló buborékok és cintányér, felfelé futó hárfa)
    for u, q, g in ((8, 3.5, .3), (8, 4, .42), (8, 4.5, .55), (24, 4, .4), (24, 4.5, .5), (24, 4.75, .62)): dob(u, q, g, False)
    for i, m in enumerate((83, 80, 78, 76, 73, 71, 68, 66, 64, 61, 59, 56, 54, 52)): harfa(16, 2.9 + i * .15, m, .62 - .012 * i, .5 - .07 * i)
    for i, m in enumerate((52, 54, 57, 59, 62, 64, 66, 69, 71, 74, 76, 78, 81)): bub(24, 2.2 + 2.7 * (1 - (1 - i / 13) ** 1.5), m, .22 + .028 * i, .1, -.6 + .1 * i)
    for i, m in enumerate((52, 56, 59, 61, 66, 68, 71)): harfa(32, 2.5 + i * .25, m, .5 - .03 * i, -.1 * i)
    c, e, a, z = minta('cintanyer_hullam', None, False), int(7.18 * SR), int(3.4 * SR), int(4. * SR)          # 7,18 mp-nél a legerősebb
    korbe(S['cintanyer'], c[e - a:e + z] * (burok(a + z, 2.6, 3.4) ** 1.2)[:, None], ido(25, 1) - a / SR)
    return S


UVEG = ((4, 2.5, 83, .5), (8, 3, 81, .5), (12, 3, 83, .5), (16, 2, 85, .55), (17, 2, 87, .7), (18, 3, 85, .7), (18, 4, 83, .5), (19, 3, 80, .55), (21, 3.5, 80, .5),
        (22, 2, 83, .6), (22, 3, 78, .5), (23, 2, 86, .7), (23, 3, 83, .55), (24, 1.5, 88, .45), (24, 2.5, 85, .4), (28, 2, 83, .5), (32, 2, 80, .5), (32, 3, 87, .45))
# hangszerek: hangosság (LUFS, egymáshoz képest), zengés, hangszín
KEVER = dict(
    parna=(-36.3, .35, [b_(2, 170, 'high')]), harfa=(-34.5, .5, [b_(2, 150, 'high'), eq(700, 1.5)]), ukulele=(-35, .4, [b_(2, 260, 'high'), b_(2, 2600, 'low')]),
    marimba=(-35, .5, [b_(2, 110, 'high'), b_(1, 2600, 'low')]), bogo=(-27.5, .05, [b_(2, 38, 'high'), eq(220, 2.5, .7), b_(2, 1100, 'low')]),
    dob=(-36, .35, [b_(2, 70, 'high'), b_(2, 1500, 'low')]), buborek=(-39, .55, [b_(1, 3000, 'low')]), pezsges=(-47, .3, [b_(2, 2500, 'high')]),
    uveg=(-40.5, .9, [b_(1, 4200, 'low')]), cintanyer=(-44, .4, [b_(2, 300, 'high'), b_(1, 3200, 'low')]))


# ---------------------------------------------------------------- tér, keverés
def terem(n, mag=9, hossz=4.6):
    """Nagy, puha víz alatti tér: a mély hangok közepesen, a középsők sokáig, a magasak röviden zengenek."""
    rng = np.random.default_rng(mag); k = int(hossz * SR); s = np.arange(k) / SR; ir = np.zeros((n, 2)); elo = int(.032 * SR)
    for c in (0, 1):
        z = rng.standard_normal(k)
        for lo, hi, t60, g in ((150, 300, 2.3, .55), (300, 700, 3.3, 1.), (700, 1500, 3.1, .9), (1500, 3200, 2.2, .55), (3200, 7000, 1.2, .22)):
            ir[elo:elo + k, c] += g * sosfilt(b_(2, [lo, hi], 'band'), z) * 10 ** (-3 * s / t60) * np.minimum(1, s / .05 + .25)
        for i in range(11): ir[elo // 2 + int(rng.uniform(.004, .075) * SR), c] += rng.choice((-1, 1)) * 2.2 * .86 ** i          # korai visszaverődések
    return rfft(ir / np.sqrt((ir ** 2).sum(0)), axis=0) * savok(n, b_(2, 210, 'high'), b_(1, 5200, 'low'))[:, None]


def lebeg(x, kor, mely, alap, fazis=0.):
    """Lassan hullámzó késleltetés (kórus): a hang puhán lötyög, mint a víz alatt. Egész számú hullám fér a körbe."""
    n = len(x); i = np.arange(n); d = (alap + mely * np.sin(2 * np.pi * (kor * i / n + fazis))) * SR; k = d.astype(int); f = (d - k).astype(np.float32)
    return x[(i - k) % n] * (1 - f) + x[(i - k - 1) % n] * f


def gitarter(y, H, kor=1., mely=0.):
    """A gitár a térben: középen szárazon, két oldalt lebegve, tompuló visszhanggal és zengéssel (mely: a B részben több).
    Az alaphang nem lebeg, attól marad erős a dallam."""
    n = len(y); felso = korszuro(y, savok(n, b_(2, 620, 'high'))); w = np.stack([lebeg(felso, round(33 * kor), .0019, .013), lebeg(felso, round(45 * kor), .0015, .017, .3)], 1)
    f = np.linspace(0, SR / 2, n // 2 + 1); tompa = savok(n, b_(1, 1700, 'low'), b_(1, 250, 'high')); kes = lambda ut: np.exp(-2j * np.pi * f * ut * 60 / BPM); M = rfft(y * (1 + .5 * mely)) * tompa
    vissz = irfft(np.stack([M * (.18 * kes(1) + .07 * tompa * kes(3)), M * (.13 * kes(1.5) + .06 * tompa * kes(3.5))], 1), n, axis=0)
    return .95 * y[:, None] + .5 * w + vissz + .3 * korszuro((.55 * y[:, None] + .45 * w) * np.reshape(1 + mely, (-1, 1)), H)


def lufs(x):
    """Hangosság az ITU-R BS.1770 szerint, körbe lejátszva mérve."""
    def k_(f0, Q, G=None):
        K = math.tan(math.pi * f0 / SR); a0 = 1 + K / Q + K * K; a = [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]
        if G is None: return np.array([[1, -2, 1, *a]])
        V = 10 ** (G / 20); B = V ** .4996667741545416; return np.array([[(V + B * K / Q + K * K) / a0, 2 * (K * K - V) / a0, (V - B * K / Q + K * K) / a0, *a]])
    y = korszuro(np.asarray(x, float), savok(len(x), k_(1681.974450955533, .7071752369554196, 3.999843853973347), k_(38.13547087602444, .5003270373238773))); h = int(.1 * SR)
    e = np.concatenate([y, y[:3 * h]]) ** 2; e = np.add.reduceat(e.sum(1), np.arange(0, len(e) - h, h))[:len(y) // h + 3]; b = (e[:-3] + e[1:-2] + e[2:-1] + e[3:]) / 4 / h
    L = lambda b: -.691 + 10 * np.log10(b + 1e-12); b = b[L(b) > -70]; return float(L(b[L(b) > L(b.mean()) - 10].mean()))


def csucs(x):
    """Valódi csúcs dB-ben, négyszeres mintavétellel."""
    return 20 * math.log10(max(np.abs(resample_poly(np.concatenate([x[-200:, c], x[:, c], x[:200, c]]), 4, 1)).max() for c in (0, 1)))


def iv(*p):
    """Ütemenként megadott, lassan változó érték az egész körre."""
    return np.interp(np.arange(N) / (4 * NEGYED), *zip(*p)).astype(np.float32)


def alapkeverek(S, H):
    """A kíséret: hangszerenként beállítva, közös térben, lassan nyíló-záródó szűrővel."""
    ki = {}; nyit = np.clip(iv((0, .5), (8, .6), (15, .62), (17, .36), (23, .42), (25, .68), (31, .6), (32, .5)) + .2 * np.sin(2 * np.pi * (8 * np.arange(N) / N - .2)), .05, 1)[:, None].astype(np.float32)
    for k, (szint, zeng, sz) in KEVER.items():
        x = korszuro(S.pop(k), savok(N, *sz))
        if k == 'bogo': x = x / np.abs(x).max(); x = .66 * x + .5 * korszuro(np.tanh(3.6 * x + .9 * x * x), savok(N, b_(2, [150, 1700], 'band')))          # felhangok, hogy a basszus telefonon is hallatsszon
        x = x * 10 ** ((szint - lufs(x)) / 20)
        if k not in ('bogo', 'dob', 'pezsges'): x = nyit * korszuro(x, savok(N, b_(2, 7000, 'low'))) + (1 - nyit) * korszuro(x, savok(N, b_(2, 1500, 'low')))
        ki[k] = (x + 1.15 * zeng * korszuro(x, H)).astype(np.float32)
    return ki


def gitar(kotta, n, also=(), kor=1., mely=0.):
    y = gitarhur(kotta, 55, n, 3)                 # a dallam a G húron, a második szólam a D húron
    if also: y = y + gitarhur(also, 50, n, 4)
    return gitarter(erosito(y), terem(n), kor, mely)


def zene(hangszerenkent=False):
    """A két sáv (kíséret, gitár) a végleges hangerőn; az összegük a kész zene."""
    g = gitar(DALLAM, N, ALSO, mely=iv((0, 0), (16.5, 0), (18, .8), (21, .8), (24, .1), (32, 0))); g *= 10 ** ((GITAR_SZINT - lufs(g)) / 20)
    S = alapkeverek(kiseret(), terem(N)); a = sum(S.values())
    e = 10 ** (iv((0, -.8), (7, -.7), (9, .1), (15, .2), (17, -1.1), (21, -.9), (24.5, .9), (30, .8), (32, -.8)) / 20)[:, None]          # a kör íve: halkabban indul, lent visszahúzódik, a végén telik ki
    e = (e * 10 ** ((HANGERO - lufs((a + g) * e)) / 20)).astype(np.float32); a, g = (a * e).astype(np.float32), (g * e).astype(np.float32)
    return (a, g, {k: v * e for k, v in S.items()}) if hangszerenkent else (a, g)


def proba():
    """Csak a gitár, hogy magában is meg lehessen hallgatni."""
    x = gitar(PROBA, 30 * SR, kor=30 / 96)[:int(24.6 * SR)]; x = x * burok(len(x), 0, .8)[:, None]; return x * 10 ** ((-18 - lufs(x)) / 20)


# ---------------------------------------------------------------- mentés
def tomorit(nev, x, *kodolo):
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', *kodolo, '-fflags', '+bitexact', '-flags:a', '+bitexact', nev], input=x.astype('<f4').tobytes(), check=True)


def kep(x, nev):
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    from scipy.signal import stft
    f, t, Z = stft(x.mean(1), SR, nperseg=8192, noverlap=8192 - 2048); D = 20 * np.log10(np.abs(Z) + 1e-7); fig, ax = plt.subplots(figsize=(18, 7))
    m = ax.pcolormesh(t, f, D, vmin=D.max() - 78, vmax=D.max() - 4, cmap='magma', shading='auto', rasterized=True); ax.set_yscale('log'); ax.set_ylim(40, 9000); ax.set_xlim(0, N / SR)
    ax.set_yticks([50, 100, 200, 500, 1000, 2000, 5000], ['50', '100', '200', '500', '1000', '2000', '5000']); ax.set_xticks(range(0, 97, 6), [f'{s // 60}:{s % 60:02d}' for s in range(0, 97, 6)])
    for u, cim in RESZEK:
        if u > 1: ax.axvline(ido(u, 1), color='w', lw=1.4, ls='--')
        ax.text(ido(u, 1) + .5, 7000, cim, color='w', fontsize=11, weight='bold', va='center')
    ax.set_title('A víz alatti zene egy köre'); ax.set_xlabel('idő (perc:mp)'); ax.set_ylabel('hangmagasság (Hz)'); fig.colorbar(m, label='erősség (dB)', pad=.01); plt.tight_layout(); plt.savefig(nev, dpi=90); plt.close()


if __name__ == '__main__':
    KI = sys.argv[1] if len(sys.argv) > 1 else '.'; os.makedirs(KI, exist_ok=True); p = lambda nev: os.path.join(KI, nev); a, g = zene(); x = a + g
    OGG, MP3 = ('-c:a', 'libvorbis', '-q:a', '5'), ('-c:a', 'libmp3lame', '-b:a', '192k')
    sf.write(p('viz_zene.wav'), x, SR, subtype='PCM_24'); tomorit(p('viz_zene.ogg'), x, *OGG); tomorit(p('viz_alap.ogg'), a, *OGG); tomorit(p('viz_gitar.ogg'), g, *OGG)
    y = np.concatenate([x, x]); r = 7 * SR; y[-r:] *= np.cos(np.linspace(0, np.pi / 2, r))[:, None] ** 2; tomorit(p('viz_zene.mp3'), y, *MP3)          # kétszer végig, a végén elhalkul
    tomorit(p('gitar_proba.mp3'), proba(), *MP3); kep(x, p('spektrum.png'))
    print(f'{len(x)} minta = {len(x) / SR:.3f} mp, {BPM} BPM, {UTEMEK} ütem; {lufs(x):.2f} LUFS, valódi csúcs {csucs(x):.2f} dB; kíséret {lufs(a):.1f}, gitár {lufs(g):.1f} LUFS')
