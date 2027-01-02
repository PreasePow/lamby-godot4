#!/usr/bin/env python3
"""A páncélos rákszörny (az óriási terem főnöke): test ollókkal és lábakkal, a három letörő kőpáncél, és a közös 4096-os textúrája.
Használat: python3 rak.py KIMENETI_MAPPA [képméret=4096]
  -> rak.bin, rak_pancel0..2.bin (a ment_festett.gd készít belőlük hálót), rak_szin.webp, rak_felszin.webp
Szembenéz velünk: +x jobbra, +y föl, +z a néző felé; oldalazva jár. A jobb ollója zúzó, a bal hosszú, fűrészes csipesz."""
import sys, json, struct
from agyag import *
import festo
from festo import noise, cells, sample
out_dir = sys.argv[1]; SIZE = int(sys.argv[2]) if len(sys.argv) > 2 else 4096
rng = np.random.default_rng(44); SIDES = ((1, "r"), (-1, "l")); ARM = {1: 1.18, -1: .96}
B = dict(body=V(0, 74, 0), core=V(0, 43, 6))
for s, n in SIDES:
    g = ARM[s]; B["upper_" + n] = V(66 * s, 66, 36); B["fore_" + n] = V(106 * s, 84, 50); B["palm_" + n] = V(140 * s, 70, 60); B["claw_" + n] = B["palm_" + n] + V(48 * s, 15, 2) * g
    B["eye_" + n] = V(19 * s, 97, 50); B["jaw_" + n] = V(23 * s, 72, 60)
    for i in range(3): B[f"horn{i}_{n}"] = V((31 + 9 * i) * s, 90 + 16 * i, 58 + 3 * i)
    for i in range(4): z = 22 - 22 * i; B[f"hip{i}_{n}"] = V((64 - 4 * i) * s, 54, z); B[f"knee{i}_{n}"] = V((112 + 5 * i) * s, 98 + 5 * i, z * 1.25 - 2); B[f"foot{i}_{n}"] = V((140 + 12 * i) * s, 0, z * 1.5)
PIECES = []
class Mu:
    """Egy háló darabjai; minden darab tudja, milyen anyag, és (ha agyagból van) milyen részletes formáról kell sütni."""
    def __init__(self, bones): self.bones = bones; self.names = list(bones); self.o = {k: [] for k in "v n b w f aux piece".split()}; self.count = 0
    def put(self, v, n, bone, f, aux, piece):
        v = np.asarray(v, float); n = np.asarray(n, float); f = np.asarray(f, int); m = len(v); o = self.o
        q = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); bad = (q * (n[f[:, 0]] + n[f[:, 1]] + n[f[:, 2]])).sum(1) > 0; f = f.copy(); f[bad] = f[bad][:, ::-1]
        o["v"].append(v); o["n"].append(n); o["f"].append(f + self.count); self.count += m; o["aux"].append(np.asarray(aux, float)); o["piece"].append(np.full(m, piece))
        if isinstance(bone, str): o["b"].append(np.tile([self.names.index(bone), 0, 0, 0], (m, 1))); o["w"].append(np.tile([1., 0, 0, 0], (m, 1)))
        else: o["b"].append(bone[0]); o["w"].append(bone[1])
    def clay(self, c, target, kind, soft=3.0, **how):
        c.f = nd.gaussian_filter(c.f, .5); lab = measure.label(c.f < 0); big = np.bincount(lab.ravel())[1:].argmax() + 1; c.f[(lab > 0) & (lab != big)] = 3
        v, t, _, _ = measure.marching_cubes(c.f, 0.0, spacing=(c.S,) * 3); v, t = fs.simplify(v.astype(np.float32), t.astype(np.int64), target_count=target, agg=6); q = v / c.S
        n = unit_(np.stack([nd.map_coordinates(nd.gaussian_filter(g, 1.3), q.T, order=1, mode="nearest") for g in np.gradient(c.f)], -1)); v = v + c.LOW; dist = np.full((len(v), len(self.names)), 99.0)
        for bone, d in c.parts: i = self.names.index(bone); dist[:, i] = np.minimum(dist[:, i], d(v))
        w = np.exp(-(dist - dist.min(1, keepdims=True)) / soft); ids = np.argsort(-w, 1)[:, :4]; ws = np.take_along_axis(w, ids, 1); ws[ws < .05] = 0; ws /= ws.sum(1, keepdims=True); pad = 4 - ids.shape[1]
        PIECES.append(dict(kind=kind, clay=c, grad=[g.astype(np.float32) for g in np.gradient(c.f)], **how)); self.put(v, n, (np.pad(ids, ((0, 0), (0, pad))), np.pad(ws, ((0, 0), (0, pad)))), t, np.zeros((len(v), 3)), len(PIECES) - 1)
    def sweep(self, bone, pts, radii, kind, sides=7, flat=1.0, near=V(.13, .9, .42), rib=0., **how):
        """Cső vagy tüske: kör keresztmetszet egy vonal mentén. aux: (hol tart 0..1, szög, sugár)."""
        pts = [np.asarray(p, float) for p in pts]; v = []; n = []; a = []; long = np.r_[0, np.cumsum([np.linalg.norm(q - p) for p, q in zip(pts[:-1], pts[1:])])]
        for i, p in enumerate(pts):
            x, y, z = frame(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)], near); lean = (radii[max(i - 1, 0)] - radii[min(i + 1, len(pts) - 1)]) / max(long[min(i + 1, len(pts) - 1)] - long[max(i - 1, 0)], 1e-6)
            for k in range(sides): o = 2 * np.pi * k / sides; e = y * np.cos(o) + z * np.sin(o) * flat; v.append(p + e * radii[i] * (1 + rib * (1 if k % 2 else -1))); n.append(unit(y * np.cos(o) * flat + z * np.sin(o) + x * lean)); a.append([long[i] / long[-1], np.cos(o), radii[i]])
        PIECES.append(dict(kind=kind, **how)); self.put(v, n, bone, [t for r in range(len(pts) - 1) for k in range(sides) for t in ((r * sides + k, r * sides + (k + 1) % sides, (r + 1) * sides + (k + 1) % sides), (r * sides + k, (r + 1) * sides + (k + 1) % sides, (r + 1) * sides + k))], a, len(PIECES) - 1)
    def spike(self, bone, root, way, bend, size, fat, kind="horn", turn=.5, sides=6, rows=4, **how):
        x, y, z = frame(way, bend); at = np.array(root, float) - x * size * .08; pts = []; rad = []; a = 0
        for r in range(rows + 1): t = r / rows; pts.append(at); rad.append(fat * (1 - t) ** .72 * (1 + .12 * (r == 0)) + .05); at = at + (x * np.cos(a) + y * np.sin(a)) * size * 1.08 / rows; a += turn / rows
        self.sweep(bone, pts, rad, kind, sides, **how)
    def ball(self, bone, at, size, kind, sides=20, rows=14, near=(0, 1, 0), **how):
        v = []; n = []; a = []; x, y, z = frame(near, V(.2, .1, 1))
        for r in range(rows + 1):
            o = np.pi * r / rows
            for k in range(sides + 1): q = 2 * np.pi * k / sides; e = x * np.cos(o) + (y * np.cos(q) + z * np.sin(q)) * np.sin(o); v.append(at + e * size); n.append(unit(e / size)); a.append(e)
        PIECES.append(dict(kind=kind, **how)); w = sides + 1; self.put(v, n, bone, [t for r in range(rows) for k in range(sides) for t in ((r * w + k, (r + 1) * w + k + 1, r * w + k + 1), (r * w + k, (r + 1) * w + k, (r + 1) * w + k + 1))], a, len(PIECES) - 1)
    def barnacle(self, bone, at, way, q):
        """Kacsakagyló: bordás kúp, a tetején nyílással, benne a két záró lemez."""
        x = unit(way); pts = [at - x * 1.5 * q, at + x * 1.4 * q, at + x * 3.6 * q, at + x * 4.6 * q, at + x * 3.4 * q, at + x * 3.0 * q]; self.sweep(bone, pts, [5.0 * q, 4.1 * q, 2.7 * q, 1.9 * q, 1.3 * q, .1], "barnacle", 12, rib=.09)
    def tuft(self, bone, at, way, long, count, wide=2.5, tone=None):
        """Szőrpamacs: egy csomó vékony, hajlott serte."""
        for i in range(count): w = unit(unit(way) + rng.normal(0, .28, 3)); p = at + rng.normal(0, wide, 3) * (1 - np.abs(unit(way))); L = long * rng.uniform(.6, 1.15); side = rng.normal(0, .25, 3); self.sweep(bone, [p - w, p + w * L * .5 + side * L * .12, p + w * L + side * L * .4 - V(0, L * .16, 0)], [.34, .24, .03], "hair", 3)
    def join(self): return {k: np.concatenate(x) for k, x in self.o.items()}
unit_ = lambda v: v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-6)
S = Mu(B)
# ================================================================ TÖRZS
c = Agyag((-112, 22, -74), (112, 138, 82), .9)
c.add("body", ell((0, 80, -2), (87, 35, 53)), 0); c.add("body", ell((0, 64, 2), (74, 24, 50)), 10)
c.add("body", ell((0, 99, 10), (40, 19, 34)), 9); c.add("body", ell((0, 97, -26), (34, 17, 24)), 8)                         # gyomor- és szívtáji dudor
for s in (1, -1):
    c.add("body", ell((48 * s, 94, -8), (32, 20, 36)), 7); c.add("body", ell((62 * s, 82, 20), (26, 18, 26)), 8)             # kopoltyútáji dudorok
    c.add("body", ell((30 * s, 97, 36), (19, 12, 17)), 6); c.add("body", ell((67 * s, 66, 30), (15, 14, 16)), 7)
    c.cut(rod((21 * s, 117, 26), (30 * s, 112, -4), 2.4, 2.8), 5); c.cut(rod((30 * s, 112, -4), (20 * s, 108, -40), 2.8, 2.2), 5); c.cut(rod((32 * s, 110, 14), (66 * s, 98, 24), 2.4, 1.8), 5)   # a tájékokat elválasztó árkok
    c.cut(ell((19.5 * s, 94, 60), (12.5, 8, 13)), 3); c.cut(rod((38 * s, 87, 60), (66 * s, 79, 48), 2.6, 2), 3)            # szemgödör, oldalvarrat
    c.chain("body", [V(6 * s, 96, 61), V(17 * s, 102, 60), V(30 * s, 106, 55), V(43 * s, 103, 49)], [5.2, 4.6, 4.4, 5.0], 4)   # homlokpárkány
    c.chain("body", [V(8 * s, 82, 62), V(20 * s, 82, 63), V(34 * s, 88, 58)], [3.6, 3.6, 3.4], 4)                            # a szemgödör alsó pereme
    for i in range(6):                                                                                                     # lapos, hegyes fogak a páncél szélén
        a = i / 5; x = (44 + 47 * np.sin(a * 1.75)) * s; z = 47 - 82 * a; way = unit(V(1.0 * s, .18, .7 - 1.25 * a)); p = V(x, 86 - 2 * a, z); c.add("body", ell(p + way * 5, (13, 6.5, 8), [way, (0, 1, 0), np.cross(way, (0, 1, 0))]), 5); c.add("body", rod(p + way * 10, p + way * (21 + 3 * np.sin(i * 2)), 4.6, .9, .7, (0, 1, 0)), 3)
    for i in range(7): c.add("body", ell(((12 + 13 * i) * s, 47 + 1.8 * i, 47 - 1.2 * i), (7.5, 6, 6)), 3.5)                # a hasi perem gyöngysora
    for i in range(5):                                                                                                     # mellvért-lemezek alul
        z = 32 - 18 * i; c.add("body", ell((27 * s, 45, z), (22, 5.5, 8), [(1, .12 * s, 0), (-.12 * s, 1, 0), (0, 0, 1)]), 2.2)
c.add("body", rod((0, 105, 58), (0, 101, 72), 5.5, 1.2), 4)                                                                 # orrtüske
for i in range(7): z = 40 - 13.5 * i; w = 13.5 - .9 * abs(i - 2.5); c.add("body", ell((0, 41.5 - .2 * i, z), (w, 5.5, 7.6)), 1.6)     # a has alá hajtott potroh ízei
c.cut(ell((0, 63, 62), (34, 15, 17)), 4); c.cut(ell((0, 61, 48), (22, 12, 17)), 4)
for s in (1, -1): c.chain("body", [V(3 * s, 79, 62), V(18 * s, 78, 64), V(33 * s, 71, 58), V(38 * s, 60, 52)], [3.4, 4.0, 4.0, 3.2], 3)      # a száj pereme
# A mag foglalata: kemény gyűrű a has közepén.
for i in range(16): o = 2 * np.pi * i / 16; c.add("body", ell((19 * np.cos(o), 40.5, 6 + 19 * np.sin(o)), (5.6, 6, 5.6)), 2.5)
c.cut(ell((0, 36, 6), (16, 9, 16)), 2)
c.rough([(11, 1.1, 1), (5, .45, 2)], (6, 1.15, 2.6, 3))
S.clay(c, 9000, "chitin", belly=True, mouth=True, cracks=True, gran=1.0)
# Az izzó mag: ez a gyenge pontja. Bordák védik, és külön csonton lüktet.
S.ball("core", V(0, 39, 6), V(15.5, 12.5, 15.5), "core", 24, 16, (0, -1, 0))
for i in range(8): o = 2 * np.pi * (i + .5) / 8; e = V(np.cos(o), 0, np.sin(o)); S.spike("body", V(0, 39, 6) + e * 22, e * .25 + V(0, -1, 0), -e, 15, 3.4, turn=1.5, sides=6, rows=5)
for s, n in SIDES:
    for i in range(3): S.spike("body", V((7 + 10 * i) * s, 77 - 1.5 * i * i, 63 - 1.5 * i), V(.12 * s, -1, .35), V(-.2 * s, 0, -1), 21 - 4 * i, 4.0 - .4 * i, "tooth", .5, 7, 5)      # agyarak fölülről
    for i in range(3): S.spike("body", V((11 + 9 * i) * s, 49 + 1.5 * i * i, 62 - 2 * i), V(.1 * s, 1, .4), V(0, 0, -1), 14 - 2 * i, 3.2, "tooth", .4, 6, 4)
    for i in range(4): S.spike("body", V((13 + 8 * i) * s, 83 + 1.6 * i, 65 - 1.8 * i), V(.3 * s, .25, 1), V(0, 1, 0), 7, 2.6, sides=5, rows=3)
    for i in range(3): S.spike("body", V((12 + 13 * i) * s, 103 + 2.6 * i, 60 - 3.2 * i), V(.3 * s, .7, .75), V(0, -1, 0), 17 - 2.5 * i, 4.4, turn=.6)
    for i in range(4): S.spike("body", V((26 + 17 * i) * s, 116 - 5.2 * i, 20 - 13 * i), V(.25 * s, 1, -.1), V(0, 0, -1), 11 + 2 * (i % 2), 4.2)
    # Kettős ajtószárnyként záródó állkapocslábak, a hegyükön tapogatóval.
    k = Agyag((-44, 30, 44), (44, 90, 98), .7); j = "jaw_" + n
    k.add(j, ell((19 * s, 60, 70), (7.5, 14, 5), [(1, .35 * s, .25 * s), (-.35 * s, 1, 0), (-.25 * s, 0, 1)]), 0); k.cut(rod((23 * s, 70, 76), (16 * s, 52, 76), 1.4, 1.2), 2); k.add(j, ell((14 * s, 46, 74), (7.6, 6, 5.5)), 1.2)
    k.chain(j, [V(15 * s, 43, 76), V(21 * s, 36, 82), V(16 * s, 29, 87), V(7 * s, 31, 89)], [4.6, 4.2, 3.2, 1.8], 2); k.rough([(4, .3, 5)], (3, 1.1, 1.0, 6)); S.clay(k, 1100, "chitin", belly=False, gran=.5, joints=[(V(15 * s, 51, 74), 4), (V(18 * s, 39, 79), 4)])
    for i in range(7): S.spike(j, V((15 - .9 * i) * s, 69 - 3.2 * i, 72.5), V(-s, -.3, .25), V(0, -1, 0), 7, 1.8, "tooth", .3, 5, 3)
    S.tuft(j, V(7 * s, 31, 89), V(-.5 * s, -.9, .5), 11, 12, 1.2); S.tuft(j, V(16 * s, 30, 87), V(.2 * s, -1, .5), 12, 12, 1.5); S.tuft(j, V(25 * s, 52, 72), V(s, -.6, .4), 11, 10, 2)
    # Csápok: három, egyre vékonyabb ízből; kicsik az orránál.
    H = [B[f"horn{i}_{n}"] for i in range(3)]; tip = H[2] + V(24 * s, 46, 4); line = [H[0] - V(2 * s, 4, 3), H[0], (H[0] + H[1]) / 2, H[1], (H[1] + H[2]) / 2, H[2], H[2] + V(9 * s, 20, 1), tip]
    S.sweep(f"horn0_{n}", line[:4], [3.6, 3.3, 2.5, 2.1], "whip", 7); S.sweep(f"horn1_{n}", line[3:6], [2.1, 1.7, 1.45], "whip", 6); S.sweep(f"horn2_{n}", line[5:], [1.45, 1.0, .25], "whip", 5)
    S.sweep("body", [V(5 * s, 95, 66), V(8 * s, 93, 74), V(11 * s, 97, 82), V(13 * s, 103, 86)], [2.4, 1.8, 1.2, .3], "whip", 6)
    # Szem: kocsány, rajta izzó gömb a húsos foglalatában.
    p0 = B["eye_" + n]; tip = p0 + V(7 * s, 21, 12); up = V(0, 1, 0); look = unit(V(-.10 * s, -.10, 1))
    S.sweep("eye_" + n, [p0 - V(0, 5, 3), p0 + V(1 * s, 3, 2), p0 + V(3 * s, 11, 7), tip - V(0, 2, 0), tip + V(0, 3, 0)], [6.4, 5.2, 4.4, 6.6, 8.0], "flesh", 11); S.ball("eye_" + n, tip + V(0, 3.5, 1), V(8.8, 8.5, 8.8), "eye", 26, 18, look, look=look)
    S.sweep("eye_" + n, [tip + V(-10 * s, 2.5, 5), tip + V(-5 * s, 7.0, 8), tip + V(2 * s, 11.2, 6.5), tip + V(8 * s, 12.2, 2), tip + V(11 * s, 8, -3)], [2.2, 3.6, 4.2, 3.6, 1.6], "flesh", 7); S.spike("eye_" + n, tip + V(0, 11, 0), V(.3 * s, 1, -.3), V(0, 0, -1), 13, 2.8)
for x, y, z, w, q in [(40, 106, 28, (.4, 1, .5), 1.2), (47, 103, 31, (.5, 1, .7), .8), (35, 105, 35, (.2, 1, .8), .7), (-52, 101, 22, (-.5, 1, .5), 1.3), (-45, 104, 26, (-.4, 1, .6), .8), (-58, 97, 27, (-.6, 1, .7), .7), (78, 74, 34, (1, .2, .8), 1.0), (-76, 72, 36, (-1, .1, .8), 1.1), (-70, 66, 42, (-.8, -.1, 1), .7)]: S.barnacle("body", V(x, y, z), V(*w), q)
for s in (1, -1):
    for i in range(6): S.tuft("body", V((30 + 9 * i) * s, 52 + 1.6 * i, 50 - 2 * i), V(.3 * s, -.8, .7), 12, 5, 3)
# ================================================================ OLLÓK
for s, n in SIDES:
    g = ARM[s]; U, E, W, D = (B[k + n] for k in ("upper_", "fore_", "palm_", "claw_")); crush = s > 0
    a = Agyag(np.minimum(U, W) - V(26, 28, 26), np.maximum(U, W) + V(26, 30, 26), .8)
    a.add("upper_" + n, rod(U, E - (E - U) * .1, 10.5 * g, 13 * g), 0); a.add("upper_" + n, ell(U + (E - U) * .62 + V(0, 3, 2), V(17, 11.5, 11.5) * g, frame(E - U, V(0, 1, 0))), 5); a.cut(rod(U + V(4 * s, 9 * g, 11), E + V(-6 * s, 5, 14 * g), 2, 2), 3)
    a.add("fore_" + n, ell((E + W) / 2 + V(1 * s, 4, 2), V(20, 15.5, 14.5) * g, frame(W - E, V(0, 1, 0))), 1.5); a.add("fore_" + n, ell((E + W) / 2 + V(6 * s, 10, 4), V(12, 9, 11) * g), 5); a.rough([(8, .9, 11), (3.5, .35, 12)], (5, 1.05, 2.0, 13))
    S.clay(a, 1800, "chitin", gran=1.0, joints=[(E, 7 * g), (W, 7.5 * g), (U, 8 * g)])
    for i in range(3): S.spike("fore_" + n, E + (W - E) * (.15 + .3 * i) + V(0, 15 * g, 2), V(.2 * s, 1, .25), V(s, 0, 0), (17 - 2 * i) * g, 4.6)
    for i in range(3): S.spike("upper_" + n, U + (E - U) * (.3 + .3 * i) + V(0, 12 * g, 4), V(-.2 * s, 1, .3), V(-s, 0, 0), (11 + 2 * i) * g, 3.8)
    S.tuft("fore_" + n, (E + W) / 2 + V(0, -11 * g, 6), V(0, -1, .5), 12, 9, 4); S.tuft("upper_" + n, (E + U) / 2 + V(0, -11 * g, 6), V(0, -1, .5), 11, 8, 4)
    L = lambda x, y, z=0: W + V(x * s, y, z) * g
    lo = np.minimum(L(-16, -50, -34), L(150, 68, 34)); hi = np.maximum(L(-16, -50, -34), L(150, 68, 34)); p = Agyag(lo, hi, .9)
    if crush:
        p.add("palm_" + n, ell(L(31, 2), V(37, 29, 20) * g, [(s, .06, 0), (-.06 * s, 1, 0), (0, 0, 1)]), 0); p.add("palm_" + n, ell(L(28, 15), V(29, 20, 18) * g), 6); p.add("palm_" + n, ell(L(34, -12), V(27, 15, 17) * g), 6); p.chain("palm_" + n, [L(50, -9), L(80, -16), L(105, -9), L(120, 7)], [17 * g, 13 * g, 9 * g, 3 * g], 7)
        p.cut(rod(L(4, 0, 20), L(64, 1, 20), 2.4, 1.6), 5)
    else:
        p.add("palm_" + n, ell(L(30, 2), V(36, 22, 15.5) * g), 0); p.add("palm_" + n, ell(L(24, 10), V(25, 14, 14) * g), 5); p.chain("palm_" + n, [L(52, -5), L(88, -11), L(118, -5), L(138, 7)], [12 * g, 8.5 * g, 6 * g, 1.8 * g], 6); p.cut(rod(L(6, -2, 15), L(108, -8, 9), 1.8, 1.2), 4)
    for i in range(7): p.add("palm_" + n, ell(L(-4 + 9.5 * i, (31 if crush else 21) - .45 * abs(i - 3) ** 2, 4), V(5, 5, 6) * g), 3)               # taréj bütykökből a hátán
    for i in range(9): p.add("palm_" + n, ell(L(2 + 11 * i, (-25 if crush else -18) + (.35 * i * i if i > 4 else 0) * .7, 3), V(4.6, 4, 5.5) * g), 2.5)
    p.rough([(10, 1.0, 21), (4, .4, 22)], (5, 1.0, 2.6, 23)); S.clay(p, 3200, "chitin", gran=1.25, tip=(W, s, 62 * g, 104 * g), joints=[(W, 8.5 * g)])
    d_ = Agyag(lo, hi, .9)
    if crush: d_.chain("claw_" + n, [D - V(5 * s, 2, 0), L(70, 34), L(98, 31), L(120, 12)], [14 * g, 13.5 * g, 9.5 * g, 2.6 * g], 6); d_.add("claw_" + n, ell(L(62, 31), V(18, 13, 13) * g), 5); d_.cut(rod(L(58, 33, 13), L(104, 27, 9), 1.8, 1.2), 4)
    else: d_.chain("claw_" + n, [D - V(4 * s, 2, 0), L(76, 24), L(112, 21), L(140, 9)], [10 * g, 9 * g, 6.2 * g, 1.6 * g], 5); d_.cut(rod(L(56, 21, 9), L(122, 18, 6), 1.5, 1.0), 4)
    for i in range(5): d_.add("claw_" + n, ell(L(56 + 11 * i, (46 if crush else 33) - .8 * i * i * (.7 if crush else .5), 2), V(4.5, 4, 5) * g), 2.5)
    d_.rough([(9, .8, 24), (3.5, .35, 25)], (5, 1.0, 2.2, 26)); S.clay(d_, 2000, "chitin", gran=1.1, tip=(W, s, 62 * g, 100 * g), joints=[(D - V(3 * s, 0, 0), 9 * g)])
    for i in range(7 if crush else 13):        # zúzófogak, illetve fűrészfogak
        t = i / (6 if crush else 12); x = (60 + 50 * t) if crush else (57 + 76 * t); f = 1 - .55 * t; kind = "molar" if crush else "tooth"; size = (11 if crush else 9) * f * g * (1.25 if i % 3 == 1 else .9); fat = (5.8 if crush else 2.9) * f * g
        S.spike("palm_" + n, L(x, -1 - 4 * np.sin(np.pi * t) + 7 * t * t, 0), V(-.15 * s, 1, 0), V(s, 0, 0), size, fat, kind, .15 if crush else .3, 7, 4); S.spike("claw_" + n, L(x + 3, (26 if crush else 18.5) - 2 * np.sin(np.pi * t) - 6 * t * t, 0), V(-.15 * s, -1, 0), V(s, 0, 0), size, fat, kind, .15 if crush else .3, 7, 4)
    for i in range(4): S.spike("palm_" + n, L(0 + 15 * i, -25 if crush else -18, 4), V(.1 * s, -1, .2), V(s, 0, 0), (14 - i) * g, 4.2); S.spike("claw_" + n if i > 2 else "palm_" + n, L(3 + 18 * i, 35 if crush else 24, 2), V(-.1 * s, 1, .15), V(s, 0, 0), (16 - i) * g, 4.6)
    for x, y, q in ([(8, 10, 1.3), (16, 3, .9), (6, -4, .7), (24, 12, .7), (38, -14, 1.1), (46, -8, .7)] if crush else [(10, 4, 1.0), (18, 9, .7), (30, -6, .9)]): S.barnacle("palm_" + n, L(x, y, (18.5 if crush else 13.5)), V(0, .25, 1), q * g)
    for i in range(6): S.tuft("palm_" + n, L(6 + 11 * i, (-24 if crush else -17), 8), V(0, -1, .6), 13 * g, 5, 3); 
    for i in range(4): S.tuft("claw_" + n, L(60 + 11 * i, (40 if crush else 29) - 2 * i, 7), V(0, .8, .8), 9 * g, 3, 2)
# ================================================================ LÁBAK: öt íz, tövis, serte, sarlós karom
for s, n in SIDES:
    for i in range(4):
        H, K, F = B[f"hip{i}_{n}"], B[f"knee{i}_{n}"], B[f"foot{i}_{n}"]; q = 1.1 - .08 * i; A = K + (F - K) * .22 + V(5 * s, 1, 0); M = K + (F - K) * .60 + V(8 * s, 0, 0); h, k_ = f"hip{i}_{n}", f"knee{i}_{n}"
        a = Agyag(np.minimum(np.minimum(H, K), F) - V(14, 8, 14), np.maximum(np.maximum(H, K), F) + V(18, 16, 14), .85); Q = H + (K - H) * .16
        seg = lambda bone, p0, p1, r0, r1, fl, k=1.0: (a.add(bone, rod(p0, p0 + (p1 - p0) * .55, r0, r1, fl), k), a.add(bone, rod(p0 + (p1 - p0) * .55, p1, r1, r0 * .92, fl), 3))
        a.add(h, ell(H + (K - H) * .03, V(10, 9, 9) * q), 0); seg(h, Q + (K - Q) * .06, K - (K - Q) * .07, 6.0 * q, 13.0 * q, .62)
        a.add(k_, ell(K, V(6.2, 6.2, 5.6) * q), .6); seg(k_, K + (A - K) * .22, A - (A - K) * .12, 6.6 * q, 9.6 * q, .74); a.add(k_, ell(A, V(5, 5, 4.6) * q), .6); seg(k_, A + (M - A) * .14, M - (M - A) * .08, 5.6 * q, 9.0 * q, .66); a.add(k_, ell(M, V(4.4, 4.4, 4) * q), .6)
        a.chain(k_, [M + (F - M) * .09, M + (F - M) * .35 + V(1.5 * s, 0, 0), M + (F - M) * .7 + V(2.5 * s, 0, 0), F + V(-3 * s, 2, 0)], [4.8 * q, 6.2 * q, 3.6 * q, .6], 1.2)
        a.cut(rod(Q + V(0, 1, 7 * q), K + V(-6 * s, -3, 7 * q), 1.5, 1.5), 3); a.rough([(7, .6, 40 + i), (3, .25, 41 + i)], (4.5, 1.1, 1.3, 43 + i)); S.clay(a, 900, "chitin", 2.2, gran=.8, belly=True, point=(F, 44, 10), joints=[(Q, 4.5), (K, 6.5), (A, 5.5), (M, 5)])
        for j in range(4): S.spike(h, H + (K - H) * (.3 + .19 * j) + V(0, 10.5 * q, 0), V(-.2 * s, 1, 0), V(-s, 0, 0), 9 + j, 2.9, rows=3, sides=5)
        S.spike(k_, K + V(4 * s, 6, 0), V(.5 * s, 1, 0), V(-s, 0, 0), 14, 3.6, rows=3, sides=5)
        if i < 3: S.tuft(k_, (A + M) / 2 + V(6 * s, 0, 3), V(.9 * s, -.4, .4), 10, 7, 4); S.tuft(k_, M + (F - M) * .3 + V(4 * s, 0, 2), V(.9 * s, -.5, .3), 8, 5, 3); S.tuft(h, H + (K - H) * .5 + V(0, -8, 4), V(0, -1, .5), 9, 5, 4)
# ================================================================ KŐPÁNCÉL: a víztemplom romjai nőttek a hátára
PLATES = []
for part, (at, big) in enumerate([(-50, False), (50, False), (0, True)]):
    P = Mu(dict(body=V(0, 74, 0))); PLATES.append(P); a = Agyag((-114, 70, -78), (114, 190, 86), 1.0); a.add("body", ell((0, 84, -2), (98, 50, 62)), 0); a.rough([(17, 4.4, 50 + part), (7, 1.9, 51 + part), (3, .5, 52 + part)])
    X = (a.LOW[0] + a.S * np.arange(a.N[0]))[:, None, None]; Y = (a.LOW[1] + a.S * np.arange(a.N[1]))[None, :, None]; Z = (a.LOW[2] + a.S * np.arange(a.N[2]))[None, None, :]; one = np.ones_like(a.f)
    jag = 7 * np.sin(Z * .13 + part) + 3.5 * np.sin(Z * .31 + 2) + 2 * np.sin(Y * .4); side = {0: X + 21 + jag, 1: -X + 21 - jag, 2: np.abs(X + jag * .6) - 25}[part]
    def carve():
        under = 92 + 4 * np.sin(X * .17) + 3 * np.sin(Z * .23) - Y; inner = -(np.sqrt((X / 89) ** 2 + ((Y - 83) / 35) ** 2 + ((Z + 2) / 55) ** 2) - 1) * 38; front = Z - 46 - 2.5 * np.sin(X * .2)
        a.f = np.maximum.reduce([a.f] + [(q * one).astype(np.float32) for q in (side, under, inner, front)])
    hill = lambda x, z: 129 - .0055 * x * x - .008 * z * z
    carve()
    for i in range(9): x = at + rng.uniform(-26, 26) * (.6 if big else 1); z = rng.uniform(-36, 32); a.add("body", ell((x, hill(x, z) - 2, z), (rng.uniform(8, 15), rng.uniform(6, 12), rng.uniform(8, 14)), [(1, rng.uniform(-.4, .4), .2), (.1, 1, .1), (0, 0, 1)]), 2)
    # Faragott kváderek és lépcsőfokok, félig a sziklába süllyedve.
    def block(p, half, tilt, lean=0.):
        M = np.stack(frame(V(np.cos(tilt), np.sin(tilt), lean), V(-np.sin(tilt), np.cos(tilt), .12))); half = np.array(half, float); p = np.array(p, float)
        def d(q): r = np.abs((q - p) @ M.T) - half + 1.2; return np.linalg.norm(np.maximum(r, 0), axis=-1) + np.minimum(r.max(-1), 0) - 1.2
        a.add("body", (d, p - half.max() * 1.8, p + half.max() * 1.8), 1.2)
    for x, z, hx, hy, tilt in {0: [(-34, 22, 13, 7, .25), (-58, 8, 12, 7, .5), (-70, 24, 9, 6, .75), (-44, -12, 12, 8, .1)], 1: [(36, 22, 13, 7, -.2), (62, 10, 13, 7, -.55), (74, 24, 8, 6, -.8)], 2: [(-9, 26, 12, 7, .1), (12, 20, 11, 8, -.15), (0, 2, 16, 6, .05)]}[part]: block((x, hill(x, z) + 2, z), (hx, hy, 9), tilt)
    a.f = nd.gaussian_filter(a.f, .4); P.clay(a, 3000, "rock")
    for x, z, tall, lean in {0: [(-46, 10, 32, -.3), (-64, -18, 17, -.5)], 1: [(52, -4, 38, .35), (70, 14, 14, .6)], 2: [(7, -14, 34, .1)]}[part]:      # letört, bordás oszlopok
        foot = V(x, hill(x, z) - 2, z); way = unit(V(lean, 1, .1)); m = Agyag(foot - V(28, 10, 20), foot + V(32, tall + 16, 22), .7); x_, y_, z_ = frame(way, V(0, 0, 1))
        m.add("body", rod(foot - way * 4, foot + way * 3.5, 11.5, 11), 0); m.add("body", rod(foot, foot + way * tall, 8.6, 7.8), 1.5)
        for k in range(10): o = 2 * np.pi * k / 10; e = y_ * np.cos(o) + z_ * np.sin(o); m.cut(rod(foot + way * 8 + e * 9.4, foot + way * (tall + 12) + e * 8.6, 1.9, 1.8), .8)
        for k in range(4): e = unit(rng.normal(size=3)); m.cut(ell(foot + way * (tall + 7) + y_ * rng.uniform(-6, 6) + z_ * rng.uniform(-6, 6), rng.uniform(5, 9, 3)), .8)
        top = (way * 1.0); pass
        m.cut(ell(foot + way * (tall + 12) + y_ * 2, (15, 9 + rng.uniform(0, 2), 15)), 1); m.rough([(4, .35, 70 + k), (2, .15, 71)]); P.clay(m, 700, "rock", column=True)
    for i in range(6):                                                                                     # korallok: ágas, csöves
        x = at + rng.uniform(-32, 32) * (.6 if big else 1); z = rng.uniform(-10, 40); foot = V(x, hill(x, z) - 3, z); tone = i % 3
        for k in range(5): w = unit(V(rng.uniform(-.8, .8), 1, rng.uniform(-.1, .7))); h = rng.uniform(8, 17); mid = foot + w * h * .5 + V(rng.uniform(-2, 2), 0, 1); P.sweep("body", [foot, mid, foot + w * h, foot + w * (h + .8)], [2.3, 1.7, 1.5, .5], "coral", 5, tone=tone); w2 = unit(w + rng.normal(0, .6, 3)); P.sweep("body", [mid, mid + w2 * h * .3, mid + w2 * h * .5], [1.4, 1.2, .4], "coral", 4, tone=tone)
    for i in range(5): x = at + rng.uniform(-34, 34) * (.6 if big else 1); z = rng.uniform(4, 40); P.barnacle("body", V(x, hill(x, z) - 1, z), V(x * .01, 1, .5), rng.uniform(.9, 1.6))
    for i in range(6): x = at + rng.uniform(-36, 36) * (.6 if big else 1); z = rng.uniform(20, 42); p = V(x, hill(x, z), z); P.sweep("body", [p, p + V(rng.uniform(-3, 3), 1, 5), p + V(rng.uniform(-5, 5), -9, 8), p + V(rng.uniform(-7, 7), -21, 7), p + V(rng.uniform(-8, 8), -32, 5)], [1.2, 3.0, 3.6, 2.8, .3], "weed", 6, .25)
    # Tengeri csillag a középső lapon.
    if big:
        mid = V(-14, hill(-14, 30) - 1, 30); u, r1, r2 = frame(V(-.15, .8, .75), V(1, 0, 0))
        for k in range(5): o = 2 * np.pi * k / 5; e = r1 * np.cos(o) + r2 * np.sin(o); P.sweep("body", [mid + u * 1, mid + e * 6 + u * 2, mid + e * 12 + u * 1, mid + e * 16], [4.6, 3.6, 2.2, .4], "star", 8, .6, near=u)

# ================================================================ A KICSINYEI: kölyökarány – gömbölyű test, nagy, dühös szempár, két kerek ugrásra kész olló, rövid, tömzsi lábak
BK = dict(body=V(0, 12, 0))
for s, n in SIDES:
    BK["claw_" + n] = V(9 * s, 11, 6)
    for i in range(4): BK[f"leg{i}_{n}"] = V((9.5 - .6 * i) * s, 8.5, 3.5 - 3.4 * i)
K = Mu(BK); c = Agyag((-18, 0, -15), (18, 26, 17), .42); c.add("body", ell((0, 13, -.5), (12.2, 7.6, 9.2)), 0); c.add("body", ell((0, 16, 1.5), (8.6, 5.2, 7.2)), 3); c.add("body", ell((0, 9.6, .5), (8.6, 4.2, 7.4)), 2.5)
for s in (1, -1):
    c.add("body", rod((10.2 * s, 14.2, 2), (13.6 * s, 15.6, 2.4), 2.0, .5), 1.4); c.add("body", rod((10.6 * s, 13.2, -2.6), (13.4 * s, 14.0, -3.4), 1.8, .5), 1.4)      # két tompa tüske a páncél szélén
    c.add("body", ell((4.6 * s, 19.4, 5.2), (3.4, 2.6, 3.2)), 1.6)                                   # szemgödör pereme
c.cut(ell((0, 10.6, 9.4), (4.6, 1.9, 2.6), frame(V(1, 0, 0), V(0, 1, 0))), .7)                       # száj
for s in (1, -1): c.cut(ell((4.3 * s, 11.7, 8.8), (1.8, 1.3, 2.2)), .7)                               # fölhúzott szájzug
K.clay(c, 1200, "chitin", gran=.35, belly=True, young=True, fine=1.5)
for s, n in SIDES:
    e = V(4.7 * s, 21.6, 6.6); look = unit(V(.06 * s, -.02, 1)); K.ball("body", e, V(3.5, 3.5, 3.5), "eye", 18, 12, look, look=look)
    K.sweep("body", [e + V(-3.5 * s, .2, 2.0), e + V(-2.4 * s, 1.2, 2.7), e + V(-.9 * s, 2.5, 2.8), e + V(1.2 * s, 3.5, 2.0), e + V(2.8 * s, 3.7, .9), e + V(3.8 * s, 2.9, -.3), e + V(4.0 * s, 1.0, -1.6)], [.6, 1.3, 1.6, 1.6, 1.4, 1.1, .5], "flesh", 9)   # dühös szemhéj
    K.sweep("body", [e + V(1.8 * s, 2.6, -1.2), e + V(2.8 * s, 4.8, -1), e + V(4.2 * s, 6.7, -.8), e + V(6.2 * s, 8.2, -.4), e + V(8.5 * s, 8.9, 0), e + V(11 * s, 8.8, .4)], [.75, .68, .58, .46, .3, .1], "whip", 6)                                          # rövid, kifelé hajló csáp
    for i, (q, L) in enumerate(((1.5, 2.9), (4.0, 2.1))): K.spike("body", V(q * s, 11.9 + .5 * i, 8.6 - .5 * i), V(-.05 * s, -1, .22), V(0, 0, -1), L, .8, "tooth", .3, 6, 3)
    K.spike("body", V(2.8 * s, 9.2, 8.4), V(0, 1, .2), V(0, 0, -1), 1.7, .65, "tooth", .2, 6, 3)
    # Olló: rövid, vastag kar, és egy kerek, belefele hajló csipesz, mint egy bokszkesztyű.
    j = "claw_" + n; g = 1.12 if s > 0 else .94; P0 = BK[j]; E = P0 + V(6.6 * s, -1.6, 4.2); C = E + V(3.4 * s, 6.2, 2.4); d = unit(V(-.10 * s, 1, .12)); q = unit(V(s, .10, 0)); c = Agyag(np.minimum(P0, C) - V(9, 6, 7), np.maximum(P0, C) + V(11, 18, 9), .40)
    c.add(j, rod(P0 - V(1.5 * s, 0, .5), E, 2.0, 2.5), 0); c.add(j, rod(E, C - d * 3 * g, 2.3, 2.3), .8); c.add(j, ell(C, V(4.7, 5.2, 4.0) * g, frame(q, d)), 1.0)
    c.chain(j, [C + d * 1.5 * g + q * 2.4 * g, C + d * 6.2 * g + q * 3.9 * g, C + d * 10.2 * g + q * 1.9 * g, C + d * 11.6 * g - q * .6 * g], [3.0 * g, 2.5 * g, 1.3 * g, .4], 1.2)
    c.chain(j, [C + d * 2.0 * g - q * 2.4 * g, C + d * 5.6 * g - q * 4.2 * g, C + d * 8.8 * g - q * 3.0 * g], [2.3 * g, 1.7 * g, .4], 1.0); c.cut(ell(C + d * 7.0 * g - q * .9 * g, V(1.7, 3.6, 4) * g, frame(q, d)), .6)
    K.clay(c, 680, "chitin", gran=.35, point=(C + d * 11.6 * g - q * 1.2 * g, 6.5 * g, 2.5 * g), joints=[(E, 2.3)], young=True, fine=1.5)
    for i in range(2): K.spike(j, C + d * (5.0 + 2.6 * i) * g + q * (1.7 - .1 * i) * g, -q + d * .15, d, 1.6, .7, "tooth", .2, 5, 3)
    for i in range(4):      # rövid, erős lábak: térd a test mellett, hegy a földön
        h = f"leg{i}_{n}"; P0 = BK[h]; L = [.86, 1.0, 1.06, .96][i]; z = [3.6, 1.0, -2.0, -5.0][i]; kn = P0 + V(6.2 * s * L, 2.6, z * .55); ft = P0 + V(10.6 * s * L, -8.4, z); md = kn + (ft - kn) * .55 + V(1.2 * s, .4, 0)
        c = Agyag(np.minimum(np.minimum(P0, kn), ft) - 3.6, np.maximum(np.maximum(P0, kn), ft) + 3.6, .40); c.add(h, rod(P0 - V(1.5 * s, 0, 0), kn, 1.7, 2.0), 0); c.add(h, rod(kn, md, 1.9, 1.35), .7); c.add(h, rod(md, ft, 1.3, .22), .7)
        K.clay(c, 170, "chitin", gran=.25, point=(ft, 5.5, 2), joints=[(kn + (ft - kn) * .16, 1.5)], young=True, fine=1.5)
# ================================================================ FESTÉS
deep, wine, rust, ember, bone, black = rgb("240a14"), rgb("5e1420"), rgb("a8361f"), rgb("df7431"), rgb("e9cfa2"), rgb("0f080d")
lerp = lambda a, b, t: a + (b - a) * (np.clip(t, 0, 1)[:, None] if np.ndim(t) else t)
def tilt(P, n, rise, eps=.10):
    """A rise(p) apró domborzattól megdöntött felszín."""
    t = unit_(np.cross(n, np.where(np.abs(n[:, :1]) < .8, [[1., 0, 0]], [[0., 1, 0]])).astype(np.float32)); b = np.cross(n, t); h = rise(P); return h, unit_(n - t * ((rise((P + t * eps).astype(np.float32)) - h) / eps)[:, None] - b * ((rise((P + b * eps).astype(np.float32)) - h) / eps)[:, None])
d_core = lambda p: np.clip((40 - p[:, 1]) / 12, 0, 1)
def shade(k, P, N, aux):
    o = PIECES[k]; kind = o["kind"]; P = P.astype(np.float32); ao = np.ones(len(P), np.float32); curve = np.zeros(len(P), np.float32); real = N.astype(np.float32)
    if "clay" in o:
        c = o["clay"]; f = c.f.astype(np.float32); grid = lambda p: ((p - c.LOW) / c.S).astype(np.float32); gr = lambda p: unit_(np.stack([sample(g, grid(p)) for g in o["grad"]], 1))
        for _ in range(3): real = gr(P); P = (P - real * np.clip(sample(f, grid(P)), -3, 3)[:, None]).astype(np.float32)
        real = gr(P); real = np.where(((real * N).sum(1) > .05)[:, None], real, N).astype(np.float32); base = sample(f, grid(P))
        for h, w in ((1.5, .22), (3, .24), (8, .24), (16, .22), (28, .18)): ao -= w * np.clip(1 - sample(f, grid(P + real * h)) / h, 0, 1)
        soft = nd.gaussian_filter(f, 2.5 / c.S).astype(np.float32); curve = np.clip((sample(soft, grid(P)) - base) * 1.1, -1.5, 1.5); ao = np.clip(ao, 0, 1)
    n = len(P); glow = np.zeros(n, np.float32); x, y, z = P.T; up = real[:, 1]; A = aux.astype(np.float32); t = A[:, 0]
    if kind == "chitin":
        joint = np.zeros(n, np.float32)
        for p, r in o.get("joints", []): joint = np.maximum(joint, smooth(r, r * .45, np.linalg.norm(P - p, axis=1)).astype(np.float32))
        tip = np.zeros(n, np.float32)
        if "tip" in o: W, s, a, b = o["tip"]; tip = smooth(a, b, (x - W[0]) * s + 7 * noise(P, 16, 5, 2)).astype(np.float32)
        if "point" in o: F, a, b = o["point"]; tip = smooth(a, b, np.linalg.norm(P - F, axis=1) + 5 * noise(P, 9, 6)).astype(np.float32)
        under = smooth(-.15, -.7, up + .22 * noise(P, 22, 7, 2)).astype(np.float32) if o.get("belly") else np.zeros(n, np.float32)
        patch = smooth(-.35, .25, noise(P, 26, 8, 2) + .3 * up); fs = o.get("fine", 1.); gran = o.get("gran", 1.) * (1 - joint) * (1 - .8 * tip) * (1 - .75 * under)
        def rise(p):
            p = (p * fs).astype(np.float32); a = cells(p, 2.7, 3); b = cells(p, 1.25, 4); pit = cells(p, 4.6, 5); wr = noise((p * np.array([1, 2.6, 1], np.float32)).astype(np.float32), 1.5, 9, 2)
            big = np.clip(1 - (a[:, 0] / (.34 + .22 * a[:, 2])) ** 2, 0, 1) ** .8; small = np.clip(1 - (b[:, 0] / .52) ** 2, 0, 1)
            return (.62 * big * gran * (.35 + .65 * patch) + .17 * small * gran - .26 * np.clip(1 - (pit[:, 0] / .26) ** 2, 0, 1) * (1 - joint) * (1 - gran * .4) + .30 * joint * wr) / fs
        h, real = tilt(P, real, rise, .10 / fs); O = P; P = (P * fs).astype(np.float32); a = cells(P, 2.7, 3); big = np.clip(1 - (a[:, 0] / (.34 + .22 * a[:, 2])) ** 2, 0, 1) * gran; pit = np.clip(1 - (cells(P, 4.6, 5)[:, 0] / .32) ** 2, 0, 1)
        flow = noise(P, 34, 11, 3); marble = np.abs(noise((P + 5 * np.stack([noise(P, 15, 12), noise(P, 15, 13), noise(P, 15, 14)], 1)).astype(np.float32), 13, 15, 2))
        c = lerp(np.tile(rust, (n, 1)), wine, smooth(-.35, .75, up + .6 * flow)); c = lerp(c, deep, smooth(.35, 1.0, up + .5 * noise(P, 18, 16, 2)) * .8); c = lerp(c, ember, smooth(.10, .5, flow - .35 * up) * .55)
        c = lerp(c, deep * .8, smooth(.10, .02, marble) * .6); c = lerp(c, ember * 1.05, smooth(.30, .5, marble) * .30)                              # márványos erezet
        c = lerp(c, lerp(np.tile(bone, (n, 1)), ember, smooth(-.2, .5, noise(P, 12, 17, 3))), under * .92)
        c = lerp(c, np.tile(rgb("f2b27a"), (n, 1)), big * (.25 + .35 * patch) * (1 - .6 * under)); c = lerp(c, deep * .5, pit * .30 * (1 - joint))                 # világos szemcsék, sötét gödröcskék
        c = lerp(c, np.tile(bone, (n, 1)), smooth(.35, 1.2, curve) * (.40 + .3 * noise(P, 3.5, 18, 2)))                                              # kopott élek
        if o.get("young"):      # fiatal páncél: tiszta, élénk vörös, sötétebb hát, világos has, kevés nagy folt
            fresh = lerp(np.tile(rgb("d2442a"), (n, 1)), rgb("8e1f26"), smooth(.25, .95, up + .25 * noise(O.astype(np.float32), 7, 93, 2))); fresh = lerp(fresh, rgb("f08a45"), smooth(.25, -.35, up)); fresh = lerp(fresh, rgb("ffdba6"), smooth(-.25, -.8, up)); dots = np.clip(1 - (cells(O.astype(np.float32), 5.2, 92)[:, 0] / .27) ** 2, 0, 1); fresh = lerp(fresh, rgb("ffb469"), smooth(.1, .5, dots) * smooth(.0, .5, up) * .8); c = lerp(c, fresh, .90)
        scratch = smooth(.60, .72, noise((P @ np.array([[.16, 1.5, .4], [1.3, -.2, .5], [.3, .5, -1.4]], np.float32)).astype(np.float32), 2.6, 19, 2)) * (1 - joint); c = lerp(c, np.tile(rgb("caa088"), (n, 1)), scratch * (.1 if o.get("young") else .45))
        c = lerp(c, rgb("33402a"), smooth(.25, .7, up + .8 * noise(P, 11, 20, 3)) * smooth(-.2, -.9, curve - .2) * (.0 if o.get("young") else .55))                                 # alga az árkokban
        c = lerp(c, lerp(np.tile(rgb("b8605a"), (n, 1)), rgb("e8b09a"), .5 + .5 * noise(P, 2.2, 21, 2)), joint * .88)                                      # puha, rózsás ízületi hártya
        c = lerp(c, lerp(np.tile(black, (n, 1)), rgb("3a1a22"), smooth(0, .6, noise(P, 7, 22, 3))), tip * .95)
        P = O.astype(np.float32); wet = .50 + .22 * noise(P, 6, 23, 2) + .35 * tip - .25 * joint - .2 * under + .18 * big - .25 * pit
        if o.get("mouth"):
            m = np.minimum(ell((0, 63, 62), (34, 15, 17))[0](P), ell((0, 61, 48), (22, 12, 17))[0](P)); inside = smooth(2, -1, m); c = lerp(c, lerp(np.tile(rgb("1c0409"), (n, 1)), rgb("7a1a28"), smooth(44, 62, z)), inside); c = lerp(c, rgb("c25a5c"), smooth(5, .5, np.abs(m)) * .55); wet = wet + .4 * inside
        if o.get("cracks"):   # izzó repedések: csak ott látszanak, ahonnan letört a kőpáncél
            e = cells((P + 2.2 * np.stack([noise(P, 7, 31, 2), noise(P, 7, 32, 2), noise(P, 7, 33, 2)], 1)).astype(np.float32), 21, 34); gap = e[:, 1] - e[:, 0]; where = smooth(.25, .6, up) * smooth(97, 104, y) * smooth(50, 38, np.abs(z + 2)); line = smooth(.055, .018, gap) * where; halo = smooth(.20, .03, gap) * where
            c = lerp(c, deep * .5, halo * .7); c = lerp(c, lerp(np.tile(rgb("ff7a1e"), (n, 1)), rgb("ffe08a"), smooth(.03, .0, gap)), line); glow = (line * .95).astype(np.float32)
        ao2 = ao * (1 - .35 * pit) * np.clip(1 + .5 * np.minimum(curve, 0), .25, 1)
    elif kind == "rock":
        bed = noise((P * np.array([.35, 1.6, .35], np.float32)).astype(np.float32), 7, 41, 3); col_ = o.get("column")
        def rise(p): e = cells(p, 9, 42); f = cells(p, 1.9, 43); return -.55 * smooth(.10, .0, e[:, 1] - e[:, 0]) * (0 if col_ else 1) + .30 * noise(p, 2.2, 44, 3) + .10 * noise(p, .8, 45, 2) - .30 * np.clip(1 - (f[:, 0] / .34) ** 2, 0, 1) * (f[:, 2] > .55)
        h, real = tilt(P, real, rise); stone = lerp(np.tile(rgb("3c4047"), (n, 1)), rgb("8c857c"), .5 + .8 * bed + .25 * noise(P, 3, 46, 3)); stone = lerp(stone, rgb("6e7f83"), smooth(.1, .6, noise(P, 24, 47, 2)) * .5)
        if col_: stone = lerp(stone, rgb("b9b3a2"), .55)
        moss = smooth(.30, .85, up * .8 + .95 * noise(P, 13, 48, 4) - .15) * (0.55 if col_ else 1); leaf = noise(P, 1.3, 49, 2)
        _, green = tilt(P, real, lambda p: .5 * noise(p, 1.3, 49, 2)); real = unit_(real * (1 - moss)[:, None] + green * moss[:, None]); c = lerp(stone, lerp(np.tile(rgb("18281f"), (n, 1)), rgb("59683a"), .42 + .6 * leaf + .2 * up), moss * .92)
        c = lerp(c, rgb("cfc6b2"), smooth(.35, 1.2, curve) * .5 * (1 - moss)); c = lerp(c, rgb("b06a3a"), smooth(.35, .6, noise(P, 9, 50, 3)) * .28 * (1 - moss)); wet = .25 + .15 * noise(P, 5, 51, 2) + .1 * moss; ao2 = ao * np.clip(1 + .6 * np.minimum(curve, 0), .2, 1)
    else:
        ring = lambda p: noise(p, .9, 60, 2); ao2 = np.ones(n, np.float32); wet = np.full(n, .5, np.float32); r = A[:, 2]
        if kind == "horn":
            _, real = tilt(P, real, lambda p: .16 * noise(p, 1.6, 61, 2)); c = lerp(np.tile(wine * .8, (n, 1)), rust, t * 2.2); c = lerp(c, np.tile(bone, (n, 1)), smooth(.25, .85, t + .10 * noise(P, 3, 62, 2))); c = c * (.90 + .10 * np.sin(t * 46 + 3 * noise(P, 4, 63)))[:, None]; c = lerp(c, black, smooth(.9, 1, t) * .5); ao2 = .55 + .45 * smooth(0, .25, t); wet += .15
        elif kind in ("tooth", "molar"):
            _, real = tilt(P, real, lambda p: .10 * noise(p, 1.0, 64, 2)); c = lerp(np.tile(rgb("5a2a22"), (n, 1)), rgb("d8c090"), smooth(.0, .55, t + .12 * noise(P, 2, 65, 2))); c = lerp(c, rgb("8a5a34"), smooth(.2, .6, noise(P, 1.6, 66, 3)) * .5); ao2 = .5 + .5 * smooth(0, .4, t); wet += .3
        elif kind == "hair": c = lerp(np.tile(rgb("3a1c14"), (n, 1)), rgb("d9a25e"), t); wet *= .5
        elif kind == "whip": c = lerp(np.tile(wine, (n, 1)), ember, .3 + .5 * t); band = np.sin(np.sqrt((P * P).sum(1)) * 2.6) ; c = c * (.82 + .25 * (band > -.3))[:, None]; _, real = tilt(P, real, lambda p: .18 * np.sin(np.sqrt((p * p).sum(1)) * 2.6))
        elif kind == "flesh": _, real = tilt(P, real, lambda p: .22 * noise((p * np.array([1, 2.4, 1], np.float32)).astype(np.float32), 1.5, 67, 3)); c = lerp(np.tile(wine * .8, (n, 1)), rgb("c4553e"), .5 + .6 * noise(P, 2.6, 68, 3)); c = lerp(c, rgb("e0a080"), smooth(.3, .6, noise(P, 1.4, 69, 2)) * .4); ao2 = .6 + .4 * smooth(0, .3, t); wet += .25
        elif kind == "barnacle":
            a = np.arctan2(*np.linalg.lstsq(np.eye(2), np.stack([A[:, 1], np.sqrt(np.clip(1 - A[:, 1] ** 2, 0, 1))]), rcond=None)[0]); rib = np.abs(np.sin(a * 5.5)); _, real = tilt(P, real, lambda p: .22 * noise(p, 1.1, 70, 3)); c = lerp(np.tile(rgb("2e2826"), (n, 1)), rgb("a89a80"), smooth(0, .5, t) * (.35 + .65 * rib) + .2 * noise(P, 1.5, 71, 2)); c = lerp(c, rgb("2a1c20"), smooth(.74, .84, t)); c = lerp(c, rgb("a0604a"), smooth(.93, .97, t) * .8); ao2 = .6 + .4 * smooth(0, .25, t); wet *= .6
        elif kind == "coral": tone = [rgb("93384a"), rgb("a86a3c"), rgb("5c4480")][o["tone"]]; f = cells(P, 1.5, 72); _, real = tilt(P, real, lambda p: -.30 * np.clip(1 - (cells(p, 1.5, 72)[:, 0] / .42) ** 2, 0, 1)); c = lerp(np.tile(tone * .45, (n, 1)), tone, .3 + t); c = lerp(c, np.tile(tone * .5 + .42, (n, 1)), smooth(.8, 1, t) * .7); c = lerp(c, tone * .3, np.clip(1 - (f[:, 0] / .3) ** 2, 0, 1) * .7); wet *= .5
        elif kind == "weed": c = lerp(np.tile(rgb("182c1c"), (n, 1)), rgb("6f8a35"), t + .3 * noise(P, 3, 73, 2)); _, real = tilt(P, real, lambda p: .2 * noise((p * np.array([2.5, .5, 1], np.float32)).astype(np.float32), 1.6, 74, 2)); wet += .2
        elif kind == "star": f = cells(P, 1.7, 75); dot = np.clip(1 - (f[:, 0] / .45) ** 2, 0, 1); _, real = tilt(P, real, lambda p: .45 * np.clip(1 - (cells(p, 1.7, 75)[:, 0] / .45) ** 2, 0, 1)); c = lerp(np.tile(rgb("b5502a"), (n, 1)), rgb("ffd9a0"), dot * .85)
        elif kind == "core":
            # Belülről izzó, lüktető hártya: sötét erek hálója alatt láva.
            e = cells((P + 1.4 * np.stack([noise(P, 5, 81, 2), noise(P, 5, 82, 2), noise(P, 5, 83, 2)], 1)).astype(np.float32), 7.5, 84); gap = e[:, 1] - e[:, 0]; vein = smooth(.20, .05, gap); _, real = tilt(P, real, lambda p: .5 * smooth(.25, .0, (lambda q: q[:, 1] - q[:, 0])(cells(p, 7.5, 84))) + .10 * noise(p, 1.4, 85, 2))
            heat = np.clip(.75 * d_core(P) + .35 * noise(P, 4, 86, 3) + .25, 0, 1); c = lerp(np.tile(rgb("d6280c"), (n, 1)), rgb("ffb347"), heat ** 1.5); c = lerp(c, rgb("7a1010"), vein * .75); glow = (.97 - .25 * vein).astype(np.float32); wet += .4
        elif kind == "eye":
            # Izzó szivárványhártya sugaras szálakkal, álló mandula pupillával, sötét peremmel.
            look = o["look"]; d = A / np.maximum(np.linalg.norm(A, axis=1, keepdims=True), 1e-6); q = d[:, 0] if False else d @ look; right = unit(np.cross(V(0, 1, 0), look)); top = np.cross(look, right); u, w = d @ right, d @ top; r = np.sqrt(u * u + w * w) + (q < 0) * 2; an = np.arctan2(w, u)
            fib = np.abs(np.sin(an * 21 + 2.4 * np.sin(an * 5) + r * 5)) * .5 + np.abs(np.sin(an * 47 + 1.7 * np.sin(an * 9 + 1) - r * 8)) * .5; c = lerp(np.tile(rgb("ffe27a"), (n, 1)), rgb("ff8a1a"), smooth(.18, .52, r)); c = lerp(c, rgb("9a1c0c"), smooth(.48, .76, r)); c = c * (.72 + .42 * fib)[:, None]; c = lerp(c, rgb("ffd060"), np.exp(-((r - .30 - .03 * fib) / .05) ** 2) * .6)
            slit = (np.abs(u) / (.155 * np.sqrt(np.clip(1 - (w / .66) ** 2, 1e-4, 1)) + 1e-4)); inside = smooth(1.12, .92, slit) * (np.abs(w) < .66); c = lerp(c, rgb("080306"), inside); white = smooth(.76, .84, r); vein = smooth(.10, .02, np.abs(noise(d * 9, 1.3, 77, 2))); c = lerp(c, lerp(np.tile(rgb("3c1014"), (n, 1)), rgb("a8342a"), vein * .8), white)
            glow = ((1 - white) * .96).astype(np.float32); ao2 = np.where(white > .5, .75, 1.0) * (1 - .25 * smooth(.3, .9, w)); wet = np.full(n, 1., np.float32)
    dusk = lerp(np.tile(rgb("2a1232"), (n, 1)), np.ones(3), .05 + 1.05 * np.clip(ao2, 0, 1) ** 1.35)      # az árnyék lilás, nem fekete
    c = np.where(glow[:, None] > .5, c, c * dusk) if kind != "eye" else c * dusk; return np.c_[c, glow], wet, real

meshes = [S] + PLATES + [K]; data = [m.join() for m in meshes]; print("háromszög", [len(d["f"]) for d in data], flush=True)
laid = festo.spread([(d["v"], d["n"], d["f"]) for d in data], SIZE); sheets = []
for m, d, (old, f, uv) in zip(meshes, data, laid):
    s = dict(v=d["v"][old], n=unit_(d["n"][old]), b=d["b"][old], w=d["w"][old], aux=d["aux"][old], piece=d["piece"][old], uv=uv, f=f); s["t"] = festo.tangents(s["v"], s["n"], uv, f); sheets.append(s)
color, surface = festo.bake(sheets, SIZE, shade); [festo.Image.fromarray(x).save(f"{out_dir}/{name}.webp", lossless=True, method=4, exact=True) for x, name in ((color, "rak_szin"), (surface, "rak_felszin"))]
for name, m, s in zip(["rak", "rak_pancel0", "rak_pancel1", "rak_pancel2", "rak_kicsi"], meshes, sheets):
    head = json.dumps(dict(points=len(s["v"]), faces=len(s["f"]), bones=[[k, *map(float, m.bones[k])] for k in m.names])).encode()
    with open(f"{out_dir}/{name}.bin", "wb") as out:
        out.write(struct.pack("<I", len(head)) + head)
        for x, kind in ((s["v"], "<f4"), (s["n"], "<f4"), (s["t"], "<f4"), (s["uv"], "<f4"), (s["b"], "<i4"), (s["w"], "<f4"), (s["f"], "<i4")): out.write(np.ascontiguousarray(x).astype(kind).tobytes())
    fine = np.array([p["kind"] in ("hair", "weed", "eye", "core", "barnacle") for p in PIECES])[s["piece"][s["f"][:, 0]]]; kept = s["f"][~fine]
    with open(f"{out_dir}/{name}_szeles.bin", "wb") as out:
        head2 = json.dumps(dict(points=len(s["v"]), faces=len(kept), bones=[[k, *map(float, m.bones[k])] for k in m.names])).encode(); out.write(struct.pack("<I", len(head2)) + head2)
        for x, kind in ((s["v"], "<f4"), (s["n"], "<f4"), (s["t"], "<f4"), (s["uv"], "<f4"), (s["b"], "<i4"), (s["w"], "<f4"), (kept, "<i4")): out.write(np.ascontiguousarray(x).astype(kind).tobytes())
    print(name, "csúcs", len(s["v"]), "háromszög", len(s["f"]))
