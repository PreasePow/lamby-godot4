# A bolt zenéje: lusta, meleg szving. Hangszerek: nagybőgő, seprűs dob, puha zongora, tompított trombita, szaxofon,
# és a bolt saját hangja: puha verővel felhullámoztatott cintányér, megnyújtva és énekelve.
# Futtatás: python3 make_bolt.py KIMENETI_MAPPA, aztán ugyanott python3 keveres.py (részletek: docs/BOLT_ZENE.md)
import numpy as np,soundfile as sf,glob,os,sys
from scipy.signal import resample_poly,butter,sosfilt,fftconvolve
SR=44100; BPM=100; Q=60/BPM; SW=.64; BAR=4*Q; UTEM=32; HUROK=UTEM*BAR; FAROK=9.0
rng=np.random.default_rng(7)
ITT=os.path.dirname(os.path.abspath(__file__)); M=ITT+'/mintak/'; B=ITT+'/../boss_music'; KI=sys.argv[1] if len(sys.argv)>1 else '.'; KI=os.path.abspath(KI)
def hz(m): return 440*2**((m-69)/12)
def env(n,a,r):
    e=np.ones(n); i=max(1,int(a*SR)); j=max(1,int(r*SR)); e[:i]*=np.linspace(0,1,i)[:n]; e[-j:]*=np.linspace(1,0,j)[-n:]; return e
os.chdir(B); exec(open('mintas.py').read().replace('np.tanh(y*(.75+.5*morog))/.75','np.tanh(y*.22)/.22'))   # itt puhán szólnak, nem harapnak
def T(bar,b):
    f=b-int(b); return (bar*4+int(b)+(SW if abs(f-.5)<1e-6 else f))*Q
N=int((HUROK+FAROK)*SR)
SZ=['bogo','zongora','sepru','cint','enek','trombita','szax']
bus={k:np.zeros((N,2)) for k in SZ}; veg={k:np.zeros((N,2)) for k in SZ}; ter={k:np.zeros((N,2)) for k in 'ab'}
VEG=False
def put(k,y,t,g=1.0,pan=0.0,w=.12):
    """Hangot tesz a sávra; a VEG kapcsolóval a záró akkordhoz kerül, ami nincs benne a hurokban."""
    i=int(t*SR); 
    if y.ndim==1: a=(pan+1)*np.pi/4; y=np.stack([y*np.cos(a),y*np.sin(a)],1)*1.41
    if i<0: y=y[-i:]; i=0
    y=y[:N-i]*g; (veg if VEG else bus)[k][i:i+len(y)]+=y; ter['b' if VEG else 'a'][i:i+len(y)]+=y*w
def be(f,st=False):
    y,sr=sf.read(f); y=y if st or y.ndim==1 else y.mean(1)
    return y if sr==SR else resample_poly(y,SR//100,sr//100,axis=0)
_t={}
def rr(pat):
    if pat not in _t: _t[pat]=[be(f) for f in sorted(glob.glob(pat))]; assert _t[pat],pat
    return _t[pat][int(rng.integers(len(_t[pat])))]

# ---- összhangzatok: (ütem, negyed, hossz, zongorafekvés)
F6=[57,60,62,67]; FD=[57,60,63,66]; GM=[58,62,65,69]; C13=[58,62,64,69]; AM=[55,60,64,67]; AB=[56,59,62,65]; F9=[57,60,63,67]
BB=[57,60,62,65]; BM=[55,58,61,65]; D9=[54,60,63,69]; C7=[58,62,64,67]
AKK=[[(0,F6)],[(0,FD)],[(0,GM)],[(0,C13)],[(0,AM)],[(0,AB)],[(0,GM)],[(0,C7)],
     [(0,F6)],[(0,FD)],[(0,GM)],[(0,C13)],[(0,AM)],[(0,D9)],[(0,GM),(2,C7)],[(0,F6),(2,F9)],
     [(0,BB)],[(0,BM)],[(0,AM)],[(0,D9)],[(0,GM)],[(0,BM)],[(0,AM),(2,D9)],[(0,GM),(2,C13)],
     [(0,F6)],[(0,FD)],[(0,GM)],[(0,C13)],[(0,AM)],[(0,D9)],[(0,GM),(2,C7)],[(0,F6),(2,C13)]]
# ---- nagybőgő: az első részben ketten lépked, utána sétál
KETTO={0:(41,36),1:(42,45),2:(43,38),3:(36,43),4:(45,40),5:(44,41),6:(43,38),7:(36,40),
       16:(46,41),17:(46,43),18:(45,40),19:(38,42),20:(43,38),21:(46,41),22:(45,38),23:(43,36)}
NEGY={8:(41,43,45,41),9:(42,45,48,44),10:(43,45,46,47),11:(48,46,43,44),12:(45,43,40,39),13:(38,42,45,44),14:(43,46,36,40),15:(41,43,39,45),
      24:(41,48,45,43),25:(42,48,45,44),26:(43,50,46,47),27:(48,46,43,44),28:(45,43,40,37),29:(38,45,42,44),30:(43,38,36,40),31:(41,45,36,40)}
BASS=[(float(f.split('_')[-2]),be(f)) for f in sorted(glob.glob(M+'bogo_*.flac'))]
def bogo(t,m,d,g=1.0,cs=0):
    jo=sorted(BASS,key=lambda b:abs(b[0]-m))[int(rng.integers(2))]; alap,x=jo; L=int(d*SR)
    r=2**((m-alap-cs*np.exp(-np.arange(L)/SR/.05))/12); p=np.cumsum(r); p=p[p<len(x)-2]; y=np.interp(p,np.arange(len(x)),x); y=y/np.abs(x).max()*.33
    f=min(len(y),int(.05*SR)); y[-f:]*=np.linspace(1,0,f); put('bogo',y,t+rng.normal(.004,.005),g,0,.05)
for b,(m1,m2) in KETTO.items():
    bogo(T(b,0),m1,Q*1.9,1.05,cs=1.2 if b%8==0 else 0); bogo(T(b,2),m2,Q*(1.4 if b%2 else 1.8),.92)
    if b%2: bogo(T(b,3.5),m2+(2 if b%4==1 else 0),Q*.4,.55)
for b,ms in NEGY.items():
    for q,m in enumerate(ms): bogo(T(b,q),m,Q*1.0,1.0 if q%2==0 else .93)
    if b%4==3: bogo(T(b,1.5),ms[1],Q*.35,.42)
# ---- zongora
_z={}
def zmint(k,dy):
    if (k,dy) not in _z:
        n=2*int(round((k-21)/4)); alap=21+2*n; x=be(f'{M}zongora{dy}_{alap}.flac',True); x=x/np.sqrt((x[:int(.6*SR)]**2).mean())*.05
        _z[k,dy]=(alap,x)
    return _z[k,dy]
def zong(t,k,d,g=1.0,dy=1,w=.2):
    alap,x=zmint(k,dy); r=2**((k-alap)/12); L=int((d+.25)*SR); p=np.arange(L)*r; p=p[p<len(x)-2]; i=p.astype(int); f=(p-i)[:,None]; y=x[i]*(1-f)+x[i+1]*f
    u=np.arange(len(y))/SR; y=y*np.exp(-np.clip(u-d,0,None)/.06)[:,None]*env(len(y),.001,.03)[:,None]; put('zongora',y*.8,t,g,0,w)
def akk(t,a,d,g):
    for k,m in enumerate(a): zong(t+.009*k+rng.normal(.006,.004),m,d*Q,g*(1.12 if k==len(a)-1 else .85)*rng.uniform(.92,1.06))
KISER=[[(0,1.4),(1.5,.35)],[(1,.3),(2.5,1.1)],[(0,2.2)],[(.5,.3),(1.5,1.4)],[(0,.9),(2.5,.9)],[(1.5,.3),(3,.6)]]
rend=[0,1,3,2,0,4,1,2, 3,0,5,1,0,3,4,2, 2,2,0,2,2,1,4,4, 3,0,1,5,3,0,4,2]
for b in range(UTEM):
    for q,d in KISER[rend[b]]:
        a=[c for (kq,c) in AKK[b] if kq<=q][-1]; kov=[kq for kq,_ in AKK[b] if kq>q]; d=min(d,(kov[0]-q) if kov else 9)
        akk(T(b,q),a,d,.62 if 16<=b<24 else .7)
# csilingelő közjátékok a dallam szüneteiben: mintha apróságok koccannának a polcon
for b,q,m,d,g in [(1,2.5,84,.4,.5),(1,3,87,.5,.62),(1,3.5,81,.8,.5),(5,2.5,83,.4,.5),(5,3,86,.5,.6),(5,3.5,89,1.0,.55),
                  (7,2.667,79,.3,.45),(7,3,82,.3,.52),(7,3.334,86,.3,.58),(7,3.667,88,1.2,.6),
                  (11,2,82,.5,.42),(15,1.5,81,.4,.42),(15,2,79,.4,.5),(15,2.5,77,.5,.45),(15,3,75,1,.5),
                  (17,3.5,85,.6,.36),(19,2,81,.4,.42),(19,2.5,78,.4,.42),(19,3,75,.8,.45),
                  (25,2.5,87,.4,.45),(25,3,84,.6,.45),(31,3,82,.3,.42),(31,3.334,86,.3,.48),(31,3.667,88,1.0,.5)]:
    zong(T(b,q)+rng.normal(.004,.004),m,d*Q+.25,g*.95,2,.38)
# ---- seprűs dob
stir=[be(f) for f in sorted(glob.glob(M+'simit3_*.flac'))+sorted(glob.glob(M+'simit2_*.flac'))]
for k in range(UTEM*4):
    L=int(Q*1.22*SR); s=stir[(k*3)%len(stir)]; a=int(rng.integers(0,len(s)-L)); u=np.linspace(0,1,L); b=k//4
    z=s[a:a+L]/np.sqrt((s**2).mean())*.05*np.sin(np.pi*u**.75)**1.4*(1.0 if k%2 else .68)
    put('sepru',z,k*Q-.09,1.25 if 8<=b<16 or b>=24 else 1.45,-.12+.24*np.sin(k*1.7),.12)
for b in range(UTEM):
    setal=8<=b<16 or b>=24
    for q in (1,3): put('sepru',rr(M+'lab_*.flac'),T(b,q)+rng.normal(0,.004),.4,-.3,.12)
    if setal or b>=16:
        for q in range(4):
            g=(1.5 if setal else 1.0); rd=lambda t,h: put('sepru',rr(M+f'ride{int(rng.integers(8,11))}_*.flac')[:int(3*SR)],t+rng.normal(0,.004),h*2.4,.35,.2)
            if setal or q%2==0: rd(T(b,q),g*(1.0 if q%2==0 else 1.2))
            if q%2 and setal: rd(T(b,q+.5),g*.72)
    if setal and b%2: put('sepru',rr(M+'pergo9_*.flac'),T(b,(3.5,1.5)[b%4==1])+rng.normal(0,.004),1.0,-.05,.18)
    if b%8==7:
        for q,g in ((2.667,.7),(3,.95),(3.334,.8),(3.667,1.2)): put('sepru',rr(M+'pergo%d_*.flac'%(8+(q>3.5)*2)),T(b,q),g*.95,-.05,.2)
# ---- a bolt hangja: megnyújtott, felhullámzó cintányér
CY=be(M+'cintanyer_hullam.flac',True)
W=8192; H=W//8; ab=np.hanning(W+1)[:W]
FR=np.stack([np.abs(np.fft.rfft(CY[i:i+W]*ab[:,None],axis=0)) for i in range(0,len(CY)-W,H)])   # (keret, frekvencia, 2)
CSUCS=12.4*SR/H; UTOLSO=FR.shape[0]-2; fq=np.fft.rfftfreq(W,1/SR)
VONAL=[84,84,82,82,84,83,82,81, 84,84,82,82,84,82,82,84, 81,85,84,84,82,85,84,82, 84,84,82,82,84,82,82,84]   # az énekelt felső vonal, ütemenként
ALSO =[81,78,77,76,79,77,77,76, 81,78,77,76,79,78,77,81, 77,79,79,78,77,79,79,77, 81,78,77,76,79,78,77,81]
def vonal(l,t):
    """Lassan csúszik az egyik hangból a másikba, ahogy a nyújtott trombita."""
    x=t/BAR; k=int(np.floor(x)); s=np.clip((x-k)/.28,0,1); s=s*s*(3-2*s); a,b=l[(k-1)%UTEM],l[k%UTEM]
    return a+(b-a)*s
def cintanyer(t0,fel,tart,le,g,csusz=2.2,enek=1.0,pan=0.0):
    """Felhullámzás `fel` mp alatt, `tart` mp-ig lebeg, `le` mp alatt elhal. A felvétel színképét járja végig ilyen lassan, közben a magassága is kúszik."""
    ossz=fel+tart+le; n=int(ossz*SR/H)+8; ki=np.zeros((n*H+W,2)); en=np.zeros((n*H+W,2)); nor=np.zeros(n*H+W); kez=2.2*SR/H
    for k in range(n):
        u=k*H/SR; ph=rng.uniform(0,2*np.pi,len(fq)); ph2=ph+rng.uniform(-1.1,1.1,len(fq))
        if u<fel: v=u/fel; pos=kez+(CSUCS-kez)*v; am=(np.sin(np.pi/2*v))**1.7; sh=-csusz*(1-v)**1.3
        elif u<fel+tart: v=(u-fel)/max(tart,.01); pos=CSUCS+.9*SR/H*v; am=1-.22*v; sh=0
        else: v=min(1,(u-fel-tart)/le); pos=CSUCS+.9*SR/H+3.0*SR/H*v; am=.78*(1-v)**1.7; sh=-csusz*.35*v**1.5
        pos=min(pos+rng.uniform(-3,3),UTOLSO); i=int(pos); m=FR[i]*(1-(pos-i))+FR[i+1]*(pos-i); m=m/np.sqrt((m**2).sum()+1e-9)*W**.5
        r=2**(sh/12); m=np.stack([np.interp(fq/r,fq,m[:,c]) for c in (0,1)],1)
        # Halkan sötét, a csúcson kinyílik.
        ny=3800+8500*am; m=m*(1/np.sqrt(1+(fq/ny)**4))[:,None]*(1/np.sqrt(1+(480/np.maximum(fq,1))**4))[:,None]
        z=np.stack([np.fft.irfft(m[:,0]*np.exp(1j*ph)),np.fft.irfft(m[:,1]*np.exp(1j*ph2))],1)*ab[:,None]*am
        ki[k*H:k*H+W]+=z
        if enek:
            t=t0+u; s=np.zeros(len(fq))
            for l,ero in ((VONAL,1.0),(ALSO,.62)):
                f0=hz(vonal(l,t))
                for h,e in ((1,1.0),(2,.42),(3,.16)): s+=ero*e*np.exp(-.5*((fq-f0*h)/(3.2+1.6*h))**2)
            z=np.stack([np.fft.irfft(s*np.exp(1j*ph)),np.fft.irfft(s*np.exp(1j*ph2))],1)*ab[:,None]*am**1.2; en[k*H:k*H+W]+=z*W**.5
    ki=ki[W//2:]; en=en[W//2:]; put('cint',ki,t0,g,pan,.25)
    if enek: put('enek',en,t0,g*enek*.9,pan,.45)
# nagy hullámok a részek határán, kisebbek a négyütemes ívek közepén; a csúcs mindig egyre esik
for b,fel,tart,le,g,e in [(4,3.0,.9,5.2,.62,1.0),(8,4.6,.6,5.4,.95,1.0),(12,3.4,.6,4.6,.55,1.0),(16,4.8,1.6,6.4,1.05,1.15),
                          (20,4.2,1.2,5.0,.8,1.25),(24,5.0,.5,5.4,1.1,1.1),(28,3.4,.6,4.6,.6,1.0),(32,4.8,.6,5.6,1.0,1.0)]:
    cintanyer(b*BAR-fel,fel,tart,le,g,enek=e)
# ---- dallam
TR=bank('tr_h'); TEN_F,TEN_P=bank('ten_f'),bank('ten_p')
def dallam(k,kotta,lagy,eros,g,pan,w,kesik,**kw):
    ev=[[T(b,q),0,m,v,fx,gl] for b,q,d,m,v,fx,gl in kotta]
    for e,(b,q,d,m,v,fx,gl) in zip(ev,kotta):
        z=b*4+q+d; e[1]=(int(z)+(SW if abs(z-int(z)-.5)<1e-6 else z-int(z)))*Q-e[0]
    csop=[]; 
    for e in ev:
        if csop and e[0]-(csop[-1][-1][0]+csop[-1][-1][1])<.22: csop[-1].append(e)
        else: csop.append([e])
    for c in csop:
        a0=c[0][0]; ev2=[]
        for i,(a,d,m,v,fx,gl) in enumerate(c):
            kov=c[i+1][0]-a if i+1<len(c) else None
            if kov and kov-d<.09: d=kov
            ev2.append((a-a0,d,m,v,fx,gl))
        y,elo=fujas(ev2,lagy,eros,**kw); put(k,y,a0-elo+kesik,g,pan,w)
    return ev
A=lambda *x: (x+(None,)*7)[:7]
TROMB=[(0,0,1.5,72,.8,'bend',0),(0,1.5,.5,69,.62,'',0),(0,2,1,74,.8,'',.07),(0,3,1,72,.7,'',0),(1,0,2.3,69,.72,'ki',.09),
 (2,0,1.5,70,.75,'bend',0),(2,1.5,.5,67,.6,'',0),(2,2,1,72,.78,'',.07),(2,3,1,70,.68,'',0),(3,0,1.8,67,.7,'ki',.09),
 (3,2.5,.5,64,.6,'',0),(3,3,.5,67,.64,'',0),(3,3.5,.5,72,.7,'',0),
 (4,0,1.5,76,.85,'bend',0),(4,1.5,.5,72,.66,'',0),(4,2,1,77,.86,'',.07),(4,3,1,76,.74,'',0),(5,0,2.3,74,.78,'ki',.1),
 (6,0,1,70,.7,'',0),(6,1,.5,72,.7,'ny',0),(6,1.5,1.5,74,.78,'',.06),(6,3,.5,72,.66,'',0),(6,3.5,.5,70,.62,'',0),(7,0,1,69,.7,'',0),(7,1,1.4,67,.66,'ki',.09),
 # második kör: ugyanaz, egy kicsit másképp mesélve
 (8,.5,1,72,.78,'bend',0),(8,1.5,.5,69,.62,'',0),(8,2,1,74,.82,'',.07),(8,3,1,72,.7,'',0),(9,0,1.8,69,.72,'',.09),
 (9,2.5,.5,69,.64,'',0),(9,3,.5,72,.7,'',0),(9,3.5,.5,75,.76,'',0),(10,0,1.5,74,.84,'',.05),(10,1.5,.5,70,.62,'',0),(10,2,1,72,.76,'',.06),(10,3,1,70,.68,'',0),(11,0,1.8,67,.7,'ki',.09),
 (11,2.5,.5,64,.62,'',0),(11,3,.5,67,.66,'',0),(11,3.5,.5,72,.72,'',0),
 (12,0,1.5,76,.88,'bend',0),(12,1.5,.5,72,.66,'',0),(12,2,1,77,.88,'',.07),(12,3,1,76,.76,'',0),(13,0,1.5,75,.84,'',.1),(13,1.5,.5,74,.7,'',0),(13,2,1.4,72,.74,'',0),(13,3.5,.5,69,.62,'',0),
 (14,0,1,70,.72,'',0),(14,1,.5,69,.66,'ny',0),(14,1.5,1,67,.68,'',0),(14,2.5,.5,64,.62,'',0),(14,3,1,67,.7,'',.06),(15,0,2.4,65,.7,'ki',.09),
 # felütés vissza a főtémához
 (23,3,.5,67,.66,'',0),(23,3.5,.5,70,.72,'',0),
 (24,0,1.5,72,.84,'bend',0),(24,1.5,.5,69,.64,'',0),(24,2,1,74,.84,'',.07),(24,3,1,72,.72,'',0),(25,0,2.0,69,.74,'ki',.09),
 (26,0,1.5,70,.78,'bend',0),(26,1.5,.5,67,.62,'',0),(26,2,1,72,.8,'',.07),(26,3,1,70,.7,'',0),(27,0,1.6,67,.72,'ki',.09),
 (27,3.5,.5,72,.74,'',0),(28,0,1.5,76,.9,'bend',0),(28,1.5,.5,72,.7,'',0),(28,2,1,77,.9,'',.07),(28,3,1,79,.86,'',.05),(29,0,2.4,81,.95,'bend',.1),(29,2.5,.5,78,.8,'',0),(29,3,.5,75,.76,'',0),(29,3.5,.5,72,.72,'',0),
 (30,0,1.5,74,.82,'',.05),(30,1.5,.5,70,.66,'',0),(30,2,.5,69,.66,'',0),(30,2.5,1,67,.68,'',0),(30,3.5,.5,64,.62,'',0),(31,0,2.2,65,.72,'ki',.08)]
SZAX=[(7,2,.667,60,.5,'',0),(7,2.667,.333,62,.5,'',0),(7,3,.8,64,.55,'ki',0),
 (15,2.5,.5,60,.6,'',0),(15,3,.5,57,.6,'',0),(15,3.5,.5,60,.66,'',0),
 (16,0,2.3,62,.78,'bend',.08),(16,2.5,.5,65,.66,'',0),(16,3,1,69,.76,'',.06),(17,0,2.6,67,.8,'',.09),(17,3,.5,65,.66,'',0),(17,3.5,.5,61,.62,'',0),
 (18,0,1.5,64,.74,'',.06),(18,1.5,.5,67,.66,'',0),(18,2,1.5,72,.86,'',.08),(18,3.5,.5,71,.68,'',0),(19,0,1,69,.76,'',.05),(19,1,.5,66,.66,'',0),(19,1.5,1.4,63,.7,'ki',.06),
 (19,3.5,.5,60,.62,'',0),(20,0,1.5,62,.74,'bend',0),(20,1.5,.5,65,.68,'',0),(20,2,1.8,70,.84,'',.08),
 (21,0,1.9,73,.92,'bend',.1),(21,2,.667,72,.76,'',0),(21,2.667,.333,70,.7,'',0),(21,3,1,67,.74,'',.05),(22,0,1.5,69,.78,'',.05),(22,1.5,.5,72,.74,'',0),(22,2,1,66,.72,'',.06),(22,3,1,63,.68,'',0),(23,0,1.9,62,.7,'',.07),(23,2,.9,64,.62,'ki',.06),
 (25,2,.5,57,.55,'',0),(25,2.5,.5,60,.58,'',0),(25,3,.9,63,.62,'ki',0),(27,2,.667,64,.58,'',0),(27,2.667,.333,65,.58,'',0),(27,3,.9,67,.62,'ki',.05),
 (31,1.5,.5,60,.55,'',0),(31,2,.5,62,.58,'',0),(31,2.5,.5,65,.6,'',0),(31,3,.8,69,.64,'ki',.05)]
trv=dallam('trombita',TROMB,TR,TR,1.0,-.1,.2,.022,vibmely=.18,vibseb=4.7,csusz=.05)
szv=dallam('szax',SZAX,TEN_P,TEN_F,1.0,.18,.2,.02,vibmely=.24,vibseb=4.8,csusz=.05,levego=.05)
# ---- záró akkord a próbahallgatáshoz
VEG=True; e=HUROK
bogo(e,41,3.4,1.05,cs=1.0); [zong(e+.03*k,m,4.0,.8,1) for k,m in enumerate([57,60,62,67,74])]; [zong(e+.6+.16*k,m,2.5,.5,2,.4) for k,m in enumerate([81,84,86,91])]
put('sepru',stir[0][:int(1.6*SR)]/np.sqrt((stir[0]**2).mean())*.05*np.linspace(1,0,int(1.6*SR))**1.5,e,1.5); put('sepru',rr(M+'ride9_*.flac'),e,3.0,.35,.2)
y,elo=fujas([(0,2.6,72,.62,'ki',0)],TR,TR,vibmely=.2,vibseb=4.6); put('trombita',y,e-elo+.03,.8,-.1,.25)
y,elo=fujas([(0,2.8,69,.5,'ki',0)],TEN_P,TEN_F,vibmely=.2,vibseb=4.7); put('szax',y,e-elo+.03,.7,.18,.25)
np.savez(KI+'/bus.npz',**{k:bus[k].astype('f4') for k in SZ},**{'v_'+k:veg[k].astype('f4') for k in SZ},ta=ter['a'].astype('f4'),tb=ter['b'].astype('f4'))
import json; json.dump({'tr':trv,'sz':szv},open(KI+'/kotta.json','w'))
rms=lambda x: round(float(20*np.log10(np.sqrt((x**2).mean())+1e-9)),1)
print({k:rms(bus[k]) for k in SZ},{k:round(float(np.abs(bus[k]).max()),2) for k in SZ})
