"""A slime-ok és a hínár víz alatti hangjai. Minden számított: nincs benne sem idegen, sem saját felvétel.
A hangmagasság-görbék, a ritmus és a magánhangzók kézzel beírt számok, PreasePow két mintahangjának jellege szerint.

python3 vizi_lenyek_hangjai.py [KIMENETI_MAPPA]      (numpy, scipy, soundfile és ffmpeg kell hozzá)
"""
import os
import subprocess
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, lfilter, sosfilt, sosfiltfilt

SR = 48000
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.abspath(__file__))
rng = np.random.default_rng(1)


def n_(s):
    return int(SR * s)


def curve(points, length, soft=.006):
    """Töröttvonal (idő, érték) pontokból, lekerekítve."""
    t, v = zip(*points)
    y = np.interp(np.arange(n_(length)) / SR, t, v)
    k = max(3, n_(soft) | 1)
    w = np.hanning(k + 2)[1:-1]
    return np.convolve(np.pad(y, k // 2, 'edge'), w / w.sum(), 'valid')[:n_(length)]


def filt(x, kind, f, order=2):
    return sosfilt(butter(order, f, kind, fs=SR, output='sos'), x)


def hiss(length):
    return rng.standard_normal(n_(length))


def wander(length, pace, depth):
    """Lassú, szabálytalan ingadozás 1 körül."""
    x = sosfiltfilt(butter(2, pace, fs=SR, output='sos'), rng.standard_normal(n_(length) + SR))[SR // 2:SR // 2 + n_(length)]
    return 1 + depth * x / (np.abs(x).max() + 1e-9)


def throat(f0, breath=.02, jitter=.004, soft=.5):
    """Hangszál: lekerekített fűrészfog a megadott magasságon, kis bizonytalansággal és levegővel."""
    L = len(f0) / SR
    p = np.cumsum(f0 * wander(L, 30, jitter * 3)) / SR
    saw = 0
    for h in range(1, 40):
        ok = f0 * h < 9000
        saw = saw + ok * np.sin(2 * np.pi * h * p) * np.exp(-h * soft * .22) / h ** .5
    return saw + breath * hiss(L)[:len(f0)] * 3


def mouth(x, formants, block=256):
    """Magánhangzó: mozgó rezonanciák (görbe vagy szám, sávszélesség, erősség), párhuzamosan."""
    out = np.zeros(len(x))
    for f, bw, g in formants:
        f = np.broadcast_to(f, len(x))
        z = np.zeros(2)
        y = np.empty(len(x))
        for i in range(0, len(x), block):
            r = np.exp(-np.pi * bw / SR)
            a = [1, -2 * r * np.cos(2 * np.pi * f[i] / SR), r * r]
            b = [(1 - r) * np.sqrt(1 - 2 * r * np.cos(4 * np.pi * f[i] / SR) + r * r)]
            y[i:i + block], z = lfilter(b, a, x[i:i + block], zi=z)
        out += g * y
    return out


def bubble(freq, rise, length, gain=1.):
    """Egy buborék: lecsengő, közben emelkedő hang."""
    t = np.arange(n_(length)) / SR
    ph = np.cumsum(freq * (1 + rise * (t / length) ** 1.4)) / SR
    return gain * np.sin(2 * np.pi * ph) * np.exp(-t / (length * .3)) * np.minimum(1, t / .002)


def put(track, sound, at, gain=1.):
    i = n_(at)
    e = min(len(track), i + len(sound))
    if e > i:
        track[i:e] += gain * sound[:e - i]


def fizz(length, count, low, high, gain=.2, a=0., b=None):
    """Elszórt buborékok."""
    out = np.zeros(n_(length))
    for _ in range(count):
        f = low * (high / low) ** rng.random()
        put(out, bubble(f, rng.uniform(.3, 1.1), rng.uniform(.03, .09) * (600 / f) ** .3), rng.uniform(a, b or length * .85), gain * rng.uniform(.3, 1))
    return out


ROOM = hiss(.5) * np.exp(-np.arange(n_(.5)) / SR / .09)
ROOM = filt(ROOM, 'bandpass', [150, 1800])
ROOM /= np.sqrt((ROOM ** 2).sum())


def water(x, top=3200, wobble=.25, pace=11, wet=.16, tail=.12, slide=1.):
    """Víz alá teszi: tompít, a buborékok előtte elhaladva remegtetik, kicsit csúszkál a hangja, és rövid, sötét visszhangja van."""
    x = np.append(x, np.zeros(n_(tail)))
    L = len(x) / SR
    t = np.arange(len(x)) / SR
    move = slide * n_(.0016) * (1 + np.sin(2 * np.pi * pace * .55 * t + rng.random() * 6)) + slide * n_(.001) * (wander(L, 9, 1.)[:len(x)])
    y = .7 * x + .5 * np.interp(np.arange(len(x)) - move, np.arange(len(x)), x)
    y *= (1 - wobble) + wobble * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(pace * wander(L, 6, .35)[:len(x)]) / SR))
    y = filt(y, 'lowpass', top, 2)
    return y + wet * fftconvolve(y, ROOM)[:len(y)]


def crush(x, drive):
    return np.tanh(x / (np.abs(x).max() + 1e-9) * drive) / np.tanh(drive)


def level(x):
    """Hangosság: a legerősebb 50 ms-os szakasz effektív értéke, enyhén a magasabb hangokra figyelve."""
    k = filt(x, 'highpass', 120) + .5 * filt(x, 'highpass', 1500)
    w = n_(.05)
    return np.sqrt(np.convolve(k ** 2, np.ones(w) / w, 'same').max())


def save(name, x, loud):
    """Levágja a csendet, lágyan kezd és végez, beállítja a hangosságot; a csúcs legfeljebb -4 dB."""
    x = filt(x, 'highpass', 45)
    on = np.flatnonzero(np.abs(x) > np.abs(x).max() * .006)
    x = x[max(0, on[0] - n_(.002)):on[-1] + n_(.01)]
    a, b = n_(.002), min(n_(.05), len(x) // 5)
    x[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    x[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    x = x * 10 ** (loud / 20) / level(x)
    top = 10 ** (-4 / 20)
    # Ami kilógna, azt lágyan nyomja vissza.
    knee = top * .7
    over = np.abs(x) > knee
    x[over] = np.sign(x[over]) * (knee + (top - knee) * np.tanh((np.abs(x[over]) - knee) / (top - knee)))
    sf.write('/tmp/hangok_ki.wav', x, SR, subtype='PCM_24')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', '/tmp/hangok_ki.wav', '-c:a', 'libvorbis', '-q:a', '5', f'{OUT}/{name}.ogg'], check=True)


# ---- A kicsi slime: „vííúú”, „hi-hi-híí”, „o-víí-o”, csillogó „ű” hangon.
UP = 1.42


def squeak(f0, loud, length, sweet=1.25, bright=1.):
    f0 = curve([(t, f * UP) for t, f in f0], length, .012)
    t = np.arange(len(f0)) / SR
    f0 = f0 * (1 + .012 * np.sin(2 * np.pi * 7.5 * t))
    x = throat(f0, .012, soft=.9)
    x = mouth(x, [(np.maximum(f0, 560), 160, 1.), (2380 * sweet, 260, .42 * bright), (2900 * sweet, 330, .40 * bright)])
    return x * curve(loud, length, .01)


def slime_small(k):
    if k == 1:
        L = .78
        x = squeak([(0, 600), (.04, 640), (.12, 575), (.25, 458), (.45, 360), (.78, 285)], [(0, 0), (.05, 1), (.14, .9), (.26, .42), (.42, .46), (.62, .26), (.78, 0)], L)
        put(x, bubble(520, 1.4, .09), .66, .22)
    elif k == 2:
        L = .66
        x = squeak([(0, 570), (.08, 588), (.14, 515), (.18, 560), (.29, 522), (.34, 440), (.46, 420), (.56, 445), (.66, 425)],
                   [(0, 0), (.02, 1), (.11, .95), (.145, .02), (.19, .03), (.21, .95), (.285, .8), (.315, .02), (.345, .03), (.37, .85), (.50, .6), (.66, 0)], L)
    else:
        L = .62
        x = squeak([(0, 269), (.10, 300), (.17, 340), (.23, 480), (.30, 582), (.38, 548), (.47, 469), (.62, 425)],
                   [(0, 0), (.03, .5), (.12, .65), (.16, .45), (.22, 1), (.36, 1), (.45, .35), (.62, 0)], L)
    x = x / np.abs(x).max() + fizz(L, 7, 700, 2200, .14)
    return water(x, 4200, .16, 13 + k, .12, .08, .35)


def slime_hop(k):
    # Összehúzódik, aztán fölpattan: gyors, fölfelé szaladó „bvip”.
    a, b, L = ((230, 760, .30), (190, 640, .34), (270, 900, .27))[k - 1]
    x = squeak([(0, a * 1.15 / UP), (.05, a / UP), (.16, b * .8 / UP), (L * .8, b / UP), (L, b * .93 / UP)], [(0, 0), (.02, .45), (.07, .5), (.13, 1), (L * .75, .55), (L, 0)], L, 1.2, .7)
    x = x / np.abs(x).max()
    put(x, bubble(a * .9, 1.6, .16), .02, .55)
    swish = hiss(L) * curve([(0, 0), (.06, .05), (.14, 1), (L, 0)], L)
    x += .5 * mouth(swish, [(curve([(0, 500), (L, 1500)], L), 500, 1.)])
    return water(x + fizz(L, 5, 600, 1800, .18, .1), 3400, .12, 15, .14, .09)


def slime_stick(k):
    # Cuppanós placcs: tompa ütés, nyálkás szétterülés, végén ragadós kis csuk.
    L = (.30, .36, .33)[k - 1]
    x = np.zeros(n_(L))
    t = np.arange(len(x)) / SR
    x += np.sin(2 * np.pi * np.cumsum((150 + 20 * k) * np.exp(-t / .045) + 75) / SR) * np.exp(-t / .05) * np.minimum(1, t / .002) * .9
    w = hiss(L) * np.exp(-t / .045) * np.minimum(1, t / .002)
    x += 1.5 * mouth(w, [(curve([(0, 1500 + 250 * k), (.08, 700), (L, 450)], L), 350, 1.), (curve([(0, 2600), (.1, 1700), (L, 1300)], L), 500, .5)])
    for i in range(7 + k):
        put(x, bubble(rng.uniform(300, 950), rng.uniform(-.4, .9), rng.uniform(.018, .045)), .03 + .17 * (i / 9) ** 1.2 + rng.uniform(0, .015), .42 * (1 - i / 14))
    put(x, bubble((420, 360, 500)[k - 1], 2.0, .07), L - .11, .5)
    return water(x, 3000, .08, 17, .12, .07)


# ---- A nagy slime: ugyanaz a dallam jóval mélyebben, a mintahang akadozó, rekedt lökéseivel és kitörésével, víz alatt eltorzítva.
def growl(f0, loud, length, shape, rasp):
    f0 = curve(f0, length, .03)
    x = throat(f0, .05, .02, .35) + .55 * throat(f0 * .5, .0, .03, .3)
    # Rekedtség: kb. 50-60-as, rendszertelen hörgés.
    rattle = .5 + .5 * np.sin(2 * np.pi * np.cumsum(54 * wander(length, 14, .35)) / SR)
    x = x * (1 - rasp + rasp * rattle ** 2)
    noise = hiss(length) * (.25 + .75 * rattle ** 2)
    f1, f2, f3 = (curve(s, length, .04) for s in shape)
    y = mouth(x, [(f1, 130, 1.), (f2, 220, .6), (f3, 300, .3)]) / 1.
    y = y / np.abs(y).max() + .17 * (lambda q: q / np.abs(q).max())(mouth(noise, [(f2 * 1.3, 380, 1.), (f3, 500, .7)]))
    return y * curve(loud, length, .012)


def slime_big(k):
    if k == 1:
        L = 1.55
        x = growl([(0, 150), (.12, 172), (.4, 128), (.8, 98), (1.55, 70)], [(0, 0), (.06, 1), (.3, .9), (.5, .5), (.75, .62), (1.1, .35), (1.55, 0)], L,
                  ([(0, 430), (.3, 560), (1.5, 300)], [(0, 900), (.3, 1250), (1.5, 620)], [(0, 2000), (1.5, 1600)]), .55)
    elif k == 2:
        L = 1.75
        env = [(0, 0)]
        for a, b, g in ((0, .15, .8), (.22, .36, .75), (.42, .55, .7), (.60, .71, .75), (.75, .85, .8), (.90, 1.6, 1.)):
            env += [(a + .005, 0), (a + .03, g), (b - .03, g * .75), (b, .03)]
        env += [(1.75, 0)]
        x = growl([(0, 128), (.5, 112), (.85, 120), (.95, 165), (1.15, 140), (1.75, 74)], env, L,
                  ([(0, 380), (.9, 430), (1.0, 640), (1.75, 320)], [(0, 1000), (.9, 1100), (1.0, 1450), (1.75, 700)], [(0, 2100), (1.75, 1700)]), .7)
    else:
        L = 1.65
        x = growl([(0, 72), (.3, 82), (.5, 104), (.72, 168), (.9, 158), (1.2, 118), (1.65, 92)], [(0, 0), (.1, .5), (.4, .6), (.55, .5), (.7, 1), (.95, .95), (1.2, .4), (1.65, 0)], L,
                  ([(0, 300), (.5, 380), (.75, 620), (1.65, 360)], [(0, 680), (.5, 900), (.75, 1500), (1.65, 760)], [(0, 1700), (.75, 2200), (1.65, 1700)]), .5)
    t = np.arange(len(x)) / SR
    x = crush(x, 1.9)
    x = .72 * x + .38 * x * np.sin(2 * np.pi * 37 * t)
    gulp = np.zeros(len(x))
    at = .05
    while at < L - .2:
        put(gulp, bubble(rng.uniform(110, 260), rng.uniform(.8, 1.9), rng.uniform(.09, .18)), at, rng.uniform(.25, .6))
        at += rng.uniform(.09, .2)
    return water(x + gulp + fizz(L, 14, 300, 1300, .2), 1900, .42, 8 + k, .26, .22)


def slime_pop(k):
    # Feszülő, fölszaladó nyikk, pukkanás, szétfröccsenő cseppek.
    up = (.085, .11, .07)[k - 1]
    L = .52
    x = np.zeros(n_(L))
    put(x, squeak([(0, 420), (up, 820 + 60 * k)], [(0, 0), (.02, .6), (up * .9, 1), (up, 0)], up, 1.2, .5), 0, 3.)
    x = .45 * x / np.abs(x).max()
    t = np.arange(n_(L - up)) / SR
    pop = np.sin(2 * np.pi * np.cumsum(140 + (700 + 120 * k) * np.exp(-t / .012)) / SR) * np.exp(-t / .028) * np.minimum(1, t / .0012)
    burst = hiss(L - up) * np.exp(-t / .022) * np.minimum(1, t / .0012)
    put(x, pop + .7 * mouth(burst, [(1500, 700, 1.), (600, 400, 1.)]) * 3, up, 1.)
    for i in range(9 + k):
        put(x, bubble(rng.uniform(450, 1700), rng.uniform(.5, 1.5), rng.uniform(.025, .07)), up + .03 + .28 * (i / 12) ** 1.3, .5 * np.exp(-i / 6))
    return water(x, 3800, .08, 14, .16, .12)


# ---- A hínár.
def weed_hiss(k):
    # Emelkedő suhogás: előbb lent susog, aztán megugrik és rád csap.
    L = (1.25, 1.0, 1.4)[k - 1]
    low = curve([(0, 620), (L * .35, 820), (L * .62, 950), (L * .82, 1750 + 120 * k), (L * .92, 1900), (L, 1100)], L, .05)
    env = curve([(0, 0), (L * .25, .16), (L * .55, .42), (L * .68, .55), (L * .86, 1), (L * .95, .7), (L, 0)], L, .03)
    beat = .55 + .45 * np.sin(2 * np.pi * np.cumsum(curve([(0, 24), (L, 58)], L) * wander(L, 12, .4)) / SR)
    x = mouth(hiss(L) * (.45 + .55 * beat), [(low, 300, 1.), (low * 1.75, 480, .6), (low * 3.0, 800, .18)]) * env
    x /= np.abs(x).max()
    # Alatta megfeszülő szár nyöszörög.
    f = curve([(0, 62), (L * .7, 78), (L * .9, 128), (L, 90)], L, .05)
    low_ = mouth(throat(f, .0, .03, .5), [(f * 3.1, 120, 1.), (520, 160, .5)]) * env
    return water(x + .30 * low_ / np.abs(low_).max() + fizz(L, 16, 350, 1500, .16), 2900, .22, 9, .2, .12)


def weed_squeeze(k):
    # Szorítás: egyre sűrűbb, akadozó kortyogás, és a megfeszülő szár recsegése.
    L = (1.3, 1.1, 1.5)[k - 1]
    x = np.zeros(n_(L))
    at, gap = .0, (.235, .20, .26)[k - 1]
    while at < L - .12:
        w = rng.uniform(.085, .125) * (1 - .25 * at / L)
        f = rng.uniform(.9, 1.1) * (600 + 260 * at / L)
        pulse = .5 + .5 * np.sin(2 * np.pi * np.cumsum(curve([(0, 95), (w, 150)], w) * wander(w, 40, .3)) / SR)
        one = mouth(hiss(w) * pulse ** 2, [(f, 200, 1.), (f * 2.4, 350, .75), (f * 4.0, 600, .22)]) * curve([(0, 0), (.008, 1), (w * .6, .7), (w, 0)], w, .004)
        put(x, one / np.abs(one).max(), at, rng.uniform(.75, 1.) * (.7 + .3 * at / L))
        put(x, bubble(rng.uniform(150, 260), rng.uniform(1., 2.), w * 1.3), at, .55)
        at += gap * rng.uniform(.85, 1.15)
        gap *= .90
    # Recsegés: ritkuló-sűrűsödő pattanások egy nyúló szár rezonanciáin.
    rate = curve([(0, 16), (L * .5, 30), (L * .85, 62), (L, 34)], L, .05) * wander(L, 10, .5)
    c = np.cumsum(rate) / SR
    tick = np.zeros(len(x))
    i = np.flatnonzero(np.diff(np.floor(c)) > 0)
    tick[i] = rng.uniform(.4, 1., len(i))
    g = curve([(0, 300), (L * .8, 430), (L, 350)], L, .05)
    creak = mouth(tick, [(g, 60, 1.), (g * 2.35, 110, .8), (g * 4.1, 220, .4)]) * curve([(0, .3), (L * .8, 1), (L, 0)], L)
    return water(x + .75 * creak / np.abs(creak).max(), 2500, .18, 10, .2, .14)


def weed_slam(k):
    # Falhoz csapás: mély ütés, kőzúgás, rekedt morranás, aztán kifújt levegő.
    L = (1.15, 1.25, 1.0)[k - 1]
    t = np.arange(n_(L)) / SR
    f = (54, 47, 60)[k - 1]
    hit = np.sin(2 * np.pi * np.cumsum(f + 130 * np.exp(-t / .03)) / SR) * np.exp(-t / .16) * np.minimum(1, t / .002)
    rock = sum(g * np.sin(2 * np.pi * f * r * t + r) * np.exp(-t / d) for r, d, g in ((3.1, .09, .5), (5.3, .06, .4), (8.7, .045, .3))) * np.minimum(1, t / .0015)
    crack = mouth(hiss(L) * np.exp(-t / .03) * np.minimum(1, t / .001), [(480, 300, 1.), (1350, 600, 1.), (2400, 900, .5)])
    roar = growl([(0, 130), (.1, 118), (.3, 84), (L, 60)], [(0, 0), (.012, 1), (.16, .7), (.27, .12), (.36, .18), (.48, .42), (.60, .25), (.74, .32), (L * .9, .06), (L, 0)], L,
                 ([(0, 560), (.25, 460), (L, 330)], [(0, 1350), (.3, 1050), (L, 760)], [(0, 2100), (L, 1700)]), .75)
    x = .62 * crush(hit, 2.4) + .8 * rock + 1.0 * crack / np.abs(crack).max() + .85 * roar / np.abs(roar).max()
    for i in range(6):
        # Lepergő kövek.
        u = np.arange(n_(.05)) / SR
        put(x, np.sin(2 * np.pi * rng.uniform(380, 900) * u) * np.exp(-u / .009), .16 + .5 * (i / 6) ** 1.1 + rng.uniform(0, .04), .22 * np.exp(-i / 4))
    return water(x + fizz(L, 20, 200, 1100, .2, .08), 2300, .10, 7, .3, .2)


def weed_cut(k):
    # Penge: éles suhintás, ropogós-nedves vágás, és a visszahúzódó növény sikkantása.
    L = (.80, .70, .92)[k - 1]
    x = np.zeros(n_(L))
    s = .075
    sw = mouth(hiss(.13) * curve([(0, 0), (.06, 1), (.13, 0)], .13), [(curve([(0, 900), (.07, 2600), (.13, 1500)], .13), 500, 1.)])
    put(x, sw / np.abs(sw).max(), 0, .45)
    for i in range(6):
        w = .022
        u = np.arange(n_(w)) / SR
        snap = mouth(hiss(w) * np.exp(-u / .004), [(rng.uniform(900, 1500), 300, 1.), (rng.uniform(2200, 3000), 500, .7)])
        put(x, snap / np.abs(snap).max(), s + i * .011 + rng.uniform(0, .004), .9 * np.exp(-i / 4))
    put(x, bubble(210, -.5, .12), s, .8)
    q = L - .16
    top = (620, 760, 540)[k - 1]
    f0 = curve([(0, top * .72), (.06, top), (q * .4, top * .8), (q, top * .34)], q, .012) * wander(q, 18, .09)
    sq = throat(f0, .22, .03, .5) * (.35 + .65 * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(curve([(0, 46), (q, 24)], q)) / SR)))
    sq = mouth(sq, [(f0 * 1.02, 180, .8), (1750, 300, .6), (2450, 420, .4)]) * curve([(0, 0), (.03, 1), (q * .45, .6), (q, 0)], q)
    put(x, sq / np.abs(sq).max(), .13, .62)
    return water(x + fizz(L, 14, 400, 1700, .2, .1), 3300, .2, 12, .18, .12)


# ---- Az óriás: hosszú, mély bömbölés nagy testből; több torok szól egyszerre, kicsit elhangolva.
def giant(k):
    L = (2.9, 2.4, 3.3)[k - 1]
    up = (1., 1.12, .9)[k - 1]
    loud = [(0, 0), (.18, .7), (L * .3, 1), (L * .6, .8), (L, 0)]
    f0 = [(0, 52 * up), (L * .25, 84 * up), (L * .5, 76 * up), (L, 40 * up)]
    shape = ([(0, 240), (L * .3, 520), (L, 250)], [(0, 620), (L * .3, 1020), (L, 560)], [(0, 1500), (L * .3, 2100), (L, 1400)])
    x = growl(f0, loud, L, shape, .6)
    x = x + .6 * growl([(a, b * 1.34) for a, b in f0], loud, L, shape, .75) + .5 * growl([(a, b * .5) for a, b in f0], loud, L, shape, .4)
    t = np.arange(len(x)) / SR
    sub = np.sin(2 * np.pi * np.cumsum(curve([(0, 38), (L * .3, 55), (L, 30)], L)) / SR) * curve(loud, L)
    x = crush(x / np.abs(x).max(), 2.2) + .5 * sub + .25 * x * np.sin(2 * np.pi * 23 * t)
    # A terem visszhangja: egyre tompább ismétlések.
    out = np.zeros(len(x) + n_(1.1))
    out[:len(x)] += x
    for i, at in enumerate((.19, .33, .52, .74)):
        put(out, filt(x, 'lowpass', 1100 / (i + 1)), at, .42 * .66 ** i)
    return water(out, 2400, .25, 5, .22, .3)


# ---- Lánc: egymáshoz csapódó vasszemek; minden szem néhány nem egész arányú rezgés.
def iron(k):
    L = .95
    x = np.zeros(n_(L))
    for i in range(7):
        at = i * i * .0095 + rng.uniform(0, .01)
        base = rng.uniform(820, 1500)
        w = min(.6, L - at - .02)
        u = np.arange(n_(w)) / SR
        ring = sum(g * np.sin(2 * np.pi * base * m * u + rng.uniform(0, 6)) * np.exp(-u / d)
                   for m, g, d in ((1, 1, .16), (2.32, .7, .10), (3.87, .5, .06), (5.1, .35, .035), (7.4, .2, .02)))
        tick = hiss(w) * np.exp(-u / .003)
        put(x, ring + .8 * tick, at, .9 * np.exp(-i / 2.6))
    return water(x, 5200, .08, 14, .10, .10)


# Név, készítő, hangosság (dB, a leghangosabb szakasz).
ALL = [('slime_kicsi', slime_small, -17), ('slime_ugras', slime_hop, -18.5), ('slime_tapad', slime_stick, -17), ('slime_nagy', slime_big, -14), ('slime_pukkan', slime_pop, -16),
       ('hinar_suhog', weed_hiss, -17), ('hinar_szorit', weed_squeeze, -16), ('hinar_csap', weed_slam, -12.5), ('hinar_vagas', weed_cut, -15.5),
       ('orias', giant, -12), ('lanc', iron, -17)]

if __name__ == '__main__':
    # A mappa után nevekkel hívva csak azt készíti el.
    for a, (name, make, loud) in enumerate(ALL):
        if len(sys.argv) > 2 and name not in sys.argv[2:]:
            continue
        for k in (1, 2, 3):
            rng = np.random.default_rng(1000 * (a + 1) + k)
            save(f'{name}_{k}', make(k), loud)
