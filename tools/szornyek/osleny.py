#!/usr/bin/env python3
"""A falu alatti barlang falában fekvő ősi ragadozó hüllő: hiányos, törött, félig eltemetett csontváz domborműve.
A csontok sima átmenettel nőnek ki a kőzetből; a játék a barlang falára simítja (CaveRoom._fossil).
Használat: python3 osleny.py KI.bin   Méret: játékbeli képpont, +x jobbra, +y föl, +z a néző felé, z = 0 a szikla felszíne."""
import sys, json, struct
import numpy as np
from scipy import ndimage as nd
from skimage import measure
import fast_simplification as fs

rng = np.random.default_rng(41)
STEP = 1.6
LOW = np.array([-560., -330., -7.]); HIGH = np.array([560., 250., 40.])
N = np.ceil((HIGH - LOW) / STEP).astype(int)
bones = np.full(N, 30.0, np.float32)      # csak a csontok
V = lambda *a: np.array(a, float)
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

def grid(lo, hi):
    a = np.clip(np.floor((lo - LOW) / STEP).astype(int), 0, N - 1); b = np.clip(np.ceil((hi - LOW) / STEP).astype(int) + 1, 1, N)
    ax = [LOW[i] + STEP * np.arange(a[i], b[i]) for i in range(3)]
    return tuple(slice(a[i], b[i]) for i in range(3)), np.stack(np.meshgrid(*ax, indexing="ij"), -1).astype(np.float32)

def put(d, lo, hi, k=2.0, cut=False):
    s, p = grid(np.asarray(lo) - 2 * k - 3, np.asarray(hi) + 2 * k + 3)
    if 0 in p.shape: return
    v = d(p).astype(np.float32); f = bones[s]
    if cut: v = -v; h = np.maximum(k - np.abs(f - v), 0) / k; bones[s] = np.maximum(f, v) + h ** 3 * k / 6
    else: h = np.maximum(k - np.abs(f - v), 0) / k; bones[s] = np.minimum(f, v) - h ** 3 * k / 6

def rod(a, b, ra, rb, k=2.0, cut=False, waist=0.0):
    a, b = np.asarray(a, float), np.asarray(b, float); w = b - a; L = max(w @ w, 1e-6); m = max(ra, rb) + 1
    def d(p):
        t = np.clip(((p - a) @ w) / L, 0, 1)
        return np.linalg.norm(p - a - t[..., None] * w, axis=-1) - (ra + (rb - ra) * t) * (1 - waist * np.sin(np.pi * t))
    put(d, np.minimum(a, b) - m, np.maximum(a, b) + m, k, cut)

def ell(c, r, ang=0.0, k=2.0, cut=False):
    c, r = np.asarray(c, float), np.asarray(r, float); ca, sa = np.cos(ang), np.sin(ang); M = np.array([[ca, sa, 0], [-sa, ca, 0], [0, 0, 1]])
    def d(p):
        q = (p - c) @ M.T; k0 = np.linalg.norm(q / r, axis=-1); return k0 * (k0 - 1) / np.maximum(np.linalg.norm(q / (r * r), axis=-1), 1e-6)
    put(d, c - r.max(), c + r.max(), k, cut)

def slab(poly, z, thick, round_=2.0, k=2.0, cut=False):
    """Lapos csont: sokszög alaprajz, lekerekített élekkel."""
    P = np.array(poly, float); lo = np.r_[P.min(0) - 3, z - thick - 2]; hi = np.r_[P.max(0) + 3, z + thick + 2]
    def d(p):
        q = p[..., :2]; best = np.full(q.shape[:-1], 1e9); ins = np.zeros(q.shape[:-1], bool)
        for i in range(len(P)):
            a, b = P[i], P[(i + 1) % len(P)]; e = b - a; w = q - a; t = np.clip((w @ e) / (e @ e), 0, 1); best = np.minimum(best, np.linalg.norm(w - t[..., None] * e, axis=-1))
            c = (a[1] > q[..., 1]) != (b[1] > q[..., 1]); ins ^= c & (q[..., 0] < (b[0] - a[0]) * (q[..., 1] - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
        flat = np.where(ins, -best, best) + round_; dz = np.abs(p[..., 2] - z) - thick + round_
        return np.minimum(np.maximum(flat, dz), 0) + np.hypot(np.maximum(flat, 0), np.maximum(dz, 0)) - round_
    put(d, lo, hi, k, cut)

def curve(points, n=24):
    P = np.array(points, float); out = []
    for t in np.linspace(0, len(P) - 1, n):
        i = min(int(t), len(P) - 2); f = t - i; a, b, c, e = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        out.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - e) * f * f + (3 * b - a - 3 * c + e) * f ** 3))
    return np.array(out)

def long_bone(a, b, fat, head=1.0, broken=None):
    """Hosszú csont ízületi bütykökkel; broken = (hol, mekkora hézag): kettétört és elcsúszott."""
    a, b = V(*a), V(*b); w = unit(b - a); s = V(-w[1], w[0], 0)
    if broken:
        t, gap = broken; m = a + (b - a) * t; off = s * fat * .9
        rod(a, m - w * gap, fat, fat * .74, 2); rod(m + w * gap + off, b + off * .6, fat * .72, fat, 2)
        for i in range(5): ell(m + V(*rng.normal(0, 7, 2), 0) + V(0, 0, a[2] * .5), V(3.4, 2.2, 2.4) * rng.uniform(.6, 1.3), rng.uniform(0, 3), .5)
        b = b + off * .6
    else: rod(a, b, fat, fat, 2, waist=.3)
    for e, sg in ((a, -1), (b, 1)):
        for o in (-1, 1): ell(e + w * sg * fat * .3 + s * o * fat * .72 * head, V(1.0, .86, .95) * fat * head, 0, 3)

# ------------------------------------------------------------ gerinc: hátrahajló nyak, a farok egy része hiányzik
SPINE = curve([(372, 86), (352, 128), (300, 138), (246, 104), (196, 74), (120, 66), (40, 52), (-40, 30), (-120, 8), (-200, -26), (-290, -44), (-380, -26), (-470, 18)], 60)
def spot(i): return SPINE[i]
Z = lambda x: 8 + 4 * np.sin(x * .013 + 1)      # hol mennyire emelkedik ki a kőzetből
for i in range(1, 59):
    p = spot(i); way = unit(np.r_[spot(i + 1) - spot(i - 1), 0]); up = V(way[1], -way[0], 0); up = up if up[1] > 0 else -up
    x = p[0]; neck = i < 14; tail = i > 38
    if i in (9, 27, 46, 47, 48, 52, 55): continue                               # hiányzó csigolyák
    fat = (8.5 if neck else 11.5 if not tail else 11.5 - (i - 38) * .42); turn = 0.0; at = np.r_[p, Z(x)]
    if i in (10, 28, 45, 49, 53, 54, 56, 57): at = at + V(*rng.normal(0, 7, 2), rng.uniform(-4, 1)); a = rng.uniform(-.9, .9); way = V(way[0] * np.cos(a) - way[1] * np.sin(a), way[0] * np.sin(a) + way[1] * np.cos(a), 0); up = V(-way[1], way[0], 0); up = up if up[1] > 0 else -up
    half = 6.2 if neck else 6.6 if not tail else 6.0
    rod(at - way * half, at + way * half, fat * .82, fat * .82, 1.4, waist=.3)                 # csigolyatest: orsó alak
    for sg in (-1, 1): rod(at + way * sg * half * .92, at + way * sg * (half + .8), fat * .95, fat * .95, .8)
    high = (13 if neck else 27 - abs(i - 24) * .45 if not tail else max(4, 19 - (i - 38) * 1.0)); snap = rng.uniform(.35, .75) if rng.random() < .24 else 1
    lean = way * (6 if not neck else -3); q = at + up * (fat + high * snap) + lean * snap + V(0, 0, -2)
    ang = np.arctan2(way[1], way[0]); w = way * (4.6 if not neck else 3.4)
    poly = [at + up * fat * .5 - w, at + up * fat * .5 + w, q + w * (.9 if snap == 1 else .7), q - w * (.9 if snap == 1 else 1.0) - up * (0 if snap == 1 else 3)]
    slab([v[:2] for v in poly], at[2] - 1, 2.4, 1.2, 2.0)                                       # tövisnyúlvány
    for sg in (-1, 1): rod(at + up * fat * .55, at + up * fat * .7 + way * sg * half * 1.3 + V(0, 0, 3), 3.0, 2.0, 1.6)   # ízületi nyúlványok
    rod(at + V(0, 0, 3), at - up * 2 + V(0, 0, 11) + way * -2, 3.6, 2.2, 2)                      # harántnyúlvány
    if tail and i % 2 == 0 and i < 56 and rng.random() < .8: r = at - up * (fat + 13 - (i - 38) * .4) - way * 5; rod(at - up * fat * .8, r, 2.4, 1.7, 1.5)
    if neck and rng.random() < .7: rod(at - up * fat * .7, at - up * (fat + 4) + way * rng.uniform(9, 17), 2.2, 1.0, 1.5)
# ------------------------------------------------------------ bordák: van, amelyik letört, van, amelyik elmozdult
for n, i in enumerate(range(15, 33)):
    p = spot(i); long = 132 - abs(n - 7) * 7.5; z = Z(p[0])
    if n in (3, 11, 16): continue
    end = rng.uniform(.3, .62) if n in (1, 6, 9, 14) else 1.0; shift = rng.normal(0, 4) + (22 if n == 12 else 0)
    c = curve([(p[0], p[1] - 4, z + 4), (p[0] + 9 + shift * .3, p[1] - long * .3, z + 9), (p[0] + 4 + shift, p[1] - long * .7, z + 5), (p[0] - 20 + shift, p[1] - long, z - 6)], 15); m = max(3, int(15 * end))
    for k in range(m - 1): t = k / 14; rod(c[k], c[k + 1], 3.9 * (1 - .45 * t) + .5, 3.9 * (1 - .45 * (t + .07)) + .5, 1.2)
    rod(V(p[0] - 5, p[1] + 5, z + 3), c[1], 3.0, 3.2, 1.6)
    if end < 1 and rng.random() < .8:                                                         # a letört darab lejjebb hever
        q = c[m - 1] + V(rng.uniform(-24, 18), rng.uniform(-26, -10), -3); a = rng.uniform(-2.4, -.7); rod(q, q + V(np.cos(a), np.sin(a), 0) * rng.uniform(28, 48), 3.2, 2.2, 1)
for i in range(9):                                                                            # hasbordák
    x = 40 + i * 17 + rng.normal(0, 3)
    if i not in (2, 6): rod(V(x, -78 + rng.normal(0, 4), 3), V(x + 15, -90 + rng.normal(0, 4), 3), 2.0, 1.3, 1)
# ------------------------------------------------------------ lapocka, kar
slab([(232, 48), (222, 66), (150, 38), (118, 34), (116, 24), (156, 22), (206, 30), (224, 26), (240, 20), (252, 34)], 15, 3.4, 2, 3)
ell((238, 32, 15), (15, 13, 5), .5, 4); ell((243, 30, 21), (4.5, 4, 5), 0, 1.5, True)
long_bone((236, 26, 14), (214, -22, 13), 5.0); long_bone((214, -24, 12), (246, -48, 11), 3.4); rod((210, -29, 9), (241, -54, 8), 2.6, 2.4, 1)
for k, (a, l) in enumerate([(-.15, 15), (-.62, 18), (-1.15, 13)]):
    q = V(249, -51, 10); w = V(np.cos(a), np.sin(a), 0)
    for s in range(2 if k != 2 else 1): rod(q, q + w * l * .8, 2.2, 1.9, .8); ell(q + w * l * .8, (2.6, 2.6, 2.4), 0, .8); q = q + w * (l * .8 + 3.4); a -= .35; w = V(np.cos(a), np.sin(a), 0)
    c = curve([q, q + w * 8 + V(0, -1, 0), q + w * 13 + V(-1, -8, 0)], 6); [rod(c[j], c[j + 1], 2.7 - j * .45, 2.2 - j * .45, .8) for j in range(5)]
# ------------------------------------------------------------ medence
slab([(-78, 26), (-70, 58), (-36, 74), (14, 76), (44, 60), (46, 40), (18, 32), (4, 14), (-22, 12), (-36, 24), (-60, 16)], 14, 5, 3, 3)
ell((-10, 22, 20), (12, 11, 8), 0, 2, True)                                                     # combízvápa
for i in range(5): rod((-50 + i * 20, 60 + 3 * np.sin(i), 19.5), (-42 + i * 18, 40, 19), 1.0, .5, 1.5, True)   # izomtapadási árkok
c = curve([(8, 18, 14), (30, -30, 13), (46, -84, 10)], 10); [rod(c[j], c[j + 1], 6.4 - j * .2, 6.2 - j * .2, 2) for j in range(9)]; ell((52, -90, 9), (21, 8.5, 6), -.25, 5)   # szeméremcsont talpa
c = curve([(-22, 16, 13), (-48, -22, 11), (-86, -58, 7)], 10); [rod(c[j], c[j + 1], 5.6 - j * .28, 5.3 - j * .28, 2) for j in range(9)]                                          # ülőcsont
# ------------------------------------------------------------ lábak: az egyik a helyén, a másik szétcsúszva
long_bone((-6, 14, 21), (62, -92, 19), 10.5, 1.15); ell((-9, 21, 20), (11, 10, 9), .4, 5); rod((2, 0, 27), (14, -22, 27), 4.2, 2.0, 5)
long_bone((60, -108, 17), (4, -206, 14), 8.4, 1.1); rod((70, -112, 13), (17, -202, 11), 3.8, 2.8, 1.4); ell((66, -103, 19), (13, 10, 9), .5, 4)
for o in (-1, 0, 1): long_bone((2 + o * 8, -216, 13 - abs(o) * 2), (32 + o * 11, -272, 11 - abs(o) * 2), 4.6, .9)
for o, l in ((-1, 3), (0, 3), (1, 2)):
    q = V(35 + o * 12, -280, 11); a = -.55 + o * .5
    for s in range(l): w = V(np.cos(a), np.sin(a), 0); rod(q, q + w * 16, 4.4 - s * .5, 3.8 - s * .5, .8, waist=.25); ell(q + w * 17, (4.8 - s * .5, 4.6 - s * .5, 4), 0, 1.0); q = q + w * 21; a += .26
    c = curve([q, q + V(10, 0, 1), q + V(19, -9, -2)], 6); [rod(c[j], c[j + 1], 4.6 - j * .8, 3.8 - j * .8, .8) for j in range(5)]
long_bone((-52, -40, 5), (-128, -112, 4), 9.4, 1.1, broken=(.46, 7)); long_bone((-152, -120, 3), (-196, -206, 3), 7.6, 1.05)
for k in range(9): q = V(-214 + k * 13 + rng.normal(0, 6), -228 + rng.normal(0, 14), rng.uniform(0, 4)); a = rng.uniform(-1.6, 1.6); rod(q, q + V(np.cos(a), np.sin(a), 0) * rng.uniform(9, 19), 4.0, 3.2, 1, waist=.3)
# ------------------------------------------------------------ koponya, hátrahajtva, repedt, foghíjas
S, C = np.sin(.34), np.cos(.34); O = V(382, 84)
T = lambda x, y: (O[0] + (x * C - y * S), O[1] + (x * S + y * C))
P2 = lambda pts: [T(*q) for q in pts]
slab(P2([(-6, -20), (-10, 8), (-2, 30), (18, 40), (46, 42), (58, 37), (86, 34), (118, 24), (146, 10), (156, -4), (152, -15), (120, -19), (84, -18), (52, -22), (30, -26), (10, -30)]), 13, 9, 4, 3)
for pts in ([(26, 12), (22, 26), (34, 33), (46, 28), (44, 10), (36, 2)], [(2, -14), (0, 10), (12, 24), (17, 8), (18, -16)], [(58, -6), (60, 18), (74, 25), (96, 15), (100, -6)], [(108, -4), (106, 6), (116, 7), (120, -5)]): slab(P2(pts), 20, 15, 2.5, 3.0, True)
ell((*T(143, 3), 21), (7, 4, 9), .3, 2, True)                                                       # orrnyílás
rod((*T(18, 39), 21), (*T(52, 40), 21), 4.2, 5.0, 4); ell((*T(50, 40), 22), (9, 5, 5), .3, 4)         # szem fölötti taraj
for i in range(6): ell((*T(66 + i * 13, 34 - i * 3.6), 20), (4, 2.6, 3), .3, 3)                       # orrháti dudorok
for pts in ([(62, 34), (70, 12), (66, -8), (74, -20)], [(100, 28), (104, 12), (98, 4)], [(20, 40), (17, 24), (24, 10)]):   # repedések
    q = curve([(*T(*a), 23) for a in pts], 14) + np.r_[0, 0, 0]; q[:, :2] += rng.normal(0, 1.2, (14, 2)); [rod(q[j], q[j + 1], 1.1, 1.1, .6, True) for j in range(13)]
tooth = lambda x, y, l, w, a: [rod(c[j], c[j + 1], w * (1 - j / 6) + .3, w * (1 - (j + 1) / 6) + .3, .6) for c in [curve([(*T(x, y), 17), (*T(x - 1 + a * .4, y - l * .55), 18), (*T(x - 4 + a, y - l), 15)], 7)] for j in range(6)]
for i, x in enumerate(np.linspace(50, 150, 15)):
    if i in (2, 6, 7, 11): ell((*T(x, -19), 21), (3, 2.6, 4), 0, 1.2, True); continue                   # üres foghely
    tooth(x, -16 + (1 if x > 120 else 0), (22 if i % 4 == 1 else 14) * (.45 if i in (4, 9) else 1), 3.7 if i % 4 == 1 else 2.9, rng.normal(0, 2))
S, C = np.sin(-.28), np.cos(-.28); O = V(392, 44)                                                     # állkapocs, leesve
slab(P2([(-8, 2), (2, 20), (24, 24), (44, 13), (92, 9), (138, 12), (146, 2), (136, -12), (88, -14), (40, -13), (10, -12)]), 11, 7, 3.5, 3); slab(P2([(34, -1), (38, 9), (56, 6), (58, -3)]), 18, 12, 2, 2.5, True)
rod((*T(64, -3), 19), (*T(130, -1), 19), 1.3, .8, 2, True)
for i, x in enumerate(np.linspace(62, 138, 11)):
    if i in (1, 5, 8): continue
    l = (18 if i % 3 == 0 else 12) * (.4 if i == 6 else 1); c = curve([(*T(x, 9), 14), (*T(x - 1, 9 + l * .6), 15), (*T(x - 4, 9 + l), 13)], 6); [rod(c[j], c[j + 1], 3.1 * (1 - j / 5) + .3, 3.1 * (1 - (j + 1) / 5) + .3, .6) for j in range(5)]

# ------------------------------------------------------------ kopás, törések, kőzet
def noise(scale, seed, amp3=(1, 1, 1)):
    r = np.random.default_rng(seed); size = np.ceil(N / np.array([scale] * 3)).astype(int) + 3
    return nd.map_coordinates(r.standard_normal(size), np.stack(np.meshgrid(*[np.arange(n) / scale for n in N], indexing="ij")), order=1).astype(np.float32)
n1, n2, n3 = noise(16, 1), noise(5, 2), noise(2.6, 3)
worn = bones + .75 * np.maximum(n1, -.4) + .55 * n2 + .3 * n3
pits = np.maximum(n3 + n2 * .5 - 1.45, 0) * 1.6; worn += np.where(np.abs(bones) < 4, pits, 0)
z = (LOW[2] + STEP * np.arange(N[2]))[None, None, :]
# A kőzet: hullámos felszín, a csontok körül feltornyosulva; néhol egész részeket betemet.
bury = nd.zoom(np.random.default_rng(8).standard_normal((9, 6)), (N[0] / 9, N[1] / 6), order=3)[:N[0], :N[1]]; bury = np.pad(bury, ((0, N[0] - bury.shape[0]), (0, N[1] - bury.shape[1])), mode="edge")
plan = nd.gaussian_filter((bones.min(2) < 0).astype(np.float32), 7)
level = -3.2 + 6.0 * smooth(.02, .5, plan) + 5.5 * smooth(.35, 1.5, bury) * smooth(.02, .3, plan) + (1.5 * n1[:, :, 3] + 1.0 * n2[:, :, 3]) * smooth(.0, .15, plan)
rock = (z - level[:, :, None]).astype(np.float32) * .9
k = 6.0; h = np.maximum(k - np.abs(worn - rock), 0) / k; field = np.minimum(worn, rock) - h ** 3 * k / 6
field = nd.gaussian_filter(field, .5)
verts, faces, _, _ = measure.marching_cubes(np.pad(field, ((0, 0), (0, 0), (1, 0)), constant_values=-5), 0.0)
verts = verts - np.array([0, 0, 1]); keep = (verts[faces][:, :, 2] > .6).all(1) & (plan[tuple(np.clip(np.round(verts[faces].mean(1)[:, :2]).astype(int), 0, N[:2] - 1).T)] > .012); faces = faces[keep]
used = np.unique(faces); m = -np.ones(len(verts), int); m[used] = np.arange(len(used)); verts = verts[used]; faces = m[faces]
target = 30000
for _ in range(4):
    if len(faces) > target * 1.1: verts, faces = fs.simplify(verts.astype(np.float32), faces.astype(np.int64), target_count=target, agg=7)
look = lambda f, p: nd.map_coordinates(f, p.T, order=1, mode="nearest")
grad = [nd.gaussian_filter(g, .5) for g in np.gradient(field)]; nrm = np.stack([look(g, verts) for g in grad], -1); nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-6)
ao = np.ones(len(verts))
for h_, w in ((1.5, .3), (4, .3), (8, .26), (14, .2)): ao -= w * np.clip(1 - look(field, verts + nrm * h_) / h_, 0, 1)
ao = np.clip(ao, 0, 1); cave = np.clip(look(nd.gaussian_filter(field, 2), verts) - look(field, verts), -1, 1)
isbone = smooth(1.6, -.6, look(worn, verts) - look(rock, verts))
a, b, c_ = look(n1, verts), look(n2, verts), look(n3, verts)
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255; mix = lambda x, y, t: x + (y - x) * np.clip(t, 0, 1)[..., None]
col = mix(rgb("6b5a42")[None], rgb("8d7a58")[None], .5 + .35 * a + .2 * b)                              # barnás, mállott csont
col = mix(col, rgb("3d3226")[None], smooth(.1, 1.3, b + .5 * a) * .65); col = mix(col, rgb("4a5238")[None], smooth(.5, 1.6, a - .4 * b + nrm[:, 1]) * .6)   # sárfoltok, alga
col = mix(col, rgb("a99871")[None], smooth(.15, .8, cave) * .5) * (1 - .55 * smooth(.05, .7, -cave))[:, None]; col = col * (.9 + .12 * c_)[:, None]
shade = (.14 + .98 * ao ** 1.5)[:, None]
out = verts * STEP + LOW; f = faces.astype("<i4"); q = np.cross(out[f[:, 1]] - out[f[:, 0]], out[f[:, 2]] - out[f[:, 0]]); bad = (q * nrm[f].sum(1)).sum(1) > 0; f[bad] = f[bad][:, ::-1]
head = json.dumps(dict(points=len(out), faces=len(f))).encode()
with open(sys.argv[1], "wb") as w:
    w.write(struct.pack("<I", len(head)) + head)
    for x in (out, nrm, np.c_[np.clip(col * shade, 0, 1), isbone], np.c_[ao, ao]): w.write(x.astype("<f4").tobytes())
    w.write(f.tobytes())
print("csúcs", len(out), "háromszög", len(f), "csont", isbone.mean().round(2), out.min(0), out.max(0))
