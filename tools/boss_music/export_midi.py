# A boss zenéjének hangjegyei MIDI-ben. Előbb make_boss.py és intro.py kell; plusz csomag: mido.
import numpy as np,mido,ast,os
os.chdir(os.path.dirname(os.path.abspath(__file__)))
EV=[]; INFO={}; KEEP=[]
def wrap(ns,name,pick):
    f=ns[name]
    def g(*a,**k):
        y=f(*a,**k); INFO[id(y)]=pick(*a,**k); KEEP.append(y); return y
    ns[name]=g
pitch=lambda m,dur,*a,**k:(m,dur)
def hook(ns):
    for n in ('bowed','scream','pluck','bassn','organ','steel'):
        if n in ns: wrap(ns,n,pitch)
    for n,note in (('kick',36),('rim',37),('click',85),('bongo',60),('bubble',None),('slap',47)):
        if n in ns: wrap(ns,n,lambda *a,_n=note,**k:(_n,.1))
    if 'tom' in ns: wrap(ns,'tom',lambda m:(41 if m<42 else 45 if m<48 else 48,.2))
    if 'noise' in ns: wrap(ns,'noise',lambda *a:(42,.05))

# --- boss zene: a script a keverés előttig fut, a hangok feljegyzésével ---
src=open('make_boss.py').read(); src=src[:src.index('\nlevel={')]
src=src.replace('# akkordok (basszus','hook(globals())\n# akkordok (basszus',1)
src=src.replace("exec(open('percussion.py').read())","_p=open('percussion.py').read().split('for bar in range(28,44):')\nexec(_p[0]); wrap(globals(),'click',lambda f:(85,.1)); wrap(globals(),'bongo',lambda f,g:(60,.1)); exec('for bar in range(28,44):'+_p[1])")
src=src.replace("exec(open('labdob_szax.py').read())","_l=open('labdob_szax.py').read().split('# lábdob: a bevezető')\nexec(_l[0]); wrap(globals(),'labdob',lambda *a:(36,.1)); _a,_b=_l[1].split('def phrase(notes):'); exec('#'+_a); exec('def phrase(notes):'+_b.replace('    put(','    [SAX(a,d,m,g) for a,d,m,g,fx in played]; put('))")
src=src.replace("exec(open('trombita.py').read())","exec(open('trombita.py').read().replace(\"    put('tr'\",\"    [TRP(a,d,m,g) for a,d,m,gl,g in played]; put('tr'\"))")
ns={'hook':hook,'wrap':wrap,'TRP':lambda a,d,m,g:EV.append(('tr',m,a,d,g)),'SAX':lambda a,d,m,g:EV.append(('sax',m,a,d,g))}; real=None
src=src.replace("def hz(m):","_put=put\ndef put(name,sig,at,pan=0,g=1.0):\n    i=INFO.get(id(sig))\n    if i and i[0] is not None: EV.append((name,i[0],at,i[1],g))\n    elif not i and name not in ('solo','sax','tr'): MISS.add(name)\n    _put(name,sig,at,pan,g)\ndef hz(m):",1)
MISS=set(); ns.update(INFO=INFO,EV=EV,MISS=MISS); exec(src,ns)
assert not MISS,MISS
assert any(e[0]=='tr' for e in EV) and any(e[0]=='sax' for e in EV),'kimaradt a trombita vagy a szaxofon'
# a mély szólam folyamatos hangmagasság-görbe: félhangokra bontva
pit,amp,D0,SR=ns['pit'],ns['amp'],ns['D0'],ns['SR']; step=SR//100
q=[int(round(pit[i])) if amp[i]>.35 else None for i in range(0,len(pit),step)]
start=0
for i in range(1,len(q)+1):
    if i==len(q) or q[i]!=q[start]:
        if q[start] is not None and i-start>=8:
            EV.append(('solo',q[start]-12,D0+start/100,(i-start)/100,1.0)); EV.append(('solo2',q[start],D0+start/100,(i-start)/100,.6))
        start=i
T=ns['T']

TRACKS={'vln':('Hegedű',40,64,85),'vla':('Brácsa',41,35,70),'vlc':('Gordonka',42,90,72),'syn':('Síkító szinti',81,64,88),
 'solo':('Mély szólam (gordonka)',42,58,100),'solo2':('Mély szólam (brácsa)',41,70,70),'bass':('Basszus',33,64,100),'uke':('Ukulele',24,96,75),
 'org':('Orgona',16,30,60),'steel':('Steel gitár',26,45,75),'kick':('Nagy dob',None,64,105),'tom':('Magas dob',None,64,90),'rim':('Peremütés',None,70,80),
 'hat':('Cin',None,85,55),'cast':('Kasztanyetta',None,100,95),'bongo':('Bongo',None,30,100),'slap':('Lépések',None,64,90),'beat':('Lábdob',None,64,115),'sax':('Tenorszaxofon',66,72,95),'tr':('Trombita',56,52,95)}
def save(path,events,bpm,change=None):
    mid=mido.MidiFile(ticks_per_beat=480); t0=mido.MidiTrack([mido.MetaMessage('set_tempo',tempo=mido.bpm2tempo(bpm))]); mid.tracks.append(t0)
    tick=(lambda s:int(round(s*bpm/60*480))) if not change else (lambda s:int(round(min(s,change[0])*bpm/60*480+max(s-change[0],0)*change[1]/60*480))); ch=0
    if change: t0.append(mido.MetaMessage('set_tempo',tempo=mido.bpm2tempo(change[1]),time=tick(change[0])))
    for key,(label,prog,pan,vel) in TRACKS.items():
        ev=[e for e in events if e[0]==key]
        if not ev: continue
        if prog is None: c=9
        else:
            if ch==9: ch+=1
            c=ch; ch+=1
        tr=mido.MidiTrack(); mid.tracks.append(tr)
        tr.append(mido.MetaMessage('track_name',name=label.encode('utf-8').decode('latin-1')))
        if prog is not None: tr+= [mido.Message('program_change',channel=c,program=prog),mido.Message('control_change',channel=c,control=10,value=pan)]
        notes={}
        for _,m,at,dur,g in ev: notes.setdefault(int(round(m)),[]).append((tick(at),max(tick(at+dur),tick(at)+30),int(np.clip(vel*(.55+.45*min(g,1.3)),1,127))))
        msgs=[]
        for m,l in notes.items():                               # azonos hang ne fedje önmagát
            l.sort()
            for i,(a,b,v) in enumerate(l):
                if i+1<len(l): b=min(b,l[i+1][0])
                if b>a: msgs+=[(a,1,m,v),(b,0,m,0)]
        last=0
        for a,on,m,v in sorted(msgs):
            tr.append(mido.Message('note_on' if on else 'note_off',channel=c,note=m,velocity=v,time=a-last)); last=a
    mid.save(path)
    m=mido.MidiFile(path); print(os.path.basename(path),round(m.length,1),'mp',len(m.tracks)-1,'sáv',sum(x.type=='note_on' for t in m.tracks for x in t),'hang')
save('midi/durbincs_boss.mid',EV,150)

# --- bevezető ---
EV2=[]; src=open('intro.py').read(); src=src[:src.index('\nlevel={')]
src=src.replace("exec(compile(ast.Module(body=keep,type_ignores=[]),'fn','exec'))","exec(compile(ast.Module(body=keep,type_ignores=[]),'fn','exec')); hook(globals())")
src=src.replace("# lágy alap","_put=put\ndef put(name,sig,at,az=0,g=1.0):\n    i=INFO.get(id(sig))\n    if i and i[0] is not None: EV.append((name,i[0],at,i[1],g))\n    _put(name,sig,at,az,g)\n# lágy alap",1)
src=src.replace("for i in range(9): put","wrap(globals(),'slap',lambda g:(47,.15))\nfor i in range(9): put")
exec(src,{'hook':hook,'wrap':wrap,'INFO':INFO,'EV':EV2,'ast':ast})
save('midi/durbincs_intro.mid',[e for e in EV2 if e[2]<21.6],100)

save('midi/durbincs_teljes.mid',[e for e in EV2 if e[2]<21.6]+[(e[0],e[1],e[2]+21.6,e[3],e[4]) for e in EV],100,(21.6,150))
