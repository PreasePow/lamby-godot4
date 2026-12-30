"""Térkép a játék kódjáról: melyik fájl miről szól, és melyik sorban van benne mi. Így nem kell az egészet elolvasni egy kis javításhoz.
Futtatás a repo gyökerében, kódmódosítás után: python3 tools/terkep.py  ->  docs/KODTERKEP.md"""
import re
from pathlib import Path
GY=Path(__file__).resolve().parent.parent; ki=[]; ossz=0
for f in sorted((GY/'scripts').rglob('*.gd')):
    s=f.read_text(encoding='utf-8').split('\n'); ossz+=len(s); fej='\n'.join(s[:12]); o=re.search(r'^class_name (\w+)',fej,re.M); a=re.search(r'^extends (\S+)',fej,re.M)
    leir=[]
    for l in s[:16]:
        if l.startswith('##'): leir.append(l[2:].strip())
        elif leir: break
    leir=re.split(r'(?<=[.!?]) ',' '.join(leir))[0]
    fv=[f'{m.group(1)} {n}' for n,l in enumerate(s,1) if (m:=re.match(r'(?:static )?func (\w+)',l))]; jel=[m.group(1) for l in s if (m:=re.match(r'signal (\w+)',l))]
    ki.append(f"### {f.relative_to(GY)} ({len(s)} sor{', '+o.group(1) if o else ''}{' < '+a.group(1) if a else ''})\n{leir+chr(10) if leir else ''}{'Jelek: '+', '.join(jel)+chr(10) if jel else ''}{', '.join(fv)}\n")
szoveg='# Kódtérkép\n\nA `tools/terkep.py` írja, kézzel ne szerkeszd. A függvények neve után a sorszám áll: elég azt a részt megnyitni.\nA fájlok szerepe részletesebben: [DOKUMENTACIO.md](DOKUMENTACIO.md).\n\n'+'\n'.join(ki)
(GY/'docs/KODTERKEP.md').write_text(szoveg,encoding='utf-8'); print(len(ki),'fájl,',ossz,'sor; a térkép',len(szoveg),'betű')
