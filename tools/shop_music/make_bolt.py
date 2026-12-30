# A bolt zenéje: gyors, dörmögős szving. Mindig valaki más mászik fel a lépcsőn a saját dallamával, aztán leesik, és jön a következő.
# A 32. ütemben megszólaló szaxofondallam viszi tovább a zenét a végéig, dalformában: A, A, B, A, A, lecsengés (MÁSODIK RÉSZ). Futtatás: python3 make_bolt.py KIMENETI_MAPPA, aztán ugyanott python3 keveres.py
import numpy as np,soundfile as sf,glob,os,sys,json
from scipy.signal import resample_poly,butter,sosfilt,fftconvolve
SR=44100; BPM=124; Q=60/BPM; UTEM=66; ELO=2; VEGE=5
SW=.68          # a szvingelt nyolcad helye; ezen a tempón valamivel több a triolásnál (Friberg–Sundström)
KESES=.03       # a szólista a leütéseken ennyivel a ritmus mögött jár, a szvingelt nyolcadon pontosan vele (Nelias és mások)
rng=np.random.default_rng(11)
ITT=os.path.dirname(os.path.abspath(__file__)); M=ITT+'/mintak/'; B=ITT+'/../boss_music'; KI=os.path.abspath(sys.argv[1] if len(sys.argv)>1 else '.')
def hz(m): return 440*2**((m-69)/12)
def env(n,a,r):
    e=np.ones(n); i=max(1,int(a*SR)); j=max(1,int(r*SR)); e[:i]*=np.linspace(0,1,i)[:n]; e[-j:]*=np.linspace(1,0,j)[-n:]; return e
os.chdir(B); exec(open('mintas.py').read().replace('np.tanh(y*(.75+.5*morog))/.75','np.tanh(y*.28)/.28'))
# ---- emberi tempó: lassan ingadozik (1/f), a csúcs felé siet, a legvégén lelassul
_n=(ELO+UTEM+VEGE)*4; _r=np.random.default_rng(21); _s=np.fft.rfft(_r.standard_normal(_n)); _f=np.arange(len(_s)); _f[0]=1; _z=np.fft.irfft(_s/np.sqrt(_f),_n); _z=_z/_z.std()*.005
_iv=np.interp(np.arange(_n)/4-ELO,[-2,0,7,8,15,24,31,33,39,48,56,61,62,63.9,64,67],[1.0,1.0,1.012,1.0,1.01,1.0,.995,.985,1.01,1.012,1.0,1.015,1.03,1.05,1.0,1.0])
CSEND=.9; IDO=CSEND+np.concatenate([[0],np.cumsum(Q/_iv*(1+_z))]); _neg=np.arange(_n+1)
def ido(x): return np.interp(x,_neg,IDO)+np.maximum(0,x-_n)*Q
def T(bar,b):
    f=b-np.floor(b); return float(ido((bar+ELO)*4+np.floor(b)+(SW if abs(f-.5)<1e-6 else f)))
def Ts(bar,b,k=1.0):
    f=b-np.floor(b); return T(bar,b)+k*(KESES if f<1e-6 else 0 if abs(f-.5)<1e-6 else .008)
N=int((IDO[-1]+30)*SR)
SZ=['bogo','tuba','kfag','harsona','marimba','utos','zongora','sepru','ora','cint','enek','hegedu','klarinet','trombita','szax','taps']; RESZ='EHVK'
bus={(r,k):np.zeros((N,2),'f4') for r in RESZ for k in SZ}
kov=lambda b: b+1
def resz(t): return 'E' if t<T(0,0)-.08 else 'H' if t<T(UTEM,0)-.08 else 'V'
# ==== ELSŐ RÉSZ: a 39. ütemig szól. A 40. ütemtől a korábbi befejezés kottája áll itt: már nem hallatszik, de a helyén kell maradnia,
# mert a véletlenek (melyik felvétel, hány ezredmásodperc) sorrendje csak így marad ugyanaz, és az eleje csak így szól hajszálra úgy, mint eddig.
MASODIK=False
VAGAS=None                                                       # ettől az időponttól új befejezés jön: a korábbi kidolgozás innentől nem szól (így előtte minden pontosan ugyanaz marad)
def put(k,y,t,g=1.0,pan=0.0,r=None):
    if VAGAS is not None:
        if t>=VAGAS-.02: return
        if k in('szax','trombita','tuba','harsona','kfag','klarinet'): z=np.clip((VAGAS+.012-t-np.arange(len(y))/SR)/.035,0,1); y=y*(z if y.ndim==1 else z[:,None])
    if not MASODIK and (t>=T(40,0)-.02 or k=='trombita'): return
    i=int(t*SR)
    if y.ndim==1: a=(pan+1)*np.pi/4; y=np.stack([y*np.cos(a),y*np.sin(a)],1)*1.41
    if i<0: y=y[-i:]; i=0
    y=y[:N-i]*g; bus[r or resz(t),k][i:i+len(y)]+=y
def be(f,st=False):
    y,_=sf.read(f); return y if st or y.ndim==1 else y.mean(1)
_t={}
def rr(nev):
    if nev not in _t: _t[nev]=[[be(f) for f in sorted(glob.glob(M+nev+'_*.flac'))],-1]; assert _t[nev][0],nev
    l=_t[nev]; l[1]=(l[1]+1+int(rng.integers(max(1,len(l[0])-1))))%len(l[0]); return l[0][l[1]]
jit=lambda s=.0015: rng.normal(0,s)

# ---- összhangzatok (alap, fajta); három hangnemben mászunk fel: F, G, A. A közepén egy kis e-moll.
F_,FI,G_,GI,A_,AI,H_,C_,CI,D_,DI,E_=5,6,7,8,9,10,11,0,1,2,3,4
def P(k): t=lambda x:(x+k)%12; return [[(0,t(F_),'6')],[(0,t(FI),'o')],[(0,t(G_),'m7')],[(0,t(C_),'7')],[(0,t(A_),'m7')],[(0,t(GI),'o')],[(0,t(G_),'m7')],[(0,t(C_),'7b9')]]
BLUES=[[(0,G_,'7')],[(0,C_,'7')],[(0,G_,'7')],[(0,G_,'7')],[(0,C_,'7')],[(0,CI,'o')],[(0,G_,'7'),(2,E_,'7')],[(0,FI,'ho'),(1,H_,'7b9')]]
MOLL=[[(0,E_,'m6')],[(0,C_,'7')],[(0,FI,'ho'),(2,H_,'7b9')],[(0,E_,'m7')],[(0,A_,'m7')],[(0,D_,'7')],[(0,H_,'m7')],[(0,E_,'7')]]
ZARO=[[(0,A_,'6')],[(0,A_,'7')],[(0,D_,'6')],[(0,DI,'o')],[(0,A_,'6'),(2,FI,'7')],[(0,H_,'7'),(2,E_,'7')],[(0,A_,'6')],[(0,A_,'6')],[(0,A_,'6')],[(0,C_,'7b9')]]
AKK=P(0)+P(0)+P(2)+BLUES+MOLL+P(4)+P(4)+ZARO; assert len(AKK)==UTEM; AKK=dict(enumerate(AKK)); AKK.update({-1:[(0,F_,'6')],-2:[(0,F_,'6')],66:[(0,F_,'6')],67:[(0,F_,'6')]})
KEP={'6':(0,4,7,9),'o':(0,3,6,9),'m7':(0,3,7,10),'7':(0,4,7,10),'7b9':(1,4,7,10),'m6':(0,3,7,9),'ho':(0,3,6,10)}; FEKV={'6':(4,7,9,14),'o':(0,3,6,9),'m7':(3,7,10,14),'7':(4,9,10,14),'7b9':(4,7,10,13),'m6':(3,7,9,14),'ho':(3,6,10,12)}
def akkord(b,q=0): return [a for a in AKK[b] if a[0]<=q][-1][1:]
DOB={-1:.8,0:.86,1:.94,2:1.0,3:.84,4:.86,5:1.02,6:1.14,7:1.2,8:1.0}; ERO=lambda b: DOB[int(np.floor(b/8))]

# ---- fúvósok
bankm=lambda nev: [(float(f[:-5].split('_')[-1]),sf.read(f)[0]) for f in sorted(glob.glob(M+nev+'_*.flac'))]
TUBA,KFAG,KL2,KL3,HA2,HA3=[bankm(x) for x in ('tuba','kfagott','klar2','klar3','harsona2','harsona3')]; HA3=[HA2[0]]+HA3
TRH,TRV=bank('tr_h'),bank('tr_v'); TEN_F,TEN_P=bank('ten_f'),bank('ten_p'); KOTTA={}
def nyujtott(k,hangok,lagy,eros,g,pan,**kw):
    """Nyújtott megszólalás: minden hang átnyúlik a következőbe, szünet nélkül. Közeli hangra átcsúszik, távolabbira gyorsan vált és rásimul (mintas.py: atnyul).
    Öt félhangnál nagyobb ugrásnál új ívet kezd, az előző hang pedig alatta cseng ki. Az ismételt hangot csak egy leheletnyi visszavétel választja el."""
    ivek=[]
    for e in hangok:
        e=list(e); e[4]=e[4].replace('bend',''); p=ivek[-1][-1] if ivek else None
        if p is None or 'ny' in e[4] or abs(e[2]-p[2])>5 or e[0]-p[0]-p[1]>.2:
            if p and e[0]-p[0]-p[1]<=.2: p[1]=e[0]-p[0]+.07; p[4]+='ki'
            ivek.append([e]); continue
        cs=0 if e[2]==p[2] else .2 if e[1]>.8 else .16 if e[1]>.42 else .11 if e[1]>.22 else .075; h=min(cs*.45,p[1]*.22); e[5]=cs or .02; e[0]-=h; e[1]+=h; p[1]=e[0]-p[0]; ivek[-1].append(e)
    for iv in ivek:
        a0=iv[0][0]; y,elo=fujas([(e[0]-a0,*e[1:]) for e in iv],lagy,eros,atnyul=True,**kw); t=np.arange(len(y))/SR-elo+a0
        for p,e in zip(iv,iv[1:]):
            if p[2]==e[2]: y=y*(1-.4*np.exp(-((t-e[0]+.02)/.022)**2))
        put(k,y,a0-elo,g,pan,resz(a0))
def dallam(k,kotta,lagy,eros,g,pan,lazan=1.0,huzott=False,**kw):
    """Egy szólam: a közeli hangokat egy lélegzetre fújja, a leütéseket hátrahúzza, a szvingelt nyolcadokat hangsúlyozza."""
    csop=[]
    for b,q,d,m,v,fx,gl in sorted(kotta):
        z=q+d; e=[Ts(b,q,lazan),0,m,v*(1.08 if abs(q%1-.5)<1e-6 else 1.0),fx,gl]; e[1]=T(b,z)-e[0]+(KESES*lazan if z%1<1e-6 else 0); huzott!='csend' and (MASODIK or (e[0]<T(40,0)-.02 and k!='trombita')) and KOTTA.setdefault(k,[]).append([e[0],e[1],m])
        if csop and e[0]-(csop[-1][-1][0]+csop[-1][-1][1])<.14: csop[-1].append(e)
        else: csop.append([e])
    for c in csop:
        a0=c[0][0]; ev=[]
        for i,(a,d,m,v,fx,gl) in enumerate(c):
            kov=c[i+1][0]-a if i+1<len(c) else None
            if kov and kov-d<.06: d=kov
            ev.append((a-a0,d,m,v,fx,gl))
        y,elo=fujas(ev,lagy,eros,**kw)
        if not huzott: put(k,y,a0-elo,g,pan,resz(a0))
    if huzott is True:                            # saját véletlen sorral, hogy a többi hangszer játéka ne változzon tőle
        global rm
        r_,rm=rm,np.random.default_rng(5); nyujtott(k,[e for c in csop for e in c],lagy,eros,g,pan,**kw); rm=r_
X=lambda *l: [tuple(x)+(.75,'',0)[len(x)-4:] for x in l]
el=lambda l,b=0,k=0,v=1.0,q=None: [(x[0]+b,x[1],x[2],x[3]+k,x[4]*v)+x[5:] for x in l if q is None or q(x)]
MELY=dict(vibmely=.1,vibseb=4.6,csusz=.04)
# 1. tuba: négykézláb mászik felfelé, a tetején megkapaszkodik, aztán végigpattog lefelé
M_TUBA=X((0,0,.85,29,.95),(0,1,.4,36,.74,'ny'),(0,1.5,.5,41,.84),(0,2.5,.45,38,.78,'ny'),(0,3,.75,36,.82,'ny'),(1,0,.85,30,.92),(1,1,.4,36,.74,'ny'),(1,1.5,.5,42,.84),(1,2.5,.45,39,.78,'ny'),(1,3,.75,36,.82,'ny'),
  (2,0,.85,31,.94),(2,1,.4,38,.76,'ny'),(2,1.5,.5,43,.86),(2,2.5,.45,41,.8,'ny'),(2,3,.75,38,.84,'ny'),(3,0,.5,40,.86),(3,.5,.5,41,.8),(3,1,.5,43,.86),(3,1.5,1.2,46,.94,'bend'),(3,3,.5,43,.8,'ny'),(3,3.5,.5,45,.84),
  (4,0,1.4,48,.96,'bend'),(4,1.5,.5,45,.82),(4,2,.5,48,.86),(4,2.5,1.2,52,.98,'bend'),(5,0,1.4,50,.94),(5,1.5,.5,47,.82),(5,2,.5,50,.88),(5,2.5,1.4,53,1.0,'bend'))
ESIK_T=X((6,0,1.4,55,1.0,'bend'),(6,2,.334,53,.86),(6,2.334,.333,50,.82),(6,2.667,.333,46,.82),(6,3,.334,43,.84),(6,3.334,.333,41,.82),(6,3.667,.333,38,.84),(7,0,.334,36,.86),(7,.334,.333,34,.84),(7,.667,.333,31,.86),(7,1,1.3,24,1.0,'ki'))
# 2. kontrafagott: lábujjhegyen settenkedik, félhangonként
M_FAG=X((0,.5,.4,41,.8),(0,1,.4,40,.72,'ny'),(0,1.5,.4,39,.78,'ny'),(0,2,.4,38,.72,'ny'),(0,2.5,1.2,36,.88,'ny'),(1,.5,.4,42,.8),(1,1,.4,41,.72,'ny'),(1,1.5,.4,40,.78,'ny'),(1,2,.4,39,.72,'ny'),(1,2.5,1.2,36,.88,'ny'),
  (2,.5,.4,43,.82),(2,1,.4,42,.74,'ny'),(2,1.5,.4,41,.8,'ny'),(2,2,.4,40,.74,'ny'),(2,2.5,1.2,38,.9,'ny'),(3,0,.45,36,.8),(3,.5,.45,40,.78),(3,1,.45,43,.82),(3,1.5,.45,46,.84),(3,2,.45,48,.88),(3,2.5,.45,46,.8),(3,3,.45,43,.8),(3,3.5,.45,44,.84),
  (4,0,.9,45,.92),(4,1,.45,43,.78,'ny'),(4,1.5,.45,45,.82),(4,2,.9,48,.94),(4,3,.45,45,.8,'ny'),(4,3.5,.45,46,.84),(5,0,.9,47,.94),(5,1,.45,44,.8,'ny'),(5,1.5,.45,47,.84),(5,2,.9,50,.96),(5,3,.45,47,.82,'ny'),(5,3.5,.45,49,.86))
ESIK_F=X((14,0,.9,50,.96),(14,1,.45,50,.88,'ny'),(14,1.5,1.9,53,1.05,'bend morog'),(15,0,.4,52,.95,'ny'),(15,1.5,.7,28,1.05,'ki'))                                  # csuklás, és már lent is van
# 3. klarinét: felszalad, sikkant egyet, aztán lecsúszik a korláton
M_KLAR=X((0,0,.9,77,.86,'bend'),(0,1,.334,81,.74),(0,1.334,.333,79,.7),(0,1.667,.333,77,.7),(0,2,.5,74,.76),(0,2.5,.5,72,.74),(0,3,.8,69,.78),(1,0,.9,78,.88,'bend'),(1,1,.334,81,.74),(1,1.334,.333,78,.7),(1,1.667,.333,75,.7),(1,2,.5,72,.76),(1,2.5,1.2,69,.8),
  (2,0,.9,79,.88,'bend'),(2,1,.334,82,.76),(2,1.334,.333,81,.72),(2,1.667,.333,79,.72),(2,2,.5,77,.78),(2,2.5,.5,74,.76),(2,3,.5,70,.74),(2,3.5,.5,74,.78),(3,0,.5,76,.8),(3,.5,.5,79,.82),(3,1,.5,82,.86),(3,1.5,1.4,84,.94),(3,3,.5,82,.8),(3,3.5,.5,79,.78),
  (4,0,.5,76,.8),(4,.5,.5,79,.82),(4,1,.334,84,.9),(4,1.334,.333,86,.86),(4,1.667,.333,84,.84),(4,2,.334,86,.86),(4,2.334,.333,84,.84),(4,2.667,.333,81,.82),(4,3,.5,79,.8),(4,3.5,.5,81,.82),
  (5,0,.5,77,.82),(5,.5,.5,80,.84),(5,1,.334,83,.88),(5,1.334,.333,86,.88),(5,1.667,.333,83,.86),(5,2,.334,86,.9),(5,2.334,.333,83,.86),(5,2.667,.333,80,.84),(5,3,.5,77,.8),(5,3.5,.5,80,.84))
ESIK_K=X((22,0,.5,81,.86),(22,.5,.5,84,.88),(22,1,.5,86,.92),(22,1.5,2.4,88,1.0,'bend'),(23,0,.4,86,.95,'',.05),(23,.4,.4,78,.9,'',.17),(23,.8,.4,70,.86,'',.17),(23,1.2,.9,60,.8,'ki',.2))
FEL_K=X((15,2.5,.6,60,.66,'',0),(15,3.1,.5,69,.76,'',.24),(15,3.6,.4,77,.86,'',.18))                                                             # a belépője egyetlen felcsúszás
# 5. szaxofon: a lépcsőforduló, egy kis titokzatosság
M_SZAX=X((32,0,2.4,59,.78,'bend',.05),(32,2.5,.5,64,.7),(32,3,1,67,.78,'',.05),(33,0,1.9,70,.88,'',.07),(33,2,.5,69,.72),(33,2.5,.5,67,.72),(33,3,.9,64,.72),(34,0,1.4,60,.76,'',.06),(34,1.5,.5,64,.7),(34,2,1.4,63,.78,'',.05),(34,3.5,.5,66,.74),
  (35,0,2.4,67,.84,'ki',.05),(35,3,.5,59,.68),(35,3.5,.5,62,.72),(36,0,1.4,64,.8,'bend'),(36,1.5,.5,67,.74),(36,2,1.9,72,.9,'',.06),(37,0,1.4,66,.82),(37,1.5,.5,69,.76),(37,2,1.9,74,.95,'bend',.05),
  (38,0,.5,71,.86),(38,.5,.5,74,.86),(38,1,.5,71,.84),(38,1.5,.5,69,.84),(38,2,.5,71,.88),(38,2.5,.5,74,.9),(38,3,.5,76,.94),(38,3.5,.5,74,.9),(39,0,.5,76,1.0),(39,.5,.5,74,.94),(39,1,.5,71,.94),(39,1.5,.45,68,1.05))
# 6. trombita: a bolt főtémája, a két mély fúvós beleszól
FELUT=X((-1,3,.5,67,.68),(-1,3.5,.5,70,.76))
TEMA=X((0,0,1.5,72,.86,'bend'),(0,1.5,.5,69,.68),(0,2,.95,74,.88,'',.05),(0,3,.5,72,.72),(0,3.5,2.1,69,.8,'ki',.07),(2,0,1.5,70,.82,'bend'),(2,1.5,.5,67,.66),(2,2,.95,72,.84,'',.05),(2,3,.5,70,.7),(2,3.5,1.8,67,.76,'ki',.07),
  (3,2.5,.5,64,.66),(3,3,.5,67,.7),(3,3.5,1.9,76,.92,'',.05),(4,1.5,.5,72,.72),(4,2,.95,77,.92,'',.05),(4,3,.5,76,.76),(4,3.5,2.2,74,.84,'ki',.08),(6,.5,.5,72,.78),(6,1,.5,74,.76),(6,1.5,.5,70,.8),(6,2,.5,72,.76),(6,2.5,.5,69,.8),(6,3,.5,70,.78),(6,3.5,.5,72,.86),(7,0,.5,74,.86),(7,.5,.5,72,.82),(7,1,.5,70,.84),(7,1.5,.9,67,.92))
BESZOL=X((1,2,.4,45,.9),(1,2.5,.4,48,.86,'ny'),(1,3,.9,51,1.0,'bend'),(3,1,.4,46,.9),(3,1.5,.7,43,.95,'ny'),(5,2,.4,44,.9),(5,2.5,.4,47,.88,'ny'),(5,3,.9,50,1.0,'bend'))
# 7. mindenki egyszerre: tuba, fagottdallam a szaxofonon, klarinét, fölöttük új trombitaszólam, a harsona csúszkál
M_CSUCS=X((0,0,.45,72,.9),(0,.5,1.4,77,1.0,'bend'),(0,2.5,.5,74,.86),(0,3,.8,72,.88),(1,0,.45,72,.9),(1,.5,1.4,78,1.0,'bend'),(1,2.5,.5,75,.86),(1,3,.8,72,.88),(2,0,.45,70,.9),(2,.5,1.4,77,1.0,'bend'),(2,2.5,.5,74,.86),(2,3,.8,70,.88),
  (3,0,.5,72,.86),(3,.5,.5,74,.86),(3,1,.5,76,.92),(3,1.5,1.6,79,1.05,'bend'),(4,0,1.4,76,.98),(4,1.5,.5,72,.84),(4,2,.9,76,.94),(4,3,.8,72,.86),(5,0,1.4,77,1.0),(5,1.5,.5,74,.86),(5,2,.9,77,.96),(5,3,.8,74,.88),
  (6,0,.5,70,.86),(6,.5,.5,72,.86),(6,1,.5,74,.9),(6,1.5,.5,77,.92),(6,2,.5,74,.88),(6,2.5,.5,77,.94),(6,3,.9,79,1.02),(7,0,1.9,76,1.02,'bend'))
M_HARS=[x for b,(a,c) in enumerate(((45,48),(48,51),(50,53),(52,55),(52,55),(50,53),(50,53),(52,46))) for x in X((b,0,1.9,a,.82,'',.12),(b,2,1.85,c,.9,'',.16))]
# zárás: a téma feje mindenkinek egyszerre, megállásokkal, aztán a nagy zuhanás: huszonnégy lépcsőfok a klarinéttól a tubáig
VEG=X((56,0,1.5,76,.95,'bend'),(56,1.5,.5,73,.76),(56,2,.95,78,.96,'',.05),(56,3,.5,76,.82),(56,3.5,1.6,73,.92,'ki',.06),(58,0,1.5,78,.96,'bend'),(58,1.5,.5,74,.78),(58,2,.95,81,1.0,'',.05),(58,3,.5,78,.84),(58,3.5,1.6,75,.94,'ki',.06),
  (60,0,.5,73,.88),(60,.5,.5,76,.88),(60,1,.5,78,.92),(60,1.5,.5,81,.96),(60,2,1.4,82,1.04),(60,3.5,.5,78,.9),(61,0,.5,81,1.0),(61,.5,.5,78,.92),(61,1,.5,81,.98),(61,1.5,.5,83,1.02),(61,2,1.2,80,1.06,'bend'))
FOK=[88,85,83,81,78,76,73,71,69,66,64,61,59,57,54,52,49,47,45,42,40,37,35,33]
fok=lambda a,z: [(62+i//12,(i%12)//3+(0,.334,.667)[i%3],.32,FOK[i],.88+.006*i,'ny' if i%3 and i>a else '',0) for i in range(a,z)]
tr=lambda l,bk,g=1.0,lz=1.0,**kw: dallam('trombita',l,bk,bk,g,-.12,lz,**{**dict(vibmely=.16,vibseb=5.0),**kw})
sx=lambda l,g=1.0,lz=1.0,er=TEN_F,**kw: dallam('szax',l,TEN_P,er,g,.2,lz,**{**dict(vibmely=.22,vibseb=4.9,levego=.06),**kw})
kl=lambda l,g=1.0,lz=.9,**kw: dallam('klarinet',l,KL2,KL3,g,.3,lz,**{**dict(vibmely=.12,vibseb=5.4,csusz=.035,levego=.03),**kw})
tu=lambda l,g=1.0,lz=.4: dallam('tuba',l,TUBA,TUBA,g,-.24,lz,levego=.08,**MELY); kf=lambda l,g=1.0,lz=.4: dallam('kfag',l,KFAG,KFAG,g,.32,lz,levego=.06,**MELY)
ha=lambda l,g=1.0,lz=.5: dallam('harsona',l,HA2,HA3,g,.06,lz,vibmely=.14,vibseb=4.8,csusz=.06,levego=.05)
er=lambda l,b0,kez,nov: [x[:4]+(x[4]*(kez+nov*(x[0]-b0)),)+x[5:] for x in l]                                       # ütemenként egy hajszállal bátrabb
tu(er(M_TUBA+ESIK_T,0,.72,.045)); ha(X((4,1.5,.4,52,.7),(4,2,.4,55,.74,'ny'),(4,2.5,1.1,57,.84,'bend'),(5,1.5,.4,50,.72),(5,2,.4,53,.76,'ny'),(5,2.5,1.3,56,.88,'bend',.1),(6,0,1.4,58,.92,'fall')),.75)
kf(er(el(M_FAG,8)+ESIK_F,8,.8,.045),1.1); ha(X((8,3.5,.35,48,.62),(9,3.5,.35,51,.64),(10,3.5,.35,53,.66),(12,0,.35,55,.7),(12,2,.35,57,.72),(13,0,.35,56,.74),(13,2,.35,59,.76)),.6); tu(X((8,0,.4,29,.7),(9,0,.4,30,.7),(10,0,.4,31,.72),(11,0,.4,36,.74),(12,0,.4,33,.76),(13,0,.4,32,.78),(14,0,.4,31,.84)),.8)
kl(FEL_K+er(el(M_KLAR,16,2)+ESIK_K,16,.8,.035),1.25)
sx(M_SZAX); tu(X((32,0,3.6,28,.5,'ki'),(33,0,3.6,36,.5,'ki'),(34,0,1.8,30,.52),(34,2,1.7,35,.54,'ki'),(35,0,3.6,28,.52,'ki'),(36,0,3.6,33,.6,'ki'),(37,0,3.6,38,.66,'ki'),(38,0,1.8,35,.74),(38,2,1.8,35,.8),(39,0,.45,40,.9),(39,.5,.45,38,.88),(39,1,.45,35,.9),(39,1.5,.5,28,1.05)),.9)
tr(er(el(FELUT,40,4)+el(TEMA,40,4),40,.9,.03),TRH,2.1); b_=el(BESZOL,40,4); ha(b_,1.35); tu(el(b_,0,-12),1.1)
kl(X((41,0,.334,85,.6),(41,.334,.333,82,.56),(41,.667,.333,79,.56),(41,1,.9,76,.62,'ki'),(43,0,.334,87,.6),(43,.334,.333,83,.56),(43,.667,.333,80,.58),(45,0,.334,87,.64),(45,.334,.333,84,.6),(45,.667,.333,81,.6),(45,1,.9,78,.66,'ki')),.75)
tr(el(M_CSUCS,48,4),TRV,1.35,.8,vibmely=.1); kl(el(M_KLAR,48,4)+X((54,0,.5,85,.9),(54,.5,.5,87,.9),(54,1,.5,88,.94),(54,1.5,2.4,90,1.0,'bend'),(55,0,1.9,88,.96)),.9); sx(el(M_FAG,48,16,1.05)+X((54,0,.9,66,.92),(54,1,.45,66,.84,'ny'),(54,1.5,2.4,69,1.0,'bend'),(55,0,1.9,68,.96)),.85,.7,vibmely=.12)
tu(el(M_TUBA,48,4)+X((54,0,.9,35,.92),(54,1,.9,38,.88),(54,2,.9,42,.9),(54,3,.9,41,.9),(55,0,.9,40,.94),(55,1,.9,38,.9),(55,2,.9,35,.92),(55,3,.9,28,1.0)),1.0); ha(el(M_HARS,48,4),.85); kf(el([x for x in M_TUBA if x[0]<4],48,4,.85),.8)
tr(el(FELUT,56,6)+VEG,TRV,1.3,.8,vibmely=.12); sx(el(VEG,0,-12),1.0,.8,vibmely=.14); kl(el([x for x in VEG if x[3]<=82],0,12,.85,lambda x: x[3]<=78)+X((60,2,1.4,85,.9),(61,2,1.2,88,.96,'bend')),.8)
BOM=X((57,2,.45,45,.95),(57,3,.7,43,1.0),(59,2,.45,51,.98),(59,3,.7,48,1.0)); ha(BOM+X((60,0,.9,52,.9),(60,2,.9,54,.94),(61,0,.9,51,.94),(61,2,1.2,50,1.0,'bend'))); tu(el(BOM,0,-12)+X((56,0,.45,33,.9),(56,2,.45,40,.88),(58,0,.45,38,.92),(58,2,.45,45,.9),(60,0,.9,40,.92),(60,2,.9,42,.94),(61,0,.9,35,.96),(61,2,1.2,28,1.04))); kf(el(BOM,0,-12),.9)
kl(fok(0,6),1.05,.2); tr(fok(6,10),TRV,1.2,.2); sx(fok(10,14),1.05,.2); ha(fok(14,17),1.1,.2); kf(fok(17,21),1.15,.2); tu(fok(21,24)+X((64,0,2.6,33,1.1,'ki')),1.1,.2); kf(X((64,0,2.4,33,1.0,'ki')))
kf(X((65,2.5,.35,36,.75),(65,3,.35,35,.75,'ny'),(65,3.5,.4,34,.8,'ny')),.8)                                                                  # és már kezdi is elölről a lépcsőt
# ---- nagybőgő (pengetett): magától sétál, félhanggal lépve rá a következő akkord alapjára
BASS=[(float(f.split('_')[-2]),be(f)) for f in sorted(glob.glob(M+'bogo_*.flac'))]; _hp=butter(2,[700,3200],'band',fs=SR,output='sos'); _hk=butter(2,[260,2400],'band',fs=SR,output='sos')
def bogo(t,m,d,g=1.0,cs=0.0,tompa=False,vib=0.0,cst=.045):
    """Egy pengetés. cs: ennyi félhanggal lejjebbről csúszik fel (mínusszal fentről le), cst: a csúszás ideje. tompa: letompított húr, csak koppan."""
    kozel=sorted(BASS,key=lambda b:abs(b[0]-m))[:2]; alap,x=kozel[int(rng.integers(2))]; L=int((d+.06)*SR); u=np.arange(L)/SR
    h=m-alap-cs*np.exp(-u/cst)+vib*np.clip((u-.22)/.2,0,1)*np.sin(2*np.pi*4.8*u); p=np.cumsum(2**(h/12)); p=p[p<len(x)-2]; y=np.interp(p,np.arange(len(x)),x)
    y=y/np.sqrt((y[:int(.25*SR)]**2).mean()+1e-9)*.12*g; u=u[:len(y)]
    if tompa: y=y*np.exp(-u/.03); y=sosfilt(butter(1,900,fs=SR,output='sos'),y)*1.6
    fel=sosfilt(_hk,np.tanh(y*5)); patt=sosfilt(_hp,y)*(1+5*np.exp(-u/.02)); y=.9*y+.95*fel*np.exp(-u/.6)+2.0*patt; f=min(len(y),int(.06*SR)); y[-f:]*=np.linspace(1,0,f); put('bogo',y,t+jit(),1.0,0)
def kozeli(pc,m,lo=33,hi=50): j=[x for x in range(lo,hi+1) if x%12==pc%12]; return min(j,key=lambda x:(abs(x-m),x))
elozo=41
def seta(b,g=1.0,ketto=False,n=4):
    global elozo
    r,f=akkord(b,0); m=kozeli(r,elozo); kr,_=akkord(kov(b) if kov(b) in AKK else b,0); ms=[m]; hang=[(r+i)%12 for i in KEP[f] if not(f=='7b9' and i==1)]; cel=kozeli(kr,m+(5 if m<40 else -4)); ir=1 if cel>=m else -1
    for q in (1,2,3):
        r2,f2=akkord(b,q)
        if q==2 and (r2,f2)!=(r,f): ms.append(kozeli(r2,ms[-1])); continue
        if q==3: ms.append(cel-ir if abs(cel-ir-ms[-1])<8 else cel+ir); continue
        h2=[(r2+i)%12 for i in KEP[f2] if not(f2=='7b9' and i==1)]; j=[x for x in range(31,53) if x%12 in h2 and x!=ms[-1] and (x-ms[-1])*ir>0]; ms.append(min(j,key=lambda x:abs(x-ms[-1]-ir*3.2)) if j else m+7)
    if ketto: bogo(T(b,0),ms[0],Q*1.7,1.05*g,cs=.8 if b%4==0 else 0); bogo(T(b,2),ms[2],Q*1.4,.95*g); b%2 and bogo(T(b,3.5),ms[3],Q*.35,.7*g); elozo=ms[2]; return
    for q in range(n): bogo(T(b,q),ms[q],Q*.96,(1.0,1.05,.96,1.05)[q]*g)
    if b%4==1: bogo(T(b,2.667),ms[2],.09,.7*g,tompa=True)
    if b%4==3 and n==4: bogo(T(b,3.667),ms[3],.1,.6*g,tompa=True)
    elozo=ms[n-1]
for b in range(8,14): seta(b,.95,True)
bogo(T(14,0),43,Q*1.2,1.1)
for b in range(16,22): seta(b,1.0)
bogo(T(22,0),45,Q*.9,1.1); bogo(T(22,1),42,Q*.9,1.0); bogo(T(22,1.5),38,Q*1.2,1.15)
for b in range(32,36): seta(b,.86,True)
for b in range(36,39): seta(b,.95)
for q,m in ((0,40),(.5,38),(1,35),(1.5,28)): bogo(T(39,q),m,Q*.5,1.1)
for b in list(range(40,47))+list(range(48,56)): seta(b,1.0 if b<48 else 1.08)
for q,m in ((0,40),(.5,38),(1,37),(1.5,35),(2,34),(3,32)): bogo(T(47,q),m,Q*.6,1.1)
for b,q,m in ((56,0,45),(56,1,49),(56,2,52),(56,3,49),(57,2,45),(57,3,43),(58,0,38),(58,1,42),(58,2,45),(58,3,42),(59,2,39),(59,3,36),(60,0,40),(60,1,45),(60,2,42),(60,3,46),(61,0,47),(61,1,42),(61,2,40),(61,3,40)): bogo(T(b,q),m,Q*.8,1.1)
bogo(T(64,0),33,Q*3,1.3,cs=1.0)
# 4. nagybőgő és pengetett hegedű: a legmélyebb kérdez, a legvékonyabb felel, aztán együtt másznak fel
DUO_B=[(24,0,.5,43,1.1,2,0),(24,.5,.5,46,.95,0,0),(24,1,.9,47,1.05,1,0),(25,0,.5,48,1.1,0,0),(25,.5,.5,46,.95,0,0),(25,1,.9,43,1.0,0,0),(26,0,.5,43,1.0,0,0),(26,.5,.5,46,.95,0,0),(26,1,.5,47,1.0,1,0),(26,1.5,.5,50,1.0,0,0),(26,2,1.2,53,1.15,1,.2),
       (27,0,.5,55,1.1,0,0),(27,.5,.5,53,.95,0,0),(27,1,.5,50,1.0,0,0),(27,1.5,.5,47,.95,0,0),(27,2,.9,43,1.1,0,0),(28,0,.5,48,1.05,0,0),(28,.5,.5,52,1.0,0,0),(28,1,.5,55,1.05,0,0),(28,1.5,1.2,58,1.15,1,.2),(28,3,.5,57,1.0,0,0),(28,3.5,.5,55,1.0,0,0),
       (29,0,.5,49,1.05,0,0),(29,.5,.5,52,1.0,0,0),(29,1,.5,55,1.05,0,0),(29,1.5,1.2,58,1.15,1,.2),(29,3,.5,61,1.1,0,0),(29,3.5,.5,58,1.0,0,0),(30,0,1.4,62,1.25,2,.25),(30,1.5,.5,59,1.05,0,0),(30,2,.5,56,1.05,0,0),(30,2.5,.5,52,1.0,0,0),(30,3,.5,47,1.05,0,0),(30,3.5,.5,44,1.0,0,0),(31,0,.8,42,1.1,0,0)]
for b,q,d,m,g,cs,vib in DUO_B: bogo(Ts(b,q,.5),m,d*Q,g*(.98 if b>27 else 1.1),cs=cs,vib=vib); KOTTA.setdefault('bogo',[]).append([Ts(b,q,.5),d*Q,m])
bogo(T(31,1),35,Q*2.4,1.35,cs=-14,cst=.22)                                                                                                    # és lecsúszik a húron
HEG=[(float(f.split('_')[-2]),be(f)) for f in sorted(glob.glob(M+'hegpizz_*.flac'))]
def heg(b,q,m,g=1.0):
    jo=[z for z in HEG if abs(z[0]-m)==min(abs(y[0]-m) for y in HEG)]; a,x=jo[int(rng.integers(len(jo)))]; p=np.arange(int(1.1*SR))*2**((m-a)/12); p=p[p<len(x)-2]; put('hegedu',np.interp(p,np.arange(len(x)),x)*env(len(p),.001,.12),Ts(b,q,.4)+jit(),g,-.35)
for b,q,m,g in [(24,2.5,83,.8),(24,3,86,.9),(24,3.5,83,.75),(25,2.5,84,.8),(25,3,88,.95),(25,3.5,82,.75),(26,3.5,79,.75),(27,3,83,.8),(27,3.334,86,.85),(27,3.667,89,.95),(28,0,72,.8),(28,.5,76,.8),(28,1,79,.85),(28,1.5,82,.95),(28,3,81,.8),(28,3.5,79,.8),
                (29,0,73,.8),(29,.5,76,.8),(29,1,79,.85),(29,1.5,82,.95),(29,3,85,.95),(29,3.5,82,.85),(30,0,86,1.0),(30,.5,83,.75),(30,1,86,.8),(30,1.5,83,.85),(30,2,80,.85),(30,2.5,76,.8),(30,3,71,.8),(30,3.5,68,.8),(31,0,66,.85)]: heg(b,q,m,g)
for i,m in enumerate(FOK): m<=88 and m>=66 and heg(62+i//12,(i%12)//3+(0,.334,.667)[i%3],m,.7)
# ---- marimba: a dörmögős részek lüktetése, saját kis figura a tuba szüneteiben
MA=[(float(f[:-5].split('_')[-1]),be(f,True)) for f in sorted(glob.glob(M+'marimba_*.flac'))]
def mar(t,m,g):
    a,x=min(MA,key=lambda z:abs(z[0]-m)); p=np.arange(int(1.2*SR))*2**((m-a)/12); p=p[p<len(x)-2]; i=p.astype(int); f=(p-i)[:,None]; put('marimba',(x[i]*(1-f)+x[i+1]*f)*env(len(p),.001,.15)[:,None],t+jit(.002),g)
def marimba(b,g,tol=0,ig=4):
    r,f=akkord(b); r=kozeli(r,55,50,61); k=KEP[f]; het=k[3]; ot=k[2]
    for q,i,v in ((.5,12,.8),(1,ot,.55),(1.5,12,.85),(2,het,.7),(3,ot,.6),(3.5,12+(k[1] if b%2 else 0),.9)):
        if tol<=q<ig: mar(T(b,q),r+i,g*v); (q in (1.5,3.5)) and mar(T(b,q)+.004,r+i-12+(k[1] if q==1.5 else 0),g*v*.6)
marimba(-1,.75); [marimba(b,.72) for b in range(0,6)]; marimba(6,.7,0,2); [marimba(b,.6) for b in range(8,14)]; [marimba(b,.5) for b in range(33,38)]; [marimba(b,.62) for b in range(48,56)]
for i,q in enumerate((2,2.334,2.667,3,3.334,3.667,4,4.334,4.667)): mar(T(6,0) if 0 else T(6+int(q//4),q%4),(77,74,70,67,65,62,60,58,55)[i],.7)
for i,m in enumerate(FOK): mar(T(62+i//12,(i%12)//3+(0,.334,.667)[i%3]),m,.85)
for b,q,m in ((57,2,57),(57,3,55),(59,2,63),(59,3,60),(64,0,45),(64,0,57)): mar(T(b,q),m,.9)
# ---- zongora
_z={}
def zmint(k,dy):
    if (k,dy) not in _z: alap=21+4*int(round((k-21)/4)); x=be(f'{M}zongora{dy}_{alap}.flac',True); _z[k,dy]=(alap,x/np.sqrt((x[:int(.6*SR)]**2).mean())*.05)
    return _z[k,dy]
def zong(t,k,d,g=1.0,dy=1,pan=0.0):
    alap,x=zmint(k,dy); r=2**((k-alap)/12); L=int((d+.25)*SR); p=np.arange(L)*r; p=p[p<len(x)-2]; i=p.astype(int); f=(p-i)[:,None]; y=x[i]*(1-f)+x[i+1]*f
    u=np.arange(len(y))/SR; y=y*np.exp(-np.clip(u-d,0,None)/.05)[:,None]*env(len(y),.001,.03)[:,None]; put('zongora',y*np.array([1-pan*.35,1+pan*.35])*.8,t+jit(.002),g)
_e=[[57,60,62,67]]
def akk(t,rf,d,g,dy=1):
    r,f=rf; jo=[]
    for f0 in (36,48,60):
        v=[f0+r+i for i in FEKV[f]]
        for k in range(4): w=sorted(v[k:]+[x+12 for x in v[:k]]); jo.append(w)
    v=min((w for w in jo if 52<=w[0] and w[-1]<=73),key=lambda w: sum(abs(a-c) for a,c in zip(w,_e[0]))+rng.random()*4,default=jo[4]); _e[0]=v
    for k,m in enumerate(v): zong(t+.004*k,m,d,g*(1.15 if k==3 else .84),dy)
def kis(b,g,mit=(1.5,3.5),d=.42):
    for q in mit: nb=kov(b) if q>=3 else b; akk(T(b,q),akkord(nb,0 if q>=3 else 2 if q==1.5 else q),d*Q,g*(1.0 if q%1 else .9))
for b in range(16,22): kis(b,.66,(1.5,3.5) if b%4!=2 else (.5,2.5))
for b in (28,29): kis(b,.55,(1.5,))
for b in range(32,38): kis(b,.5,((0,),(1.5,),(0,),(2.5,))[b%4],2.2)
kis(38,.7); [akk(T(39,q),akkord(39),.4*Q,.9,2) for q in (0,1.5)]
for b in range(40,46): kis(b,.74)
for b in range(48,55): kis(b,.85)
for b,q in ((46,0),(47,1.5),(56,0),(56,2),(57,2),(57,3),(58,0),(58,2),(59,2),(59,3),(60,0),(60,2),(61,0),(61,2),(64,0)): akk(T(b,q),akkord(b,q),(.45 if b<64 else 3)*Q,.95,2)
for b,q,m,g in [(41,2,85,.5),(41,2.5,88,.5),(19,2.5,86,.42),(19,3,88,.42),(35,1.5,83,.4),(35,2,86,.4),(35,2.5,88,.45)]: zong(Ts(b,q,.4),m,.5*Q,g,2,.4)
# ---- ütősök: elöl nagydob, fadob és üllő, később seprűs dob
u_=lambda nev,b,q,g,pan=0: put('utos',rr(nev),T(b,q)+jit(),g,pan)
for b in list(range(-1,14))+list(range(48,56)):
    if b in (6,7): continue
    e=ERO(b)*(1 if b<48 else .8); u_('nagydob',b,0,.9*e); u_('nagydob',b,2,.62*e)
    if b>=0:
        b%2 and u_('nagydob',b,3.5,.5*e); u_('fadob',b,1.5,.5*e,-.3); b%2 or u_('fadob',b,3,.45*e,-.3); b%2 and u_('fadob',b,2.5,.4*e,-.3)
        u_('ullo' if b%4==3 else 'vasdob',b,3 if b%2 else 1,(.34 if b%4==3 else .24)*e,.42)
u_('nagydob',6,0,1.1); u_('nagydob',7,1,1.3); u_('ullo',7,1,.4,.42); u_('nagydob',14,0,.9); u_('nagydob',14,1.5,1.0); u_('nagydob',15,1.5,1.1); u_('vasdob',15,1.5,.4,.42)
u_('nagydob',39,1.5,1.1); u_('nagydob',40,0,.9); u_('ullo',40,0,.3,.42); u_('nagydob',47,3,.9); u_('ullo',48,0,.45,.42); u_('nagydob',64,0,1.7); u_('ullo',64,0,.6,.42); [u_('nagydob',b,q,1.0) for b,q in ((56,0),(57,2),(57,3),(58,0),(59,2),(59,3),(60,0),(61,0),(61,2))]; [u_('ullo',b,3,.45,.42) for b in (57,59)]
stir=[be(f) for f in sorted(glob.glob(M+'simit3_*.flac'))+sorted(glob.glob(M+'simit2_*.flac'))]
# A seprű (söprés és pergő) hangereje. Ahol kevesen játszanak, ott visszafogottabb, hogy ne nyomja el a szólistát; a tányér, a lábcin és a nagydob ettől független.
SEPRU=lambda t: float(np.interp(t,[19.6,20.4,35.2,36,50.4,51.2,65.6,66.6,96,97,112,113,127.5,128.3,142,143],[.40,.31,.31,.51,.51,.31,.31,.40,.40,.51,.51,.40,.40,.51,.51,.40]))
def simit(b,q,g):
    L=int(Q*1.22*SR); k=int(b*4+q)%997; s=stir[(k*3)%len(stir)]; a=int(rng.integers(0,len(s)-L)); u=np.linspace(0,1,L); put('sepru',s[a:a+L]/np.sqrt((s**2).mean())*.05*np.sin(np.pi*u**.75)**1.4*(1.0 if q%2 else .68),T(b,q)-.08,g*SEPRU(T(b,q)),-.12+.24*np.sin(k*1.7))
def pergo(b,q,g,v=8): put('sepru',rr(f'pergo{v}'),T(b,q)+jit(),g*SEPRU(T(b,q)),-.05)
def ride(b,q,g): put('sepru',rr(f'ride{int(rng.integers(8,11))}'),T(b,q)+jit(),g*2.4,.35)
def dob(b,q,g): put('sepru',rr('labdob'),T(b,q)+jit(),g,0)
lab=lambda b,q,g: put('sepru',rr('lab'),T(b,q)-.007+jit(),g,-.3)
for b in range(4,62):
    if b in (6,7,15,22,23,31,39,47) or b in (57,59): continue
    e=ERO(b); s=b//8
    for q in range(4):
        q%2 and lab(b,q,.42*e)
        if s<2: simit(b,q,.8 if s==0 else 1.05); continue
        simit(b,q,{2:1.1,3:1.0,4:1.3,5:1.1,6:.9,7:.9}[s])
        if s==3: q%2 and pergo(b,q,.6,8); continue
        if s==4 and b<36: q%2==0 and ride(b,q,.8); continue
        pergo(b,q,(.7,1.3,.7,1.35)[q]*e,8 if q%2==0 else 9 if s<6 else 10); q%2 and pergo(b,q+.5,.6*e,8); ride(b,q,(1.0,1.22,.95,1.22)[q]*1.4*e); q%2 and ride(b,q+.5,1.0*e); dob(b,q,.2*e)
tri=(0,.334,.667)
for b,qs in ((6,range(2,4)),(7,(0,))): [pergo(b,q+t,.8,9) for q in qs for t in tri]                                                               # pattog lefelé a lépcsőn
for i in range(24): pergo(62+i//12,(i%12)//3+tri[i%3],.9+.03*i,9 if i<14 else 10)
for b in (13,21,30,38,45): [pergo(b,q,g,v) for q,g,v in ((2.667,.6,8),(3,.9,9),(3.334,.75,8),(3.667,1.0,10))]
for q,g in ((0,.8),(.334,.6),(.667,.7),(1,.9),(1.5,1.6)): pergo(39,q,g*1.1,10 if q>1 else 9)
for q in range(4): [pergo(47,q+t,(.6+.2*q)*(1.2 if t==0 else .9),9 if q<2 else 10) for t in tri if (q,t)!=(0,.334)]
for q,g in ((2,1.0),(2.5,.9),(3,1.2),(3.5,1.4)): pergo(55,q,g,10)
for b in (57,59): [(pergo(b,q,g,10),dob(b,q,.9)) for q,g in ((2,1.5),(3,1.6))]; [pergo(b,3.334,1.0,9),pergo(b,3.667,1.2,10)]
pergo(22,1.5,1.5,10); dob(22,1.5,1.0); ride(22,1.5,1.6); pergo(64,0,1.9,10); dob(64,0,1.5)
put('sepru',rr('csattan'),T(48,0),.7,.3); put('sepru',rr('csattan'),T(56,0),.45,.3); put('sepru',rr('csattan'),T(64,0),.75,.3)
# ---- a bolt faliórája: végig ketyeg, és minden zuhanás után egy pillanatra egyedül marad
FA=[be(f) for f in sorted(glob.glob(M+'fa_*.flac'))]; DO=[be(f) for f in sorted(glob.glob(M+'doboz_*.flac'))]
def ora(b,q,g):
    tik=int(q)%2==0; r=.86 if tik else .66; x=FA[int(q)//2%len(FA)]; p=np.arange(int(.12*SR))*r; y=np.interp(p,np.arange(len(x)),x)*np.exp(-np.arange(len(p))/SR/.014)
    d=DO[int(q)//2%len(DO)]; p2=np.arange(int(.16*SR))*(2.6 if tik else 2.1); z=np.interp(p2,np.arange(len(d)),d)*np.exp(-np.arange(len(p2))/SR/.035); z[:len(y)]+=y*.55; rug=int(.021*SR); z[rug:rug+len(y)]+=y[:len(z)-rug]*.12; put('ora',z*.5,T(b,q),g,.45)
EGYEDUL={(7,2),(7,3),(15,0),(15,1),(15,2),(15,3),(23,2),(23,3),(31,2),(31,3),(39,2),(39,3)}|{(b,q) for b in (-2,64,65,66) for q in range(4)}
for b in range(-2,67):
    for q in range(4): (b==66 and q>1) or ora(b,q,1.0 if (b,q) in EGYEDUL else .6 if b//8 in (0,3) else .36 if q%2 else .2)
def csengo(t,m,g):
    u=np.arange(int(1.8*SR))/SR; f=hz(m); put('ora',sum(a*np.sin(2*np.pi*f*r*u+i)*np.exp(-u*(2.6+1.5*i)) for i,(r,a) in enumerate(((1,1),(2.0,.45),(2.98,.3),(4.15,.18),(5.43,.1))))*env(len(u),.0015,.1)*.16,t,g,-.35)
csengo(T(-2,0)+.04,96,.8); csengo(T(-2,1),93,.7)
# ---- a bolt hangja: megnyújtott, felhullámzó cintányér, ami halkan együtt énekel az akkordokkal
CY=be(M+'cintanyer_hullam.flac',True); W=8192; H=W//8; ab=np.hanning(W+1)[:W]
FR=np.stack([np.abs(np.fft.rfft(CY[i:i+W]*ab[:,None],axis=0)) for i in range(0,len(CY)-W,H)]); CSUCS=12.4*SR/H; UTOLSO=FR.shape[0]-2; fq=np.fft.rfftfreq(W,1/SR)
def szolamvezet(kezd,lo,hi):
    m=kezd; ki={}
    for b in range(-2,UTEM+2): r,f=akkord(b); h=[(r+i)%12 for i in KEP[f]]; m=min((x for x in range(lo,hi+1) if x%12 in h),key=lambda x:abs(x-m)); ki[b]=m
    return ki
FELSO,ALSO=szolamvezet(84,79,88),szolamvezet(77,71,80)
def vonal(l,t): x=np.interp(t,IDO,_neg)/4-ELO; k=int(np.floor(x)); s=np.clip((x-k)/.28,0,1); s=s*s*(3-2*s); a,b=l.get(k-1,l[0]),l.get(k,l[0]); return a+(b-a)*s
def cintanyer(b0,q0,fel,tart,le,g,enek=1.0,csusz=2.2):
    t0=T(b0,q0)-fel; n=int((fel+tart+le)*SR/H)+8; ki=np.zeros((n*H+W,2)); en=np.zeros((n*H+W,2)); kez=2.2*SR/H
    for k in range(n):
        u=k*H/SR; ph=rng.uniform(0,2*np.pi,len(fq)); ph2=ph+rng.uniform(-1.1,1.1,len(fq))
        if u<fel: v=u/fel; pos=kez+(CSUCS-kez)*v; am=np.sin(np.pi/2*v)**1.7; sh=-csusz*(1-v)**1.3
        elif u<fel+tart: v=(u-fel)/max(tart,.01); pos=CSUCS+.9*SR/H*v; am=1-.22*v; sh=0
        else: v=min(1,(u-fel-tart)/le); pos=CSUCS+.9*SR/H+3.0*SR/H*v; am=.78*(1-v)**1.7; sh=-csusz*.35*v**1.5
        pos=min(pos+rng.uniform(-3,3),UTOLSO); i=int(pos); m=FR[i]*(1-(pos-i))+FR[i+1]*(pos-i); m=m/np.sqrt((m**2).sum()+1e-9)*W**.5
        z=2**(sh/12); m=np.stack([np.interp(fq/z,fq,m[:,c]) for c in (0,1)],1); ny=3800+8500*am; m=m*(1/np.sqrt(1+(fq/ny)**4)/np.sqrt(1+(480/np.maximum(fq,1))**4))[:,None]
        ki[k*H:k*H+W]+=np.stack([np.fft.irfft(m[:,0]*np.exp(1j*ph)),np.fft.irfft(m[:,1]*np.exp(1j*ph2))],1)*ab[:,None]*am; s=np.zeros(len(fq))
        for l,ero in ((FELSO,1.0),(ALSO,.62)):
            f0=hz(vonal(l,t0+u))
            for h,e in ((1,1.0),(2,.42),(3,.16)): s+=ero*e*np.exp(-.5*((fq-f0*h)/(3.2+1.6*h))**2)
        en[k*H:k*H+W]+=np.stack([np.fft.irfft(s*np.exp(1j*ph)),np.fft.irfft(s*np.exp(1j*ph2))],1)*ab[:,None]*am**1.2*W**.5
    r=resz(t0+.6*fel); put('cint',ki[W//2:],t0,g,0,r); put('enek',en[W//2:],t0,g*enek*.9,0,r)
for b,q,fel,tart,le,g,e in [(0,0,2.6,.3,2.6,.5,.8),(6,0,3.0,.3,1.6,.7,1.0),(14,1.5,2.6,.3,1.2,.7,1.0),(22,1.5,3.0,.4,1.4,.85,1.0),(32,0,1.9,1.4,4.6,1.05,1.3),(36,0,3.4,1.0,3.6,.8,1.3),(39,1.5,3.6,.1,1.1,1.1,1.0),(48,0,3.0,.4,3.4,1.1,1.0),(56,0,2.8,.3,2.6,.8,1.0),(61,2,3.0,.3,1.6,1.0,1.0),(65,3.9,2.6,.3,2.8,.55,.9)]: cintanyer(b,q,fel,tart,le,g,e)
# ---- közönség a próbahallgatás végén
TAPS=[be(f) for f in sorted(glob.glob(M+'taps_*.flac'))]
def taps(t0,hossz,ember,g,fel=.5):
    for k in range(ember):
        x=TAPS[int(rng.integers(len(TAPS)))]; r=rng.uniform(.82,1.2); p=np.arange(0,len(x)-2,r); x=np.interp(p,np.arange(len(x)),x); tav=rng.uniform(.25,1); x=sosfilt(butter(1,2200+6000*tav,fs=SR,output='sos'),x)
        t=t0+rng.exponential(fel); vegt=t0+hossz*rng.uniform(.55,1.0); per=1/rng.uniform(3.2,5.0); ero=rng.uniform(.4,1)*tav; pan=rng.uniform(-.95,.95)
        while t<vegt: h=np.clip((vegt-t)/1.5,.25,1); put('taps',x*rng.uniform(.75,1.1)*h,t,g*ero,pan,'K'); t+=per*(1+rng.normal(0,.06))
taps(T(66,2),7.0,64,.12,.4)
# ==== MÁSODIK RÉSZ (a kottában 100–137. ütem, a zenében a 40–77.) ===============================================
# Dalforma, hogy követni lehessen: A (32., első rész) – A (100., pattogva) – B (108., középrész trombitán) – A (116., kiénekelve) – A (124., mindenki, egy hanggal feljebb) – lecsengés (132.).
# Szabályok, amelyek az 1:06-os részt jóvá tették: egyszerre egy hangszer viszi a dallamot nyolc ütemen át; hosszú–rövid–rövid ritmus; kis lépések; a dallam alig hallgat el;
# minden rész előtt felütés, dobátvezetés és domináns vezet a következőbe, a ritmusszekció nem áll meg.
MASODIK=True; rng=np.random.default_rng(77); rm=np.random.default_rng(78); kov=lambda b: 100 if b==39 else b+1; UJ=38
_be=(ELO+40)*4; _k=np.random.default_rng(31); _s=np.fft.rfft(_k.standard_normal(256)); _f=np.arange(len(_s)); _f[0]=1; _zaj=np.fft.irfft(_s/np.sqrt(_f),256); _zaj=_zaj/_zaj.std()*.004
_tb=(UJ+6)*4; _iv=np.interp(np.arange(_tb)/4,[0,8,16,24,31,32,33,34,35,36,37,38],[1.0,.997,1.004,1.008,1.012,1.0,.985,.96,.92,.87,.82,.8]); IDO=np.concatenate([IDO[:_be+1],IDO[_be]+np.cumsum(Q/_iv*(1+_zaj[:_tb]))]); _neg=np.arange(len(IDO))
_tb2=_tb+8; _iv2=np.interp(np.arange(_tb2)/4,[0,8,16,24,31,35,36,37,38,39],[1.0,.997,1.004,1.008,1.012,1.0,.985,.94,.88,.82]); IDO2=np.concatenate([IDO[:_be+1],IDO[_be]+np.cumsum(Q/_iv2*(1+_zaj[:_tb2]))])      # az új befejezés lassulása
def ido(x): return np.interp(x,_neg,IDO)+np.maximum(0,x-_neg[-1])*Q
def T(bar,b):
    f=b-np.floor(b); return float(ido((bar-(60 if bar>=100 else 0)+ELO)*4+np.floor(b)+(SW if abs(f-.5)<1e-6 else f)))
VEGU=100+UJ
def resz(t): return 'H' if t<T(VEGU,0)-.08 else 'V'
ERO=lambda b: (.92 if b<108 else .9 if b<112 else .97 if b<116 else 1.02 if b<120 else 1.08 if b<124 else 1.17 if b<132 else .8) if b>=100 else DOB[int(np.floor(b/8))]
KOZEP=[[(0,G_,'6')],[(0,E_,'m7')],[(0,A_,'m7')],[(0,D_,'7')],[(0,H_,'m7')],[(0,E_,'m7')],[(0,FI,'ho')],[(0,H_,'7b9')]]; KETTO=lambda ii,v: [[(0,ii,'ho')],[(0,v,'7b9')]]; fel=lambda l,k: [[(q,(a+k)%12,f) for q,a,f in x] for x in l]
AKK.update({100+i:x for i,x in enumerate(MOLL[:6]+KETTO(A_,D_)+KOZEP+MOLL[:6]+KETTO(GI,CI)+fel(MOLL[:6],2)+KETTO(GI,CI)+[[(0,FI,'m6')]]*12)}); AKK[39]=MOLL[7]
VAGAS=T(130,0)
# A – szaxofon, pattogva
J1=X((39,2,.3,64,.84,'ny'),(39,2.5,.3,67,.88,'ny'),(39,3,.3,64,.84,'ny'),(39,3.5,.3,62,.84,'ny'),
  (100,0,.3,59,.92,'ny'),(100,.5,.3,59,.84,'ny'),(100,1,.9,71,1.0,'bend'),(100,2.5,.3,64,.86,'ny'),(100,3,.45,67,.94,'ny'),(101,0,.3,70,.92,'ny'),(101,.5,.3,58,.84,'ny'),(101,1,.7,70,.98,'bend'),(101,2,.3,69,.86,'ny'),(101,2.5,.3,67,.84,'ny'),(101,3,.45,64,.9,'ny'),(101,3.5,.3,62,.82,'ny'),
  (102,0,.3,60,.9,'ny'),(102,.5,.3,72,.92,'ny'),(102,1,.3,60,.84,'ny'),(102,1.5,.3,64,.86,'ny'),(102,2,.3,63,.9,'ny'),(102,2.5,.3,75,.94,'ny'),(102,3,.3,63,.84,'ny'),(102,3.5,.3,66,.88,'ny'),(103,0,.3,67,.92,'ny'),(103,.5,.3,67,.86,'ny'),(103,1,1.1,67,1.0,'bend'),
  (104,0,.3,64,.88,'ny'),(104,.5,.3,64,.84,'ny'),(104,1,.3,67,.88,'ny'),(104,1.5,1.2,72,1.02,'bend'),(104,3,.3,71,.84,'ny'),(104,3.5,.3,72,.88,'ny'),(105,0,.3,66,.9,'ny'),(105,.5,.3,66,.86,'ny'),(105,1,.3,69,.9,'ny'),(105,1.5,1.2,74,1.04,'bend'),(105,3,.3,73,.86,'ny'),(105,3.5,.3,74,.9,'ny'),
  (106,0,.45,63,.9),(106,.5,.45,67,.92),(106,1,.45,63,.88),(106,1.5,.45,60,.88),(106,2,.45,63,.92),(106,2.5,.45,67,.94),(106,3,.45,69,.98),(106,3.5,.45,67,.94),(107,0,.45,66,1.0),(107,.5,.45,63,.94),(107,1,.45,60,.96),(107,1.5,.45,57,1.04))
# B – nyújtott trombita, dúrban: ugyanaz a hosszú–rövid–rövid mozdulat lépeget lefelé, másodszorra feljebbről, aztán négy egyenletes lépéssel felmegy, és a vezetőhangon vár
KOZ=X((107,3,.5,67,.8),(107,3.5,.5,71,.86),(108,0,2.4,74,.94,'bend'),(108,2.5,.5,72,.78),(108,3,.95,71,.84,'',.04),(109,0,1.9,71,.88),(109,2,.5,69,.76),(109,2.5,.5,67,.76),(109,3,.9,64,.8),(110,0,2.4,72,.92,'bend'),(110,2.5,.5,71,.78),(110,3,.95,69,.82,'',.04),(111,0,1.9,69,.88),(111,2,.5,67,.76),(111,2.5,.5,66,.76),(111,3,.9,62,.8),
  (112,0,2.4,74,.94,'bend'),(112,2.5,.5,72,.78),(112,3,.95,71,.84,'',.04),(113,0,1.9,76,.96,'bend'),(113,2,.5,74,.82),(113,2.5,.5,71,.8),(113,3,.9,67,.84),(114,0,.95,69,.88),(114,1,.95,72,.92),(114,2,.95,76,.98),(114,3,.95,78,1.02),(115,0,2.8,75,1.04,'ki',.06))
# A – szaxofon, az eredeti dallam kiénekelve
ENEK=[x for x in M_SZAX if x[0]<38]; ATV=X((115,3,.5,62,.8),(115,3.5,.5,60,.82)); A3=ATV+el(ENEK,84,0,1.1)+X((122,0,1.4,74,1.0,'bend'),(122,1.5,.5,71,.86),(122,2,1.9,68,.94,'',.06),(123,0,1.4,65,.92),(123,1.5,.5,68,.88),(123,2,.95,71,.98,'',.05),(123,3,.5,68,.88),(123,3.5,.5,65,.88))
# A – mindenki, egy hanggal feljebb: a szaxofon viszi, a trombita ugyanabban a ritmusban fölötte; a végén négy lépés fel, és megérkezünk
A4=el(ENEK,92,2,1.14)+X((130,0,1.4,74,1.04,'bend'),(130,1.5,.5,71,.92),(130,2,1.9,68,1.0,'',.06),(131,0,.95,65,.98),(131,1,.95,68,1.0),(131,2,.95,71,1.04),(131,3,.95,74,1.08),(132,0,3.6,73,1.04,'ki',.04))
HARM=(67,71,76, 76,74,72,70, 69,72,69,75, 76,67,71, 72,76,79, 74,78,81); assert len(HARM)==len(ENEK)
A4T=[(x[0]+92,)+x[1:3]+(h+2,x[4]*1.08)+x[5:] for x,h in zip(ENEK,HARM)]+X((130,0,1.4,78,1.04,'bend'),(130,1.5,.5,74,.92),(130,2,1.9,71,1.0,'',.06),(131,0,.95,68,.98),(131,1,.95,71,1.0),(131,2,.95,74,1.04),(131,3,.95,77,1.08),(132,0,3.6,78,1.04,'ki',.04))
sx(J1,1.55,1.0,vibmely=.28,vibseb=5.2); tr(KOZ,TRH,2.0,.8,vibmely=.16,vibseb=5.1,huzott=True); sx(A3,1.05,1.0,vibmely=.24); sx(A4,1.15,1.0,vibmely=.26); tr(A4T,TRV,1.2,.9,vibmely=.13,vibseb=5.1,huzott='csend')          # itt csak a véletlen sort lépteti; a befejezéssel egy ívben szól, lásd lent
# lecsengés: a dallam első három hangja búcsúzik, fentről lefelé
kl(X((133,0,1.4,73,.7),(133,1.5,.5,78,.68),(133,2,1.9,81,.72,'ki',.06)),1.0,.8,vibmely=.16); sx(X((134,0,1.4,61,.62),(134,1.5,.5,66,.6),(134,2,1.9,69,.62,'ki',.06)),1.0,1.0,vibmely=.24); kf(X((135,0,1.4,37,.7),(135,1.5,.5,42,.68),(135,2,2.6,45,.7,'ki',.08)),1.0,.4)
# ---- a tuba végig ugyanazt a mély, ruganyos figurát játssza, és mindig egy félhanggal lép rá a következő alaphangra
PINCE=X((39,3,.4,23,.9),(39,3.5,.4,27,.94,'ny'),(100,0,.8,28,1.02),(100,1.5,.35,28,.84,'ny'),(100,2.5,.35,23,.88,'ny'),(100,3.5,.35,23,.86,'ny'),(101,0,.8,24,1.02),(101,1.5,.35,24,.84,'ny'),(101,2.5,.35,31,.84,'ny'),(101,3,.7,24,.96,'ny'),(102,0,.8,30,1.0),(102,1.5,.35,24,.84,'ny'),(102,2,.8,23,1.02,'ny'),(102,3.5,.35,27,.86,'ny'),
  (103,0,.45,28,.98),(103,1,.45,28,.92,'ny'),(103,2.5,.35,35,.96,'ny'),(103,3,.4,31,.98,'ny'),(103,3.5,.4,28,1.04,'ny'),(104,0,.8,21,1.04),(104,1.5,.35,28,.86,'ny'),(104,3,.4,33,.9,'ny'),(105,0,.8,26,1.02),(105,1.5,.35,26,.86,'ny'),(105,3,.4,33,.9,'ny'),(105,3.5,.4,35,.9,'ny'),(106,0,.8,33,.98),(106,1.5,.35,27,.86,'ny'),(106,2,.8,21,1.02,'ny'),
  (107,0,.4,26,1.02),(107,.5,.4,26,.96,'ny'),(107,1,.4,26,.98,'ny'),(107,1.5,.45,26,1.06,'ny'),(107,2.5,.35,38,.86),(107,3,.35,33,.86,'ny'),(107,3.5,.35,30,.9,'ny'))
mely=lambda pc: 21+(pc%12-9)%12                                                                                # 21 (A) és 32 (Gisz) közé
def tubafig(b,v):
    a=AKK[b]; r1=mely(a[0][1]); k=mely(akkord(b+1)[0]); ot=lambda m,f: m+(6 if f in('ho','o') else 7)-(12 if m>26 else 0)
    if len(a)>1: r2=mely(a[1][1]); return X((b,0,.8,r1,v),(b,1.5,.35,r1,v*.86,'ny'),(b,2,.8,r2,v,'ny'),(b,3.5,.35,k+1 if k<r2 else k-1,v*.86,'ny'))
    if b in (107,115,123,131): return X((b,0,.8,r1,v),(b,1.5,.35,r1,v*.86,'ny'),(b,2.5,.35,ot(r1,a[0][2]),v*.88,'ny'),(b,3,.4,k-2,v*.92,'ny'),(b,3.5,.4,k-1,v*.96,'ny'))
    return X((b,0,.8,r1,v),(b,1.5,.35,r1,v*.86,'ny'),(b,2.5,.35,ot(r1,a[0][2]),v*.88,'ny'),(b,3,.7,r1,v*.94,'ny'))
FIG2=sum((tubafig(b,.9 if b<112 else .94 if b<116 else 1.0 if b<124 else 1.1) for b in range(108,132)),[]); tu(PINCE+FIG2+X((132,0,3.6,30,1.08,'ki'),(136,0,4.5,30,.66,'ki')),1.1,.3); kf([x for x in FIG2 if x[0]>=124]+X((132,0,3.6,30,.9,'ki')),.6,.3)
ha([(b,q,1.9,m,(.62 if b<124 else .92)+.02*(b%8),'',.12) for b,(m1,m2) in zip(range(120,132),((48,52),(50,54),(50,54),(49,53),(49,54),(50,54),(50,53),(52,57),(50,54),(52,56),(50,54),(47,53))) for q,m in ((0,m1),(2,m2))]+X((132,0,3.6,57,.9,'ki')),.9)
# ---- ritmusszekció: végig megy
_r130=AKK[130]
for b in list(range(100,107))+list(range(108,132)): AKK[130]=MOLL[6] if b==129 else _r130; seta(b,.95 if b<108 else .98 if b<116 else 1.05)          # a 129. ütem már a befejezés felé lép
AKK[130]=_r130
for q,p in ((0,4),(.5,1),(1,10),(1.5,0)): bogo(T(107,q),kozeli(D_+p,38),Q*.45,1.15)
bogo(T(107,3),kozeli(D_,40),Q*.45,1.0); bogo(T(107,3.5),kozeli(G_,40)-1,Q*.4,.95)
for b,q,m,g in [(100,3.5,83,.6),(101,1.5,82,.55),(103,2,83,.6),(103,2.334,79,.55),(103,2.667,76,.55),(105,3.5,86,.6)]: heg(b,q,m,g)
bogo(T(39,3),47,Q*.45,.95); bogo(T(39,3.5),41,Q*.4,.9); bogo(T(132,0),30,Q*3,1.2,cs=1.0); [bogo(T(b,0),m,Q*2.6,g) for b,m,g in ((133,42,.8),(134,37,.7),(135,30,.62),(136,42,.55))]
for b in list(range(100,107))+list(range(108,132)): marimba(b,.55 if b<108 else .62)
for b,m,g in ((132,54,.8),(132,42,.8),(136,54,.45),(136,66,.35)): mar(T(b,0),m,g)
for b in range(108,116):                                                                                        # a játékosság a kíséretben marad: pengetett hegedű a dallam hosszú hangjai alatt
    r0,f0=akkord(b); t=[x for x in range(76,90) if x%12 in [(r0+i)%12 for i in KEP[f0]]]; [heg(b,q,t[k%len(t)],g) for q,k,g in ((.5,1,.6),(1,2,.55),(1.5,3,.75))]; b%4==3 and heg(b,3.5,t[2],.6)
[akk(T(107,q),akkord(107),.35*Q,.85,2) for q in (0,1.5)]
for b in list(range(100,107))+list(range(108,131)): kis(b,.58 if b<108 else .66 if b<116 else .8,((3.5,),(1.5,),(.5,2.5),(1.5,3.5))[b%4] if b<108 else (1.5,3.5))
akk(T(131,1.5),akkord(131),.4*Q,.8); akk(T(132,0),akkord(132),3.4*Q,.9,2); akk(T(136,0),akkord(136),4*Q,.42)
simit(39,2,1.0); simit(39,3,1.1); lab(39,3,.42)
for q,g in ((0,1.1),(.5,.9),(1,1.0),(1.5,1.6)): pergo(107,q,g*1.05,10 if q in (0,1.5) else 9)
dob(107,1.5,1.0); u_('nagydob',107,0,.8); u_('nagydob',107,1.5,1.1); u_('ullo',107,1.5,.35,.42); simit(107,2,.8); simit(107,3,1.0); lab(107,3,.4)
for b in list(range(100,107))+list(range(108,132)):
    e=ERO(b); s=(b-100)//8
    for q in range(4):
        lab(b,q,.42*e) if q%2 else None; simit(b,q,(1.2,1.25,1.05,.9)[s]); ride(b,q,(.85,1.05,.8,1.05)[q]*(1,1.05,1.45,1.6)[s]*(1 if s<2 else e)); q%2 and ride(b,q+.5,(.7,.75,1.0,1.1)[s])
        if s==0: q%2 and pergo(b,q,.75,9)
        else: pergo(b,q,(.55,1.0,.55,1.05)[q]*(1,.8,1.15,1.3)[s],8 if q%2==0 else 9 if s<3 else 10); q%2 and pergo(b,q+.5,.55,8)
        s>1 and dob(b,q,.2*e)
for b in (111,119,127): [pergo(b,q,g,8) for q,g in ((3,.6),(3.334,.55),(3.667,.8))]                                      # négyütemenként kis átvezetés
for b in (107,115,123,131): [pergo(b,q,g*(1 if b<120 else 1.25),v) for q,g,v in ((2,.55,8),(2.334,.5,8),(2.667,.65,8),(3,.85,9),(3.334,.8,9),(3.667,1.15,10))]       # nyolcütemenként nagyobb: innen lehet tudni, hogy új rész jön
[pergo(39,q,g,v) for q,g,v in ((2.667,.5,8),(3,.8,9),(3.334,.7,8),(3.667,1.0,10))]
for b in range(124,132): u_('nagydob',b,0,.95); u_('nagydob',b,2,.68); b%2 and u_('nagydob',b,3.5,.5); u_('fadob',b,1.5,.5,-.3); u_('ullo' if b%4==3 else 'vasdob',b,3 if b%2 else 1,.34 if b%4==3 else .24,.42)
pergo(132,0,1.5,10); dob(132,0,1.2); u_('nagydob',132,0,1.3); u_('ullo',132,0,.35,.42); u_('nagydob',136,0,.45); [put('sepru',rr('csattan'),T(b,0),g,.3) for b,g in ((116,.35),(124,.75),(132,.6))]
for b in (133,134,135): [simit(b,q,.8-.15*(b-133)) for q in range(4)]; [lab(b,q,.3-.07*(b-133)) for q in (1,3)]
for b in range(100,138):
    for q in range(4): ora(b,q,(.36 if q%2 else .2) if b<132 else (.6,.75,.75,.7,.55,.34)[b-132]*(1 if b<137 or q<3 else .7))
def szolamvezet2(kezd,lo,hi):
    m=kezd; ki={}
    for b in range(-2,40+UJ+4): r_,f_=akkord(b if b<40 else b+60); h=[(r_+i)%12 for i in KEP[f_]]; m=min((x for x in range(lo,hi+1) if x%12 in h),key=lambda x:abs(x-m)); ki[b]=m
    return ki
FELSO,ALSO=szolamvezet2(84,79,88),szolamvezet2(77,71,80)
for b,q,fel_,tart,le,g,e in [(100,0,1.5,1.2,4.2,.85,1.3),(104,0,3.0,.8,3.4,.7,1.3),(107,1.5,2.6,.2,1.6,.8,1.0),(112,0,3.0,.8,3.2,.6,1.3),(116,0,3.4,1.0,4.2,1.0,1.3),(120,0,3.2,.8,3.4,.8,1.3),(124,0,3.6,.8,4.4,1.15,1.3),(128,0,3.2,.8,3.4,.85,1.3),(132,0,3.2,1.6,6.0,1.1,1.4),(136,0,3.0,1.0,5.0,.6,1.6)]: cintanyer(b,q,fel_,tart,le,g,e)
# ---- BEFEJEZÉS (130–138): nincs benne új dallam. A 128–129. ütem két akkordja (Bm7, E7) ugyanaz, mint a 38–39.-é, ezért innen hangról hangra visszatér a szaxofon futama és a közös lecsapás,
# aztán a dallam eleje eredeti hangnemben és az eredeti, 1:06-os kísérettel; csak most külön hangszerek mondják el egymás után: klarinét, szaxofon, kontrafagott. A lépések csak az utolsó két ütemben lassulnak.
VAGO=VAGAS; VAGAS=None; UJ=39; IDO=IDO2; _neg=np.arange(len(IDO)); VEGU=100+UJ; rng=np.random.default_rng(91); rm=np.random.default_rng(92); elozo=45
for k,l in KOTTA.items(): KOTTA[k]=[[t,min(d,VAGO-t),m] for t,d,m in l if t<VAGO-.02]
AKK.update({130+i:x for i,x in enumerate([MOLL[6],MOLL[7]]+MOLL[:4]+[[(0,E_,'m6')]]*12)})
resze=lambda b0,b1: [x for x in M_SZAX if b0<=x[0]<b1]                                                        # a fő dallam egy darabja: 38–39 a futam és a lecsapás, 32–35 a dallam eleje
sx(el(resze(38,40),92,0,1.14),1.15,1.0,vibmely=.26)
tr([x for x in A4T if x[0]<130]+X((130,0,3.9,78,.84),(131,0,1.4,80,.92),(131,1.5,.5,76,1.0,'ki')),TRV,1.2,.9,vibmely=.13,vibseb=5.1,huzott=True)          # a szaxofon fut, a trombita fölötte hosszan kitart
kl(X((131,2,.4,76,.7,'ny'),(131,2.5,.4,79,.74,'ny'),(131,3,.4,76,.7,'ny'),(131,3.5,.4,74,.72,'ny'))+el(resze(32,34),100,12,.98),1.3,1.0,vibmely=.16)
sx([x for x in el(resze(34,36),100,0,.95) if (x[0],x[1])<(135,3)],1.0,1.0,vibmely=.24)
kf(X((136,0,1.4,35,.72),(136,1.5,.5,40,.7),(136,2,1.9,43,.74,'',.08),(137,0,3.4,40,.7,'ki',.08)),1.0,.4)
UT4=X((131,0,.45,40,.98),(131,.5,.45,38,.94),(131,1,.45,35,.96),(131,1.5,.5,28,1.12)); F3=tubafig(130,1.1)+UT4
tu(F3+X((131,3,.4,23,.8),(131,3.5,.4,27,.84,'ny'),(132,0,3.6,28,.56,'ki'),(133,0,3.6,36,.54,'ki'),(134,0,1.8,30,.54),(134,2,1.7,35,.54,'ki'),(135,0,3.6,28,.54,'ki'),(137,0,4.5,28,.6,'ki')),1.0,.3); kf(F3,.6,.3)
ha(X((130,0,1.9,50,.98,'',.12),(130,2,1.9,54,1.0,'',.12))+el(UT4,0,12),.9)
seta(130,1.05); [bogo(T(131,q),m,Q*.5,1.15) for q,m in ((0,40),(.5,38),(1,35),(1.5,28))]; bogo(T(131,3),47,Q*.45,.95); bogo(T(131,3.5),41,Q*.4,.9); elozo=41
for b in range(132,136): seta(b,.86-.03*(b-132),True)
bogo(T(136,0),40,Q*2.6,.66); bogo(T(136,3),35,Q*.8,.55); bogo(T(137,0),28,Q*4,.72,cs=.8)
marimba(130,.62); [marimba(b,.5-.04*(b-132)) for b in range(132,136)]; [mar(T(137,q),m,g) for q,m,g in ((0,52,.5),(0,40,.5),(.5,64,.3))]
kis(130,.8); [akk(T(131,q),akkord(131),.4*Q,.9,2) for q in (0,1.5)]
for b in range(132,136): kis(b,.5,((0,),(1.5,),(0,),(2.5,))[b%4],2.2)
akk(T(137,0),akkord(137),4*Q,.42); [zong(Ts(135,q,.4),m,.5*Q,g,2,.4) for q,m,g in ((1.5,83,.4),(2,86,.4),(2.5,88,.45))]
e=1.17
for q in range(4):                                                                                              # a 130. ütemben a 124–129. dobja megy tovább, a végén az eredeti átvezetéssel
    q%2 and lab(130,q,.42*e); simit(130,q,.9); ride(130,q,(.85,1.05,.8,1.05)[q]*1.6*e); q%2 and ride(130,q+.5,1.1); pergo(130,q,(.55,1.0,.55,1.05)[q]*1.3,8 if q%2==0 else 10); q%2 and pergo(130,q+.5,.55,8); dob(130,q,.2*e)
u_('nagydob',130,0,.95); u_('nagydob',130,2,.68); u_('fadob',130,1.5,.5,-.3); u_('vasdob',130,1,.24,.42); [pergo(130,q,g,v) for q,g,v in ((2.667,.6,8),(3.334,.75,8),(3.667,1.1,10))]
for q,g in ((0,.8),(.334,.6),(.667,.7),(1,.9),(1.5,1.6)): pergo(131,q,g*1.15,10 if q>1 else 9)
dob(131,1.5,1.0); u_('nagydob',131,1.5,1.2); u_('ullo',131,1.5,.3,.42); simit(131,2,1.0); simit(131,3,1.1); lab(131,3,.42)
for b in range(132,138):
    for q in range(4):
        v=(1,1,.95,.9,.75,.5)[b-132]; (b<137 or q<2) and simit(b,q,1.2*v); q%2 and b<137 and lab(b,q,.4*v); q%2==0 and b<136 and ride(b,q,.8*v)
for b in range(130,139):
    for q in range(4): ora(b,q,(.36 if q%2 else .2) if b==130 or (b==131 and q<2) else 1.0 if b==131 else (.4,.42,.45,.5,.6,.55,.34)[b-132]*(1 if b<138 or q<3 else .7))
FELSO,ALSO=szolamvezet2(84,79,88),szolamvezet2(77,71,80)
for b,q,fel_,tart,le,g,e in [(131,1.5,3.6,.1,1.1,1.1,1.0),(132,0,1.5,1.2,4.6,.9,1.3),(137,0,3.0,1.0,5.0,.6,1.6)]: cintanyer(b,q,fel_,tart,le,g,e)
csucs={}
for f in glob.glob(KI+'/sav_*.npy'): os.remove(f)
for (r,k),v in bus.items():                                           # csak azt a részt menti, ahol szól valami
    h=np.where(np.abs(v[::441]).max(1)>0)[0]
    if len(h): i=max(0,(h[0]-1)*441); j=min(len(v),(h[-1]+2)*441); np.save(f'{KI}/sav_{r}_{k}.npy',v[i:j]); csucs[f'{r}_{k}']=[int(i),round(float(np.abs(v).max()),3)]
json.dump({'N':N,'savok':csucs,'kotta':KOTTA,'ELO':ELO,'UTEM':40+UJ,'mer':[-ELO,40],'utem':[float(ido(b*4)) for b in range(ELO+40+UJ+6)]},open(KI+'/kotta.json','w')); print(csucs)
