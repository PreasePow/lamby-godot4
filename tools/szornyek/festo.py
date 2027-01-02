"""Textúrafestő: a szobrokat kiteríti egy közös képre (xatlas), és a részletes formából rásüti a színt, a fényességet és a domborzatot.
Egy színkép (rgb = szín, a = magától világít) és egy felületkép (rg = a felszín dőlése, b = nedves fényesség) lesz belőle.
Kell hozzá: numpy scipy numba xatlas pillow"""
import numpy as np, xatlas
from numba import njit, prange
from scipy import ndimage as nd
from PIL import Image
Image.MAX_IMAGE_PIXELS = None

@njit(inline="always")
def _h(x, y, z, s):
    h = (x * 374761393 + y * 668265263 + z * 2147483647 + s * 974634777) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF) / 16777215.0

@njit(parallel=True, fastmath=True)
def noise(p, scale, seed, octaves=1):
    """Sima zaj -1..1; scale = egy hullám hossza."""
    n = len(p); out = np.empty(n, np.float32)
    for i in prange(n):
        s = 0.0; a = 1.0; w = 0.0; q = 1.0 / scale
        for o in range(octaves):
            x = p[i, 0] * q; y = p[i, 1] * q; z = p[i, 2] * q; xi = int(np.floor(x)); yi = int(np.floor(y)); zi = int(np.floor(z)); fx = x - xi; fy = y - yi; fz = z - zi
            fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy); fz = fz * fz * (3 - 2 * fz); v = 0.0
            for dx in range(2):
                for dy in range(2):
                    for dz in range(2): v += _h(xi + dx, yi + dy, zi + dz, seed + o) * (fx if dx else 1 - fx) * (fy if dy else 1 - fy) * (fz if dz else 1 - fz)
            s += a * (v * 2 - 1); w += a; a *= 0.5; q *= 2.03
        out[i] = s / w
    return out

@njit(parallel=True, fastmath=True)
def cells(p, scale, seed):
    """Cellák: a legközelebbi és a második pont távolsága (a scale arányában), és a cella véletlen száma."""
    n = len(p); out = np.empty((n, 3), np.float32)
    for i in prange(n):
        x = p[i, 0] / scale; y = p[i, 1] / scale; z = p[i, 2] / scale; xi = int(np.floor(x)); yi = int(np.floor(y)); zi = int(np.floor(z)); a = 9.0; b = 9.0; who = 0.0
        for dx in range(-1, 2):
            for dy in range(-1, 2):
                for dz in range(-1, 2):
                    cx = xi + dx; cy = yi + dy; cz = zi + dz
                    ex = cx + _h(cx, cy, cz, seed) - x; ey = cy + _h(cx, cy, cz, seed + 7) - y; ez = cz + _h(cx, cy, cz, seed + 13) - z; d = ex * ex + ey * ey + ez * ez
                    if d < a: b = a; a = d; who = _h(cx, cy, cz, seed + 29)
                    elif d < b: b = d
        out[i, 0] = np.sqrt(a); out[i, 1] = np.sqrt(b); out[i, 2] = who
    return out

@njit(parallel=True, fastmath=True)
def sample(f, p):
    """Háromirányú lineáris minta egy rácsból (p rácsegységben)."""
    n = len(p); out = np.empty(n, np.float32); a, b, c = f.shape
    for i in prange(n):
        x = min(max(p[i, 0], 0.0), a - 1.001); y = min(max(p[i, 1], 0.0), b - 1.001); z = min(max(p[i, 2], 0.0), c - 1.001); xi = int(x); yi = int(y); zi = int(z); fx = x - xi; fy = y - yi; fz = z - zi
        out[i] = (((f[xi, yi, zi] * (1 - fz) + f[xi, yi, zi + 1] * fz) * (1 - fy) + (f[xi, yi + 1, zi] * (1 - fz) + f[xi, yi + 1, zi + 1] * fz) * fy) * (1 - fx)
                  + ((f[xi + 1, yi, zi] * (1 - fz) + f[xi + 1, yi, zi + 1] * fz) * (1 - fy) + (f[xi + 1, yi + 1, zi] * (1 - fz) + f[xi + 1, yi + 1, zi + 1] * fz) * fy) * fx)
    return out

@njit
def raster(uv, faces, size, who, bary):
    for t in range(len(faces)):
        x0, y0 = uv[faces[t, 0]] * size - .5; x1, y1 = uv[faces[t, 1]] * size - .5; x2, y2 = uv[faces[t, 2]] * size - .5; area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9: continue
        for y in range(max(0, int(min(y0, y1, y2) - 1)), min(size - 1, int(max(y0, y1, y2) + 2)) + 1):
            for x in range(max(0, int(min(x0, x1, x2) - 1)), min(size - 1, int(max(x0, x1, x2) + 2)) + 1):
                a = ((x1 - x) * (y2 - y) - (x2 - x) * (y1 - y)) / area; b = ((x2 - x) * (y0 - y) - (x0 - x) * (y2 - y)) / area; c = 1 - a - b; e = -0.75 / max(np.sqrt(abs(area)), 1.0)
                if a >= e and b >= e and c >= e and (who[y, x] < 0 or min(a, b, c) >= 0): who[y, x] = t; bary[y, x, 0] = a; bary[y, x, 1] = b

unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)

def spread(meshes, size, gap=5):
    """Kiteríti a hálókat egy közös lapra. Visszaadja hálónként: (régi csúcs sorszáma, lapok, uv)."""
    area = sum(np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1).sum() / 2 for v, n, f in meshes); dense = float(np.sqrt(size * size * .55 / area))
    for attempt in range(8):       # annyi képpont jusson egy egységre, hogy minden elférjen egy lapon
        atlas = xatlas.Atlas()
        for v, n, f in meshes: atlas.add_mesh(v.astype(np.float32), f.astype(np.uint32), n.astype(np.float32))
        c = xatlas.ChartOptions(); c.max_iterations = 3; c.normal_deviation_weight = 2.0; c.max_cost = 2.0; p = xatlas.PackOptions(); p.padding = gap; p.resolution = 0; p.texels_per_unit = dense; atlas.generate(c, p)
        print("lap", atlas.width, atlas.height, "folt", atlas.chart_count, "képpont/egység", round(dense, 2), flush=True); big = max(atlas.width, atlas.height)
        if big <= size: break
        dense *= size / big * .995
    out = []
    for i in range(len(meshes)):
        m, f, uv = atlas[i]; out.append((m.astype(int), f.astype(int), uv * np.array([atlas.width, atlas.height]) / size))
    return out

def tangents(v, n, uv, f):
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; e1, e2 = b - a, c - a; d1, d2 = uv[f[:, 1]] - uv[f[:, 0]], uv[f[:, 2]] - uv[f[:, 0]]; r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]; r = np.where(np.abs(r) < 1e-12, 1e-12, r)[:, None]
    t = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / r; s = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / r; area = np.linalg.norm(np.cross(e1, e2), axis=1, keepdims=True); T = np.zeros_like(v); S = np.zeros_like(v)
    for k in range(3): np.add.at(T, f[:, k], unit(t) * area); np.add.at(S, f[:, k], unit(s) * area)
    T = unit(T - n * (T * n).sum(1, keepdims=True)); w = np.where((np.cross(n, T) * S).sum(1) < 0, -1., 1.); return np.c_[T, w]

def bake(sheets, size, shade):
    """sheets: hálónként dict(v, n, t, uv, f, aux, piece). shade(piece, P, N, aux) -> szín(4), fényesség, a valódi felszíni irány."""
    who = np.full((size, size), -1, np.int32); bary = np.zeros((size, size, 2), np.float32); base = 0; faces = []; data = {k: [] for k in ("v", "n", "t", "aux", "piece", "uv")}; count = 0
    for s in sheets:
        faces.append(s["f"] + count); count += len(s["v"])
        for k in data: data[k].append(s[k])
    f = np.concatenate(faces); d = {k: np.concatenate(x) for k, x in data.items()}; raster(d["uv"].astype(np.float64), f, size, who, bary)
    ys, xs = np.nonzero(who >= 0); tri = f[who[ys, xs]]; w = np.c_[bary[ys, xs], 1 - bary[ys, xs].sum(1)].astype(np.float32); print("festett képpont", len(ys), "kihasználtság", round(len(ys) / size / size, 3), flush=True)
    mixed = lambda k: sum(d[k][tri[:, i]].astype(np.float32) * w[:, i:i + 1] for i in range(3)); piece = d["piece"][tri[:, 0]]
    col = np.zeros((size, size, 4), np.float32); surf = np.zeros((size, size, 3), np.float32); surf[...] = (.5, .5, .5)
    P, N, T, A = mixed("v"), unit(mixed("n")), mixed("t"), mixed("aux")
    for k in np.unique(piece):
        at = piece == k; c, wet, real = shade(int(k), P[at], N[at], A[at]); n = N[at]; t = unit(T[at][:, :3] - n * (T[at][:, :3] * n).sum(1, keepdims=True)); b = np.cross(n, t) * np.sign(T[at][:, 3:4]); z = np.maximum((real * n).sum(1), .12)
        q = np.c_[(real * t).sum(1), (real * b).sum(1), z]; q = unit(q); col[ys[at], xs[at]] = np.clip(c, 0, 1); surf[ys[at], xs[at]] = np.c_[q[:, 0] * .5 + .5, q[:, 1] * .5 + .5, np.clip(wet, 0, 1)]
    # A foltok közötti rést a legközelebbi festett képpont tölti ki, hogy messziről se látszódjon varrat.
    near = nd.distance_transform_edt(who < 0, return_distances=False, return_indices=True); col = col[near[0], near[1]]; surf = surf[near[0], near[1]]
    return (col * 255 + .5).astype(np.uint8), (surf * 255 + .5).astype(np.uint8)
