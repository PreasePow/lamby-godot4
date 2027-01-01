"""Közös szobrászkellékek: sima összeolvasztású formák egy térrácson (Agyag), csontsúlyok, festés, tüskék, csövek, kiírás a ment.gd-nek."""
import json, struct
import numpy as np
from scipy import ndimage as nd
from skimage import measure
import fast_simplification as fs

V = lambda *a: np.array(a, float)
unit = lambda v: np.asarray(v, float) / max(np.linalg.norm(v), 1e-9)
mix = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[..., None]
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255
def wave(p, f, seed):
    r = np.random.default_rng(seed); out = 0
    for i in range(5): k = unit(r.normal(size=3)) * f * (1 + .35 * i); out = out + np.sin(p @ k + r.uniform(0, 6.28))
    return out / 5
def ell(c, r, turn=None):
    c = np.asarray(c, float); r = np.asarray(r, float); M = np.eye(3) if turn is None else np.stack([unit(t) for t in turn])
    def d(p):
        q = (p - c) @ M.T; k0 = np.linalg.norm(q / r, axis=-1); k1 = np.linalg.norm(q / (r * r), axis=-1)
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)
    return d, c - r.max(), c + r.max()
def rod(a, b, ra, rb, flat=1.0, side=(0, 0, 1)):
    """Két gömb burka; flat < 1: a side irányban lapított."""
    a = np.asarray(a, float); b = np.asarray(b, float); way = b - a; L = max(way @ way, 1e-6); m = max(ra, rb); s = unit(side)
    def d(p):
        t = np.clip(((p - a) @ way) / L, 0, 1); q = p - a - t[..., None] * way
        if flat != 1.0: q = q + (q @ s)[..., None] * s * (1 / flat - 1)
        return np.linalg.norm(q, axis=-1) - (ra + (rb - ra) * t)
    return d, np.minimum(a, b) - m, np.maximum(a, b) + m
def frame(way, near): x = unit(way); near = np.asarray(near, float); y = unit(near - x * (near @ x)); return x, y, np.cross(x, y)

class Agyag:
    def __init__(self, lo, hi, step):
        self.LOW = np.array(lo, float); self.S = step; self.N = np.ceil((np.array(hi, float) - self.LOW) / step).astype(int); self.f = np.full(self.N, 40.0, np.float32); self.parts = []
    def _grid(self, lo, hi):
        a = np.clip(np.floor((lo - self.LOW) / self.S).astype(int), 0, self.N - 1); b = np.clip(np.ceil((hi - self.LOW) / self.S).astype(int) + 1, 1, self.N)
        return tuple(slice(a[i], b[i]) for i in range(3)), np.stack(np.meshgrid(*[self.LOW[i] + self.S * np.arange(a[i], b[i]) for i in range(3)], indexing="ij"), -1).astype(np.float32)
    def add(self, bone, shape, k=4.0):
        d, lo, hi = shape; s, p = self._grid(lo - k * 2 - 3, hi + k * 2 + 3); v = d(p).astype(np.float32); f = self.f[s]
        h = np.maximum(k - np.abs(f - v), 0) / max(k, 1e-6); self.f[s] = np.minimum(f, v) - h ** 3 * k / 6
        if bone: self.parts.append((bone, d))
    def cut(self, shape, k=2.0):
        d, lo, hi = shape; s, p = self._grid(lo - k * 2 - 3, hi + k * 2 + 3); v = -d(p).astype(np.float32); f = self.f[s]
        h = np.maximum(k - np.abs(f - v), 0) / k; self.f[s] = np.maximum(f, v) + h ** 3 * k / 6
    def chain(self, bone, pts, radii, k=3.0):
        for i in range(len(pts) - 1): self.add(bone, rod(pts[i], pts[i + 1], radii[i], radii[i + 1]), k)
    def noise(self, scale, seed):
        r = np.random.default_rng(seed); scale = scale / self.S; size = np.ceil(self.N / scale).astype(int) + 3
        return nd.map_coordinates(r.standard_normal(size).astype(np.float32), np.stack(np.meshgrid(*[np.arange(n) / scale for n in self.N], indexing="ij")), order=1).astype(np.float32)
    def rough(self, rules, warts=None):
        """Dudorok: [(méret, erő, mag)]; warts: (méret, küszöb, erő, mag) ritka kiálló bibircsók."""
        b = sum(self.noise(s, n) * a for s, a, n in rules)
        if warts: b = b + np.maximum(self.noise(warts[0], warts[3]) - warts[1], 0) * warts[2]
        self.f -= np.where(np.abs(self.f) < 8, b, 0); self.f = nd.gaussian_filter(self.f, .6)
    def mesh(self, target, far=(3, 8, 16, 28)):
        f = self.f; lab = measure.label(f < 0); big = np.bincount(lab.ravel())[1:].argmax() + 1; f[(lab > 0) & (lab != big)] = 3
        v, t, _, _ = measure.marching_cubes(f, 0.0, spacing=(self.S,) * 3); v, t = fs.simplify(v.astype(np.float32), t.astype(np.int64), target_count=target, agg=7)
        look = lambda g, p: nd.map_coordinates(g, (p / self.S).T, order=1, mode="nearest")
        n = np.stack([look(nd.gaussian_filter(g, .6), v) for g in np.gradient(f)], -1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
        ao = np.ones(len(v))
        for h, w in zip(far, (.28, .26, .24, .22)): ao -= w * np.clip(1 - look(f, v + n * h) / h, 0, 1)
        curve = np.clip(look(nd.gaussian_filter(f, 3.0), v) - look(f, v), -1.5, 1.5)
        return v + self.LOW, t, n, np.clip(ao, 0, 1), curve

class Szobor:
    def __init__(self, bones):
        self.bones = bones; self.names = list(bones); self.o = dict(v=[], n=[], c=[], b=[], w=[], f=[], seat=[], cover=[]); self.count = 0
    def put(self, v, n, c, bone, f, cover=None):
        v = np.asarray(v, float); m = len(v); o = self.o; o["v"].append(v); o["n"].append(np.asarray(n, float)); o["c"].append(np.asarray(c, float)); o["f"].append(np.asarray(f) + self.count); self.count += m
        if isinstance(bone, str): o["b"].append(np.tile([self.names.index(bone), 0, 0, 0], (m, 1))); o["w"].append(np.tile([1., 0, 0, 0], (m, 1)))
        else: o["b"].append(np.asarray(bone[0])); o["w"].append(np.asarray(bone[1]))
        o["seat"].append(v if cover is not None else np.zeros((m, 3))); o["cover"].append(np.zeros(m) if cover is None else cover)
    def clay(self, clay, target, paint, soft=4.0, cover=.0):
        v, t, n, ao, curve = clay.mesh(target); dist = np.full((len(v), len(self.names)), 99.0)
        for bone, d in clay.parts: i = self.names.index(bone); dist[:, i] = np.minimum(dist[:, i], d(v))
        d = dist - dist.min(1, keepdims=True); w = np.exp(-d / soft); ids = np.argsort(-w, 1)[:, :4]; ws = np.take_along_axis(w, ids, 1); ws[ws < .05] = 0; ws /= ws.sum(1, keepdims=True)
        pad = 4 - ids.shape[1]; ids = np.pad(ids, ((0, 0), (0, pad))); ws = np.pad(ws, ((0, 0), (0, pad)))
        col, glow = paint(v, n, ao, curve); self.put(v, n, np.c_[col, 1 - glow], (ids, ws), t, np.full(len(v), cover) * (1 - glow))
    def spike(self, bone, root, way, bend, size, fat, base, tip, turn=.5, sides=6, rows=6, glow=1.0):
        rows = min(rows, 4); sides = min(sides, 6)
        x, y, z = frame(way, bend); v = []; n = []; c = []; at = np.array(root, float); a = 0
        for r in range(rows + 1):
            t = r / rows; d = x * np.cos(a) + y * np.sin(a); u = -x * np.sin(a) + y * np.cos(a); rad = fat * (1 - t) ** .7 + .08
            for k in range(sides):
                o = 2 * np.pi * k / sides; e = u * np.cos(o) + z * np.sin(o); v.append(at + e * rad); n.append(unit(e + d * .25)); c.append(np.r_[mix(base[None], tip[None], np.array([t ** .6 + .12 * np.cos(o)]))[0], glow])
            at = at + d * size / rows; a += turn / rows
        self.put(v, n, c, bone, [t for r in range(rows) for k in range(sides) for t in ((r * sides + k, (r + 1) * sides + (k + 1) % sides, r * sides + (k + 1) % sides), (r * sides + k, (r + 1) * sides + k, (r + 1) * sides + (k + 1) % sides))])
    def tube(self, bone, pts, radii, tones, sides=8):
        v = []; n = []; c = []
        for i, p in enumerate(pts):
            x, y, z = frame(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)], V(.13, .9, .42))
            for k in range(sides): o = 2 * np.pi * k / sides; e = y * np.cos(o) + z * np.sin(o); v.append(p + e * radii[i]); n.append(e); c.append(tones[i])
        self.put(v, n, c, bone, [t for r in range(len(pts) - 1) for k in range(sides) for t in ((r * sides + k, r * sides + (k + 1) % sides, (r + 1) * sides + (k + 1) % sides), (r * sides + k, (r + 1) * sides + (k + 1) % sides, (r + 1) * sides + k))])
    def ball(self, bone, at, size, tone, sides=14, rows=9):
        v = []; n = []; c = []
        for r in range(rows + 1):
            a = np.pi * r / rows
            for k in range(sides): o = 2 * np.pi * k / sides; e = V(np.sin(a) * np.cos(o), np.cos(a), np.sin(a) * np.sin(o)); v.append(at + e * size); n.append(e); c.append(tone(e) if callable(tone) else tone)
        self.put(v, n, c, bone, [t for r in range(rows) for k in range(sides) for t in ((r * sides + k, (r + 1) * sides + (k + 1) % sides, r * sides + (k + 1) % sides), (r * sides + k, (r + 1) * sides + k, (r + 1) * sides + (k + 1) % sides))])
    def shell(self, bone, at, way, q, tone=rgb("d8ccb0")):
        x = unit(way); _, y, z = frame(x, V(.3, .2, .9)); v = []; n = []; c = []
        for r, (rad, up) in enumerate([(4.6, -2.5), (3.7, 2.2), (2.1, 4.4), (1.3, 2.0)]):
            for k in range(8): o = 2 * np.pi * k / 8; e = y * np.cos(o) + z * np.sin(o); v.append(at + (e * rad * (1 + .14 * (k % 2)) + x * up) * q); n.append(e if r < 3 else -e); c.append(np.r_[tone * (.5 + .22 * r if r < 3 else .2) * (1 - .2 * (k % 2)), 1])
        self.put(v, n, c, bone, [t for r in range(3) for k in range(8) for t in ((r * 8 + k, r * 8 + (k + 1) % 8, (r + 1) * 8 + (k + 1) % 8), (r * 8 + k, (r + 1) * 8 + (k + 1) % 8, (r + 1) * 8 + k))])
    def save(self, path, size=2.0):
        o = {k: np.concatenate(x) for k, x in self.o.items()}; v, n, f = o["v"], o["n"], o["f"].astype("<i4")
        q = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); bad = (q * (n[f[:, 0]] + n[f[:, 1]] + n[f[:, 2]])).sum(1) > 0; f[bad] = f[bad][:, ::-1]
        a, c = n[:, 1] ** 2, n[:, 2] ** 2; uv = np.c_[c / (a + c + 1e-6), o["cover"]]
        head = json.dumps(dict(points=len(v), faces=len(f), bones=[[k, *map(float, self.bones[k])] for k in self.names])).encode()
        with open(path, "wb") as out:
            out.write(struct.pack("<I", len(head)) + head)
            for x, kind in ((v, "<f4"), (n, "<f4"), (np.clip(o["c"], 0, 1), "<f4"), (o["b"], "<i4"), (o["w"], "<f4"), (o["seat"], "<f4"), (uv, "<f4"), (np.full((len(v), 2), size), "<f4"), (f, "<i4")): out.write(np.ascontiguousarray(x).astype(kind).tobytes())
        print(path, "csúcs", len(v), "háromszög", len(f))
