"""A kuprit flaska képe: lapokkal határolt, kifúrt kristály, sugárkövetéssel, domborzattal. Három kép és egy térkép készül:
ures (üres üreg), tele (vérrel), felszin (ahol fölülről a vér tükrére látni), terkep (R: az üreg elülső, G: a hátsó falának magassága, B: hol látszik az üreg).
A játék shadere ezekből rakja össze a mozgó vért.

python3 kuprit.py KIMENETI_MAPPA [MAGASSÁG]   # alapból 1440; 4096 = a 4K-s mester
"""
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter

H = int(sys.argv[2]) if len(sys.argv) > 2 else 1440
W = H * 304 // 360
S = 1 if H > 3000 else 2


def unit(v):
    return v / np.maximum(1e-6, np.linalg.norm(v, axis=-1, keepdims=True))


def U(v):
    return unit(np.asarray(v, float))


def noise(p, f, seed):
    """Sima térbeli zaj, 0..1."""
    # Magonként elforgatva, hogy ne látsszon a zaj rácsa.
    turn, _ = np.linalg.qr(np.random.default_rng(900 + seed).normal(size=(3, 3)))
    q = (p @ turn) * f + 50
    i = np.floor(q).astype(np.int64)
    u = q - i
    u = u * u * (3 - 2 * u)
    o = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                h = ((i[..., 0] + a) * 374761393 + (i[..., 1] + b) * 668265263 + (i[..., 2] + c) * 2147483647 + seed * 974634533) & 0x7fffffff
                h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
                h = (h ^ (h >> 16)) / 0x7fffffff
                o = o + h * (u[..., 0] if a else 1 - u[..., 0]) * (u[..., 1] if b else 1 - u[..., 1]) * (u[..., 2] if c else 1 - u[..., 2])
    return o


def fbm(p, f, s):
    return noise(p, f, s) * .55 + noise(p, f * 2.1, s + 1) * .28 + noise(p, f * 4.3, s + 2) * .17


def cells(p, f, seed):
    """Apró, szögletes kristályszemcsék: a legközelebbi mag távolsága a szomszédjáéhoz képest, és a mag saját fénye."""
    turn, _ = np.linalg.qr(np.random.default_rng(700 + seed).normal(size=(3, 3)))
    q = (p @ turn) * f + 50
    i = np.floor(q).astype(np.int64)
    one, two, tone = np.full(len(p), 9.), np.full(len(p), 9.), np.zeros(len(p))
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                k = i + [a, b, c]
                h = (k[:, 0] * 73856093 ^ k[:, 1] * 19349663 ^ k[:, 2] * 83492791 ^ seed * 2654435) & 0x7fffffff
                h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
                d = ((k + np.stack([(h & 1023) / 1023, (h >> 10 & 1023) / 1023, (h >> 20 & 1023) / 1023], -1) - q) ** 2).sum(-1)
                near = d < one
                two = np.where(near, one, np.minimum(two, d))
                tone = np.where(near, (h >> 5 & 255) / 255, tone)
                one = np.where(near, d, one)
    return np.sqrt(two) - np.sqrt(one), tone


def prism(n, r, y0, y1, turn=0., taper=0.):
    sides = [U((np.cos(a), taper, np.sin(a))) for a in [turn + k * 2 * np.pi / n for k in range(n)]]
    return [(m, r + m[1] * (y0 + y1) / 2) for m in sides] + [(np.array([0, 1., 0]), y1), (np.array([0, -1., 0]), -y0)]


# A test egy nőtt kupritkristály: ferde tetejű tömb, elöl nagy háromszöglappal, két ránőtt darabbal. A lapok a néző szemszögéből vannak megadva:
# (x, y) egy 500 x 550-es rajzlapon, z a néző felé.
TILT = np.radians(9)
UP, FW = np.array([0, np.cos(TILT), -np.sin(TILT)]), np.array([0, -np.sin(TILT), -np.cos(TILT)])


def at(x, y, z=0.):
    return np.array([(x - 250) * .00245, (290 - y) * .00235 - .19, z])


def face(a, b, c, inside, pick):
    """Lap három ponton át; pick: mennyire fedi a lila patina (0 tiszta, 1 teljesen)."""
    n = U(np.cross(b - a, c - a))
    if n @ (inside - a) > 0:
        n = -n
    return (n[0] * np.array([1., 0, 0]) + n[1] * UP - n[2] * FW, n @ a, pick)


def rim(points, inside, tilt, pick):
    """A körvonal oldallapjai, hátrafelé szűkülve."""
    out = []
    for k, (x, y) in enumerate(points):
        a, b = at(x, y), at(*points[(k + 1) % len(points)])
        mid = (a + b) / 2
        out.append(face(a, b, mid + (inside - mid) * tilt + [0, 0, -.4], inside, pick))
    return out


def body():
    # A csúcsban négy lap találkozik: a ferde felső sáv, a nagy háromszög, és lent két sötétvörös lap.
    top, left, right, low, foot = at(238, 205, .47), at(85, 136, .36), at(462, 146, .36), at(380, 405, .42), at(130, 420, .27)
    c = at(250, 290)

    def on(a, b, x, y):
        n, q = np.cross(a - top, b - top), at(x, y)
        q[2] = top[2] - ((q - top)[:2] @ n[:2]) / n[2]
        return q
    e1, e2, ridge = on(left, foot, 52, 130), on(left, foot, 72, 400), on(left, right, 300, 90)
    return [face(top, left, right, c, .58), face(top, right, low, c, .66), face(top, left, foot, c, .05), face(top, low, foot, c, .0),
            face(left, ridge, at(290, 52, ridge[2] - .14), c, .22), face(e1, e2, at(18, 170, e1[2] - .16), c, .84),
            face(right, low, at(474, 300, .10), c, .10), (FW, .45, .5)] + rim(
                [(18, 150), (30, 122), (62, 100), (290, 52), (440, 73), (466, 105), (474, 300), (446, 500), (330, 527), (130, 421), (52, 376)], c, .22, .25)


def grown(points, front, back, picks):
    """Ránőtt darab: körvonal és a megadott elülső lapok."""
    c = at(*np.mean(points, 0), (front[0][0][2] + back) / 2)
    return [face(at(*f[0][:2], f[0][2]), at(*f[1][:2], f[1][2]), at(*f[2][:2], f[2][2]), c, k) for f, k in zip(front, picks)] + [(FW, -back, .5)] + rim(points, c, .15, .5)


BODY = body()
RIGHT = grown([(447, 243), (471, 205), (484, 268), (480, 396), (447, 500), (402, 512), (384, 403)],
              [((447, 243, .34), (384, 403, .445), (447, 490, .33)), ((468, 215, .25), (466, 420, .25), (484, 300, .06))], -.2, (.97, .70))
BACK = grown([(40, 124), (96, 27), (168, 18), (203, 44), (205, 120), (90, 160)],
             [((70, 110, .12), (190, 100, .12), (180, 30, .02)), ((62, 120, .12), (108, 34, .05), (40, 120, .0))], -.35, (.22, .9))
# k = kristály, v = arany, p = parafa
PARTS = [('K', BODY), ('K', RIGHT), ('K', BACK), ('k', prism(8, .175, .25, .73, .2)), ('k', prism(8, .245, .67, .77, .35)), ('v', prism(20, .205, .405, .50)),
         ('p', prism(14, .135, .75, .92, .1, .12))]
KEY = U((-.55, .75, .62))
PICK = {}
for a, (kind, planes) in enumerate(PARTS):
    PICK[a] = np.array([q[2] for q in planes]) if kind == 'K' else np.random.default_rng(9 + a).random(len(planes)) * .55 + .25
    PARTS[a] = (kind.lower(), [(q[0], q[1]) for q in planes])
GLASS = {a for a in range(3)}
BODY_PLANES = PARTS[0][1]


def env(d):
    """A szoba: nagy lágy fény balról fentről, meleg ablak jobbról, hideg perem hátulról."""
    def lamp(v, k, s):
        return s * np.exp(k * (np.clip(d @ U(v), -1, 1) - 1))[..., None]
    c = np.array([.035, .03, .04]) + (d[..., 1:2] * .5 + .5) * np.array([.10, .095, .13])
    c = c + lamp((-.55, .75, .62), 34, 3.0) * [1, .97, .93] + lamp((-.2, .5, .9), 7, .22) * [1, .95, .92] + lamp((.9, .15, .35), 24, 1.0) * [1, .72, .5]
    return c + lamp((.3, -.5, -.8), 9, 1.1) * [1, .55, .5] + lamp((-.9, 0, -.5), 14, 1.5) * [.7, .8, 1] + lamp((.25, .85, -.5), 10, 2.0) * [1, .85, .8]


def enter(planes, o, d):
    N = np.array([n for n, _ in planes])
    D = np.array([r for _, r in planes])
    dn = d @ N.T
    on = D - o @ N.T
    par = np.abs(dn) < 1e-7
    t = on / np.where(par, 1, dn)
    a = np.where((dn < 0) & ~par, t, -1e9)
    i = a.argmax(-1)
    near = np.where((par & (on < 0)).any(-1), 1e9, a.max(-1))
    return near, np.where((dn > 0) & ~par, t, 1e9).min(-1), i


def leave(N, D, p, d, skip):
    dn = d @ N.T
    t = np.where(dn > 1e-7, np.maximum((D - p @ N.T) / np.where(np.abs(dn) < 1e-9, 1e-9, dn), 0), 1e9)
    row = np.arange(len(t))
    t[row, skip] = 1e9
    i = t.argmin(-1)
    return t[row, i], i


def border(N, D, p, i):
    """Milyen messze van a legközelebbi él, és melyik lap van a túloldalán."""
    turn = np.sqrt(np.maximum(1 - (N @ N.T) ** 2, 1e-3))
    s = (D - p @ N.T) / turn[i]
    row = np.arange(len(s))
    s[row, i] = 9
    j = s.argmin(-1)
    return s[row, j], j


def relief(p, n, i, e, which):
    """A kristály felszínének magassága: növekedési lépcsők, maratott gödrök, szemcse, karcok, és lepattant darabkák az élek mentén."""
    t = unit(np.cross(n, U((.3, .9, .2))))
    b = np.cross(n, t)
    q = np.random.default_rng(70 + which).random((64, 4))[i]
    u, v = (p * t).sum(-1), (p * b).sum(-1)
    a = q[:, 0] * 6.28
    g, w = u * np.cos(a) + v * np.sin(a), -u * np.sin(a) + v * np.cos(a)
    wob = fbm(p, 6, 80) - .5
    st = (g + wob * .09 + np.abs(w) * .35) * (26 + 22 * q[:, 1])
    f = st - np.floor(st)
    where = np.clip(fbm(p, 4, 83) * 2.6 - .9, 0, 1)
    step = (1 - np.clip(f * 6, 0, 1)) * where
    pit = np.clip(noise(p, 46, 86) - .60, 0, 1) ** .7 * 1.5 + np.clip(noise(p, 105, 87) - .66, 0, 1) * 1.3
    scratch = np.exp(-((((g * 5.3 + w * .8 + .12 * wob + q[:, 2]) % 1) - .5) / .010) ** 2) * (noise(p, 7, 92) > .60)
    chip = np.clip((.060 * noise(p, 30, 95) ** 2.6 - e) / .008, 0, 1) * (.5 + .5 * fbm(p, 60, 97))
    # A csiszolt, tiszta lapok simák, hogy bele lehessen látni; a patinásak érdesek.
    rough = (.16 + .62 * np.clip(PICK[which][i] * 1.5 - .45, 0, 1))
    return rough * (-.0034 * step - .0055 * pit + .0013 * fbm(p, 190, 90)) - .0007 * scratch - .010 * chip, pit * rough, chip, step * rough


def bump(height, p, n, h=.0016):
    o = height(p)
    g = np.stack([(height(p + h * np.eye(3)[k]) - o) / h for k in range(3)], -1)
    g -= (g * n).sum(-1, keepdims=True) * n
    return unit(n - np.clip(g, -1.3, 1.3))


# A kivájt üreg: a kristály lapjait követi befelé, szögletesen, fölül a nyakba szűkülő furattal.
# A felszínek sorszáma: 0 üres, 3 csordultig, 4 csak a vér tükre.
HOLE, BORE = np.array([-.01, -.24, .0]), .095
SURFACE = [-9., -.34, -.11, 9., -9.]
LOW, HIGH = -.74, .70
THICK = .088
CAVE = [(n, r - THICK) for n, r in BODY_PLANES]
CAVE_N, CAVE_D = np.array([n for n, _ in CAVE]), np.array([r for _, r in CAVE])


def hollow(p, w):
    """Hol lép be a sugár az üregbe, hol ér a túlsó falához, a furatban jár-e, és melyik lapon lép be (1e9: elkerüli)."""
    near, far, face_ = enter(CAVE, p, w)
    hit = (near < far) & (near > 0)
    t0, t1 = np.where(hit, near, 1e9), np.where(hit, far, -1e9)
    q, v = p[:, ::2] - HOLE[::2], w[:, ::2]
    A, B, C = np.maximum((v * v).sum(-1), 1e-9), (q * v).sum(-1), (q * q).sum(-1) - BORE ** 2
    h = B * B - A * C
    k = np.sqrt(np.maximum(h, 0))
    c0, c1 = (-B - k) / A, (-B + k) / A
    bore = (h > 0) & (p[:, 1] + w[:, 1] * c0 > .10) & (c0 < t0) & (c0 > 0)
    return np.where(bore, c0, t0), np.where(bore, c1, t1), bore, face_


def wall(p, bore, face_):
    """A fal iránya kifelé. Az üreg élei a vájástól kicsit gömbölyűek."""
    e, j = border(CAVE_N, CAVE_D, p, face_)
    n = unit(CAVE_N[face_] + (np.exp(-(np.maximum(e, 0) / .020) ** 1.5) * .75)[:, None] * CAVE_N[j])
    return np.where(bore[:, None], unit((p - HOLE) * [1, 0, 1]), n), np.where(bore, 9, e)


def inside_look(p, w, far, bore, face_, level):
    """Az üreg látványa onnan, ahol a sugár belép: fúrásnyomos fal, a vér teste, felszíne és a pereme."""
    n, seam = wall(p, bore, face_)
    c = np.clip(-(w * n).sum(-1), 0, 1)
    top = SURFACE[level]
    back = p + w * far[:, None]
    m, seam2 = wall(back, bore, leave(CAVE_N, CAVE_D, p + w * 1e-4, w, face_)[1])
    m = -m
    # A fúró körbefutó nyomai a falon.
    ring = np.sin(back[:, 1] * 120 + back[:, 0] * 46 + 5 * noise(back, 6, 200)) * (.3 + .7 * noise(back, 26, 201))
    lam = np.clip(m @ U((-.35, .85, .45)), 0, 1)
    col = np.array([.30, .085, .12]) * (.10 + .95 * lam + .10 * ring)[:, None] * (.75 + .5 * fbm(back, 14, 202))[:, None]
    col += (np.clip(ring - .55, 0, 1) * lam * .55)[:, None] * np.array([1, .62, .68])
    # A hátsó falak élei.
    col += (np.exp(-(seam2 / .010) ** 2) * .20)[:, None] * np.array([1, .55, .60])
    # A nyakon át besütő fény foltja a hátfalon.
    col += (np.exp(-((back - [.10, -.10, -.22]) ** 2).sum(-1) / .016) * .34)[:, None] * np.array([1, .55, .55])
    # Kevés vér mindig marad az alján.
    low = np.maximum(top, -.60)
    wave = low + .004 * (noise(p, 24, 203) - .5)
    fall = np.where(w[:, 1] < -1e-4, (low - p[:, 1]) / np.minimum(w[:, 1], -1e-4), 1e9)
    lit = (p[:, 1] > low) & (fall < far)
    at_ = p + w * np.minimum(fall, 9)[:, None]
    glint = np.exp(-(((at_ - [-.10, low, .10]) / [.10, 1, .045]) ** 2).sum(-1)) * (level != 4)
    edge = np.clip((CAVE_D - at_ @ CAVE_N.T).min(-1) / .10, 0, 1)
    sheet = np.array([.052, .0016, .0026]) * (.55 + .35 * (1 - edge) * (level != 4))[:, None] + glint[:, None] * np.array([1.0, .75, .7])
    col = np.where(lit[:, None] | (level == 4), sheet, col)
    # A vér teste: sűrű és átlátszatlan, majdnem bordófekete. Csak ott élénkebb, ahol vékony rétegben éri a fény.
    body = (p[:, 1] <= wave) & (level != 4)
    thin = np.exp(-far * 9)
    lam2 = np.clip(n @ KEY, 0, 1)
    slow = fbm(p * [1, 2.2, 1], 4, 205)
    blood = np.array([.026, .0007, .0014]) * (.42 + 1.25 * lam2 + .30 * slow)[:, None] + np.array([.16, .003, .004]) * thin[:, None]
    blood += np.array([.035, .0008, .001]) * (np.exp(-(np.minimum(seam, 1) / .05)) * .8)[:, None]
    men = np.exp(-((p[:, 1] - wave) / .007) ** 2)
    col = np.where(body[:, None], blood, col) + (men * (0 if level > 2 else .55 if level else .25))[:, None] * np.array([.80, .035, .035])
    # Az üreg fala a kristály felől: a szélén tükröz, mint a buborék az üvegben.
    edge = .04 + .96 * (1 - c) ** 3.2
    ref = env(w + 2 * c[:, None] * n)
    col = col * (1 - .75 * edge)[:, None] + ref * (edge * .62)[:, None] * np.array([1, .66, .72])
    # Az üreg elülső élei: vékony, tört fénycsíkok.
    line = np.exp(-((seam - .004) / .0055) ** 2) * (.35 + .9 * noise(p, 30, 210))
    return col + (line * .42)[:, None] * np.array([1, .66, .70])


def crystal(N, D, p, d, i, level, which, shade):
    full = min(level, 3) / 3
    flat = N[i]
    e, j2 = border(N, D, p, i)
    n = bump(lambda q: relief(q, flat, i, border(N, D, q, i)[0], which)[0], p, flat)
    _, pit, chip, step = relief(p, flat, i, e, which)
    # Kopott élek: a két lap között gömbölyűn fordul át.
    n = unit(n + (np.exp(-(e / .011) ** 1.4) * .62)[:, None] * N[j2])
    n = np.where(((n * d).sum(-1) > -.05)[:, None], flat, n)
    c = np.clip(-(d * n).sum(-1), 0, 1)
    f0 = .135
    shine = env(d + 2 * c[:, None] * n) * ((f0 + .45 * (1 - c) ** 5) * (.45 + .55 * shade) * (1 - .6 * np.clip(flat[:, 1] * 3 - 1.9, 0, 1)))[:, None]
    # Befelé simább felületen lép be a fény, különben zajos lenne a belseje.
    m = unit(flat * .88 + n * .12)
    c = np.clip(-(d * m).sum(-1), 1e-3, 1)
    ior = 2.05
    k = np.sqrt(1 - (1 - c * c) / ior ** 2)
    w = unit(d / ior + (c / ior - k)[:, None] * m)
    T = (1 - f0 - (1 - f0) * (1 - c) ** 5)[:, None] * np.ones(3)
    L = np.zeros((len(p), 3))
    # Az üreg köré húsosabb, áttetsző fal marad; a vér fénye a közelében belülről megvilágítja.
    absorb = np.array([.80, 4.6, 3.5]) if which == 0 else np.array([1.5 - .95 * full, 5 + 3.5 * full, 4 + 2.6 * full])
    tint = np.random.default_rng(3 + which).random(len(N))
    shard = np.full(len(p), .8)
    q, j = p.copy(), i.copy()
    for b in range(8):
        s, h = leave(N, D, q, w, j)
        if which == 0 and b < 3:
            # Az elülső lapok kevésbé törik meg az üreg képét, különben nem lehetne fölismerni.
            look = unit(d + .45 * (w - d)) if b == 0 else w
            t0, t1, bore, side_ = hollow(q, look)
            seen = (t0 > 0) & (t0 < s)
            if seen.any():
                k = np.flatnonzero(seen)
                there = q[k] + look[k] * t0[k][:, None]
                veil = np.exp(-absorb * (t0[k] * .55)[:, None])
                L[k] += T[k] * veil * inside_look(there, look[k], (t1 - t0)[k], bore[k], side_[k], level) * (1.25 if b == 0 else .7)
                T[k] *= .0 if b == 0 else .3
        mid = q + w * (s * .5)[:, None]
        cloud = fbm(mid, 5.0, 40 + b)
        T = T * np.exp(-absorb * (s * (.55 + .9 * cloud))[:, None] * 1.25)
        if level:
            # A vér fénye a kristály falában: az üreg körül parázslik, apró szikrákkal.
            core = np.exp(-((mid - [0, -.24, 0]) ** 2).sum(-1) / .11)
            L += T * (core * np.clip(cloud * 3.4 - 1.25, .05, 1.7) * shard * (.16 if b == 0 else .55) * full)[:, None] * np.array([.95, .012, .085])
            if b == 0:
                deepest = q + w * (s * .35)[:, None]
                ember = np.clip(fbm(deepest, 8, 130) * 3.2 - 1.75, 0, 1) ** 2 * (.5 + np.clip(noise(deepest, 48, 133) - .45, 0, 1) * 3)
                L += T * (ember * .9 * full)[:, None] * np.array([2.2, .10, .30])
            if b < 3:
                L += T * (np.clip(noise(q + w * s[:, None], 26, 7 + b) - .85, 0, 1) * 7 * full)[:, None] * np.array([1.5, .16, .20])
        q = q + w * s[:, None]
        nn = N[h]
        cc = (w * nn).sum(-1)
        # Fátylak és gyógyult törések a belsejében, és érdes hátfal: ettől felhős, szikrás a mélye.
        veil = fbm(q, 4.2, 50 + b) * .65 + noise(q, 17, 54 + b) * .35
        T = T * (.10 + 1.25 * np.clip(veil * 2.5 - .78, 0, 1.3) ** 1.5)[:, None]
        rough = unit(nn + .9 * np.stack([fbm(q, 15, 60 + b) - .5, fbm(q, 15, 70 + b) - .5, fbm(q, 15, 80 + b) - .5], -1))
        sin2 = ior ** 2 * (1 - cc * cc)
        ct = np.sqrt(np.maximum(0, 1 - sin2))
        fr = np.where(sin2 >= 1, 1, f0 + (1 - f0) * (1 - ct) ** 5)
        L += np.where((sin2 >= 1)[:, None], 0, T * (1 - fr)[:, None] * env(unit(ior * w - (ior * cc - ct)[:, None] * rough))) * [1.5, 1, 1]
        # Minden belső tükröződés más fényű lapkának látszik: ettől tűnik csiszoltnak.
        shard = .06 + 2.5 * tint[h] ** 2.2
        w = w - 2 * cc[:, None] * nn
        T = T * np.maximum(fr, .34 if full else .16)[:, None]
        j = h
    # Hajszálkarcok és porszemek a tiszta lapokon.
    hair = np.zeros(len(p))
    for k in range(3):
        t1 = U(np.random.default_rng(300 + k).normal(size=3))
        t2 = U(np.cross(t1, [.2, .7, .5]))
        g = (p @ t1) * (23 + 9 * k) + .5 * noise(p, 3, 140 + k)
        hair += np.exp(-((g - np.floor(g) - .5) / .012) ** 2) * (noise(np.stack([np.floor(g), (p @ t2) * 5, 0 * g], -1), 1, 150 + k) > .70) * noise(p, 90, 160 + k)
    L = L + (hair * .16 * (.3 + .7 * shade))[:, None] * np.array([1, .42, .46])
    roof = np.clip(flat[:, 1] * 3 - 1.9, 0, 1)[:, None]
    shine = shine * (1 - roof * np.array([.15, .66, .58]))
    col = L * (1 - np.clip(.55 * np.clip(pit * 1.6, 0, 1) + .35 * chip + .30 * step, 0, .8))[:, None] + shine
    # Szürkéslila, fémes patina: laponként más, foltosan; a gödrökből kikopott, a pattanásokban világosabb.
    pick = PICK[which]
    fine = noise(p, 60, 9)
    lam = np.clip(n @ KEY, 0, 1) * shade
    amt = np.clip(pick[i] * 1.25 - .28, 0, .88) * np.clip((fbm(p, 9, 3) - .28) * 3.2, 0, 1) * (.72 + .4 * fine)
    amt = amt * .74
    amt = np.clip(amt * (1 - .55 * np.clip(pit * 2, 0, 1)) + .30 * chip, 0, .85)
    dust = np.array([.33, .235, .31]) * (.16 + .85 * lam + .25 * np.clip(n @ U((.9, .15, .35)), 0, 1))[:, None] * (.78 + .5 * fine)[:, None] + shine * .45 + L * .16
    gap, tone = cells(p, 95, 1)
    gap2, tone2 = cells(p, 260, 2)
    # Minden szemcse másfelé néz, ezért más fényű; köztük sötét hézag.
    grain = .45 * tone + .30 * tone2 + .25 * noise(p, 620, 113)
    seam = .55 + .45 * np.clip(gap * 7, 0, 1)
    seam = seam * (.72 + .28 * np.clip(gap2 * 5, 0, 1))
    fleck = np.clip(tone2 - .955, 0, 1) * 22 * np.clip(gap2 * 4, 0, 1)
    dust = dust * ((.55 + .95 * grain) * seam * (.80 + .4 * noise(p, 40, 111)))[:, None] + (fleck * (.25 + .9 * lam))[:, None] * np.array([1.0, .82, .92])
    # A patina széle szemcsésre kopott, nem elmosott.
    amt = np.clip(amt + (grain - .5) * 1.1 * np.clip(amt * (1 - amt) * 4, 0, 1), 0, .90)
    col = col * (1 - amt[:, None]) + dust * amt[:, None]
    # Morzsás, csorba él, nem elkent fénycsík.
    worn = np.clip((.0078 * (.35 + 1.1 * fbm(p, 34, 77)) * (.55 + .9 * tone2) - e) / .0014, 0, 1) * (.35 + .55 * tone + .35 * noise(p, 500, 78))
    worn = np.maximum(worn, .30 * np.exp(-(e / .009) ** 2))
    col = col + (worn * (.16 + .46 * lam))[:, None] * np.array([.95, .55, .60]) * (.62 + .33 * full)
    if level:
        # Telve az élek mentén belülről is átsüt a fény.
        col = col + (np.exp(-e / .030) * .11 * full)[:, None] * np.array([1.0, .10, .09])
    col = col * (.72 + .36 * np.clip(flat @ U((-.4, .6, .7)), 0, 1))[:, None]
    if which == 0:
        # Két beforrt repedés a nagy lapok találkozásán át: árnyékos árok, benne világos ér.
        flat2 = np.stack([p[:, 0], p @ UP], -1) + np.stack([fbm(p, 9, 21) - .5, fbm(p, 9, 31) - .5], -1) * .075 + np.stack([noise(p, 60, 24) - .5, noise(p, 60, 34) - .5], -1) * .010
        for line, sd in (([(298, 50), (272, 130), (240, 200), (205, 240), (178, 310), (128, 428)], 21), ([(207, 236), (176, 250), (160, 282)], 41), ([(272, 130), (318, 142), (340, 136)], 45), ([(318, 402), (330, 430), (322, 452)], 49), ([(196, 374), (246, 384), (262, 372), (318, 402), (386, 406)], 25)):
            g = np.full(len(p), 9.)
            for (ax, ay), (bx, by) in zip(line, line[1:]):
                a0, b0 = at(ax, ay)[:2], at(bx, by)[:2]
                h = np.clip(((flat2 - a0) @ (b0 - a0)) / ((b0 - a0) @ (b0 - a0)), 0, 1)
                g = np.minimum(g, np.hypot(*(flat2 - a0 - h[:, None] * (b0 - a0)).T))
            grit = .40 * tone + .38 * tone2 + .22 * noise(p, 700, sd + 8)
            wide = (.0022 + .0085 * np.clip(noise(p, 16, sd + 3) - .30, 0, 1)) * (1.7 if sd == 25 else 1)
            inside = np.clip((wide * (.7 + .6 * grit) - g) / .0016, 0, 1)
            # A fény felőli ajka beárnyékolja az árkot, a túlsó ajka megcsillan.
            col = col * (1 - .62 * np.exp(-(np.maximum(g - wide, 0) / .007) ** 2))[:, None]
            lip = np.exp(-((g - wide - .0035) / .0016) ** 2) * (noise(p, 30, sd + 4) > .45)
            col = col + (lip * (.10 + .30 * lam))[:, None] * np.array([1, .55, .6])
            deep = np.clip(1 - g / np.maximum(wide, 1e-4), 0, 1)
            fill = np.array([.56, .48, .53]) * (.30 + .7 * lam)[:, None] * (.35 + 1.0 * grit * (.5 + .9 * fbm(p, 45, sd + 9)))[:, None] * (1 - .25 * deep)[:, None]
            col = col * (1 - inside[:, None]) + fill * inside[:, None]
    return col


def gold(p, d, n, shade):
    """Kalapált arany: horpadások, két perem, köztük sötét mélyedés."""
    n = np.where((np.abs(n[:, 1]) < .5)[:, None], unit(p * [1, 0, 1]), n)

    def height(q):
        y = q[:, 1]
        return .010 * noise(q, 21, 60) + .0016 * fbm(q, 90, 61) - .012 * np.exp(-((y - .453) / .010) ** 2) + .006 * (np.exp(-((y - .417) / .009) ** 2) + np.exp(-((y - .489) / .009) ** 2))
    b = bump(height, p, n)
    lam = (np.clip(b @ KEY, 0, 1) * shade)[:, None]
    dark = np.exp(-((p[:, 1] - .453) / .011) ** 2)[:, None]
    r = d - 2 * (d * b).sum(-1, keepdims=True) * b
    return (np.array([.46, .28, .085]) * (.16 + .85 * lam) + env(r) * np.array([.80, .52, .20]) * .62) * (1 - .55 * dark) * (.80 + .35 * fbm(p, 12, 63))[:, None]


def cork(p, n, e, shade):
    """Parafa: lyukacsok, repedések, rétegek."""
    def holes(q):
        return np.clip(noise(q * [1, 1.7, 1], 30, 64) - .60, 0, 1) * 2.4
    b = bump(lambda q: -.016 * holes(q) - .024 * np.clip(noise(q * [1, .5, 1], 62, 65) - .64, 0, 1) + .0022 * fbm(q, 120, 66), p, n)
    lam = (np.clip(b @ KEY, 0, 1) * shade)[:, None]
    ring = .5 + .5 * np.sin(np.hypot(p[:, 0], p[:, 2]) * 150 + 5 * fbm(p, 9, 67))
    tone = (.62 + .62 * fbm(p * [1, .35, 1], 24, 68)) * (1 - .72 * np.clip(holes(p), 0, 1)) * np.where(n[:, 1] > .9, .82 + .22 * ring, 1)
    return np.array([.44, .255, .135]) * (.20 + .98 * lam) * tone[:, None] + (np.exp(-(e / .006) ** 2) * .10 * shade)[:, None]


def strip(job):
    level, y0, y1 = job
    h, w = H * S, W * S
    y, x = np.mgrid[y0:y1, 0:w]
    k = 1.86 / h
    up, fw = UP, FW
    o = ((x - w / 2 + .5) * k).reshape(-1, 1) * np.array([1., 0, 0]) + ((h / 2 - y - .5) * k + .075).reshape(-1, 1) * up - fw * 3
    best, who, face = np.full(len(o), 1e8), np.full(len(o), -1), np.zeros(len(o), int)
    for a, (_, planes) in enumerate(PARTS):
        near, far, i = enter(planes, o, np.repeat(fw[None], len(o), 0))
        m = (near < far) & (near < best)
        best[m], who[m], face[m] = near[m], a, i[m]
    col = np.zeros((len(o), 3))
    for a, (kind, planes) in enumerate(PARTS):
        m = who == a
        if not m.any():
            continue
        N, D = np.array([n for n, _ in planes]), np.array([r for _, r in planes])
        i = face[m]
        p = o[m] + fw * best[m][:, None]
        d = np.repeat(fw[None], len(p), 0)
        n = N[i]
        # Lágy vetett árnyék: pár sugár a nagy fény felé, a többi darabon át.
        shade = np.ones(len(p))
        for jx, jy in ((0, 0), (.10, .04), (-.08, .07), (.03, -.10)):
            way = np.repeat(U(KEY + np.array([jx, jy, -jx]))[None], len(p), 0)
            hit = np.zeros(len(p), bool)
            for b, (_, other) in enumerate(PARTS):
                if b != a:
                    near, far, _ = enter(other, p + n * .002, way)
                    hit |= (near < far) & (far > 0) & (near > -.01)
            shade -= .20 * hit
        if kind == 'k':
            col[m] = crystal(N, D, p, d, i, level if a in GLASS else 0, a, shade)
        elif kind == 'v':
            col[m] = gold(p, d, n, shade)
        else:
            col[m] = cork(p, n, border(N, D, p, i)[0], shade)
    return col.reshape(y1 - y0, w, 3).astype(np.float32), (who >= 0).reshape(y1 - y0, w).astype(np.float32)


def render(level, pool):
    h = H * S
    rows = pool.map(strip, [(level, a, min(h, a + 64)) for a in range(0, h, 64)], chunksize=1)
    col, al = np.concatenate([a for a, _ in rows]), np.concatenate([b for _, b in rows])
    q = h / 1080
    col = col + gaussian_filter(np.clip(col - 1, 0, 3), (4 * q, 4 * q, 0)) * .7
    col = np.clip(col * (2.51 * col + .03) / (col * (2.43 * col + .59) + .14), 0, 1) ** (1 / 2.2)
    # Tuskörvonal, mint a játék többi rajzán.
    ink = np.clip(10.5 * q - distance_transform_edt(al < .5) + .5, 0, 1).astype(np.float32)[..., None]
    al = np.clip(gaussian_filter(al, .6), 0, 1)[..., None]
    rgb = col * al + np.array([.10, .05, .07], np.float32) * (1 - al)
    pre = np.concatenate([rgb * ink, ink], -1).reshape(H, S, W, S, 4).mean((1, 3))
    pre[..., :3] /= np.maximum(pre[..., 3:], 1e-4)
    return Image.fromarray((np.clip(pre, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')


def chart():
    """Az üreg térképe: elöl és hátul milyen magasan van a fala az adott képpontnál."""
    y, x = np.mgrid[0:H, 0:W]
    k = 1.86 / H
    o = ((x - W / 2 + .5) * k).reshape(-1, 1) * np.array([1., 0, 0]) + ((H / 2 - y - .5) * k + .075).reshape(-1, 1) * UP - FW * 3
    N, D = np.array([n for n, _ in BODY_PLANES]), np.array([r for _, r in BODY_PLANES])
    d = np.repeat(FW[None], len(o), 0)
    near, far, i = enter(BODY_PLANES, o, d)
    hit = np.flatnonzero(near < far)
    p, n, d = o[hit] + FW * near[hit][:, None], N[i[hit]], d[hit]
    c = np.clip(-(d * n).sum(-1), 1e-3, 1)
    w = unit(d / 2.05 + (c / 2.05 - np.sqrt(1 - (1 - c * c) / 2.05 ** 2))[:, None] * n)
    look = unit(d + .45 * (w - d))
    t0, t1, _, _ = hollow(p, look)
    s, _ = leave(N, D, p, look, i[hit])
    seen = (t0 > 0) & (t0 < s)
    out = np.zeros((H * W, 3))
    for channel, t in ((0, t0), (1, t1)):
        out[hit[seen], channel] = np.clip(((p + look * t[:, None])[seen, 1] - LOW) / (HIGH - LOW), 0, 1)
    out[hit[seen], 2] = 1
    out = out.reshape(H, W, 3)
    # Az üreg szélén túl is folytatódjanak a magasságok, hogy a simítás ne húzzon csíkot.
    _, at_ = distance_transform_edt(out[..., 2] < .5, return_indices=True)
    out[..., :2] = out[at_[0], at_[1], :2]
    out[..., 2] = np.clip(gaussian_filter(out[..., 2], .6), 0, 1)
    return Image.fromarray((out * 255 + .5).astype(np.uint8))


if __name__ == '__main__':
    with Pool(2) as pool:
        for name, level in (('ures', 0), ('tele', 3), ('felszin', 4)):
            render(level, pool).save(f'{sys.argv[1]}/{name}.png')
    chart().save(f'{sys.argv[1]}/terkep.png')
