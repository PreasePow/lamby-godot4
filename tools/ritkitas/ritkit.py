#!/usr/bin/env python3
"""Háromszögek ritkítása úgy, hogy a kész képe ne változzon: ritkit.py BE.bin KI.bin ELTÉRÉS

Az ELTÉRÉS képpont: legfeljebb ennyivel mozdulhat el bármi (például 0.5). A szín, a fény és a pikkelyek eltérését is képpontra
váltja át, hogy egyforma mércével mérjen: ugyanannyit számít például 7% színkülönbség, mint fél képpontnyi elmozdulás.
Nemcsak az alakot figyeli, hanem a normálokat, a csúcsok színét, a pikkelyek helyét, és csontozott hálónál azt is, hogyan
mozdulnak el a csúcsok néhány próbapózban. Így a szeme, a foltjai és a hajlatai élesek maradnak, a sima részek ritkulnak.
A BE.bin a kibont.gd kimenete; a KI.bin-ből a ment.gd (csontozott) vagy a ment_ko.gd (dombormű) készít hálót.
A vékony részek (fog, tüske, karom) a vastagságukhoz mérten szigorúbb határt kapnak, hogy ne lapuljanak el.
Kell hozzá: pip install meshoptimizer numpy scipy"""
import ctypes, json, struct, sys
import numpy as np
from meshoptimizer._loader import lib
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

raw = open(sys.argv[1], "rb").read(); n = struct.unpack("<I", raw[:4])[0]; head = json.loads(raw[4:4 + n]); at = 4 + n
P, F = int(head["points"]), int(head["faces"])


def take(kind, width, count=None):
    global at
    count = (P if count is None else count) * width; a = np.frombuffer(raw, kind, count, at); at += a.nbytes
    return a.reshape(-1, width).copy()


boned = bool(head["bones"])
v, nrm, col = take("<f4", 3), take("<f4", 3), take("<f4", 4)
if boned:
    ids, ws, seat = take("<i4", 4), take("<f4", 4), take("<f4", 3)
uv = take("<f4", 2)
uv2 = take("<f4", 2) if boned else None
f = take("<i4", 3, F)
size = float((v.max(0) - v.min(0)).max())
# Ekkora eltérés számít fél képpontnyinak.
HALF = 0.5 / size
parts, weights = [nrm, col[:, :3], col[:, 3:]], [HALF / .22] * 3 + [HALF / .07] * 3 + [HALF / .1]
if boned:
    parts += [uv, seat / 26.0]; weights += [HALF / .14] * 2 + [HALF / .07] * 3
    joint = np.array([b[1:] for b in head["bones"]]); rng = np.random.default_rng(4)
    for _ in range(3):                                            # próbapózok: minden csont külön fordul a saját ízületében
        turn = rng.normal(0, .55, (len(joint), 3)); angle = np.linalg.norm(turn, axis=1, keepdims=True); k = turn / angle
        moved = np.zeros_like(v)
        for c in range(4):
            b = ids[:, c]; d = v - joint[b]; a, s = angle[b], k[b]
            moved += ws[:, c:c + 1] * (d * np.cos(a) + np.cross(s, d) * np.sin(a) + s * (s * d).sum(1, keepdims=True) * (1 - np.cos(a)) + joint[b] - v)
        parts.append(moved / size); weights += [1.0] * 3
else:
    parts.append(uv[:, :1]); weights += [HALF / .1]
attr = np.ascontiguousarray(np.concatenate(parts, 1).astype(np.float32)); weights = np.array(weights, np.float32)
# A csomag saját burkolója nem adja át jól a törtszámokat, ezért közvetlenül hívjuk.
U, R, N = ctypes.POINTER(ctypes.c_uint), ctypes.POINTER(ctypes.c_float), ctypes.c_size_t
call = lib.meshopt_simplifyWithAttributes; call.restype = N
call.argtypes = [U, U, N, R, N, N, R, N, R, N, ctypes.c_void_p, N, ctypes.c_float, ctypes.c_uint, R]
p3 = np.ascontiguousarray(v.astype(np.float32)); weights = np.ascontiguousarray(weights)
LIMIT = float(sys.argv[3])


def thin(faces, limit):
    """Egy összefüggő rész ritkítása; a limit képpontban."""
    index = np.ascontiguousarray(faces.reshape(-1).astype(np.uint32)); out = np.zeros_like(index); err = np.zeros(1, np.float32)
    count = call(out.ctypes.data_as(U), index.ctypes.data_as(U), len(index), p3.ctypes.data_as(R), P, 12, attr.ctypes.data_as(R), attr.shape[1] * 4,
                 weights.ctypes.data_as(R), len(weights), None, 0, limit / size, 0, err.ctypes.data_as(R))
    return out[:count].reshape(-1, 3).astype(int), err[0]


graph = coo_matrix((np.ones(F * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (P, P))
kinds, label = connected_components(graph, False); made, worst = [], 0.0
for one in range(kinds):
    faces = f[label[f[:, 0]] == one]
    if not len(faces): continue
    spots = v[np.unique(faces)]; spots = spots - spots.mean(0)
    along = spots @ np.linalg.svd(spots, full_matrices=False)[2].T; thick = np.ptp(along, axis=0).min()
    limit = LIMIT if thick < .05 else min(LIMIT, max(.07, .09 * thick))
    if boned and col[faces[:, 0], 3].max() < .5: limit = min(limit, .2)      # a szemét nézi mindenki: maradjon kerek
    some, err = thin(faces, limit); made.append(some); worst = max(worst, err * size)
g = np.concatenate(made)
used = np.unique(g); new = -np.ones(P, int); new[used] = np.arange(len(used)); g = new[g]
head["points"], head["faces"] = len(used), len(g); text = json.dumps(head).encode()
with open(sys.argv[2], "wb") as w:
    w.write(struct.pack("<I", len(text)) + text)
    for a in [v, nrm, col] + ([ids, ws, seat] if boned else []) + [uv] + ([uv2] if boned else []):
        w.write(a[used].tobytes())
    w.write(g.astype("<i4").tobytes())
print(f"{F} -> {len(g)} háromszög, {P} -> {len(used)} csúcs, legnagyobb eltérés {worst:.2f} képpont")
