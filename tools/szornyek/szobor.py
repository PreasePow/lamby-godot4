#!/usr/bin/env python3
"""A mélységi békák szobra: egybefüggő test sima összeolvasztásokkal, csontokhoz súlyozva, csúcsokra festve.
Használat: python3 szobor.py karmos|landzsas|varangy|angolna|ven KIMENET.bin   (kell hozzá: numpy scipy scikit-image fast-simplification)
A kimenetből a ment.gd készít Godot-hálót. Méret: játékbeli képpont; +x előre, +y föl, +z a néző felé."""
import sys, json, struct
import numpy as np
from scipy import ndimage as nd
from skimage import measure
import fast_simplification as fs

kind = sys.argv[1]
# A fajták. Mind ugyanazokon a csontokon mozog; ami itt nincs megadva, abban a karmosra (claw) vagy a lándzsásra hasonlít.
# head: a koponya nyújtása (x, y, z) és eltolása a nyak elejétől; neck: hol kezd nyúlni a nyak; out: ennyivel szélesebb a válla és a csípője.
SORTS = dict(
    karmos=dict(claw=True, seed=7),
    landzsas=dict(claw=False, seed=12),
    # Kövér, széles varangy: óriási has, csonka farok, két hátrahajló szarv, tüskesor a vitorla helyén.
    varangy=dict(claw=True, seed=21, arms=(1.38, 1.2), nails=(.72, 1.3), head=(.94, 1.04, 1.26), shift=(-3, -3, 0), out=9.0, limb=1.2, fat=[13, 8.0, 2.6], skirt=(21, 25), strands=30,
        back="3d2230", mid="94666e", belly="f2cf9e", flesh="a84c48", fin_a="4a2638", fin_b="b8704e", dots="ffc27a", iris=("ffdc6a", "c8882a"), warts=(.72, 2.3), sail=[7, 12, 15, 17, 17, 14, 10, 6], sail_tear=(.72, .2), sail_fat=2.6, lean=.55),
    # Nyúlánk, hosszú nyakú angolna-béka: keskeny fej, magas, szakadozott hátvitorla, végig szalagos farok.
    angolna=dict(claw=False, seed=33, slim=.74, arms=(.94, .94), head=(1.16, .86, .78), shift=(17, 3, 0), neck=(14, 30), throat=7.0, limb=.84, fat=[7.6, 6.9, 6.2, 5.4, 4.6, 3.7, 2.8, 1.9, 1.0], skirt=(9.2, 11.2), strands=13,
        back="1a241a", mid="52613a", belly="cdbb7c", flesh="9a5660", fin_a="33283c", fin_b="a05a6c", dots="cfeab4", iris=("fff8d8", "7fb89a"), warts=(1.5, .8), sail=[20, 40, 58, 69, 66, 52, 36, 18], sail_tear=(.5, .42), ribbon=1.3, lean=.62),
    # Vén, sebhelyes remete: púpos hát, kacsakagylók, tépett uszonyok, bajuszos áll, a közelebbi szeme tejfehérre vakult.
    ven=dict(claw=False, seed=46, slim=.96, arms=(1.16, .96), head=(1.06, 1.1, 1.06), shift=(2, -7, 0), limb=1.0, skirt=(11, 14), strands=40,
        back="3c2826", mid="94695a", belly="dcbf9e", flesh="9a5a50", fin_a="4a3a3c", fin_b="96705c", dots="d8d0a0", dim=.45, iris=("fff2b8", "7f8a52"), warts=(1.0, 1.9), sail=[12, 5, 21, 9, 25, 7, 16, 6], sail_tear=(.62, .6), ribbon=.72, rag=.55, case=(-3, -6, 9), blind=True),
)
S = SORTS[kind]; claw = S["claw"]
rng = np.random.default_rng(S["seed"])
toad, eel, old = kind == "varangy", kind == "angolna", kind == "ven"
STEP = 0.75
LOW = np.array([-236., -92., -64.]); HIGH = np.array([92., 74., 64.])
N = np.ceil((HIGH - LOW) / STEP).astype(int)
field = np.full(N, 40.0, np.float32)
V = lambda *a: np.array(a, float)
unit = lambda v: v / np.linalg.norm(v)

BONES = {}   # név -> ízület helye
PARTS = []   # (csont, távolságfüggvény)

def grid(lo, hi):
    a = np.clip(np.floor((lo - LOW) / STEP).astype(int), 0, N - 1); b = np.clip(np.ceil((hi - LOW) / STEP).astype(int) + 1, 1, N)
    ax = [LOW[i] + STEP * np.arange(a[i], b[i]) for i in range(3)]
    return tuple(slice(a[i], b[i]) for i in range(3)), np.stack(np.meshgrid(*ax, indexing="ij"), -1).astype(np.float32)

def ell(c, r, turn=None):
    c = np.asarray(c, float); r = np.asarray(r, float)
    M = np.eye(3) if turn is None else np.stack([unit(t) for t in turn])
    def d(p):
        q = (p - c) @ M.T
        k0 = np.linalg.norm(q / r, axis=-1); k1 = np.linalg.norm(q / (r * r), axis=-1)
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)
    return d, c - r.max(), c + r.max()

def rod(a, b, ra, rb):
    a = np.asarray(a, float); b = np.asarray(b, float); way = b - a; L = max(way @ way, 1e-6); m = max(ra, rb)
    def d(p):
        t = np.clip(((p - a) @ way) / L, 0, 1)
        return np.linalg.norm(p - a - t[..., None] * way, axis=-1) - (ra + (rb - ra) * t)
    return d, np.minimum(a, b) - m, np.maximum(a, b) + m

def add(bone, shape, k=4.0):
    d, lo, hi = shape; s, p = grid(lo - k * 2 - 3, hi + k * 2 + 3)
    v = d(p).astype(np.float32); f = field[s]
    if k > 0:
        h = np.maximum(k - np.abs(f - v), 0) / k
        field[s] = np.minimum(f, v) - h * h * h * k / 6
    else: field[s] = np.minimum(f, v)
    if bone: PARTS.append((bone, d))

def cut(shape, k=2.0):
    d, lo, hi = shape; s, p = grid(lo - k * 2 - 3, hi + k * 2 + 3)
    v = -d(p).astype(np.float32); f = field[s]
    h = np.maximum(k - np.abs(f - v), 0) / k
    field[s] = np.maximum(f, v) + h * h * h * k / 6

def chain(bone, points, radii, k=3.0):
    for i in range(len(points) - 1): add(bone, rod(points[i], points[i + 1], radii[i], radii[i + 1]), k)

# ------------------------------------------------------------ csontok
slim = S.get("slim", 1.0 if claw else 0.88); OUT = S.get("out", 0.0); LIMB = S.get("limb", 1.0); CASE = V(*S.get("case", (0, 0, 0)))
BONES.update(pelvis=V(-36, -3, 0), waist=V(-16, 5, 0), chest=V(8, 11, 0), neck=V(27, 15, 0), head=V(35, 15, 0), jaw=V(33, 2, 0), tail=V(-45, 0, 0))
# Hosszú, izmos kormányfarok, sok csonttal: a mozdulat hullámként fut végig rajta.
TAIL = [V(-45 - 23 * i, .5 + 7 * np.sin(i * .42), 0) for i in range(9)]; FAT = S.get("fat", [8.6, 7.4, 6.4, 5.5, 4.6, 3.7, 2.8, 1.9, 1.0])
for i in range(1, 8): BONES[f"tail{i}"] = TAIL[i]
tail_bone = lambda x: "tail" if x > TAIL[1][0] else f"tail{min(7, int((-45 - x) / 23))}"
ARM = dict(zip((1, -1), S.get("arms", (1.5, 1.1) if claw else (1.0, 1.0))))   # a közelebbi karja hatalmas
for s, n in ((1, "n"), (-1, "f")):
    g = ARM[s]
    BONES["upper_" + n] = V(17, 14, (19 + OUT - (4 if eel else 0)) * s); BONES["fore_" + n] = V(4, -17, (31 + OUT - (4 if eel else 0)) * s)
    BONES["hand_" + n] = V(29, -41, (29 + OUT - (4 if eel else 0)) * s) if g < 1.3 else V(32, -44, (31 + OUT) * s)
    BONES["grip_" + n] = BONES["hand_" + n] + unit(BONES["hand_" + n] - BONES["fore_" + n]) * 12 * g
    # Ujjbegyek (a második perc és a karom) és a fülszerű uszony: külön csontok.
    BONES["tip_" + n] = BONES["hand_" + n] + unit(BONES["hand_" + n] - BONES["fore_" + n]) * 23 * g
    BONES["ear_" + n] = V(34, 13, 16 * s)
    BONES["thigh_" + n] = V(-38, -6, (11 + OUT * .6) * s); BONES["shin_" + n] = V(-57, -29, (25 + OUT) * s)
    BONES["foot_" + n] = V(-91, -17, (20 + OUT) * s); BONES["toes_" + n] = V(-107, -24, (21 + OUT) * s)
B = BONES

# Nyelv: négy ízből áll, nyugalomban a szájüregben fekszik.
for s, n in ((1, "n"), (-1, "f")): BONES["eye_" + n] = V(58.2, 19.4, 16.2 * s)   # a szemei külön forognak
for i in range(4): BONES[f"tongue{i}"] = V(47 + 8 * i, -8.6 - 1.1 * i, 0)
# ------------------------------------------------------------ törzs: nagy formák
add("chest", ell((9, 9, 0), (25 , 17.5, 16.5 * slim), [(1, 0.18, 0), (-0.18, 1, 0), (0, 0, 1)]), 0)
add("chest", ell((6, 22, 0), (23, 10, 14 * slim), [(1, 0.1, 0), (-0.1, 1, 0), (0, 0, 1)]), 9)          # púp
add("waist", rod((-8, 6, 0), (-24, 1, 0), 9.5 * slim, 5.8 * slim), 9)
add("pelvis", ell((-36, -3, 0), (13, 8.5, 11.5)), 7)
for i in range(len(FAT) - 1):
    b = "tail" if i == 0 else f"tail{i}"; add(b, rod(TAIL[i], TAIL[i + 1], FAT[i], FAT[i + 1]), 7 if i == 0 else 3)
    if i < 7: add(b, ell((TAIL[i] + TAIL[i + 1]) / 2 + V(0, FAT[i] * .8, 0), (3.2, 2.8, 2.2)), 2.4)      # csigolyák a farkán
if toad:      # puffadt has: minden csontján külön gömb, hogy hajoljon
    for b, at, size in (("chest", (7, 2, 0), (27, 27, 27)), ("waist", (-12, -7, 0), (26, 31, 31)), ("pelvis", (-32, -3, 0), (20, 21, 23))): add(b, ell(at, size), 9)
    add("neck", ell((27, 9, 0), (17, 17, 21)), 9); add("jaw", ell((49, -14, 0), (19, 9, 19)), 7)                # toka
if old:       # nagy, féloldalas púp
    add("chest", ell((-6, 30, -4), (25, 27, 17)), 9); add("chest", ell((10, 31, -3), (16, 14, 14)), 8); add("waist", ell((-22, 15, -3), (15, 17, 13)), 8)
for s, n in ((1, "n"), (-1, "f")):
    add("chest", ell((4, 24, 10.5 * s), (14, 5, 6.5), [(1, -0.35, 0), (0.35, 1, 0.3 * s), (0, -0.3 * s, 1)]), 3.5)   # lapocka
    add("chest", rod((29, 9, 3 * s), (19, 19, 18 * s), 2.0, 2.6), 3)                                       # kulcscsont
    add("pelvis", rod((-29, 4, 8.5 * s), (-40, 3, 10.5 * s), 2.4, 2.8), 3)                                 # csípőtaréj
    for i in range(0 if toad else 6):                                                                  # bordák
        x = -6 + i * 5.6; w = (13.2 + 3.4 * np.sin(np.pi * (i + 1.2) / 7.5)) * slim
        pts = [V(x - 3, 20 - abs(i - 3) * .6, 7 * s), V(x - 1, 12, w * s), V(x + 3, 2, (w - .8) * s), V(x + 7.5, -5.5, w * .55 * s)]
        chain("chest", pts, [1.2, 2.3, 2.1, 1.0], 1.6)
    if not toad: cut(ell((-13, -3, 12 * s), (10, 8, 6.6)), 5)                                                              # beesett horpasz
for i in range(13):                                                                                    # csigolyák
    t = i / 12; x = -46 + 74 * t; y = 5.5 + 27.5 * np.sin(np.clip((t - .02) * 1.25, 0, 1) * np.pi * .62) ** 1.4
    b = "pelvis" if x < -28 else "waist" if x < -10 else "chest"
    add(b, ell((x, y - 1.5, 0), (2.6, 4.2 + 1.8 * np.sin(t * np.pi), 2.6)), 2.6)
# ------------------------------------------------------------ nyak és fej
THROAT = S.get("throat", 11); add("neck", rod((22, 14, 0), (40, 13, 0), THROAT, THROAT - .5), 7)
for s in (1, -1): chain("neck", [V(26, 8, 5 * s), V(34, 4, 10 * s), V(42, 4, 14 * s)], [2.2, 2.4, 2.0], 3)
add("head", ell((45, 15, 0), (21, 13, 19)), 6)
add("head", ell((60, 10.5, 0), (20, 7.5, 21.5), [(1, -0.12, 0), (0.12, 1, 0), (0, 0, 1)]), 7)
add("head", rod((50, 27, 0), (30, 31, 0), 3.4, 1.6), 7)                                                    # taréj
for s, n in ((1, "n"), (-1, "f")):
    add("head", rod((33, 5, 17 * s), (62, 6, 21.5 * s), 4.6, 4.4), 5)                                      # járomcsont
    add("head", ell((55, 22, 14 * s), (10.5, 9.5, 9)), 5)                                                  # szemdomb
    cut(ell((60.5, 19.6, 18.3 * s), (8.6, 7.4, 8.2)), 1.6)                                                 # szemgödör
    add("head", rod((70.5, 20.5, 7.5 * s), (50, 32, 20 * s), 3.3, 2.6), 3)                                 # haragos szemöldök
    add("head", rod((52, 11, 22.5 * s), (69, 13.5, 14.5 * s), 1.5, 1.2), 2)                                # szem alatti ránc
    add("head", rod((78, 11.5, 3 * s), (74, 15.5, 5 * s), 1.7, 1.5), 2)
    cut(rod((80, 12, 4.2 * s), (75, 14.5, 6.4 * s), 0.9, 1.0), 0.9)                                        # orrlyuk
if old:       # sebhelyek a vak szemén át és az oldalán, letört orrcimpa
    for a, b in (((70, 27, 12.5), (47, 8, 24.5)), ((62, 33, 13), (40, 14, 22)), ((12, 16, 18), (-8, 4, 18)), ((14, 11, 18), (-4, -1, 17))): cut(rod(a, b, 1.3, 1.0), 1.2)
# Szájüreg, benne nyelv; kiugró alsó állkapocs.
cut(ell((62, -1.5, 0), (25, 5.8, 19.5), [(1, -0.22, 0), (0.22, 1, 0), (0, 0, 1)]), 1.5)
cut(ell((78, -4, 0), (20, 6.2, 30), [(1, -0.22, 0), (0.22, 1, 0), (0, 0, 1)]), 1.5)
JAW = [V(33, 0, 19), V(47, -7, 22), V(62, -12.5, 20), V(75, -15, 12.5), V(80.5, -15, 0)]
for s in (1, -1):
    chain("jaw", [p * V(1, 1, s) for p in JAW], [4.4, 5.4, 4.8, 4.6, 5.0], 3.5)
    UP = [V(46, 3.0, 22.5), V(60, 3.2, 22.8), V(71, 4.2, 17), V(78, 5.4, 9), V(80, 5.8, 0)]
    chain("head", [p * V(1, 1, s) for p in UP], [2.2, 2.3, 2.5, 2.5, 2.6], 2.6)                            # felső ajak
add("jaw", ell((57, -15, 0), (25, 4.6, 18), [(1, -0.2, 0), (0.2, 1, 0), (0, 0, 1)]), 4)
for s in (1, -1): chain("jaw", [V(80, -20, 2 * s), V(76, -25, 3 * s), V(77, -33, 5 * s)], [2.0, 1.1, 0.5], 2)  # bajusz
chain("neck", [V(60, -17, 0), V(44, -13, 0), V(28, -4, 0)], [2.2, 4.5, 4.0], 7)                         # lebernyeg
for s in (1, -1):
    for i in range(3): cut(rod((31.5 - i * 4.4, 13 - i, (15.0 - i * .7) * s), (34 - i * 4.4, 1.5 - i * .5, (14.6 - i * .8) * s), 1.15, 0.9), 1.4)  # kopoltyú

# ------------------------------------------------------------ végtagok
NAILS = S.get("nails", (1, 1)); TEETH = []; CLAWS = []; WEBS = []
def frame(way, near):
    x = unit(way); y = unit(near - x * (near @ x)); return x, y, np.cross(x, y)
for s, n in ((1, "n"), (-1, "f")):
    g = ARM[s]; l = LIMB; up, fo, ha = "upper_" + n, "fore_" + n, "hand_" + n
    A, E, W = B[up], B[fo], B[ha]; f = (1 + (g - 1) * .55) * l
    add(up, ell(A + V(1, 0, 1.5 * s), V(8.5, 9, 7.5) * f), 6)
    add(up, rod(A, E, 6.0 * f, 4.0 * f), 4)
    m = (A + E) / 2 + V(4.0, 1.5, 0); add(up, ell(m, (4.8 * f, 10.5, 4.6 * f), frame(V(1, .42, 0), E - A)), 4)
    add(fo, ell(E + V(-2.5, -1.5, 1 * s), V(4.6, 5, 4.6) * f), 3)
    way = unit(W - E); long = np.linalg.norm(W - E)
    add(fo, rod(E, W, 4.4 * g * l, 3.4 * g * l), 3.5)
    add(fo, ell(E + way * long * .34 + V(-1.5, -1.5, 0) * g, (long * .36, 6.0 * g * l, 5.4 * g * l), frame(way, V(0, 1, 0))), 4)
    chain(fo, [E + way * 9 + V(1, 4.6 * g, 0), W + V(1, 2.8 * g, 0)], [1.5, 1.2], 2.2)                        # ín
    # Kéz: a tenyér lefelé-befelé néz, az ujjak legyezőben.
    X, Y, Z = frame(way, V(.45, .75, .5 * s)); Zs = Z * (1 if Z[2] * s > 0 else -1)
    palm = W + X * 7 * g
    add(ha, ell(palm, V(9.5, 4.0, 8.2) * g, (X, Y, Zs)), 3.5)
    tips = []
    for k in range(4):
        a = (k - 1.5) / 1.5; wayk = unit(X + Zs * a * .52)
        base = palm + X * 6 * g + Zs * a * 6.4 * g
        l1, l2 = (10.5 - 1.5 * abs(a)) * g, (8.5 - abs(a)) * g
        mid = base + wayk * l1 + Y * 2.4 * g; end = mid + wayk * l2 - Y * 2.8 * g
        q = 1.0 if claw else .82
        add(ha, ell(base, V(2.9, 2.9, 2.9) * g * q), 2)
        gr = "grip_" + n
        add(gr, rod(base, mid, 2.3 * g * q, 2.0 * g * q), 2); add(gr, ell(mid, V(2.6, 2.6, 2.6) * g * q), 1.6)
        add("tip_" + n, rod(mid, end, 2.0 * g * q, 1.9 * g * q), 1.6)
        size = (29 if g > 1.3 else 21) * g * (1 - .12 * abs(a)) * NAILS[0] if claw else 9.5
        CLAWS.append(("tip_" + n, end - wayk * 1.5, wayk, -Y, size, (2.5 if claw else 1.5) * g * NAILS[1]))
        tips.append((base, mid, end))
    base = palm - X * 3 * g - Zs * 6.5 * g; wk = unit(X * .55 - Zs * .8 - Y * .35)
    add(ha, rod(base, base + wk * 10 * g, 2.7 * g, 2.0 * g), 2.4)
    CLAWS.append((ha, base + wk * 9 * g, wk, unit(X - Y * .4), (15 * g if claw else 7), 2.1 * g if claw else 1.4))
    for k in range(3):
        a, b = tips[k], tips[k + 1]
        WEBS.append(("grip_" + n, [a[0], a[1]], [b[0], b[1]], .45, "bor"))
    # Láb: vaskos békacomb, hosszú lábszár, úszóhártyás láb.
    H, K, F, T = B["thigh_" + n], B["shin_" + n], B["foot_" + n], B["toes_" + n]
    add("thigh_" + n, ell(H + (K - H) * .36 + V(-3, -1, 1 * s), (19, 9.2 * l, 8.2 * l), frame(K - H, V(1, 0, 0))), 6)
    add("thigh_" + n, rod(H, K, 7.0 * l, 4.4 * l), 5)
    add("shin_" + n, ell(K + V(1, -2, 1 * s), (5.2, 5.2, 5.0)), 3)
    w = unit(F - K)
    add("shin_" + n, rod(K, F, 4.2 * l, 2.7 * l), 3); add("shin_" + n, ell(K + w * 12 + V(0, -2, 0), (13, 5.4 * l, 5.0 * l), frame(w, V(0, 1, 0))), 4)
    add("foot_" + n, ell(F + V(3, 2.5, 0), (4.4, 3.2, 3.0)), 2.4)
    add("foot_" + n, rod(F, T, 3.0, 3.6), 3)
    d = unit(T - F); toes = []
    for k in range(5):
        a = (k - 2) / 2; way = unit(d + V(-.05, .62 * a, .55 * a * s)); L = 30 - 6 * abs(a) + (3 if k == 1 else 0)
        m1 = T + way * L * .5 + V(0, 1.6, 0); m2 = T + way * L
        chain("toes_" + n, [T, m1, m2], [2.5, 1.9, 1.1], 1.8); add("toes_" + n, ell(m1, (2.2, 2.2, 2.2)), 1.2)
        CLAWS.append(("toes_" + n, m2 - way, way, V(0, -1, 0), 7, 1.1)); toes.append([T, m1, m2])
    for k in range(4): WEBS.append(("toes_" + n, toes[k], toes[k + 1], .3, "uszo"))

# ------------------------------------------------------------ apró formák: ráncok, bibircsók
if not claw:   # tegez: halbőr zsák csontperemmel, a hátán ferdén
    a, b = V(-26, 18, 13) + CASE, V(8, 45, 9) + CASE; w = unit(b - a)
    add("quiver", rod(a, b, 6.0, 7.6), 1.0); add("quiver", rod(b - w * 1.5, b + w * .5, 9.0, 9.0), .6); add("quiver", rod(a + w * 9, a + w * 10, 7.6, 7.6), .6)
    cut(rod(b - w * 5, b + w * 12, 6.4, 6.4), .5)
    chain("strap", [V(2, 37, 11), V(16, 27, 16), V(27, 12, 15.5), V(25, -3, 12), V(10, -10, 5), V(-8, -6, -6)], [1.7] * 6, .8)
X = np.stack(np.meshgrid(*[np.arange(n) for n in N], indexing="ij"), -1)
def noise(scale, seed):
    r = np.random.default_rng(seed); size = np.ceil(N / scale).astype(int) + 3
    return nd.map_coordinates(r.standard_normal(size), [np.arange(n)[:, None, None] / scale if i == 0 else np.arange(n)[None, :, None] / scale if i == 1 else np.arange(n)[None, None, :] / scale for i, n in enumerate(N)] if False else np.stack(np.meshgrid(*[np.arange(n) / scale for n in N], indexing="ij")), order=1).astype(np.float32)
near = np.abs(field) < 4
bumps = noise(7, 1) * .28 + noise(3.4, 2) * .16
WART = S.get("warts", (1.25, 1.5)); warts = np.maximum(noise(7.5 if toad else 5.2, 3) - WART[0], 0) * WART[1]
field -= np.where(near, bumps + warts, 0)
field = nd.gaussian_filter(field, .55)

# ------------------------------------------------------------ háló
verts, faces, _, _ = measure.marching_cubes(field, 0.0, spacing=(STEP,) * 3)
lab = measure.label(field < 0); big = np.bincount(lab.ravel())[1:].argmax() + 1
target = 10500
verts, faces = fs.simplify(verts.astype(np.float32), faces.astype(np.int64), target_count=target, agg=7)
for _ in range(4):
    if len(faces) > target * 1.1: verts, faces = fs.simplify(verts, faces, target_count=target, agg=9, lossless=False)
def look_up(f, p): return nd.map_coordinates(f, ((p) / STEP).T, order=1, mode="nearest")
grad = [nd.gaussian_filter(g, .6) for g in np.gradient(field)]
nrm = np.stack([look_up(g, verts) for g in grad], -1); nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-6)
# Környezeti takarás: mennyi szabad hely van a felület fölött.
ao = np.ones(len(verts))
for h, w in ((2, .28), (5, .26), (10, .24), (18, .22)): ao -= w * np.clip(1 - look_up(field, verts + nrm * h) / h, 0, 1)
ao = np.clip(ao, 0, 1)
# Domború (+) és homorú (-) részek.
curve = np.clip((look_up(nd.gaussian_filter(field, 3.0), verts) - look_up(field, verts)) * 1.0, -1.5, 1.5)
verts = verts + LOW
print(kind, "háromszög:", len(faces), "takarás:", ao.min().round(2), ao.mean().round(2), "görbület", curve.min().round(2), curve.max().round(2))

# Csontsúlyok a legközelebbi testrészek szerint.
names = list(BONES) ; alias = {"quiver": "chest", "strap": "chest"}
own = [p[0] for p in PARTS]; dist = np.full((len(verts), len(names)), 99.0); raw = {}
for bone, d in PARTS:
    v = d(verts); i = names.index(alias.get(bone, bone)); dist[:, i] = np.minimum(dist[:, i], v)
    raw[bone] = np.minimum(raw.get(bone, 99.0), v)
def weigh(dist, soft=2.6):
    d = dist - dist.min(1, keepdims=True); w = np.exp(-d / soft)
    ids = np.argsort(-w, 1)[:, :4]; ws = np.take_along_axis(w, ids, 1); ws[ws < .04] = 0
    return ids, ws / ws.sum(1, keepdims=True)
ids, ws = weigh(dist)
if toad:      # a nagy hasát több csont hajlítja: a törzs súlyai a hálón szétkenve
    full = np.zeros((len(verts), len(names))); np.put_along_axis(full, ids, ws, 1)
    edge = np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]]); edge = np.concatenate([edge, edge[:, ::-1]]); deg = np.bincount(edge[:, 0], minlength=len(verts))[:, None]
    from scipy.sparse import csr_matrix
    link = csr_matrix((np.ones(len(edge)), (edge[:, 0], edge[:, 1])), (len(verts),) * 2); trunk = [names.index(k) for k in ("chest", "waist", "pelvis", "tail", "tail1", "neck")]; body = full[:, trunk].sum(1, keepdims=True)
    for _ in range(14): full = full * (1 - .6 * body ** 2) + .6 * body ** 2 * (link @ full) / np.maximum(deg, 1)
    ids = np.argsort(-full, 1)[:, :4]; ws = np.take_along_axis(full, ids, 1); ws[ws < .04] = 0; ws /= ws.sum(1, keepdims=True)

# ------------------------------------------------------------ festés
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255
back, mid, belly = (rgb("26384c"), rgb("7d9a9c"), rgb("f0e6cb")) if claw else (rgb("3a3f27"), rgb("9a9562"), rgb("f0dcae"))
if "back" in S: back, mid, belly = rgb(S["back"]), rgb(S["mid"]), rgb(S["belly"])
flesh, fin_a, fin_b = (rgb("a8505a"), rgb("33406e"), rgb("8c5a92")) if claw else (rgb("a4553f"), rgb("5c2b33"), rgb("c0693f"))
if "flesh" in S: flesh, fin_a, fin_b = rgb(S["flesh"]), rgb(S["fin_a"]), rgb(S["fin_b"])
DOTS = rgb(S.get("dots", "8ff5e0" if claw else "f4e07a")); DIM = S.get("dim", 1.0)
mix = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[..., None]
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def wave(p, f, seed):
    r = np.random.default_rng(seed); out = 0
    for i in range(5):
        k = r.normal(size=3); k = k / np.linalg.norm(k) * f * (1 + .35 * i); out = out + np.sin(p @ k + r.uniform(0, 6.28))
    return out / 5
def paint(p, n, ao, curve):
    c = mix(belly[None], mid[None], smooth(-.45, .35, n[:, 1] + .25 * wave(p, .16, 5)))
    c = mix(c, back[None], smooth(.3, .95, n[:, 1] + .35 * wave(p, .13, 6)))
    # Sötét foltok és harántcsíkok a hátán és a végtagjain.
    spots = smooth(.12, .34, wave(p, .42, 8) * wave(p, .23, 9) * 2.4) * smooth(-.6, .1, n[:, 1])
    c = mix(c, (back * .62)[None], spots * .75)
    c = mix(c, rgb("f2eed6")[None], smooth(.25, 1.0, curve) * .5)              # kiálló élek világosabbak
    c = c * (1 - .72 * smooth(.05, .8, -curve))[:, None]                      # a mélyedések sötétek
    shade = mix(rgb("241a33")[None], np.ones(3)[None], .05 + 1.08 * ao ** 1.7)   # az árnyék lilás
    return c * shade
col = paint(verts, nrm, ao, curve); glow = np.zeros(len(verts))
P = verts
# Száj belseje, kopoltyúk, ízületek húsos színe.
mouth = ell((60, -3, 0), (24, 9.0, 19.5), [(1, -0.22, 0), (0.22, 1, 0), (0, 0, 1)])[0](P)
col = mix(col, rgb("5a1424") * (.35 + .9 * ao[:, None]), smooth(1.0, -1.5, mouth))
lip = np.minimum(np.abs(mouth), 9); col = mix(col, flesh * (.5 + .6 * ao[:, None]), smooth(4.5, .5, lip) * .55 * smooth(44, 56, P[:, 0]))
for s in (1, -1):
    for i in range(3):
        g_ = rod((31.5 - i * 4.4, 13 - i, (15.0 - i * .7) * s), (34 - i * 4.4, 1.5 - i * .5, (14.6 - i * .8) * s), 1.0, 1.0)[0](P)
        col = mix(col, flesh * .75, smooth(2.6, .2, g_) * .9)
for name in BONES:
    if name[:4] in ("fore", "shin", "grip"): col = mix(col, flesh * (.4 + .7 * ao[:, None]), .32 * smooth(11, 3, np.linalg.norm(P - B[name], axis=1)))
if not claw:
    q, st = raw["quiver"], raw["strap"]; rest = np.min([raw[k] for k in raw if k not in ("quiver", "strap")], 0)
    a, b = V(-26, 18, 13) + CASE, V(8, 45, 9) + CASE; w = unit(b - a); t = (P - a) @ w; L = np.linalg.norm(b - a)
    bag = np.where((np.sin(t * 1.5 + 1.2 * np.sin(np.arctan2(P[:, 2] - 11, P[:, 1] - t * .6) * 5)) > 0)[:, None], rgb("6b4a38"), rgb("55382c"))
    ring = (np.abs(t - L) < 2.8) | (np.abs(t - 9.5) < 2.2); bag = np.where(ring[:, None], rgb("d8cba4"), bag)
    col = np.where((q < rest - .15)[:, None] & (q < st)[:, None], bag * (.3 + .8 * ao[:, None]), col)
    col = np.where((st < rest - .15)[:, None] & (st < q)[:, None], rgb("7a5636") * (.4 + .7 * ao[:, None]), col)
if old:       # a sebhelyek hegesek, a háta mohos
    for a, b in (((70, 27, 12.5), (47, 8, 24.5)), ((62, 33, 13), (40, 14, 22)), ((12, 16, 18), (-8, 4, 18)), ((14, 11, 18), (-4, -1, 17))): col = mix(col, rgb("d8a294") * (.5 + .6 * ao[:, None]), smooth(3.2, .6, rod(a, b, 1.0, 1.0)[0](P)) * .85)
    col = mix(col, rgb("5d6a3c") * (.35 + .75 * ao[:, None]), smooth(.45, .9, nrm[:, 1] + .5 * wave(P, .2, 31)) * smooth(40, 20, P[:, 0]) * .7)
if toad: col = mix(col, rgb("d99a76") * (.45 + .65 * ao[:, None]), smooth(.5, 1.3, curve) * smooth(-.35, .2, nrm[:, 1]) * .8)     # a bibircsók rózsásak
# Világító pontsor az oldalán és a homlokán.
for s in (1, -1):
    row = [V(-30 + i * 7.5, 6 + 7.5 * np.sin(i * .42), 0) for i in range(8)] + [V(46, 27.5, 9), V(39, 26.5, 11), V(33, 24, 11)]
    for i, r0 in enumerate(row):
        side = (P[:, 2] * s > 3)
        d2 = np.linalg.norm((P - r0)[:, :2], axis=1)
        e = smooth(2.7 - (i % 3) * .4, .8, d2) * side
        if i >= 8: e = smooth(2.2, .6, np.linalg.norm(P - r0 * V(1, 1, s), axis=1) - 2.0)
        col = mix(col, DOTS, e * DIM); glow = np.maximum(glow, e * .92 * DIM)

out = dict(v=[verts], n=[nrm], c=[np.c_[col, 1 - glow]], b=[ids], w=[ws], f=[faces]); count = [len(verts)]
def put(v, n, c, bone, f, line=1.0):
    v = np.asarray(v, float); m = len(v); i = names.index(bone) if isinstance(bone, str) else None
    out["v"].append(v); out["n"].append(np.asarray(n, float)); out["c"].append(c)
    if i is not None: out["b"].append(np.tile([i, 0, 0, 0], (m, 1))); out["w"].append(np.tile([1., 0, 0, 0], (m, 1)))
    else: out["b"].append(bone[0]); out["w"].append(bone[1])
    out["f"].append(np.asarray(f) + sum(count)); count.append(m)

def spike(bone, root, way, bend, size, fat, base, tip, turn=1.15, sides=7, rows=6, flat=1.0):
    """Hajlott, hegyesedő karom vagy fog; a töve sötét, a hegye világos."""
    x = unit(way); y = unit(bend - x * (bend @ x)); z = np.cross(x, y); v = []; n = []; c = []; at = np.array(root, float); a = 0
    for r in range(rows + 1):
        t = r / rows; d = x * np.cos(a) + y * np.sin(a); u = -x * np.sin(a) + y * np.cos(a); rad = fat * (1 - t) ** .72 + .06
        for k in range(sides):
            o = 2 * np.pi * k / sides; e = u * np.cos(o) + z * np.sin(o) * flat; v.append(at + e * rad); n.append(unit(e + d * .25))
            c.append(np.r_[mix(base[None], tip[None], np.array([t ** .55 + .12 * np.cos(o)]))[0], 1])
        at = at + d * size / rows; a += turn / rows
    f = [t for r in range(rows) for k in range(sides) for t in ((r * sides + k, (r + 1) * sides + (k + 1) % sides, r * sides + (k + 1) % sides), (r * sides + k, (r + 1) * sides + k, (r + 1) * sides + (k + 1) % sides))]
    put(v, n, np.array(c), bone, np.array(f)[:, ::-1] if np.linalg.det(np.stack([x, y, z])) > 0 else f)
bone_c = rgb("efe6c6")
for s, n in ((1, "n"), (-1, "f")):
    E, K, g = B["fore_" + n], B["shin_" + n], ARM[s]
    for i in range(3): spike("fore_" + n, E + V(-3 - i * 1.0, 1.5 - i * 3.2, 0) * g, V(-1, .55 - i * .5, .1 * s), V(0, 1, 0), (13 - i * 3) * g, 2.0 * g, back * .8, bone_c * .9, .5, 5, 4)
    for i in range(2): spike("shin_" + n, K + V(2, -4 + i * 3, 1 * s), V(.55, -.8 + i * .4, .1 * s), V(-1, 0, 0), 8 - i * 2, 1.6, back * .8, bone_c * .85, .4, 5, 3)
    for i, (x, y, z) in enumerate([(66, 26.5, 9.5), (57, 30.5, 15), (48, 33.5, 19)]): spike("head", V(x, y, z * s), V(-.35, .85, .35 * s), V(-1, 0, 0), 5.5 + 1.8 * i, 1.7, back * .7, bone_c * .9, .5, 5, 3)
if toad:      # szarvak: a közelebbi letörve, a hegye hiányzik
    for s, size in ((1, 31), (-1, 43)): spike("head", V(50, 27, 15 * s), V(-.35, .8, .5 * s), V(-1, -.1, 0), size, 6.6, back * .7, bone_c * .95, 1.25, 9, 9)
    for i in range(4):
        for s in (1, -1): spike("chest" if i < 2 else "waist", V(13 - i * 11, 24 - i * 2.2, (15 + i) * s), V(-.5, .75, .5 * s), V(-1, 0, 0), 10 - i, 2.8, back * .8, bone_c * .85, .6, 6, 3)
if old:       # harcsabajusz az állán, és egy megmaradt szarvcsonk
    for i in range(9):
        a = (i - 4) / 4; spike("jaw", V(77 - 19 * a * a, -18, 17 * a), V(-.12 - .2 * (i % 2), -1, .22 * a), V(-1, 0, 0), rng.uniform(21, 33) - 7 * abs(a), 1.9, mid * .55, rgb("cfc4ac"), rng.uniform(.5, 1.0), 5, 6)
    spike("head", V(47, 29, -15), V(-.5, .8, -.4), V(-1, 0, 0), 20, 4.4, back * .8, bone_c * .85, .9, 7, 6)
# Kacsakagylók telepedtek a vállára és a farka tövére.
SHELLS = [(2, 31, 9, 1.0), (7, 32, 6, .7), (-3, 28, 12, .8), (-2, 32, 5, .55), (-52, 6.5, 6, .7), (-58, 7, 5, .55), (-49, 4, 8, .5), (10, 27, -13, .8), (4, 30, -10, .6)]
if toad or eel: SHELLS = []
if old:       # csoportokban, a bőrén ülve
    SHELLS = []; top_ = ids[:, 0]
    for b_, x, y, z, many in (("chest", -12, 56, 2, 9), ("chest", 8, 44, 10, 6), ("waist", -24, 20, 8, 4), ("head", 38, 27, 12, 4), ("upper_n", 12, 2, 28, 3), ("tail", -56, 6, 5, 3), ("thigh_n", -46, -8, 24, 3)):
        mine = np.flatnonzero((top_ == names.index(b_)) & (ws[:, 0] > .6)); mine = mine[np.argsort(np.linalg.norm(P[mine] - V(x, y, z), axis=1))]
        for i in range(many): k = mine[min(len(mine) - 1, i * 17)]; SHELLS.append((*P[k], rng.uniform(.6, 1.35), b_, nrm[k]))
for x, y, z, q, *own_ in SHELLS:
    b_, d_ = own_ if own_ else ("tail" if x < -40 else "chest", unit(V(0, y - (0 if x < -40 else 12), z))); v = []; n_ = []; c = []; u_, w_, h_ = frame(d_, V(1, 0, 0))
    for r_, (rad, up) in enumerate([(4.2, -1.5), (3.4, 1.6), (1.9, 3.4), (1.2, 1.6)]):
        for k in range(8):
            o = 2 * np.pi * k / 8; e = w_ * np.cos(o) + h_ * np.sin(o); v.append(V(x, y, z) + (e * rad * (1 + .12 * (k % 2)) + d_ * up) * q); n_.append(e if r_ < 3 else -e); c.append(np.r_[rgb("cfc6ae") * (.55 + .2 * r_ if r_ < 3 else .25) * (1 - .18 * (k % 2)), 1])
    put(v, n_, np.array(c), b_, np.array([t for r_ in range(3) for k in range(8) for t in ((r_ * 8 + k, r_ * 8 + (k + 1) % 8, (r_ + 1) * 8 + (k + 1) % 8), (r_ * 8 + k, (r_ + 1) * 8 + (k + 1) % 8, (r_ + 1) * 8 + k))]))
# A nyelv hálója.
v = []; n_ = []; c = []; bi = []; bw = []; R_ = 13
for r_ in range(R_ + 1):
    t = r_ / R_; at = V(45 + 34 * t, -8.4 - 4.2 * t, 0); wide = 5.6 * (1 - t ** 3) ** .6 + .3; high = 2.1 * (1 - t) + .5; q = np.clip((at[0] - 47) / 8, 0, 3); lo = int(q); fr = q - lo; fr = np.clip((fr - .3) / .4, 0, 1)
    for k in range(10):
        o = 2 * np.pi * k / 10; groove = -.7 * high * np.exp(-(np.cos(o) / .22) ** 2) * (np.sin(o) > 0)
        v.append(at + V(0, np.sin(o) * high + groove, np.cos(o) * wide)); n_.append(unit(V(.1, np.sin(o) * wide, np.cos(o) * high)))
        c.append(np.r_[mix(rgb("c23a58")[None], rgb("ff9aa6")[None], np.array([.25 + .75 * t]))[0] * (.75 + .25 * (np.sin(o) > 0)) * (1 - .3 * (groove < -.3)), 1])
        bi.append([names.index(f"tongue{lo}"), names.index(f"tongue{min(3, lo + 1)}"), 0, 0]); bw.append([1 - fr, fr, 0, 0])
put(v, n_, np.array(c), (np.array(bi), np.array(bw)), np.array([t for r_ in range(R_) for k in range(10) for t in ((r_ * 10 + k, r_ * 10 + (k + 1) % 10, (r_ + 1) * 10 + (k + 1) % 10), (r_ * 10 + k, (r_ + 1) * 10 + (k + 1) % 10, (r_ + 1) * 10 + k))]))
for b, r, w, d, size, fat in CLAWS: spike(b, r, w, d, size, fat, rgb("3a2a2c"), rgb("fff6d8") if size > 12 else rgb("a99f86"), 1.05 if size > 12 else .8, 7 if size > 12 else 5, 7 if size > 12 else 3, .62 if size > 12 else 1)
# Fogak: szabálytalan, hosszú tűk; az alsó agyarak a felső ajak fölé érnek.
def along(line, t):
    q = np.array([p for p in line[::-1][:-0 or None]] ); q = np.concatenate([np.array(line) * V(1, 1, 1), np.array(line[::-1][1:]) * V(1, 1, -1)]); s = t * (len(q) - 1); i = min(int(s), len(q) - 2)
    return q[i] + (q[i + 1] - q[i]) * (s - i)
for i in range(23):
    t = .1 + .8 * (i + rng.uniform(-.25, .25)) / 22; p = along(UP, t); out_ = unit(V(p[0] - 56, 0, p[2]))
    size = rng.uniform(5.5, 10) + (5 if i in (6, 10, 16) else 0)
    if old and i % 5 in (1, 2): continue       # kihullott
    spike("head", p + V(0, .2, 0) - out_ * .6, V(0, -1, 0) + out_ * .12 + rng.normal(0, .1, 3), -out_, size, 1.45, rgb("8d6a5a"), rgb("f7f1da"), .45, 5, 4)
for i in range(21):
    t = .14 + .72 * (i + rng.uniform(-.25, .25)) / 20; p = along(JAW, t); out_ = unit(V(p[0] - 56, 0, p[2]))
    size = rng.uniform(6, 11) + (9 if i in (4, 8, 13, 16) else 0)
    if old and i % 5 in (0, 2): continue
    spike("jaw", p + V(0, 2.8, 0) + out_ * .8, V(0, 1, 0) + out_ * .3 + rng.normal(0, .1, 3), -out_, size, 1.6 + (.5 if size > 14 else 0), rgb("8d6a5a"), rgb("f7f1da"), .5, 5, 4)
# Szemek: üveges gömb, apró pupillával. A gyűrűket a shader a vörös csatornából ismeri föl: az íriszek vöröse csak fff... és 7f... (zöldes) vagy c8... (vöröses) lehet.
IRIS = S.get("iris", ("fff3a8", "7fae3a") if claw else ("ffd27a", "c8541e"))
for s in (1, -1):
    c0 = V(58.2, 19.4, 16.2 * s); look = unit(V(.72, -.02, .70 * s)); R = 7.3; v = []; n = []; c = []; U, W_ = 20, 12
    x, y, z = frame(look, V(0, 1, 0))
    for r in range(W_ + 1):
        a = np.pi * r / W_
        for k in range(U):
            o = 2 * np.pi * k / U; e = x * np.cos(a) + (y * np.cos(o) + z * np.sin(o)) * np.sin(a); v.append(c0 + e * R); n.append(e)
            up = np.cos(o) * np.sin(a); side = np.sin(o) * np.sin(a)
            ir = rgb(IRIS[0]); q = np.clip(a / 1.25, 0, 1)
            tone = mix(ir[None], rgb(IRIS[1])[None], np.array([q ** 1.6]))[0] * (1 - .75 * np.clip((a - .95) / .5, 0, 1))
            if S.get("blind") and s > 0: tone = mix(rgb("dfe4e2")[None], rgb("8f9a9c")[None], np.array([q ** 2.4]))[0] * (.94 + .06 * np.sin(o * 3 + a * 9)); c.append(np.r_[tone, .7]); continue
            c.append(np.r_[(tone), 0.0])
    f = [t for r in range(W_) for k in range(U) for t in ((r * U + k, r * U + (k + 1) % U, (r + 1) * U + (k + 1) % U), (r * U + k, (r + 1) * U + (k + 1) % U, (r + 1) * U + k))]
    f = np.array(f); vv = np.array(v); t0 = f[U * 14]; nn = np.cross(vv[t0[1]] - vv[t0[0]], vv[t0[2]] - vv[t0[0]])
    if nn @ (vv[t0[0]] - c0) > 0: f = f[:, ::-1]
    eye = "eye_n" if s > 0 else "eye_f"; put(v, n, np.array(c), eye, f)
    # Függőleges pupilla: mandula alakú lap a gömb felszínén.
    v = [c0 + x * R * 1.03]; v += [c0 + unit(x + y * .62 * np.sin(o) + z * .17 * np.cos(o) * abs(np.cos(o)) ** .4) * R * 1.03 for o in np.linspace(0, 2 * np.pi, 24, endpoint=False)]
    if S.get("blind") and s > 0: inky = [.60, .64, .66, 1.]       # tejfehér hályog: a pupillája alig látszik
    else: inky = [.02, .02, .035, 0.]
    put(v, np.tile(look, (25, 1)), np.tile(inky, (25, 1)), eye, np.array([(0, 1 + k, 1 + (k + 1) % 24) for k in range(24)]))

# ------------------------------------------------------------ uszonyok: szakadozott hártyák a sugarak között
def sheet(bone, a, b, notch, kind_, rows=6, cols=5, tear=0.0):
    a, b = np.array(a, float), np.array(b, float)
    def on(line, t): s = t * (len(line) - 1); i = min(int(s), len(line) - 2); return line[i] + (line[i + 1] - line[i]) * (s - i)
    v = []; c = []
    for r in range(rows + 1):
        for k in range(cols + 1):
            u = k / cols; reach = 1 - notch * np.sin(np.pi * u) ** .8 - tear * rng.uniform(0, 1) * (0 < k < cols); t = r / rows * reach
            p = on(a, t) * (1 - u) + on(b, t) * u; v.append(p)
            ray = 1 - np.sin(np.pi * u) ** .5; q = r / rows
            if kind_ == "bor": base = mix(mid[None], flesh[None], np.array([.5]))[0] * .6
            else: base = mix(fin_a[None], fin_b[None], np.array([q ** 1.3]))[0] * (.62 + .5 * q)
            base = base * (1 - .35 * ray) * (1 + .12 * np.sin(q * 26 + u * 5)); c.append(np.r_[np.clip(base, 0, 1), 1 - .0])
    v = np.array(v); f = []
    for r in range(rows):
        for k in range(cols):
            i = r * (cols + 1) + k; f += [(i, i + cols + 1, i + 1), (i + 1, i + cols + 1, i + cols + 2)]
    f = np.array(f); nn = unit(np.cross(v[f[len(f) // 2][1]] - v[f[len(f) // 2][0]], v[f[len(f) // 2][2]] - v[f[len(f) // 2][0]]) + 1e-9)
    put(v, np.tile(nn, (len(v), 1)), np.array(c), bone, f)   # a hátlapja is látszik (cull_disabled)
def ray(bone, line, fat, tone=None):
    line = [np.array(p, float) for p in line]
    way = line[-1] - line[0]; b = line[len(line) // 2] - (line[0] + line[-1]) / 2; b = b if np.linalg.norm(b) > .1 else V(0, 0, 1)
    spike(bone, line[0], line[1] - line[0], -b, np.linalg.norm(way) * 1.04, fat, back * .7, bone_c * .8 if tone is None else tone, np.arccos(np.clip(unit(line[1] - line[0]) @ unit(line[-1] - line[-2]), -1, 1)), 5, 5)
for b, l1, l2, notch, k in WEBS: sheet(b, l1, l2, notch, k, 5, 4)
def fan(bone_of, roots, tips, notch=.3, tear=.12, fat=1.3, bend=V(-3, 2, 0)):
    lines = [[r, (r + t) / 2 + bend, t] for r, t in zip(roots, tips)]
    for i, l in enumerate(lines):
        ray(bone_of(i), l, fat)
        if i: sheet(bone_of(i), lines[i - 1], l, notch, "uszo", 7, 6, tear)
top = lambda x: 5.5 + 27.5 * np.sin(np.clip(((x + 46) / 74 - .02) * 1.25, 0, 1) * np.pi * .62) ** 1.4 - 1
def high_(x):   # a hát vonala: a púposnál és a kövérnél a háló tetejéről mérve
    if not (old or toad): return top(x)
    near_ = (np.abs(verts[:, 0] - x) < 3) & (np.abs(verts[:, 2]) < 4) & (verts[:, 1] > 0); return verts[near_, 1].max() - 2.0
xs = np.linspace(-36, 25, 8); tall = [12, 19, 25, 31, 33, 29, 21, 12] if claw else [13, 24, 36, 44, 41, 32, 22, 12]
tall = S.get("sail", tall); LEAN = S.get("lean", .78); CUT = S.get("sail_tear", (.34, .16))
fan(lambda i: "pelvis" if xs[i] < -28 else "waist" if xs[i] < -10 else "chest", [V(x, high_(x), 0) for x in xs], [V(x - h * LEAN, high_(x) + h * (.72 if LEAN == .78 else 1.5 - LEAN), 0) for x, h in zip(xs, tall)], *CUT, S.get("sail_fat", 1.5), V(-1, 3.5, 0))
line_y = lambda x: .5 + 7 * np.sin((-45 - x) / 23 * .42)
for side, high in ((1, 1.0), (-1, .72)):   # végigfutó úszószegély fölül és alul, a végén levél alakú vitorla
    xs = np.linspace(-66 if side > 0 else -92, -226, 13 if side > 0 else 11); u = np.linspace(0, 1, len(xs))
    tall = (7 + 9 * np.sin(u * 2.4) + 24 * np.exp(-((u - .84) / .13) ** 2)) * high * S.get("ribbon", 1.0)
    if toad: xs = np.linspace(-58 if side > 0 else -72, -108, 6 if side > 0 else 5); u = np.linspace(0, 1, len(xs)); tall = (7 + 13 * u) * high
    if old: tall = tall * np.where(rng.random(len(xs)) < .35, S["rag"], 1.0)
    fan(lambda i: tail_bone(xs[i]), [V(x, line_y(x) + side * (max(0, 6.8 - 6.2 * (-45 - x) / 184) if not toad else max(0, 10 - 10 * (-45 - x) / 46)), 0) for x in xs], [V(x - h * .75, line_y(x) + side * (h + 5.5 - 5 * (-45 - x) / 184), 0) for x, h in zip(xs, tall)], *((.3, .14) if not old else (.55, .5)), .95, V(-1, side * 1.5, 0))
for s, n in ((1, "n"), (-1, "f")):
    an = np.linspace(-.5, 1.25, 5); ln = [17, 25, 31, 29, 20]
    fan(lambda i: "ear_" + n, [V(33 + i * .8, 6 + i * 4, (17.5 - i * .8) * s) for i in range(5)], [V(33 - np.cos(a) * l * .86, 8 + i * 3 + np.sin(a) * l * .9, (19 + l * .52) * s) for i, (a, l) in enumerate(zip(an, ln))], .36, .12, 1.3, V(0, 1, 2.5 * s))
    E, W = B["fore_" + n], B["hand_" + n]; w = unit(W - E); o = unit(V(-.75, -.62, .1 * s)); g = ARM[s]
    fan(lambda i: "fore_" + n, [E + w * (1 + i * 6.0 * (1 + (g - 1) * .3)) + o * 3.6 * g for i in range(5)], [E + w * (-5 + i * 6.2) + o * (17 - abs(i - 1.4) * 3.2) * (.6 + .4 * g) for i in range(5)], .34, .1, 1.1, -w * 1.5)
    K, F = B["shin_" + n], B["foot_" + n]; w = unit(F - K); o = unit(V(.1, 1, .25 * s))
    fan(lambda i: "shin_" + n, [K + w * (13 + i * 6) + o * 2.5 for i in range(4)], [K + w * (18 + i * 6.5) + o * (13 - abs(i - 1) * 2.6) for i in range(4)], .34, .1, .9, V(0, 0, 0))
# Hínárrongy a csípőjén.
MANY = S.get("strands", 26); SKIRT = S.get("skirt", (9.8, 12.6))
for i in range(MANY):
    a = 2 * np.pi * i / MANY; p = V(-31 + 1.5 * np.cos(a), -3 + np.cos(a) * SKIRT[0], np.sin(a) * SKIRT[1]); l = rng.uniform(12, 25) * (1.15 if np.cos(a) < 0 else .8); w = rng.uniform(2.6, 4.2); h = rng.uniform(-5, 1)
    e = V(-np.sin(a) * 0 + 1, 0, 0) * w * .5 + V(0, -np.sin(a), np.cos(a)) * w * .5; o = V(0, np.cos(a), np.sin(a)); d = unit(V(-.35, -.9, 0) + o * .35)
    line = [p, p + d * l * .5 + o * 1.5, p + d * l + V(h, 0, 0)]; v = []; c = []
    for r in range(5):
        t = r / 4; q = line[0] * (1 - t) ** 2 + 2 * line[1] * t * (1 - t) + line[2] * t * t; wd = (1 - t ** 2.2) + .05
        tone = mix(rgb("26331f")[None], rgb("6c7a3a")[None], np.array([t]))[0] * rng.uniform(.8, 1.1)
        v += [q - e * wd, q + e * wd]; c += [np.r_[tone, 1], np.r_[tone * .8, 1]]
    f = np.array([t for r in range(4) for t in ((2 * r, 2 * r + 1, 2 * r + 3), (2 * r, 2 * r + 3, 2 * r + 2))]); v = np.array(v); nn = unit(np.cross(v[1] - v[0], v[3] - v[0]))
    put(v, np.tile(nn, (10, 1)), np.array(c), "pelvis", f)

# Pikkelyek: a testrész tengelye mentén futó helyük (q), a két vetület aránya, hol és mekkorák.
skin = len(verts); seat = np.zeros((sum(count), 3)); share = np.zeros((sum(count), 2)); share[:, 0] = 1; cover = np.zeros((sum(count), 2)); cover[:, 1] = 1
top_bone = np.array(names)[ids[:, 0]]; solid = smooth(.62, .97, ws[:, 0])
axis = {}
for n in ("n", "f"):
    axis.update({"upper_" + n: B["fore_" + n] - B["upper_" + n], "fore_" + n: B["hand_" + n] - B["fore_" + n], "thigh_" + n: B["shin_" + n] - B["thigh_" + n], "shin_" + n: B["foot_" + n] - B["shin_" + n], "foot_" + n: B["toes_" + n] - B["foot_" + n]})
    for k in ("hand_", "grip_", "tip_"): axis[k + n] = axis["fore_" + n]
    axis["toes_" + n] = axis["foot_" + n]
#          mennyire borítja, mekkora pikkelyek
AMOUNT = dict(upper=(.75, 1.0), fore=(1.0, 1.25), hand=(.95, .8), grip=(.85, .62), tip=(.7, .55), thigh=(.8, 1.15), shin=(1.0, 1.0), foot=(.95, .7), toes=(.8, .55), chest=(.75, 1.3), waist=(.6, 1.1), pelvis=(.8, 1.1), tail=(.95, 1.2), neck=(.7, .9), head=(.7, .75), jaw=(.45, .6))
for i in range(skin):
    b = top_bone[i]; way = unit(axis.get(b, V(-1, 0, 0))); x, y, z = frame(way, V(0, 1, 0) if abs(way[1]) < .95 else V(1, 0, 0)); p = verts[i]; m = nrm[i]
    seat[i] = (p @ x, p @ y, p @ z); a, c_ = (m @ y) ** 2, (m @ z) ** 2; share[i] = (c_ / (a + c_ + 1e-6), 0)
    amount, size = AMOUNT.get(b.split("_")[0].rstrip("0123456789"), (0, 1)); outer = smooth(-.55, .25, m[1] + .25 * abs(m[2]))
    cover[i] = (amount * outer * solid[i], size)
# Foltokban ritkul, a szája körül és a hasán sima.
patch = smooth(-.55, .05, wave(verts, .11, 21)); mouthy = smooth(2.0, 7.0, np.abs(mouth)); cover[:skin, 0] *= (.35 + .65 * patch) * np.where(verts[:, 0] > 40, mouthy, 1)
v = np.concatenate(out["v"]).astype("<f4"); n = np.concatenate(out["n"]).astype("<f4"); c = np.clip(np.concatenate(out["c"]), 0, 1).astype("<f4")
b = np.concatenate(out["b"]).astype("<i4"); w = np.concatenate(out["w"]).astype("<f4"); f = np.concatenate([out["f"][0][:, ::-1] if False else out["f"][0]] + out["f"][1:]).astype("<i4")
# A koponya nyújtása: a nyaktól előre mindent (csontot, fogat, szemet) együtt visz; a karok, a tegez és a törzs helyben marad.
turn_ = np.diag(S.get("head", (1., 1., 1.))); base_ = V(33, 12, 0); move_ = base_ + V(*S.get("shift", (0, 0, 0))) - turn_ @ base_; mouth_at = np.r_[turn_.diagonal(), move_]
if "head" in S:
    LEFT, RIGHT = S.get("neck", (18, 38)); round_ = [n.startswith("eye") for n in names]
    soft = lambda p: smooth(LEFT, RIGHT, p[:, 0])[:, None]; warp = lambda p: p + soft(p) * (p @ turn_ + move_ - p)
    arm_ = np.array([n.split("_")[0] in ("upper", "fore", "hand", "grip", "tip") or n.startswith("tail") for n in names]); free = 1 - (arm_[b] * w).sum(1, keepdims=True)
    free[:skin][((raw.get("quiver", np.full(skin, 99.)) < 1) | (raw.get("strap", np.full(skin, 99.)) < 1)) & (verts[:, 0] < 22)] = 0
    J = np.stack([(warp(v + .5 * e) - warp(v - .5 * e) - e) * free + e for e in np.eye(3)], 1)          # a normálokhoz
    new = v + (warp(v) - v) * free; fresh = np.linalg.solve(J, n[..., None])[..., 0]; fresh /= np.maximum(np.linalg.norm(fresh, axis=1, keepdims=True), 1e-6)
    ball = np.array(round_)[b[:, 0]]                                                                 # a szemgolyó gömb marad
    for k in ("eye_n", "eye_f"): mine = b[:, 0] == names.index(k); mine[:skin] = False; new[mine] = v[mine] + warp(BONES[k][None])[0] - BONES[k]; fresh[mine] = n[mine]
    v, n = new.astype("<f4"), fresh.astype("<f4")
    for k in names:
        if k in ("neck", "head", "jaw") or k[:3] in ("ear", "eye") or k.startswith("tongue"): BONES[k] = warp(BONES[k][None])[0]
# A test lapjainak körüljárása a normálokhoz igazodjon (kifelé nézve az óramutató járása szerint, ahogy a Godot várja).
q = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); bad = (q * (n[f[:, 0]] + n[f[:, 1]] + n[f[:, 2]])).sum(1) > 0; f[bad] = f[bad][:, ::-1]
more = {} if "head" not in S else dict(mouth=list(map(float, mouth_at)), case=list(map(float, CASE)), out=OUT)
head = json.dumps(dict(points=len(v), faces=len(f), **more, lip=[list(map(float, p)) for p in UP], bones=[[k, *map(float, BONES[k])] for k in names])).encode()
with open(sys.argv[2], "wb") as out_:
    out_.write(struct.pack("<I", len(head)) + head)
    for a in (v, n, c, b, w, seat.astype('<f4'), np.c_[share[:, 0], cover[:, 0]].astype('<f4'), np.c_[cover[:, 1], cover[:, 1]].astype('<f4'), f): out_.write(a.tobytes())
print("csúcs", len(v), "összes háromszög", len(f))
