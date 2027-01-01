#!/usr/bin/env python3
"""A csobbanás képsora. Minden vízrészecske a maga röppályáján repül; a hártya közben nyelvekké húzódik össze, a nyelvek
pedig kerek cseppekké, ahogy az igazi vízben. Kockánként a vízfelszín irányát, vastagságát és takarását menti egy lapra.
Futtatás: python3 tools/csobbanas/csobbanas.py KI.png [ELONEZET.png]   (numpy, numba, scipy, Pillow)"""
import sys
import numpy as np
from numba import njit
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree

FPS, FRAMES, COLS = 30, 48, 8
WIDE, TALL, BELOW = 360.0, 240.0, 30.0      # a kép a játék képpontjaiban; BELOW: ennyi van a felszín alatt
W, H, SS = 480, 320, 2                      # egy kocka mérete, és hányszorosában rajzol
FALL = 900.0
TILT = 0.17                                 # a víz síkja ennyire látszik felülről
S = W * SS / WIDE
rng = np.random.default_rng(11)


def ramp(a, lo, hi):
    x = np.clip((a - lo) / (hi - lo), 0, 1)
    return x * x * (3 - 2 * x)


def ball(n):
    v = rng.normal(size=(n, 3))
    return v / np.linalg.norm(v, axis=1)[:, None] * rng.random(n)[:, None] ** (1 / 3)


class Crown:
    """A kicsapó hártya: körben indul, a legelső vize a leggyorsabb. A teteje nyelvekké húzódik, majd minden része cseppekre
    szakad: minden részecske tudja, melyik csepphez tart majd."""
    def __init__(s, n, speed, out, start, last, r0, r1, fingers, beads, size, thick, body):
        s.start, s.last, s.r0, s.r1, s.speed, s.out, s.thick = start, last, r0, r1, speed, out, thick
        s.turn, s.tau = rng.random(n) * 2 * np.pi, rng.random(n) ** 0.8
        s.cut = np.sort((np.arange(fingers) + rng.uniform(-.34, .34, fingers)) / fingers * 2 * np.pi); s.gap = np.pi / fingers
        s.force = rng.uniform(.82, 1.2, fingers)
        s.f, s.mid, s.near = s.finger(s.turn)
        # A leendő cseppek: nyelvenként néhány egymás mögött, a hegyén a legnagyobb; a hártya többi részén szórtan.
        tau = np.sort(rng.random((fingers, beads)), axis=1) * .34 + .10; tau[:, 0] = .02
        big = rng.uniform(.5, 1.0, (fingers, beads)) * size * np.linspace(1, .55, beads)
        bt, bb = rng.random(body) * 2 * np.pi, rng.uniform(.3, 1, body)
        s.ct, s.cb = np.r_[np.repeat(s.cut, beads), bt], np.r_[tau.ravel(), bb]
        s.cs = np.r_[big.ravel(), size * (.22 + .5 * rng.random(body) ** 2)]
        s.cr = np.r_[rng.uniform(.17, .34, fingers * beads), rng.uniform(.22, .44, body)]
        own = lambda t, b: np.c_[np.cos(t) * 1.3, np.sin(t) * 1.3, b * 2.2]
        _, s.b = cKDTree(own(s.ct, s.cb)).query(own(s.turn + (s.mid - s.turn) * s.top(s.tau), s.tau))
        s.ball = ball(n); s.skin = rng.uniform(-1, 1, n); s.wave = rng.random(4) * 6

    def finger(s, turn):
        gap = (s.cut[None] - turn[:, None] + np.pi) % (2 * np.pi) - np.pi
        f = np.abs(gap).argmin(1); g = gap[np.arange(len(turn)), f]
        return f, turn + g, np.clip(np.abs(g) / s.gap, 0, 1.2)

    def top(s, tau):
        return 1 - ramp(tau, .14, .55)

    def fly(s, turn, tau, a):
        f, _, near = s.finger(turn); k = .25 + .75 * s.top(tau)
        v = s.speed * (1 + (s.force[f] - 1) * k) * (1 + .1 * np.cos(turn - 2.2) + .05 * np.cos(3 * turn)) * (1 - .52 * tau) * (1 - .2 * s.top(tau) * near ** 2 * ramp(a, .02, .2))
        up = s.out + .34 * tau ** .7
        far = s.r0 + (s.r1 - s.r0) * np.sqrt(tau) + v * np.cos(up) * a / (1 + .55 * a)
        return np.c_[far * np.cos(turn), v * np.sin(up) * a - FALL * a * a / 2, far * np.sin(turn)]

    def at(s, t):
        tau = s.tau; a = t - s.start - tau * s.last; on = a > 0; a = np.maximum(a, 0)
        pull = ramp(a, .05, .30) * .95 * s.top(tau)
        turn = s.turn + (s.mid - s.turn) * pull
        p = s.fly(turn, tau, a)
        # A hártya hullámzik és redőzik, ettől törik benne szépen a fény.
        ripple = np.sin(turn * 19 + s.wave[0] + tau * 3) * .5 + np.sin(turn * 37 - tau * 4 + s.wave[1]) * .32 + np.sin(turn * 61 + s.wave[3]) * .16 + np.sin(tau * 15 - t * 11 + s.wave[2]) * .22
        fat = s.thick * (1 - .35 * ramp(a, 0, .5)) * (1 + 1.5 * np.exp(-((tau - .03) / .05) ** 2))
        way = np.c_[np.cos(turn), np.full(len(turn), .25), np.sin(turn)]
        p += way * (s.skin * fat + ripple * 1.9 * ramp(a, .02, .15))[:, None]
        p += s.ball * (2.6 * pull)[:, None]
        age = np.maximum(t - s.start - s.cb * s.last, 0)
        drop = s.fly(s.ct, s.cb, age)
        k = ramp(age, s.cr - .09, s.cr + .07)[s.b][:, None]
        p = p * (1 - k) + (drop[s.b] + s.ball * s.cs[s.b][:, None]) * k
        r = np.where(k[:, 0] > .6, np.minimum(2.0, .3 + s.cs[s.b] * .5), 2.3)
        return p[on], r[on]


class Jet:
    """A visszazáruló üregből fölszökő vízoszlop, a hegyén nagy kerek cseppel."""
    def __init__(s, n, speed, start, last, fat):
        s.start, s.last, s.speed, s.fat = start, last, speed, fat
        s.tau, s.ball, s.turn = rng.random(n), ball(n), rng.random(n) * 2 * np.pi
        edge = np.array([0, .075, .17, .24, .40])
        d = np.abs(s.tau[:, None] - edge[None]); s.b = d.argmin(1); s.bead = edge[s.b]
        s.big = (np.array([10.5, 4.2, 7.0, 3.4, 5.6]) * fat / 9)[s.b]
        s.tear = np.array([.27, .30, .36, .38, .46])[s.b]
        s.side = (np.array([0, 2.5, -1.5, 3.5, -2.0]))[s.b]

    def fly(s, tau, a):
        v = s.speed * (1 - .72 * tau ** .8)
        return v * a - FALL * a * a / 2

    def at(s, t):
        a = t - s.start - s.tau * s.last; on = a > 0; a = np.maximum(a, 0)
        y = s.fly(s.tau, a)
        r = s.fat * (.42 + 1.1 * s.tau ** 1.4) * (1 + .28 * np.sin(s.tau * 40 - t * 9) * ramp(a, .05, .3) * (1 - ramp(s.tau, .3, .55))) * ramp(a, 0, .05)
        r = r + s.fat * 2.2 * np.exp(-np.maximum(y, 0) / 9)
        sway = 2.2 * np.sin(y * .05 + t * 4)
        q = np.sqrt(np.hypot(s.ball[:, 0], s.ball[:, 2])) * r
        p = np.c_[sway + np.cos(s.turn) * q, y + s.ball[:, 1] * 2, np.sin(s.turn) * q]
        aged = np.maximum(t - s.start - s.bead * s.last, 0)
        drop = np.c_[s.side * ramp(aged, .3, .8) * 2, s.fly(s.bead, aged), np.zeros(len(y))] + s.ball * s.big[:, None] * np.array([1, 1 + .18 * np.sin(t * 16), 1])
        k = np.where(s.tau < .5, ramp(aged, s.tear - .16, s.tear), 0)[:, None]
        p = p * (1 - k) + drop * k
        return p[on], np.full(on.sum(), 2.3)


class Swell:
    """A korona töve: gallérként fölpúposodó víz, ami kifelé fut és elsimul."""
    def __init__(s, n):
        s.turn, s.u, s.k = rng.random(n) * 2 * np.pi, rng.random(n), rng.random(3) * 6

    def at(s, t):
        far = 20 + 105 * (1 - np.exp(-t * 2.1)); wide = 11 + 20 * t
        tall = 15 * ramp(t, 0, .07) * np.exp(-t * 3.0) * (1 + np.exp(-t * 4) * (.3 * np.sin(s.turn * 5 + s.k[0]) + .22 * np.sin(s.turn * 11 + s.k[1] + t * 5)))
        x = (s.u * 2 - 1) * 1.7
        h = tall * np.exp(-x * x * 1.6) - 1.0 - 2.4 * t
        d = far + x * wide
        on = (h > -.2) & (d > 0)
        return np.c_[d * np.cos(s.turn), h, d * np.sin(s.turn)][on], np.full(on.sum(), 2.4)


class Mist:
    """Apró szétszóródó cseppek."""
    def __init__(s, n):
        s.turn, s.late = rng.random(n) * 2 * np.pi, rng.random(n) ** 2 * .22
        up = rng.uniform(.75, 1.45, n); v = rng.uniform(230, 590, n); s.vx, s.vy = v * np.cos(up), v * np.sin(up); s.r = .55 + 1.5 * rng.random(n) ** 3

    def at(s, t):
        a = t - s.late; on = a > 0; d = 16 + s.vx * a / (1 + .6 * a)
        return np.c_[d * np.cos(s.turn), s.vy * a - FALL * a * a / 2, d * np.sin(s.turn)][on], s.r[on]


@njit(fastmath=True, cache=True)
def splat(x, y, z, r, W, H):
    D = np.full((H, W), -1e9, np.float32); T = np.zeros((H, W), np.float32)
    for p in range(len(x)):
        R = r[p]
        for j in range(max(int(y[p] - R), 0), min(int(y[p] + R) + 2, H)):
            for i in range(max(int(x[p] - R), 0), min(int(x[p] + R) + 2, W)):
                d = R * R - (i + .5 - x[p]) ** 2 - (j + .5 - y[p]) ** 2
                if d > 0:
                    d = np.sqrt(d); zz = z[p] + d
                    if zz > D[j, i]: D[j, i] = zz
                    T[j, i] = T[j, i] + d * .05
    return D, T


@njit(fastmath=True, cache=True)
def smooth(Z, M, it, step):
    """Kisimítja a felszínt, de a mögötte lévő réteget nem mossa hozzá."""
    H, W = Z.shape; A = Z.copy(); B = Z.copy()
    for _ in range(it):
        for j in range(1, H - 1):
            for i in range(1, W - 1):
                if not M[j, i]: continue
                s = A[j, i] * 1.0; w = 1.0
                for b in range(-1, 2):
                    for a in range(-1, 2):
                        if M[j + b, i + a] and abs(A[j + b, i + a] - A[j, i]) < step: s += A[j + b, i + a]; w += 1
                B[j, i] = s / w
        A, B = B, A
    return A


def frame(parts, t):
    P, R = zip(*[q.at(t) for q in parts]); P = np.concatenate(P); R = np.concatenate(R)
    keep = P[:, 1] > -1.5; P, R = P[keep], R[keep]
    x = (P[:, 0] + WIDE / 2) * S
    y = (TALL - BELOW - P[:, 1] * (1 - TILT * .12) + P[:, 2] * TILT) * S
    z = P[:, 2] * S
    D, T = splat(x, y, z, R * S, W * SS, H * SS); M = D > -1e8
    Z = smooth(np.where(M, D, 0), M, 17, 4.0 * S)
    gx, gy = np.zeros_like(Z), np.zeros_like(Z)
    for axis, g in ((1, gx), (0, gy)):
        a, b = np.roll(Z, -1, axis) - Z, Z - np.roll(Z, 1, axis)
        oa = np.roll(M, -1, axis) & M & (np.abs(a) < 6 * S); ob = np.roll(M, 1, axis) & M & (np.abs(b) < 6 * S)
        g += (np.where(oa, a, 0) + np.where(ob, b, 0)) / np.maximum(oa.astype(int) + ob, 1)
        # A széle kifelé fordul: ettől kerek.
        g += np.where(M & ~np.roll(M, -1, axis), -3.0, 0) + np.where(M & ~np.roll(M, 1, axis), 3.0, 0)
    gx, gy = [nd.gaussian_filter(g, 1.3) / np.maximum(nd.gaussian_filter(M.astype(np.float32), 1.3), .2) for g in (gx, gy)]
    k = 1 / np.sqrt(1 + gx * gx + gy * gy)
    cut = lambda q: q.reshape(H, SS, W, SS).mean((1, 3))
    A = cut(M.astype(np.float32)); w = np.maximum(A, 1e-3)
    out = np.stack([cut(-gx * k * M) / w, cut(gy * k * M) / w, cut(np.clip(T / S / 20.0, 0, 1) * M) / w, A], -1)
    # A takaratlan szomszédok is kapnak irányt, hogy a nagyított szélén ne legyen szegély.
    far = nd.distance_transform_edt(A < .02, return_distances=False, return_indices=True)
    out[..., :3] = out[far[0], far[1]][..., :3]
    return out


def view(k, back=(.20, .47, .52)):
    nx, ny, t, m = [k[..., i] for i in range(4)]; nz = np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1)); h, w = m.shape
    bg = np.array(back) * (.75 + .5 * np.linspace(1, 0, h)[:, None, None]) * np.ones((h, w, 1))
    fres = (1 - nz)[..., None] ** 2.5; deep = np.exp(-t * 2.2)[..., None]
    body = bg * (.55 + .45 * deep) + (1 - deep) * np.array([.16, .42, .46]) + .10
    c = body * (1 - .7 * fres) + fres * .7 * (np.array([.72, .95, 1.]) * (.5 + .5 * np.clip(ny, -1, 1))[..., None] + np.array([.1, .0, .12]))
    for l, p, q in (((-.45, .72, .53), 50, 1.), ((.6, .25, .75), 18, .22)):
        l = np.array(l) / np.linalg.norm(l); v = l + [0, 0, 1]; v /= np.linalg.norm(v)
        c += (np.clip(nx * v[0] + ny * v[1] + nz * v[2], 0, 1) ** p * q)[..., None]
    return np.clip(bg * (1 - m[..., None]) + c * m[..., None], 0, 1)


if __name__ == '__main__':
    parts = [Crown(170000, 490, 1.02, .0, .20, 12, 30, 12, 3, 5.6, 1.5, 120), Crown(70000, 310, .74, .03, .13, 22, 42, 15, 2, 3.8, 1.2, 60),
             Jet(60000, 500, .30, .34, 8.5), Swell(120000), Mist(420)]
    F = [frame(parts, (f + .8) / FPS) for f in range(FRAMES)]
    sheet = np.zeros((H * (FRAMES // COLS), W * COLS, 4), np.float32)
    for f, k in enumerate(F): sheet[f // COLS * H:(f // COLS + 1) * H, f % COLS * W:(f % COLS + 1) * W] = k
    sheet[..., :2] = sheet[..., :2] * .5 + .5
    Image.fromarray((np.clip(sheet, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA').save(sys.argv[1])
    if len(sys.argv) > 2:
        pick = [1, 3, 5, 7, 9, 11, 13, 16, 19, 23, 28, 34]; o = Image.new('RGB', (4 * W, 3 * H))
        for n, f in enumerate(pick): o.paste(Image.fromarray((view(F[f]) * 255).astype(np.uint8)), (n % 4 * W, n // 4 * H))
        o.save(sys.argv[2])
