# A bolt zenéje: szving kis zenekarra. Tuba, kontrafagott, nagybőgő, seprűs dob, zongora, tenorszaxofon, trombita, egy ketyegő falióra,
# és a bolt saját hangja: puha verővel felhullámoztatott cintányér, megnyújtva és énekelve.
# Futtatás: python3 make_bolt.py KIMENETI_MAPPA, aztán ugyanott python3 keveres.py (részletek: docs/BOLT_ZENE.md)
import numpy as np,soundfile as sf,glob,os,sys,json
from scipy.signal import resample_poly,butter,sosfilt,fftconvolve
SR=44100; BPM=104; Q=60/BPM; BAR=4*Q; UTEM=64; ELO=26; VEGE=13
SW=.71          # a cintányér szvingje ezen a tempón jóval nagyobb a triolásnál (Friberg–Sundström mérései)
KESES=.042      # a szólista a leütéseken ennyivel a ritmus mögött jár, a nyolcad második felén viszont pontosan vele (Nelias és mások, 2022)
rng=np.random.default_rng(7)
ITT=os.path.dirname(os.path.abspath(__file__)); M=ITT+'/mintak/'; B=ITT+'/../boss_music'; KI=os.path.abspath(sys.argv[1] if len(sys.argv)>1 else '.')
def hz(m): return 440*2**((m-69)/12)
def env(n,a,r):
    e=np.ones(n); i=max(1,int(a*SR)); j=max(1,int(r*SR)); e[:i]*=np.linspace(0,1,i)[:n]; e[-j:]*=np.linspace(1,0,j)[-n:]; return e
os.chdir(B); exec(open('mintas.py').read().replace('np.tanh(y*(.75+.5*morog))/.75','np.tanh(y*.26)/.26'))   # itt puhán szólnak, nem harapnak
# ---- emberi tempó: lassan ingadozik, ahogy egy igazi zenekaré (1/f), a csúcs felé kicsit siet, a végén lelassul
_n=(ELO+UTEM+VEGE)*4; _r=np.random.default_rng(21); _s=np.fft.rfft(_r.standard_normal(_n)); _f=np.arange(len(_s)); _f[0]=1; _z=np.fft.irfft(_s/np.sqrt(_f),_n); _z=_z/_z.std()*.006
_iv=np.interp(np.arange(_n)/4-ELO,[-26,-12,-2,0,16,24,39,41,47,55,62,64,69,71,72.5],[.985,1.0,1.014,1.0,.996,1.002,1.0,.99,.995,1.014,1.02,1.0,.985,.93,.86])
CSEND=1.4; IDO=CSEND+np.concatenate([[0],np.cumsum(Q/_iv*(1+_z))]); _neg=np.arange(_n+1)
def ido(x): return np.interp(x,_neg,IDO)+np.maximum(0,x-_n)*Q
def T(bar,b):
    """Ütem és negyed ideje; a .5 a szvingelt nyolcad."""
    f=b-np.floor(b); return float(ido((bar+ELO)*4+np.floor(b)+(SW if abs(f-.5)<1e-6 else f)))
def Ts(bar,b,k=1.0):
    """A szólista ideje: leütésen késik, a szvingelt nyolcadon együtt van a dobbal."""
    f=b-np.floor(b); return T(bar,b)+k*(KESES if f<1e-6 else 0 if abs(f-.5)<1e-6 else .015)
N=int((IDO[-1]+5)*SR)
SZ=['bogo','tuba','kfag','zongora','zszolo','sepru','ora','cint','enek','trombita','szax','taps']; RESZ='EHVK'          # belépő, hurok, vége, közönség
bus={(r,k):np.zeros((N,2),'f4') for r in RESZ for k in SZ}
def resz(t): return 'E' if t<T(0,0)-.08 else 'H' if t<T(UTEM,0)-.08 else 'V'
def put(k,y,t,g=1.0,pan=0.0,r=None):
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
jit=lambda s=.0015: rng.normal(0,s)          # a véletlen pontatlanság nem segíti a szvinget, ezért alig van

# ---- összhangzatok
SZINEK={'F6':[[57,60,62,67],[62,65,69,72]],'F#o':[[57,60,63,66],[60,63,66,69]],'Gm7':[[58,62,65,69],[53,57,58,62]],'C7':[[58,62,64,69],[52,57,58,62]],'C7b9':[[58,61,64,69],[52,58,61,64]],
        'Am7':[[55,59,60,64],[60,64,67,71]],'Abo':[[56,59,62,65],[59,62,65,68]],'D7':[[54,60,63,69],[54,57,60,63]],'F7':[[57,60,63,67],[51,55,57,62]],'Bb':[[57,60,62,65],[62,65,69,72]],'Eb9':[[55,58,61,65],[61,65,67,72]],
        'Gb7':[[52,56,58,63],[58,61,64,68]]}
A1=['F6','F#o','Gm7','C7','Am7','Abo','Gm7','C7b9']; A2=['F6','F#o','Gm7','C7','Am7','D7',('Gm7','C7'),('F6','F7')]; BR=['Bb','Eb9','Am7','D7','Gm7','Eb9',('Am7','D7'),('Gm7','C7b9')]
A3=['F6','F#o','Gm7','C7','Am7','D7',('Gm7','C7b9'),('F6','C7')]
AKK=A1+A2+BR+A3+A1+A2+BR+A3[:6]+[('Gm7','Gb7'),('F6','C7b9')]; assert len(AKK)==UTEM
AKK=dict(enumerate(AKK)); AKK.update({b:A1[b%8] for b in range(-26,0)}); AKK.update({b:A1[b%4] for b in range(64,72)}); AKK.update({72:'F6',73:'F6'})
def akkord(b,q):
    a=AKK[b]; return a if isinstance(a,str) else a[1 if q>=2 else 0]
SZUNET={7,31,63}                                      # itt megáll a zenekar, és csak az óra ketyeg, a cintányér meg nyílik
LEPCSO=[(-24,'tuba'),(-20,'kfag'),(-16,'bogo'),(-12,'ritmus'),(-8,'szax'),(-4,'trombita')]          # négy ütemenként egy új ember lép be
ERO=lambda b: {-7:.8,-6:.8,-5:.84,-4:.9,-3:.95,-2:1.02,-1:1.1}[int(np.floor(b/4))] if b<0 else {0:.84,1:.92,2:.86,3:1.0,4:.84,5:.8,6:.95,7:1.14,8:.9,9:.8}[int(np.floor(b/8))]

# ---- nagybőgő (igazi, pengetett felvételek)
BASS=[(float(f.split('_')[-2]),be(f)) for f in sorted(glob.glob(M+'bogo_*.flac'))]
_hp=butter(2,[700,3200],'band',fs=SR,output='sos'); _hk=butter(2,[260,2400],'band',fs=SR,output='sos')
def bogo(t,m,d,g=1.0,cs=0.0,tompa=False,vib=0.0):
    """Egy pengetés. cs: ennyi félhanggal lejjebbről csúszik fel. tompa: letompított húr, csak koppan."""
    kozel=sorted(BASS,key=lambda b:abs(b[0]-m))[:2]; alap,x=kozel[int(rng.integers(2))]; L=int((d+.06)*SR); u=np.arange(L)/SR
    h=m-alap-cs*np.exp(-u/.045)+vib*np.clip((u-.22)/.2,0,1)*np.sin(2*np.pi*4.8*u); p=np.cumsum(2**(h/12)); p=p[p<len(x)-2]; y=np.interp(p,np.arange(len(x)),x)
    y=y/np.sqrt((y[:int(.25*SR)]**2).mean()+1e-9)*.12*g; u=u[:len(y)]
    if tompa: y=y*np.exp(-u/.03); y=sosfilt(butter(1,900,fs=SR,output='sos'),y)*1.6
    # Kis hangszórón a mély alaphang eltűnik, ezért a húr felhangjait és a pengetés pattanását kiemeli.
    fel=sosfilt(_hk,np.tanh(y*5)); patt=sosfilt(_hp,y)*(1+5*np.exp(-u/.02))
    y=.9*y+.95*fel*np.exp(-u/.6)+2.0*patt; f=min(len(y),int(.06*SR)); y[-f:]*=np.linspace(1,0,f); put('bogo',y,t+jit(),1.0,0)
KETTO={0:(41,36),1:(42,45),2:(43,38),3:(36,40),4:(45,40),5:(44,41),16:(46,41),17:(39,46),18:(45,40),19:(38,42),20:(43,38),21:(39,43),22:(45,38),23:(43,36)}
NEGY={6:(43,41,40,37),8:(41,43,45,41),9:(42,45,48,44),10:(43,45,46,47),11:(48,46,43,44),12:(45,43,40,39),13:(38,42,45,44),14:(43,46,36,40),15:(41,45,39,45),
      24:(41,48,45,43),25:(42,48,45,44),26:(43,50,46,47),27:(48,46,43,44),28:(45,43,40,37),29:(38,45,42,44),30:(43,38,36,40),
      32:(41,43,45,41),33:(42,45,48,44),34:(43,46,50,49),35:(48,46,43,46),36:(45,40,43,45),37:(44,47,41,42),38:(43,38,41,37),39:(36,40,43,40),
      48:(46,45,43,41),49:(39,43,46,44),50:(45,43,40,39),51:(38,42,45,42),52:(43,46,50,47),53:(46,43,39,46),54:(45,40,38,42),55:(43,38,36,40),
      56:(41,45,48,43),57:(42,45,48,44),58:(43,46,50,49),59:(48,46,43,44),60:(45,43,40,39),61:(38,45,42,44),62:(43,46,42,42),
      -12:(45,48,43,45),-11:(44,41,38,42),-10:(43,45,46,47),-9:(48,46,43,40),-8:(41,43,45,41),-7:(42,45,48,44),-6:(43,46,50,49),-5:(48,46,43,44),-4:(45,48,43,45),-3:(44,47,41,42),-2:(43,38,41,37),
      64:(41,45,48,43),65:(42,45,48,44),66:(43,45,46,47),67:(48,46,43,40),68:(41,43,45,41),69:(42,45,48,44)}
for b,(m1,m2) in KETTO.items():
    e=ERO(b); bogo(T(b,0),m1,Q*1.85,1.05*e,cs=1.0 if b%4==0 else 0); bogo(T(b,2),m2,Q*(1.35 if b%2 else 1.8),.95*e)
    if b%2: bogo(T(b,3.5),m2,Q*.3,.6*e)
    elif b%4==2: bogo(T(b,1.667),m1,.1,.6*e,tompa=True)
for b,ms in NEGY.items():
    e=ERO(b); n=3 if b+1 in SZUNET else 4
    for q in range(n): bogo(T(b,q),ms[q],Q*.97,(1.0,1.04,.96,1.04)[q]*e)
    if n==3: bogo(T(b,3.5),{7:36,31:41,63:36}[b+1],Q*1.1,1.25*e)                                    # együtt csapnak le, aztán csend
    elif b%4==3: bogo(T(b,2.667),ms[2],.09,.7*e,tompa=True); bogo(T(b,3.667),ms[3]+(0 if b%8==3 else 12 if ms[3]<40 else 0),.12,.62*e,tompa=b%8==3)
    elif b%8==5: bogo(T(b,.667),ms[0],.09,.65*e,tompa=True)
bogo(T(-1,0),36,Q*.9,1.1); bogo(T(-1,1),34,Q*.45,1.0); bogo(T(-1,1.5),31,Q*.7,1.25)
# így lép be a lépcsőn: csúszásokkal, énekelve, mielőtt sétálni kezd
FIG=[(-16,0,1.0,41,1.15,.8),(-16,1.5,.5,44,.8,0),(-16,2,.9,45,1.05,1.0),(-16,3,.5,48,1.0,0),(-16,3.5,.5,50,1.05,0),(-15,0,1.3,48,1.0,0),(-15,1.5,.5,45,.85,0),(-15,2,.9,42,1.0,0),(-15,3,.5,45,.9,0),(-15,3.5,.5,42,.9,0),
     (-14,0,1.3,43,1.05,1.0),(-14,1.5,.5,46,.85,0),(-14,2,.9,50,1.05,1.0),(-14,3,.5,46,.9,0),(-14,3.5,.5,43,.9,0),(-13,0,1.4,36,1.1,0),(-13,1.5,.5,46,.9,0),(-13,2,.5,48,.95,0),(-13,2.5,.5,43,.85,0),(-13,3,.9,44,1.0,0)]
# a nagybőgő szólója (40–47. ütem): csúszásokkal, beszédesen, a figurára visszautalva
SZOLO=[(40,0,.95,53,1.0,1.6),(40,1,.5,57,.85,0),(40,1.5,.5,60,.95,0),(40,2,1.3,57,1.0,1.0),(40,3.5,.5,53,.85,0),
       (41,0,.5,54,.95,0),(41,.5,.5,57,.85,0),(41,1,.5,60,.95,0),(41,1.5,1.4,57,1.05,1.0),(41,3.5,.5,55,.85,0),
       (42,0,1.4,58,1.05,1.6),(42,1.5,.5,57,.85,0),(42,2,.5,55,.95,0),(42,2.5,.5,53,.85,0),(42,3,.5,50,.95,0),(42,3.5,.5,53,.85,0),
       (43,0,.95,52,1.0,0),(43,1,.5,55,.85,0),(43,1.5,1.3,58,1.05,1.0),(43,3,.334,60,.9,0),(43,3.334,.333,58,.85,0),(43,3.667,.333,55,.85,0),
       (44,0,1.4,57,1.05,1.6),(44,1.5,.5,60,.9,0),(44,2,.9,64,1.1,1.0),(44,3,.5,60,.9,0),(44,3.5,.5,57,.85,0),
       (45,0,.5,54,1.0,0),(45,.5,.5,57,.85,0),(45,1,.5,60,.95,0),(45,1.5,1.0,63,1.1,1.0),(45,2.5,.5,62,.9,0),(45,3,.5,60,.95,0),(45,3.5,.5,57,.85,0),
       (46,0,.5,58,1.0,0),(46,.5,.5,55,.85,0),(46,1,.5,53,.95,0),(46,1.5,.5,50,.85,0),(46,2,.5,48,1.0,0),(46,2.5,.5,52,.85,0),(46,3,.5,55,.95,0),(46,3.5,1.3,53,1.05,1.0),
       (47,1,.9,41,1.1,.8),(47,2,.5,44,.85,0),(47,2.5,.5,45,.95,.8),(47,3,.5,48,1.0,0),(47,3.5,.45,45,.9,0)]
for b,q,d,m,g,cs in FIG+SZOLO:
    a=Ts(b,q,.5); z=b*4+q+d; v=T(0,z); bogo(a,m,max(.09,v-a-.01),g*(1.2 if b<0 else .84),cs=cs,vib=.22 if d>1.2 and b>=40 else 0)
# ---- zongora: a bal kéz a 2 és a 4 „és”-én szól, a következő akkordot megelőzve (Red Garland)
_z={}
def zmint(k,dy):
    if (k,dy) not in _z: alap=21+4*int(round((k-21)/4)); x=be(f'{M}zongora{dy}_{alap}.flac',True); _z[k,dy]=(alap,x/np.sqrt((x[:int(.6*SR)]**2).mean())*.05)
    return _z[k,dy]
def zong(t,k,d,g=1.0,dy=1,sav='zongora',pan=0.0):
    alap,x=zmint(k,dy); r=2**((k-alap)/12); L=int((d+.25)*SR); p=np.arange(L)*r; p=p[p<len(x)-2]; i=p.astype(int); f=(p-i)[:,None]; y=x[i]*(1-f)+x[i+1]*f
    u=np.arange(len(y))/SR; y=y*np.exp(-np.clip(u-d,0,None)/.05)[:,None]*env(len(y),.001,.03)[:,None]
    if pan: y=y*np.array([1-pan*.35,1+pan*.35])
    put(sav,y*.8,t+jit(.002),g)
_elozo=[[57,60,62,67]]
def akk(t,nev,d,g,dy=1):
    v=min(SZINEK[nev],key=lambda v: abs(np.mean(v)-np.mean(_elozo[0]))+rng.random()*3); _elozo[0]=v
    for k,m in enumerate(v): zong(t+.005*k,m,d,g*(1.15 if k==len(v)-1 else .84),dy)
MINTA={'G':[(1.5,.42),(3.5,.5)],'g':[(1.5,.42),(3.5,1.6)],'R':[(1.5,1.2)],'L':[(3.5,1.7)],'C':[(0,1.35),(1.5,.35)],'c':[(0,1.35),(1.5,.35),(3.5,.4)],'H':[(0,3.4)],'-':[]}
TERV='cGRgGLR-'+'GgRGgGcR'+'HRLCgRGc'+'GgGRgGR-'+'GGgGGgGG'+'LRLR-LRc'+'GgGRGgcG'+'gRgRGgR-'
for b in range(UTEM):
    for q,d in MINTA[TERV[b]]:
        nb,nq=(b+1,0) if q>=3 else (b,2 if q==1.5 else q)
        if nb in SZUNET or nb>=UTEM or (b in SZUNET): continue
        akk(T(b,q),akkord(nb,nq),d*Q,ERO(b)*(.72 if q%1 else .66)*(.8 if 40<=b<48 else 1))
for b in list(range(-12,-1))+list(range(64,70)):                                                     # a lépcsőn: mindig ugyanaz a két ütés
    for q in (1.5,3.5): akk(T(b,q),akkord(b+(q>3),0),.45*Q,.62*ERO(b))
akk(T(-1,1.5),'C7b9',.55*Q,1.0,2)
for b in (6,30,62): akk(T(b,3.5),akkord(b+1,0),.55*Q,1.15,2)                                      # közös lecsapás a csend előtt
KOZJ=[(3,1.5,81,.4,.42),(3,2,82,.8,.45),(5,2.5,83,.4,.5),(5,3,86,.5,.6),(5,3.5,89,1.0,.55),(7,2,84,.2,.5),(7,2.5,81,.35,.45),
      (11,2,86,.3,.42),(11,2.5,84,.5,.4),(15,1.5,81,.4,.42),(15,2,79,.4,.45),(15,2.5,77,.9,.42),(19,3,81,.4,.4),(19,3.5,78,.8,.42),
      (57,2,84,.2,.62),(57,2.5,87,.2,.66),(57,3,84,.35,.6),(59,2,88,.2,.62),(59,2.5,91,.2,.66),(59,3,86,.35,.6),(63,2,84,.2,.5),(63,2.5,81,.35,.45)]
for b,q,m,d,g in KOZJ: zong(Ts(b,q,.4),m,d*Q+.12,g*.9,2,pan=.4)
# zongoraszóló (31. ütem felütésétől a 39.-ig): egyetlen rövid ötletet visz tovább, aztán egyre hosszabb íveket játszik
ZS=[(31,1,72,.5,.62),(31,1.5,76,.5,.7),(31,2,79,.5,.66),(31,2.5,82,.5,.74),(31,3,80,.5,.68),(31,3.5,79,.5,.7),
    (32,0,81,.9,.8),(32,1.5,84,.5,.78),(32,2,81,.5,.68),(32,2.5,77,.5,.7),(32,3,79,.9,.74),
    (33,.5,81,.5,.74),(33,1,84,.5,.72),(33,1.5,81,.5,.74),(33,2,78,.5,.66),(33,2.5,75,1.0,.72),
    (34,.5,74,.5,.7),(34,1,77,.5,.66),(34,1.5,81,.5,.74),(34,2,84,.5,.7),(34,2.5,86,.5,.8),(34,3,82,.5,.68),(34,3.5,79,.5,.7),
    (35,0,80,.334,.72),(35,.334,82,.333,.68),(35,.667,80,.333,.66),(35,1,79,.5,.7),(35,1.5,76,.5,.68),(35,2,73,.5,.66),(35,2.5,76,.5,.7),(35,3,74,.5,.64),(35,3.5,70,.5,.66),
    (36,0,72,.5,.7),(36,.5,76,.5,.74),(36,1,79,.5,.7),(36,1.5,83,1.0,.84),(36,3,81,.5,.68),(36,3.5,79,.5,.7),
    (37,0,80,.5,.74),(37,.5,83,.5,.72),(37,1,86,.334,.78),(37,1.334,83,.333,.7),(37,1.667,80,.333,.68),(37,2,77,.5,.7),(37,2.5,80,.5,.7),(37,3,83,.5,.74),(37,3.5,80,.5,.7),
    (38,0,82,1.3,.86),(38,1.5,81,.5,.72),(38,2,79,.5,.7),(38,2.5,77,.5,.7),(38,3,74,.5,.66),(38,3.5,77,.5,.7),
    (39,0,76,.5,.72),(39,.5,79,.5,.7),(39,1,82,.5,.74),(39,1.5,85,.5,.8),(39,2,84,.5,.72),(39,2.5,81,1.0,.7)]
for b,q,m,d,g in ZS: zong(Ts(b,q),m,d*Q+.03,g*(1.1 if q%1==.5 else 1.0),2,'zszolo',pan=.25)
for b,q,ms in [(32,0,(69,77)),(36,1.5,(71,79)),(38,0,(70,77))]: [zong(Ts(b,q),m,.9*Q,.42,2,'zszolo',pan=.25) for m in ms]
# ---- seprűs dob: a bal kéz söpör, a jobb kopogja a szving ritmusát, a láb 2-re és 4-re zár
stir=[be(f) for f in sorted(glob.glob(M+'simit3_*.flac'))+sorted(glob.glob(M+'simit2_*.flac'))]
def simit(b,q,g):
    L=int(Q*1.22*SR); k=int(b*4+q)%997; s=stir[(k*3)%len(stir)]; a=int(rng.integers(0,len(s)-L)); u=np.linspace(0,1,L)
    put('sepru',s[a:a+L]/np.sqrt((s**2).mean())*.05*np.sin(np.pi*u**.75)**1.4*(1.0 if q%2 else .68),T(b,q)-.09,g,-.12+.24*np.sin(k*1.7))
def pergo(b,q,g,v=8,k=0.0): put('sepru',rr(f'pergo{v}'),T(b,q)+k+jit(),g,-.05)
def ride(b,q,g): put('sepru',rr(f'ride{int(rng.integers(8,11))}'),T(b,q)+jit(),g*2.4,.35)
def dob(b,q,g): put('sepru',rr('labdob'),T(b,q)+jit(),g,0)
for b in range(-16,70):
    if b in SZUNET or b==-1: continue
    s=int(np.floor(b/8)); e=ERO(b); belep=b<-12; alap=s in (0,1,3) or -12<=b<0 or b>=64
    for q in range(4):
        if b+1 in SZUNET and q==3: continue
        simit(b,q,.8 if belep else {-2:1.15,-1:1.25,0:1.5,1:1.4,2:1.5,3:1.3,4:.95,5:1.3,6:1.0,7:1.0,8:1.2}[s])
        if q%2: put('sepru',rr('lab'),T(b,q)-.008+jit(),.42*e,-.3)                                     # a lábcin egy hajszállal előbb jár
        if belep: continue
        if alap: pergo(b,q,(.75,1.25,.7,1.25)[q]*e,8 if q%2==0 else 9)
        if alap and q%2: pergo(b,q+.5,.62*e,8)
        if s in (4,6,7) or -4<=b<0: ride(b,q,(1.0,1.22,.95,1.22)[q]*1.35*e); dob(b,q,.18*e)
        if (s in (4,6,7) or -4<=b<0) and q%2: ride(b,q+.5,.95*e)
        if s==2 and q%2==0: ride(b,q,1.0*e)
        if s==5: ride(b,q,.55) if q%2 else None
for q,g in ((0,.8),(.334,.6),(.667,.7),(1,.9),(1.5,1.5)): pergo(-1,q,g*1.2,9 if q<1 else 10)
dob(-1,1.5,1.2); ride(-1,1.5,1.4)
for b,q,g,v in [(33,3.5,.8,9),(35,1.5,.7,9),(37,2.5,.8,9),(37,3.5,.7,9),(49,3.5,.9,9),(51,1.5,.8,9),(53,2.5,.9,9),(53,3.5,.8,9),(44,3.5,.5,8),(46,1.5,.5,8)]: pergo(b,q,g,v); dob(b,q,.25*g)
for b in (-13,-9,-5,15,23,47): [pergo(b,q,g,v) for q,g,v in ((2.667,.6,8),(3,.9,9),(3.334,.75,8),(3.667,1.0,10))]
for q,g in ((0,.7),(.667,.6),(1,.8),(1.667,.7),(2,.9),(2.334,.8),(2.667,.9),(3,1.1),(3.334,1.0),(3.667,1.3)): pergo(55,q,g*1.15,9 if q<2 else 10)
for b in (57,59): [(pergo(b,q,g*1.2,v),dob(b,q,.5*g)) for q,g,v in ((1,.9,9),(1.334,.8,9),(1.667,.9,9),(2,1.2,10),(3.5,1.2,10))]
for b in (6,30,62): pergo(b,3.5,1.7,10); dob(b,3.5,1.3); ride(b,3.5,1.5)
dob(56,0,1.0); put('sepru',rr('csattan'),T(56,0),.55,.3)
# ---- a bolt faliórája: metronóm helyett. Végig ketyeg, 2-re és 4-re hangosabb, és amikor a zenekar elhallgat, egyedül marad
FA=[be(f) for f in sorted(glob.glob(M+'fa_*.flac'))]; DO=[be(f) for f in sorted(glob.glob(M+'doboz_*.flac'))]
def ora(b,q,g):
    tik=int(q)%2==0; t=T(b,q); r=.86 if tik else .66
    x=FA[int(q)//2%len(FA)]; p=np.arange(int(.12*SR))*r; y=np.interp(p,np.arange(len(x)),x)*np.exp(-np.arange(len(p))/SR/.014)
    d=DO[int(q)//2%len(DO)]; p2=np.arange(int(.16*SR))*(2.6 if tik else 2.1); z=np.interp(p2,np.arange(len(d)),d)*np.exp(-np.arange(len(p2))/SR/.035)
    z[:len(y)]+=y*.55; rug=int(.021*SR); z[rug:rug+len(y)]+=y[:len(z)-rug]*.12; put('ora',z*.5,t,g,.45)
for b in range(-26,74):
    for q in range(4):
        if b==73 and q>0: continue
        egyedul=b in SZUNET or b<-24 or b>=71 or (b==-1 and q>1); ora(b,q,1.0 if egyedul else .72 if b<-16 else .5 if b<-12 else .55 if 40<=b<48 else .34 if q%2 else .2)
def csengo(t,m,g):
    u=np.arange(int(1.8*SR))/SR; f=hz(m); put('ora',sum(a*np.sin(2*np.pi*f*r*u+i)*np.exp(-u*(2.6+1.5*i)) for i,(r,a) in enumerate(((1,1),(2.0,.45),(2.98,.3),(4.15,.18),(5.43,.1))))*env(len(u),.0015,.1)*.16,t,g,-.35)
csengo(T(-26,0)+.05,96,.8); csengo(T(-26,1),93,.7)                                               # az ajtócsengő a dallam első két hangja
# ---- a bolt hangja: megnyújtott, felhullámzó cintányér
CY=be(M+'cintanyer_hullam.flac',True); W=8192; H=W//8; ab=np.hanning(W+1)[:W]
FR=np.stack([np.abs(np.fft.rfft(CY[i:i+W]*ab[:,None],axis=0)) for i in range(0,len(CY)-W,H)]); CSUCS=12.4*SR/H; UTOLSO=FR.shape[0]-2; fq=np.fft.rfftfreq(W,1/SR)
FELSO=[84,84,82,82,84,83,82,82, 84,84,82,82,84,84,82,84, 81,84,84,84,82,85,84,82, 84,84,82,82,84,84,82,81]
ALSO =[81,78,77,76,79,77,77,76, 81,78,77,76,79,78,77,81, 77,79,79,78,77,79,79,77, 81,78,77,76,79,78,77,77]
def vonal(l,t):
    x=np.interp(t,IDO,_neg)/4-ELO; k=int(np.floor(x)); s=np.clip((x-k)/.28,0,1); s=s*s*(3-2*s); a,b=l[(k-1)%32],l[k%32]; return a+(b-a)*s
def cintanyer(csucs,fel,tart,le,g,enek=1.0,csusz=2.2,r=None):
    """Felhullámzás `fel` mp alatt, `tart` mp-ig lebeg, `le` mp alatt elhal. A felvétel színképét járja végig lassan, közben a magassága is kúszik."""
    t0=T(csucs,0)-fel; n=int((fel+tart+le)*SR/H)+8; ki=np.zeros((n*H+W,2)); en=np.zeros((n*H+W,2)); kez=2.2*SR/H
    for k in range(n):
        u=k*H/SR; ph=rng.uniform(0,2*np.pi,len(fq)); ph2=ph+rng.uniform(-1.1,1.1,len(fq))
        if u<fel: v=u/fel; pos=kez+(CSUCS-kez)*v; am=np.sin(np.pi/2*v)**1.7; sh=-csusz*(1-v)**1.3
        elif u<fel+tart: v=(u-fel)/max(tart,.01); pos=CSUCS+.9*SR/H*v; am=1-.22*v; sh=0
        else: v=min(1,(u-fel-tart)/le); pos=CSUCS+.9*SR/H+3.0*SR/H*v; am=.78*(1-v)**1.7; sh=-csusz*.35*v**1.5
        pos=min(pos+rng.uniform(-3,3),UTOLSO); i=int(pos); m=FR[i]*(1-(pos-i))+FR[i+1]*(pos-i); m=m/np.sqrt((m**2).sum()+1e-9)*W**.5
        q=2**(sh/12); m=np.stack([np.interp(fq/q,fq,m[:,c]) for c in (0,1)],1); ny=3800+8500*am
        m=m*(1/np.sqrt(1+(fq/ny)**4)/np.sqrt(1+(480/np.maximum(fq,1))**4))[:,None]
        ki[k*H:k*H+W]+=np.stack([np.fft.irfft(m[:,0]*np.exp(1j*ph)),np.fft.irfft(m[:,1]*np.exp(1j*ph2))],1)*ab[:,None]*am
        s=np.zeros(len(fq))
        for l,ero in ((FELSO,1.0),(ALSO,.62)):
            f0=hz(vonal(l,t0+u))
            for h,e in ((1,1.0),(2,.42),(3,.16)): s+=ero*e*np.exp(-.5*((fq-f0*h)/(3.2+1.6*h))**2)
        en[k*H:k*H+W]+=np.stack([np.fft.irfft(s*np.exp(1j*ph)),np.fft.irfft(s*np.exp(1j*ph2))],1)*ab[:,None]*am**1.2*W**.5
    r=r or resz(t0+.6*fel); put('cint',ki[W//2:],t0,g,0,r); put('enek',en[W//2:],t0,g*enek*.9,0,r)
for c,fel,tart,le,g,e in [(-16,4.0,.6,4.2,.45,1.0),(-8,4.0,.6,4.2,.6,1.0),(0,4.8,.5,4.6,1.05,1.0),(4,3.0,.8,4.2,.5,1.0),(8,2.6,.6,4.6,1.0,1.0),(12,3.2,.6,4.2,.5,1.0),(16,4.8,1.6,6.0,1.05,1.2),(20,4.2,1.2,5.0,.8,1.3),(24,4.8,.5,5.0,1.0,1.1),(32,2.8,.5,4.4,.95,1.0),
                          (40,4.2,1.6,5.4,.9,1.1),(44,3.8,1.2,5.0,.75,1.2),(48,4.4,.5,4.6,1.0,1.0),(52,3.4,.6,4.0,.5,1.0),(56,4.6,.7,5.0,1.15,1.0),(64,2.8,.5,4.6,1.0,1.0),(72,4.0,1.6,5.6,.9,1.3)]: cintanyer(c,fel,tart,le,g,e)
# ---- fúvósok
TRH,TRV=bank('tr_h'),bank('tr_v'); TEN_F,TEN_P=bank('ten_f'),bank('ten_p')
def dallam(k,kotta,lagy,eros,g,pan,lazan=1.0,**kw):
    """Egy szólam: a közeli hangokat egy lélegzetre fújja, a leütéseket hátrahúzza, a szvingelt nyolcadokat hangsúlyozza."""
    csop=[]; ossz=[]
    for b,q,d,m,v,fx,gl in kotta:
        z=b*4+q+d; e=[Ts(b,q,lazan),0,m,v*(1.08 if abs(q%1-.5)<1e-6 else 1.0),fx,gl]; e[1]=T(0,z)-e[0]+(KESES*lazan if z%1<1e-6 else 0); ossz.append(e)
        if csop and e[0]-(csop[-1][-1][0]+csop[-1][-1][1])<.16: csop[-1].append(e)
        else: csop.append([e])
    for c in csop:
        a0=c[0][0]; ev=[]
        for i,(a,d,m,v,fx,gl) in enumerate(c):
            kov=c[i+1][0]-a if i+1<len(c) else None
            if kov and kov-d<.075: d=kov
            ev.append((a-a0,d,m,v,fx,gl))
        y,elo=fujas(ev,lagy,eros,**kw); put(k,y,a0-elo,g,pan,resz(a0))
    return ossz
def el(l,b,v=1.0): return [(x[0]+b,)+x[1:4]+(x[4]*v,)+x[5:] for x in l]                             # ugyanaz máshová tolva
FELUT=[(-1,3,.5,67,.6,'',0),(-1,3.5,.5,70,.68,'',0)]
TEMA=[(0,0,1.5,72,.8,'bend',0),(0,1.5,.5,69,.62,'',0),(0,2,.95,74,.82,'',.06),(0,3,.5,72,.66,'',0),(0,3.5,2.3,69,.74,'ki',.08),
      (2,0,1.5,70,.76,'bend',0),(2,1.5,.5,67,.6,'',0),(2,2,.95,72,.78,'',.06),(2,3,.5,70,.64,'',0),(2,3.5,1.9,67,.7,'ki',.08),
      (3,2.5,.5,64,.6,'',0),(3,3,.5,67,.64,'',0),(3,3.5,2.0,76,.86,'',.05),(4,1.5,.5,72,.66,'',0),(4,2,.95,77,.86,'',.06),(4,3,.5,76,.7,'',0),(4,3.5,2.4,74,.78,'ki',.09)]
SOR=[(6,.5,.5,72,.72,'',0),(6,1,.5,74,.68,'',0),(6,1.5,.5,70,.72,'',0),(6,2,.5,72,.66,'',0),(6,2.5,.5,69,.7,'',0),(6,3,.5,70,.66,'',0)]
ZAR1=SOR+[(6,3.5,.8,67,.84,'',0)]
ZAR2=[(5,3.5,.5,75,.7,'',0),(6,0,.5,74,.76,'',0),(6,.5,.5,70,.68,'',0),(6,1,.5,72,.7,'',0),(6,1.5,.5,69,.7,'',0),(6,2,.5,70,.68,'',0),(6,2.5,.5,67,.68,'',0),(6,3,.5,64,.62,'',0),(6,3.5,2.6,65,.76,'ki',.06)]
TROMB=FELUT+TEMA+ZAR1 + el(FELUT,8)+el(TEMA[:-1],8,1.03)+[(12,3.5,1.6,75,.82,'',.08)]+el(ZAR2,8)
SZEXT=lambda l,p: [x[:3]+(p,)+(x[4]*.9,)+x[5:] for x,p in zip(l,p,strict=True)]
A3K=el(FELUT,24)+el(TEMA[:-1],24,1.06)+[(28,3.5,1.6,75,.86,'',.08),(29,1.5,.5,74,.72,'',0),(29,2,.5,72,.74,'',0),(29,2.5,.5,69,.7,'',0),(29,3,.5,66,.66,'',0),(29,3.5,.5,69,.72,'',0)]+el(SOR,24,1.05)+[(30,3.5,.8,65,.88,'',0)]
A3S=SZEXT(A3K,[58,62, 65,60,65,64,60, 62,58,64,62,58, 55,58,67,64,69,67, 66,66,63,60,57,60, 64,65,62,64,60,62, 57])
# a kis lépcső (48–55): ugyanaz a felfelé lépő ötlet száll tubáról fagottra, szaxofonra, trombitára, és aki belépett, bent is marad
KIS_TU=[(48,0,.5,34,.8,'',0),(48,.5,.5,38,.72,'',0),(48,1,.5,41,.78,'',0),(48,1.5,2.3,45,.9,'bend',.04),(49,0,.5,43,.78,'',0),(49,.5,.5,41,.72,'',0),(49,1,2.6,39,.8,'ki',.05),
        (50,0,3.4,33,.55,'ki',0),(51,0,3.4,38,.55,'ki',0),(52,0,3.4,31,.6,'ki',0),(53,0,3.4,34,.62,'ki',0),(54,0,1.8,33,.72,'',0),(54,2,1.7,38,.76,'',0),(55,0,.9,43,.84,'',0),(55,1,.9,41,.84,'',0),(55,2,.9,40,.88,'',0),(55,3,.8,36,.92,'',0)]
KIS_KF=[(50,0,.5,33,.8,'',0),(50,.5,.5,36,.72,'',0),(50,1,.5,40,.78,'',0),(50,1.5,2.3,43,.9,'bend',.04),(51,0,.5,42,.78,'',0),(51,.5,.5,39,.72,'',0),(51,1,2.6,36,.8,'ki',.05),
        (52,0,3.4,34,.55,'ki',0),(53,0,3.4,37,.58,'ki',0),(54,0,1.8,36,.7,'',0),(54,2,1.7,30,.74,'',0),(55,0,.9,31,.82,'',0),(55,1,.9,29,.82,'',0),(55,2,.9,28,.86,'',0),(55,3,.8,24,.9,'',0)]
KIS_S=[(52,0,.5,58,.76,'',0),(52,.5,.5,62,.7,'',0),(52,1,.5,65,.78,'',0),(52,1.5,2.3,69,.92,'bend',.04),(53,0,.5,67,.78,'',0),(53,.5,.5,65,.74,'',0),(53,1,2.6,61,.8,'ki',.05)]
FUT_T=[(54,0,.5,72,.8,'',0),(54,.5,.5,76,.76,'',0),(54,1,.5,79,.84,'',0),(54,1.5,1.4,81,.96,'bend',.04),(54,3,.5,78,.82,'',0),(54,3.5,.5,75,.8,'',0),(55,0,.5,74,.82,'',0),(55,.5,.5,70,.76,'',0),(55,1,.5,72,.8,'',0),(55,1.5,.5,74,.82,'',0),(55,2,.5,73,.82,'',0),(55,2.5,.5,76,.86,'',0),(55,3,.5,79,.9,'',0),(55,3.5,.4,76,.86,'',0)]
FUT_S=SZEXT(FUT_T,[64,67,72,72,69,66, 65,62,64,65,64,67,70,67])
# a csúcs: rövid, tapsolható riff két fúvóval, a dob és a zongora felel rá
RIFF_T=[(56,0,.4,77,.86,'',0),(56,.5,1.5,81,.98,'bend',0),(56,2.5,.5,79,.84,'',0),(56,3,.5,77,.82,'',0),(56,3.5,.45,74,.92,'',0),(58,0,.4,74,.86,'',0),(58,.5,1.5,79,.96,'bend',0),(58,2.5,.5,77,.84,'',0),(58,3,.5,74,.82,'',0),(58,3.5,.45,70,.92,'',0),
        (60,0,.4,76,.88,'',0),(60,.5,1.4,79,.94,'bend',0),(60,2,.5,81,.96,'',0),(60,2.5,.5,79,.86,'',0),(60,3,.5,76,.84,'',0),(60,3.5,.5,72,.84,'',0),(61,0,1.5,78,.96,'',.05),(61,1.5,.5,75,.82,'',0),(61,2,.5,72,.8,'',0),(61,2.5,.5,69,.8,'',0),(61,3,.5,66,.76,'',0),(61,3.5,.5,69,.78,'',0)]+el(SOR,56,1.15)+[(62,3.5,.7,67,.96,'',0)]
RIFF_S=SZEXT(RIFF_T,[69,72,70,69,65, 65,70,69,65,62, 67,72,72,72,67,64, 69,66,63,60,57,60, 64,65,62,64,60,62, 58])
# ---- a két mély fúvós
TUBA=[(float(f[:-5].split('_')[-1]),sf.read(f)[0]) for f in sorted(glob.glob(M+'tuba_*.flac'))]; KFAG=[(float(f[:-5].split('_')[-1]),sf.read(f)[0]) for f in sorted(glob.glob(M+'kfagott_*.flac'))]
ALAPT={'F6':(29,36,41),'F#o':(30,36,42),'Gm7':(31,38,43),'C7':(36,34,31),'Am7':(33,40,45),'Abo':(32,38,44),'C7b9':(36,34,31)}            # a tuba lépked: ez a lépcső legalsó foka
ALAPK={'F6':(36,33,38,36),'F#o':(36,33,39,36),'Gm7':(34,31,36,34),'C7':(34,31,28,31),'Am7':(36,33,40,36),'Abo':(35,32,38,35),'C7b9':(34,31,37,36)}   # a kontrafagott a tuba szüneteibe felel
FELL={-24:(36,30),-23:(39,36),-22:(41,38),-21:(31,32)}
def tubariff(b,v): c=ALAPT[akkord(b,0)]; return [(b,0,.85,c[0],.86*v,'',0),(b,1.5,.42,c[1],.7*v,'ny',0),(b,2,.8,c[2],.82*v,'ny',0)]+[(b,q,.42,m,.66*v,'ny',0) for q,m in zip((3,3.5),FELL.get(b,()))]
def kfagriff(b,v): c=ALAPK[akkord(b,0)]; return [(b,.5,.42,c[0],.8*v,'',0),(b,1,.42,c[1],.72*v,'ny',0),(b,3,.42,c[2],.84*v,'',0),(b,3.5,.45,c[3],.74*v,'ny',0)]
SR_={'F6':(60,62),'F#o':(60,63),'Gm7':(62,65),'C7':(64,67),'Am7':(64,67),'Abo':(65,68),'C7b9':(67,70)}
def szaxriff(b,v): c=SR_[akkord(b,0)]; return [(b,1,.5,c[0],.72*v,'',0),(b,1.5,1.25,c[1],.86*v,'bend',0)]
TU=sum((tubariff(b,1.0 if b<-20 else .84) for b in range(-24,-1)),[])+[(-1,0,.85,36,.9,'',0),(-1,1,.4,34,.8,'',0),(-1,1.5,.6,31,1.0,'ny',0)]
KF=sum((kfagriff(b,1.2 if b<-16 else .86) for b in range(-20,-1)),[])+[(-1,.5,.4,34,.8,'',0),(-1,1,.4,31,.8,'',0),(-1,1.5,.6,28,1.0,'ny',0)]
SZR=sum((szaxriff(b,1.08 if b<-4 else .92) for b in range(-8,-1)),[])+[(-1,0,.5,64,.84,'',0),(-1,.5,.5,67,.8,'',0),(-1,1,.5,70,.86,'',0),(-1,1.5,.6,73,1.0,'',0)]
TRR=[(-4,3,.45,72,.8,'',0),(-4,3.5,1.3,76,.92,'bend',0),(-3,3,.45,74,.82,'',0),(-3,3.5,1.3,77,.94,'bend',0),(-2,3,.45,76,.84,'',0),(-2,3.5,.5,79,.96,'',0),(-1,0,.5,77,.84,'',0),(-1,.5,.5,79,.86,'',0),(-1,1,.5,81,.9,'',0),(-1,1.5,.6,82,1.0,'',0)]
# később: a kontrafagott morgós válasza a trombitának, a tuba lassú ellenszólama, a csendekben mély búgás, a csúcson pedig ők ketten felelnek a riffre
VAL=[(1,2,.45,33,.8,'',0),(1,2.5,.45,36,.76,'',0),(1,3,.45,33,.76,'',0),(1,3.5,.9,30,.86,'ki',0)]
ELLEN=[(8,1,2.4,45,.6,'',.1),(9,0,3.3,48,.64,'ki',.1),(10,1,2.4,46,.6,'',.1),(11,0,2.2,40,.62,'ki',.1),(12,.5,2.9,43,.64,'',.1),(13,0,3.2,42,.64,'',.08),(14,0,2,41,.62,'',.08),(14,2,1.9,40,.62,'',.06),(15,0,2.4,41,.6,'ki',.06)]
BUG_T=[(b,0,3.7,36,.7,'ki',0) for b in (7,63)]; BUG_K=[(b,0,3.7,24,.62,'ki',0) for b in (7,63)]
CS_T=[(56,0,.45,41,.86,'',0),(56,.5,1.7,41,.95,'ny',0),(56,3.5,.45,38,.9,'',0),(57,1,.334,42,.9,'',0),(57,1.334,.333,45,.88,'',0),(57,1.667,.333,48,.94,'',0),(57,2,.9,51,1.0,'bend',0),(57,3.5,.42,42,.94,'',0),
      (58,0,.45,43,.88,'',0),(58,.5,1.7,43,.95,'ny',0),(58,3.5,.45,38,.92,'',0),(59,1,.334,48,.94,'',0),(59,1.334,.333,46,.9,'',0),(59,1.667,.333,43,.9,'',0),(59,2,.9,40,1.0,'',0),(59,3.5,.42,44,.94,'',0),
      (60,0,.45,45,.9,'',0),(60,.5,3.0,45,.92,'ki',0),(61,0,1.6,38,.94,'',0),(61,2,1.7,42,.92,'ki',0),(62,0,1.8,43,.88,'',0),(62,2,.9,36,.9,'',0),(62,3.5,.7,36,1.05,'',0)]
CS_K=[x[:3]+(x[3]-12,)+x[4:] for x in CS_T]
KOZEP=[(15,2.5,.5,57,.6,'',0),(15,3,.5,60,.62,'',0),(15,3.5,.5,58,.62,'',0),(16,0,1.5,62,.78,'bend',.05),(16,1.5,.5,65,.68,'',0),(16,2,.5,69,.76,'',0),(16,2.5,2.4,72,.86,'',.05),
       (17,1,.5,73,.74,'ny',0),(17,1.5,.5,72,.7,'',0),(17,2,.5,70,.7,'',0),(17,2.5,.5,67,.68,'',0),(17,3,.5,65,.66,'',0),(17,3.5,1.9,64,.76,'',.06),
       (18,1.5,.5,60,.62,'',0),(18,2,.5,64,.68,'',0),(18,2.5,.5,67,.72,'',0),(18,3,.95,71,.82,'',.05),(19,0,1.5,69,.76,'',.05),(19,1.5,.5,66,.66,'',0),(19,2,.5,63,.66,'',0),(19,2.5,.8,60,.66,'ki',0),
       (20,0,.5,58,.66,'',0),(20,.5,.5,62,.68,'',0),(20,1,.5,65,.7,'',0),(20,1.5,.5,69,.74,'',0),(20,2,2.2,74,.92,'bend',.05),
       (21,.5,.5,73,.76,'',0),(21,1,.5,70,.72,'',0),(21,1.5,.5,67,.7,'',0),(21,2,1.4,65,.74,'ki',.05),(21,3.5,.5,67,.7,'',0),
       (22,0,1.5,69,.78,'bend',0),(22,1.5,.5,72,.74,'',0),(22,2,1,66,.76,'',.05),(22,3,.5,69,.7,'',0),(22,3.5,.5,63,.66,'',0),(23,0,1.9,62,.72,'',.06),(23,2,.8,64,.62,'ki',.05)]
tr=lambda l,bk,g,lz=1.0,**kw: dallam('trombita',l,bk,bk,g,-.12,lz,**kw)
trv=tr(TRR,TRH,1.0,.6,vibmely=.14,vibseb=4.9)+tr(sorted(TROMB+A3K),TRH,1.0,vibmely=.18,vibseb=4.7)+tr(FUT_T,TRV,1.15,.8,vibmely=.12,vibseb=5.0)+tr(RIFF_T,TRV,1.45,.8,vibmely=.12,vibseb=5.0)
sx=lambda l,er,g,lz=1.0,**kw: dallam('szax',l,TEN_P,er,g,.2,lz,**kw)
szv=sx(SZR,TEN_P,.85,.6,vibmely=.16,vibseb=4.7,levego=.06)+sx(KOZEP,TEN_F,1.0,vibmely=.26,vibseb=4.8,levego=.07)+sx(sorted(A3S),TEN_P,.8,vibmely=.16)+sx(KIS_S,TEN_F,1.0,vibmely=.2,levego=.07)+sx(FUT_S,TEN_F,.9,.8,vibmely=.16,vibseb=5.0)+sx(RIFF_S,TEN_F,1.2,.8,vibmely=.16,vibseb=5.0)
mely=dict(vibmely=.1,vibseb=4.4,csusz=.04)
tuv=dallam('tuba',TU,TUBA,TUBA,1.0,-.24,.25,levego=.10,**mely)+dallam('tuba',sorted(ELLEN+BUG_T+KIS_TU),TUBA,TUBA,1.0,-.24,.6,levego=.08,**mely)+dallam('tuba',CS_T,TUBA,TUBA,1.05,-.24,.4,**mely)
kfv=dallam('kfag',KF,KFAG,KFAG,1.0,.32,.25,levego=.08,**mely)+dallam('kfag',sorted(VAL+BUG_K+el(VAL,24)+KIS_KF),KFAG,KFAG,1.0,.32,.6,levego=.06,**mely)+dallam('kfag',CS_K,KFAG,KFAG,1.0,.32,.4,**mely)
# ---- a koncert vége (a hurokban nincs benne): a téma még egyszer a teljes lépcső fölött, aztán fentről lefelé mindenki leszáll, legvégül a tuba
trv+=tr(el(FELUT,64)+el(TEMA[:10],64),TRH,1.0,vibmely=.2)
szv+=sx(sum((szaxriff(b,.85) for b in range(64,70)),[]),TEN_P,.85,.6,vibmely=.16,levego=.06)
kfv+=dallam('kfag',sum((kfagriff(b,.85) for b in range(64,71)),[]),KFAG,KFAG,1.0,.32,.25,levego=.08,**mely)
tuv+=dallam('tuba',sum((tubariff(b,.85) for b in range(64,72)),[]),TUBA,TUBA,1.0,-.24,.25,levego=.1,**mely)
bogo(T(72,0),41,3.4,1.0,cs=.8); akk(T(72,0)+.02,'F6',3.4,.62); [zong(T(72,1)+.15*k,m,2.8,.42,2,pan=.4) for k,m in enumerate([81,84,86,91])]; ride(72,0,1.2)
tuv+=dallam('tuba',[(72,0,3.4,29,.74,'ki',0)],TUBA,TUBA,1.0,-.24,.3,levego=.1,**mely); trv+=tr([(72,0,3.2,72,.55,'ki',0)],TRH,.8,vibmely=.2); szv+=sx([(72,0,3.3,69,.5,'ki',0)],TEN_P,.8,vibmely=.2)
kfv+=dallam('kfag',[(73,0,.4,29,.95,'',0)],KFAG,KFAG,1.0,.32,.2,**mely)                               # a legutolsó szó a fagotté
# ---- közönség: igazi tapsokból rakott taps, mindenki a saját tempójában csapkod
TAPS=[be(f) for f in sorted(glob.glob(M+'taps_*.flac'))]
def taps(t0,hossz,ember,g,fel=.5):
    for k in range(ember):
        x=TAPS[int(rng.integers(len(TAPS)))]; r=rng.uniform(.82,1.2); p=np.arange(0,len(x)-2,r); x=np.interp(p,np.arange(len(x)),x); tav=rng.uniform(.25,1); x=sosfilt(butter(1,2200+6000*tav,fs=SR,output='sos'),x)
        t=t0+rng.exponential(fel); vegt=t0+hossz*rng.uniform(.55,1.0); per=1/rng.uniform(3.2,5.0); ero=rng.uniform(.4,1)*tav; pan=rng.uniform(-.95,.95)
        while t<vegt: h=np.clip((vegt-t)/1.5,.25,1); put('taps',x*rng.uniform(.75,1.1)*h,t,g*ero,pan,'K'); t+=per*(1+rng.normal(0,.06))
taps(T(40,0)-.2,3.4,12,.075,.35); taps(T(48,0)-.3,3.8,18,.09,.35); taps(T(73,1),8.4,64,.12,.45)
csucs={}
def ment(r,k,v):                                                      # csak azt a részt menti, ahol szól valami
    h=np.where(np.abs(v[::441]).max(1)>0)[0]
    if len(h): i=max(0,(h[0]-1)*441); j=min(len(v),(h[-1]+2)*441); np.save(f'{KI}/sav_{r}_{k}.npy',v[i:j]); csucs[r,k]=[int(i),round(float(np.abs(v).max()),3)]
for f in glob.glob(KI+'/sav_*.npy'): os.remove(f)
for (r,k),v in bus.items(): ment(r,k,v)
json.dump({'N':N,'savok':{r+'_'+k:v for (r,k),v in csucs.items()},'tr':trv,'sz':szv,'zs':[(Ts(b,q),d*Q,m,g) for b,q,m,d,g in ZS],'bo':[(Ts(b,q,.5),d*Q,m) for b,q,d,m,g,cs in FIG+SZOLO],'tu':tuv,'kf':kfv,'ELO':ELO,'UTEM':UTEM,'utem':[T(b,0) for b in range(-ELO,UTEM+VEGE)]},open(KI+'/kotta.json','w'))
print(csucs)
