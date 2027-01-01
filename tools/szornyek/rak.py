#!/usr/bin/env python3
"""A páncélos rákszörny (az óriási terem főnöke): test ollókkal és lábakkal, és külön a három kőpáncél-darab, ami szakaszonként letörik róla.
Használat: python3 rak.py KIMENETI_MAPPA   -> rak.bin, rak_pancel0..2.bin   (a ment.gd készít belőlük Godot-hálót)
Szembenéz velünk: +x jobbra, +y föl, +z a néző felé; oldalazva jár. A jobb ollója zúzó, a bal hosszú, fűrészes csipesz."""
import sys
from agyag import *
out_dir = sys.argv[1]; rng = np.random.default_rng(44)
SIDES = ((1, "r"), (-1, "l"))
B = dict(body=V(0, 74, 0))
ARM = {1: 1.18, -1: .96}
for s, n in SIDES:
    g = ARM[s]
    B["upper_" + n] = V(66 * s, 66, 36); B["fore_" + n] = V(106 * s, 84, 50); B["palm_" + n] = V(140 * s, 70, 60)
    B["claw_" + n] = B["palm_" + n] + V(48 * s, 15, 2) * g
    B["eye_" + n] = V(19 * s, 96, 50); B["jaw_" + n] = V(11 * s, 62, 62)
    for i in range(4):
        z = 22 - 22 * i; B[f"hip{i}_{n}"] = V((64 - 4 * i) * s, 54, z); B[f"knee{i}_{n}"] = V((112 + 5 * i) * s, 98 + 5 * i, z * 1.25 - 2); B[f"foot{i}_{n}"] = V((140 + 12 * i) * s, 0, z * 1.5)
S = Szobor(B)
# ------------------------------------------------------------ színek: sötét bíbor-rozsda páncél, csontszín has, izzó repedések
dark, red, pale, edge = rgb("2c0f1c"), rgb("8a2b22"), rgb("d9b892"), rgb("f0d6a8")
def paint(tip=None, belly=True):
    def f(p, n, ao, curve):
        c = mix(red[None], dark[None], smooth(-.1, .85, n[:, 1] + .5 * wave(p, .09, 6)))
        c = mix(c, rgb("c4552c")[None], smooth(.10, .34, wave(p, .17, 8) * wave(p, .1, 9) * 2.4) * .7)
        if belly: c = mix(c, pale[None], smooth(-.25, -.75, n[:, 1] + .25 * wave(p, .12, 4)) * .85)
        spots = smooth(.2, .32, wave(p, .42, 18) * wave(p, .25, 19) * 2.4); c = mix(c, (dark * .6)[None], spots * .6)
        c = mix(c, edge[None], smooth(.35, 1.2, curve) * .5); c = c * (1 - .7 * smooth(.05, .9, -curve))[:, None]
        if tip is not None: c = mix(c, rgb("1a0d14")[None], smooth(.0, 1.0, tip(p)))
        return c * mix(rgb("2a1430")[None], np.ones(3)[None], .06 + 1.06 * ao ** 1.5), np.zeros(len(p))
    return f
# ------------------------------------------------------------ törzs: széles, lapos, elöl sötét szájnyílás, alul ízelt has
c = Agyag((-106, 24, -72), (106, 136, 78), 1.15)
c.add("body", ell((0, 80, -2), (88, 38, 54)), 0); c.add("body", ell((0, 66, 2), (76, 26, 52)), 10)
c.add("body", ell((0, 92, 30), (52, 17, 32)), 9)
for s in (1, -1):
    c.add("body", ell((62 * s, 82, 20), (26, 19, 26)), 9); c.add("body", ell((66 * s, 66, 30), (15, 14, 15)), 7)
    c.add("body", rod((10 * s, 104, 52), (54 * s, 97, 40), 8, 6), 5)                       # homlokpárkány
    c.cut(ell((20 * s, 93, 58), (13, 7.5, 12)), 3)                                          # szemgödör
    c.cut(rod((36 * s, 88, 58), (62 * s, 80, 46), 2.6, 2), 3)
    for i in range(4): c.cut(rod(((30 + 15 * i) * s, 112 - 3.5 * i, 24 - 6 * i), ((36 + 15 * i) * s, 104 - 4 * i, -34), 2.0, 1.6), 3)   # barázdák a hátán
    for i in range(7):
        a = i / 6; x = (40 + 50 * np.sin(a * 1.9)) * s; z = 48 - 88 * a; c.add("body", ell((x, 84 + 3 * np.sin(i * 2), z), (8, 7, 8)), 5)
for i in range(5): c.cut(rod((-46 + 4 * i, 47 - .5 * i, 38 - 17 * i), (46 - 4 * i, 47 - .5 * i, 38 - 17 * i), 1.9, 1.9), 3)            # hasi szelvények
c.cut(ell((0, 66, 62), (23, 15, 17)), 4); c.cut(ell((0, 64, 50), (15, 10, 16)), 4)
c.rough([(8, .8, 1), (3.6, .32, 2)], (5, 1.1, 3.2, 3))
def face(p, n, ao, curve):
    col, glow = paint()(p, n, ao, curve); m = np.minimum(ell((0, 66, 62), (23, 15, 17))[0](p), ell((0, 64, 50), (15, 10, 16))[0](p)); inside = smooth(2.5, -1, m)
    col = mix(col, rgb("3a0812") * (.4 + .9 * ao[:, None]), inside); col = mix(col, rgb("b8484a") * (.5 + .6 * ao[:, None]), smooth(6, 1, np.abs(m)) * .5)
    # Izzó repedések a hátán: a kőpáncél alatt látszanak, ha letörik.
    crack = smooth(.055, .015, np.abs(wave(p, .11, 31))) * smooth(.3, .6, n[:, 1]) * smooth(98, 104, p[:, 1]); return mix(col, rgb("ffb040"), crack), crack * .95
S.clay(c, 11000, face, cover=.35)
# Tüskék a páncél peremén, fogazat a száj körül.
for s, n in SIDES:
    for i in range(8):
        a = i / 7; x = (46 + 48 * np.sin(a * 1.75)) * s; z = 48 - 86 * a; way = V(1.0 * s, .22 - .1 * a, .75 - 1.3 * a); S.spike("body", V(x * .96, 84, z), way, V(0, 1, 0), 15 + 6 * np.sin(i * 1.7), 5.2, dark, edge, .45, 7, 6)
    for i in range(3): S.spike("body", V((14 + 15 * i) * s, 110 - 2.5 * i, 54 - 4 * i), V(.25 * s, .75, .7), V(0, -1, 0), 15 - 2 * i, 4.2, dark, edge, .5, 6, 5)
    # Rágók: kifelé-befelé nyílnak.
    k = Agyag((-36, 40, 46), (36, 84, 92), .8); p0 = B["jaw_" + n]
    k.chain("jaw_" + n, [p0, V(21 * s, 58, 74), V(15 * s, 47, 82), V(4 * s, 46, 84)], [6, 6.5, 5, 2.6], 3); k.chain("jaw_" + n, [V(14 * s, 68, 66), V(20 * s, 66, 78), V(9 * s, 62, 84)], [4.5, 4.5, 2], 3); k.rough([(4, .3, 5)]); S.clay(k, 900, paint(belly=False))
    for i in range(4): S.spike("jaw_" + n, V((16 - 3.6 * i) * s, 50 - .6 * i, 80 + i), V(-.5 * s, .8, .2), V(-s, 0, 0), 8 - i, 1.7, rgb("7a4636"), edge, .4, 5, 4)
    for i in range(3): S.tube("jaw_" + n, [V((19 - 5 * i) * s, 52, 80), V((21 - 6 * i) * s, 40, 86), V((20 - 7 * i) * s, 29 + 2 * i, 84)], [1.7, 1.2, .3], [np.r_[red, 1], np.r_[rgb("c4552c"), 1], np.r_[edge, 1]], 5)
    # Kocsányos szem: izzó, keskeny pupillával.
    p0 = B["eye_" + n]; tip = p0 + V(7 * s, 21, 12); S.tube("eye_" + n, [p0 - V(0, 4, 2), p0 + V(2 * s, 8, 5), tip], [5.6, 4.2, 5.4], [np.r_[dark, 1], np.r_[red, 1], np.r_[red * .8, 1]], 9)
    look = unit(V(-.10 * s, -.10, 1)); up = V(0, 1, 0)
    S.ball("eye_" + n, tip + V(0, 3, 1), V(8.6, 8.2, 8.6), lambda e: np.r_[rgb("fff0a0") if e @ look > .90 else rgb("ffb030") if e @ look > .62 else rgb("c03a14"), 0.] if e @ look > .25 else np.r_[dark, 1], 20, 14)
    c0 = tip + V(0, 3, 1); S.put([c0 + look * 8.9] + [c0 + unit(look + up * .55 * np.sin(o) + V(1, 0, 0) * .15 * np.cos(o)) * 8.95 for o in np.linspace(0, 2 * np.pi, 20, endpoint=False)], np.tile(look, (21, 1)), np.tile([.03, .01, .02, 0.], (21, 1)), "eye_" + n, [(0, 1 + k_, 1 + (k_ + 1) % 20) for k_ in range(20)])
    S.spike("eye_" + n, tip + V(0, 9, -2), V(.3 * s, 1, -.3), V(0, 0, -1), 12, 2.6, dark, edge, .4, 6, 4)
# ------------------------------------------------------------ ollók
for s, n in SIDES:
    g = ARM[s]; U, E, W, D = (B[k + n] for k in ("upper_", "fore_", "palm_", "claw_")); crush = s > 0
    a = Agyag(np.minimum(U, W) - V(24, 26, 24), np.maximum(U, W) + V(24, 26, 24), 1.0)
    a.add("upper_" + n, rod(U, E, 12 * g, 12.5 * g), 0); a.add("upper_" + n, ell(E - V(4 * s, -3, 0), V(13, 13, 12) * g), 4)
    a.add("fore_" + n, ell((E + W) / 2 + V(0, 2, 2), V(21, 14.5, 14) * g, frame(W - E, V(0, 1, 0))), 2.5); a.cut(ell(E + V(5 * s, 10, 4), (3, 9, 16)), 2); a.rough([(7, .6, 11), (3, .25, 12)], (5, 1.1, 2.4, 13)); S.clay(a, 2000, paint(), 3.0, .3)
    for i in range(3): S.spike("fore_" + n, E + (W - E) * (.2 + .3 * i) + V(0, 14 * g, 2), V(.2 * s, 1, .25), V(s, 0, 0), (15 - 2 * i) * g, 4, dark, edge, .5, 6, 5)
    for i in range(2): S.spike("upper_" + n, U + (E - U) * (.45 + .4 * i) + V(0, 11 * g, 4), V(-.2 * s, 1, .3), V(-s, 0, 0), 12 * g, 3.4, dark, edge, .4, 6, 5)
    # Az olló: a tenyér az alsó ujjal egybenőtt, a felső ujj külön csont.
    L = lambda x, y, z=0: W + V(x * s, y, z) * g
    lo = np.minimum(L(-16, -46, -34), L(146, 64, 34)); hi = np.maximum(L(-16, -46, -34), L(146, 64, 34)); p = Agyag(lo, hi, 1.15)
    if crush:
        p.add("palm_" + n, ell(L(32, 2), V(38, 29, 21) * g, [(s, .06, 0), (-.06 * s, 1, 0), (0, 0, 1)]), 0); p.add("palm_" + n, ell(L(30, 16), V(28, 19, 18) * g), 6); p.chain("palm_" + n, [L(50, -8), L(82, -14), L(106, -6), L(118, 8)], [17 * g, 13 * g, 9 * g, 3.5 * g], 7)
    else:
        p.add("palm_" + n, ell(L(30, 2), V(36, 22, 16) * g), 0); p.chain("palm_" + n, [L(52, -5), L(88, -10), L(118, -4), L(136, 7)], [12 * g, 8.5 * g, 6 * g, 2 * g], 6)
    p.rough([(8, .8, 21), (3.4, .3, 22)], (6, 1.0, 3.4, 23)); tipp = lambda q: smooth(66 * g, 112 * g, (q[:, 0] - W[0]) * s); S.clay(p, 3600, paint(tipp), 4.0, .35)
    d_ = Agyag(lo, hi, 1.15)
    if crush: d_.chain("claw_" + n, [D - V(4 * s, 2, 0), L(70, 33), L(98, 29), L(118, 13)], [14 * g, 13.5 * g, 9.5 * g, 3 * g], 6); d_.add("claw_" + n, ell(L(62, 30), V(18, 13, 13) * g), 5)
    else: d_.chain("claw_" + n, [D - V(4 * s, 2, 0), L(76, 23), L(112, 20), L(138, 9)], [10 * g, 9 * g, 6.2 * g, 2 * g], 5)
    d_.rough([(7, .7, 24), (3, .3, 25)], (6, 1.0, 2.8, 26)); S.clay(d_, 2300, paint(tipp), 3.0, .35)
    for i in range(7 if crush else 11):        # fogak az élein
        t = i / (6 if crush else 10); x = (60 + 48 * t) if crush else (58 + 72 * t); f = 1 - .55 * t
        S.spike("palm_" + n, L(x, (1 if crush else 1) - 4 * np.sin(np.pi * t) + 6 * t * t, 0), V(-.15 * s, 1, 0), V(s, 0, 0), (11 if crush else 8.5) * f * g, (5.4 if crush else 2.8) * f * g, rgb("3a1a20"), edge, .2, 6, 4)
        S.spike("claw_" + n, L(x + 3, (24 if crush else 17) - 2 * np.sin(np.pi * t) - 5 * t * t, 0), V(-.15 * s, -1, 0), V(s, 0, 0), (11 if crush else 8.5) * f * g, (5.4 if crush else 2.8) * f * g, rgb("3a1a20"), edge, .2, 6, 4)
    for i in range(4): S.spike("palm_" + n, L(2 + 15 * i, -24 if crush else -18, 4), V(.1 * s, -1, .2), V(s, 0, 0), (13 - i) * g, 4, dark, edge, .5, 6, 5); S.spike("claw_" + n if i > 2 else "palm_" + n, L(4 + 17 * i, 34 if crush else 23, 2), V(-.1 * s, 1, .15), V(s, 0, 0), (14 - i) * g, 4.2, dark, edge, .5, 6, 5)
    for i in range(4): S.shell("palm_" + n, L(8 + 13 * i, 8 - 7 * (i % 3), (19 if crush else 14)), V(0, .3, 1), .9 + .3 * (i % 2))
# ------------------------------------------------------------ négy pár hegyes láb
for s, n in SIDES:
    for i in range(4):
        H, K, F = B[f"hip{i}_{n}"], B[f"knee{i}_{n}"], B[f"foot{i}_{n}"]; q = 1.05 - .08 * i; A = K + (F - K) * .55 + V(7 * s, 0, 0)
        lo = np.minimum(np.minimum(H, K), F) - 15; hi = np.maximum(np.maximum(H, K), F) + 15; a = Agyag(lo, hi, 1.1); h, k_ = f"hip{i}_{n}", f"knee{i}_{n}"
        a.add(h, rod(H, H + (K - H) * .5 + V(0, 3, 0), 8.5 * q, 10.5 * q, .7), 0); a.add(h, rod(H + (K - H) * .5 + V(0, 3, 0), K, 10.5 * q, 7.5 * q, .7), 4)
        a.add(k_, rod(K, A, 7.8 * q, 6.2 * q, .75), 2.5); a.add(k_, rod(A, F + V(-3 * s, 4, 0), 6.4 * q, 1.5, .8), 2); a.rough([(6, .5, 40 + i), (3, .22, 41 + i)]); tipl = lambda p, F=F: smooth(46, 8, np.linalg.norm(p - F, axis=1)); S.clay(a, 1000, paint(tipl), 2.5, .3)
        for j in range(3): S.spike(h, H + (K - H) * (.35 + .25 * j) + V(0, 10 * q, 0), V(-.2 * s, 1, 0), V(-s, 0, 0), 9, 2.8, dark, edge, .4, 5, 4)
        S.spike(k_, K + V(3 * s, 5, 0), V(.5 * s, 1, 0), V(-s, 0, 0), 12, 3.4, dark, edge, .5, 5, 4)
S.save(out_dir + "/rak.bin")
# ------------------------------------------------------------ kőpáncél: romokkal, korallal benőtt lemezek a hátán (bal, jobb, középső)
stone_a, stone_b, moss = rgb("2e3136"), rgb("77716a"), rgb("38502e")
def rock(p, n, ao, curve):
    c_ = mix(stone_a[None], stone_b[None], smooth(-.3, .8, n[:, 1] + .5 * wave(p, .1, 3))); c_ = mix(c_, moss[None], smooth(.25, .7, n[:, 1] + .7 * wave(p, .07, 5)) * .7)
    c_ = mix(c_, rgb("b0a898")[None], smooth(.3, 1.1, curve) * .5); c_ = c_ * (1 - .75 * smooth(.05, .9, -curve))[:, None]; return c_ * mix(rgb("161c2c")[None], np.ones(3)[None], .05 + 1.05 * ao ** 1.5), np.zeros(len(p))
for part, (at, half) in enumerate([(V(-50, 108, -4), V(46, 24, 52)), (V(50, 108, -4), V(46, 24, 52)), (V(0, 118, 4), V(36, 26, 56))]):
    P = Szobor(dict(body=V(0, 74, 0))); a = Agyag((-112, 70, -76), (112, 184, 84), 1.25); dome = ell((0, 84, -2), (98, 50, 62)); big = part == 2
    a.add("body", dome, 0); a.rough([(15, 4.2, 50 + part), (6, 1.5, 51 + part), (2.8, .4, 52 + part)])
    X = a.LOW[0] + a.S * np.arange(a.N[0])[:, None, None]; Y = a.LOW[1] + a.S * np.arange(a.N[1])[None, :, None]; Z = a.LOW[2] + a.S * np.arange(a.N[2])[None, None, :]
    jag = 7 * np.sin(Z * .13 + part) + 3.5 * np.sin(Z * .31 + 2) + 2 * np.sin(Y * .4); side = {0: X + 21 + jag, 1: -X + 21 - jag, 2: np.abs(X + jag * .6) - 25}[part]
    under = 92 + 4 * np.sin(X * .17) + 3 * np.sin(Z * .23) - Y; inner = -(a.noise(20, 60) * 0 + np.sqrt((X / 89) ** 2 + ((Y - 83) / 35) ** 2 + ((Z + 2) / 55) ** 2) - 1) * 38
    a.f = np.maximum.reduce([a.f, side.astype(np.float32) * np.ones_like(a.f), under.astype(np.float32) * np.ones_like(a.f), inner.astype(np.float32), (Z - 46 - 2.5 * np.sin(X * .2)).astype(np.float32) * np.ones_like(a.f)])
    for i in range(9): x = at[0] + rng.uniform(-26, 26) * (.6 if big else 1); z = rng.uniform(-36, 32); a.add("body", ell((x, 127 - .0055 * x * x - .006 * z * z, z), (rng.uniform(8, 16), rng.uniform(6, 13), rng.uniform(8, 15)), [(1, rng.uniform(-.4, .4), .2), (.1, 1, .1), (0, 0, 1)]), 2.5)
    a.f = nd.gaussian_filter(a.f, .5); P.clay(a, 3000, rock)
    grey = np.r_[stone_b, 1]; low = np.r_[stone_a, 1]
    for x, z, tall, lean in {0: [(-46, 12, 30, -.3), (-62, -18, 18, -.5)], 1: [(52, -4, 36, .35), (70, 16, 15, .6)], 2: [(6, -14, 30, .1)]}[part]:   # letört oszlopok
        foot = V(x, 127 - .0055 * x * x, z); way = unit(V(lean, 1, .1)); P.tube("body", [foot - way * 8, foot + way * 3, foot + way * 4], [10.5, 10.5, 8.2], [low, grey, grey], 12); P.tube("body", [foot + way * 4, foot + way * tall, foot + way * (tall + .5)], [7.6, 7.0, 0.4], [low, grey, low], 10)
        for k in range(5): o = 2 * np.pi * k / 5; _, y, zz = frame(way, V(0, 0, 1)); e = y * np.cos(o) + zz * np.sin(o); P.tube("body", [foot + way * 5 + e * 7.2, foot + way * (tall - 1) + e * 6.6], [1.5, 1.4], [low, grey], 5)
    for i in range(6):                                                                                 # korallágak
        x = at[0] + rng.uniform(-30, 30) * (.6 if big else 1); z = rng.uniform(-20, 38); foot = V(x, 125 - .0055 * x * x - .012 * z * z, z); tone = [rgb("b8485a"), rgb("d98a4a"), rgb("6a4a9a")][i % 3]
        for k in range(3): w = unit(V(rng.uniform(-.6, .6), 1, rng.uniform(-.1, .7))); h = rng.uniform(9, 19); P.tube("body", [foot, foot + w * h * .5 + V(rng.uniform(-2, 2), 0, 1), foot + w * h], [2.6, 2.0, 1.5], [np.r_[tone * .45, 1], np.r_[tone * .8, 1], np.r_[mix(tone[None], np.ones(3)[None], np.array([.35]))[0], 1]], 6)
    for i in range(6): x = at[0] + rng.uniform(-34, 34) * (.6 if big else 1); z = rng.uniform(0, 40); P.shell("body", V(x, 128 - .0055 * x * x - .014 * z * z, z), V(x * .01, 1, .5), rng.uniform(.9, 1.7))
    P.save(f"{out_dir}/rak_pancel{part}.bin")
