#!/usr/bin/env python3
"""Ritkítja egy szobor hálóját a körvonalhoz: csak a háromszöglistát írja újra, a megmaradó csúcsokhoz nem nyúl.
Élenként vonja össze a pontokat, mindig a legkisebb eltérést okozót (Garland-Heckbert hibanégyzet); a varratok és a
peremek érintetlenek. A vonal.gd hívja: ritkit.py be.bin ki.bin legnagyobb_eltérés(képpont)"""
import heapq
import sys

import numpy as np


def load(path):
    raw = open(path, "rb").read()
    n, m = np.frombuffer(raw, "<i4", 2)
    # Utána a normálok (3) és a színek (4) jönnek, ezekre itt nincs szükség.
    return np.frombuffer(raw, "<f4", n * 3, 8).reshape(-1, 3).astype(float), np.frombuffer(raw, "<i4", m, 8 + n * 40).reshape(-1, 3)


def thin(at, faces, limit):
    # Az egy helyen álló csúcsok (varrat) közös pontot kapnak.
    _, weld = np.unique(np.round(at * 64).astype(int), axis=0, return_inverse=True)
    weld = weld.ravel()
    count = weld.max() + 1
    who = np.zeros(count, int)
    who[weld] = np.arange(len(at))
    twins = np.bincount(weld, minlength=count)
    tris = [list(weld[f]) for f in faces]
    own = [list(f) for f in faces]
    # Összeesett lapok már az elején kimaradnak.
    alive = [len(set(t)) == 3 for t in tris]
    around = [set() for _ in range(count)]
    for i, t in enumerate(tris):
        if alive[i]:
            for v in t:
                around[v].add(i)
    spot = at[who]
    locked = twins > 1
    edges = {}
    for i, t in enumerate(tris):
        if alive[i]:
            for k in range(3):
                e = tuple(sorted((t[k], t[(k + 1) % 3])))
                edges[e] = edges.get(e, 0) + 1
    for (a, b), c in edges.items():
        if c != 2:
            locked[a] = locked[b] = True
    quadric = np.zeros((count, 4, 4))
    for i, t in enumerate(tris):
        if alive[i]:
            n = np.cross(spot[t[1]] - spot[t[0]], spot[t[2]] - spot[t[0]])
            size = np.linalg.norm(n)
            if size > 1e-9:
                n /= size
                p = np.append(n, -n.dot(spot[t[0]]))
                for v in t:
                    quadric[v] += np.outer(p, p)
    stamp = np.zeros(count, int)
    heap = []

    def offer(a, b):
        # Az a pont a b-be olvad.
        if locked[a]:
            return
        p = np.append(spot[b], 1.0)
        far = max(0.0, p @ quadric[a] @ p) + 1e-5 * ((spot[a] - spot[b]) ** 2).sum()
        if far < limit * limit:
            heapq.heappush(heap, (far, a, b, stamp[a], stamp[b]))

    def near(v):
        return {u for i in around[v] for u in tris[i]} - {v}

    for a in range(count):
        for b in near(a):
            offer(a, b)
    while heap:
        _, a, b, sa, sb = heapq.heappop(heap)
        if stamp[a] != sa or stamp[b] != sb or not around[a] or b not in near(a):
            continue
        if len(near(a) & near(b)) != 2:
            continue
        # Egyik lap se forduljon ki, és ne legyen tű vékony.
        good = True
        for i in around[a]:
            if b in tris[i]:
                continue
            old = [spot[v] for v in tris[i]]
            new = [spot[b] if v == a else spot[v] for v in tris[i]]
            n0 = np.cross(old[1] - old[0], old[2] - old[0])
            n1 = np.cross(new[1] - new[0], new[2] - new[0])
            l0, l1 = np.linalg.norm(n0), np.linalg.norm(n1)
            longest = max(((new[k] - new[k - 1]) ** 2).sum() for k in range(3))
            if l1 < 1e-9 or n0.dot(n1) < 0.8 * l0 * l1 or l1 < 0.06 * longest:
                good = False
                break
        if not good:
            continue
        # A b varratpont lehet: akkor a közös lapok b-je adja, melyik ikerhez csatlakozik; több iker esetén marad.
        ends = {own[i][tris[i].index(b)] for i in around[a] if b in tris[i]}
        if len(ends) != 1:
            continue
        end = ends.pop()
        for i in list(around[a]):
            if b in tris[i]:
                alive[i] = False
                for v in tris[i]:
                    around[v].discard(i)
            else:
                k = tris[i].index(a)
                tris[i][k] = b
                own[i][k] = end
                around[b].add(i)
        around[a].clear()
        quadric[b] += quadric[a]
        stamp[a] += 1
        ring = near(b)
        stamp[b] += 1
        for v in ring:
            offer(b, v)
            offer(v, b)
    return np.array([own[i] for i in range(len(own)) if alive[i]], int)


if __name__ == "__main__":
    at, faces = load(sys.argv[1])
    left = thin(at, faces, float(sys.argv[3]))
    print(len(faces), "->", len(left))
    left.astype("<i4").tofile(sys.argv[2])
