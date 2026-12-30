# A bolt zenéjének hangszerei külön, mono sávokban a Térfaragó programhoz.
# Futtatás: python3 savok.py MAPPA_AHOL_A_SAVOK_VANNAK KIMENET   (a mappa a tools/shop_music/make_bolt.py kimenete)
import json, os, subprocess, sys, re
import numpy as np, soundfile as sf
from scipy.signal import resample_poly
be, ki = map(os.path.abspath, sys.argv[1:3])
gy = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'shop_music', 'keveres.py')
if not os.path.exists(gy): gy = '/home/claude/lamby-godot4/tools/shop_music/keveres.py'
os.chdir(be); forras = open(gy).read().split("# ---- a terem")[0]; ns = {}; exec(forras, ns)
SR, K, G, HELY = ns['SR'], ns['K'], ns['G'], dict(re.findall(r"(\w+)=\(([\d., ]+)\)", open(gy).read().split('HELY=dict(')[1].split('\n')[0]))
NEV = dict(szax='Szaxofon', trombita='Trombita', klarinet='Klarinét', harsona='Harsona', tuba='Tuba', kfag='Kontrafagott', bogo='Nagybőgő', zongora='Zongora', marimba='Marimba', hegedu='Hegedű', sepru='Seprűs dob', utos='Dobok, üllő', cint='Cintányér', enek='Éneklő cintányér', ora='Falióra')
veg = float(ns['t_'](K['UTEM'])) + 2.4
savok = []
for k, nev in NEV.items():
    y = sum(ns['sav'](r, k) for r in 'EHVK' if f'{r}_{k}' in K['savok']) * G[k]
    m = y.mean(1)[:int(veg * SR)].astype('f8'); m[-int(1.6 * SR):] *= np.linspace(1, 0, int(1.6 * SR))
    cs = float(np.abs(m).max()); er = np.sqrt(np.convolve(m ** 2, np.ones(2205) / 2205, 'same'))
    # A jobb és bal oldal erejét megőrzi a mono sáv is.
    cel = np.sqrt((y[:len(m)] ** 2).mean()); m *= cel / max(1e-9, np.sqrt((m ** 2).mean())); cs = float(np.abs(m).max())
    ut = f'{ki}/{k}.wav'; sf.write(ut, resample_poly(m / cs * .89, 160, 147).astype('f4'), 48000, subtype='FLOAT')
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', ut, '-c:a', 'libopus', '-b:a', '80k', '-vbr', 'on', '-application', 'audio', f'{ki}/{k}.ogg'], check=True); os.remove(ut)
    savok.append(dict(id=k, nev=nev, fajl=f'zene/{k}.ogg', szorzo=round(cs / .89, 5), terem=[float(v) for v in HELY[k].split(',')]))
    print(k, round(cs, 3), os.path.getsize(f'{ki}/{k}.ogg') // 1024, 'KB')
json.dump(dict(nev='A bolt zenéje', hossz=round(veg, 3), utemek=[round(float(t), 3) for t in K['utem'] if t < veg], elso=K['ELO'], savok=savok), open(f'{ki}/bolt.json', 'w'), ensure_ascii=False, indent=1)
