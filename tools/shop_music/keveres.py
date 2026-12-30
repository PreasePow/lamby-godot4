# Keverés: egy elképzelt kis koncertterem, ahol mindenkinek helye van a színpadon. A make_bolt.py kimeneti mappájában kell futtatni.
import numpy as np,soundfile as sf,json
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100; K=json.load(open('kotta.json')); UT=K['utem']; EL=K['ELO']; UTEM=K['UTEM']; t_=lambda b: float(np.interp(b,np.arange(len(UT))-EL,UT))
SZ=['bogo','tuba','kfag','harsona','marimba','utos','zongora','sepru','ora','cint','enek','hegedu','klarinet','trombita','szax','taps']; RESZ='EHVK'; N=K['N']
f=lambda n,hz,t: butter(n,hz,t,fs=SR,output='sos')
def nyers(r,k):
    x=np.zeros((N,2),'f4')
    if f'{r}_{k}' in K['savok']: i=K['savok'][f'{r}_{k}'][0]; y=np.load(f'sav_{r}_{k}.npy'); x[i:i+len(y)]=y
    return x
def sav(r,k):
    """Egy sáv a saját hangszínével."""
    x=nyers(r,k)
    if k=='trombita': x=.5*x+.5*sosfilt(f(1,2600,'low'),x,axis=0)
    elif k in ('hegedu','klarinet'): x=sosfilt(f(1,180,'high'),x,axis=0)
    elif k=='utos': x=sosfilt(f(2,38,'high'),x,axis=0)
    elif k=='bogo': x=sosfilt(f(2,34,'high'),x,axis=0)
    elif k in ('tuba','kfag'):                                        # a mély fúvósok felhangjait kis hangszórón is hallani; a tuba enged, amikor a nagybőgő penget
        x=sosfilt(f(2,30,'high'),x,axis=0)+(.55 if k=='tuba' else .4)*sosfilt(f(1,[320,2600],'band'),np.tanh(x*1.2),axis=0)
        if k=='tuba':
            e=np.sqrt(np.maximum(sosfilt(f(1,7,'low'),(nyers(r,'bogo')**2).mean(1)),0))
            if (e>1e-4).any(): x=x*(1-.32*np.clip(e/np.percentile(e[e>1e-4],90),0,1))[:,None]
    return x.astype('f4')
rms=lambda x: float(20*np.log10(np.sqrt((x**2).mean())+1e-9))
def akt(x):                                                           # a sáv szintje ott, ahol tényleg szól
    e=np.sqrt(np.convolve((x**2).mean(1),np.ones(8820)/8820,'same')[::882])
    if 'szolo' in K: a,b=(int(t_(q)*SR/882) for q in K['szolo']); e=np.concatenate([e[:a],e[b:]])     # a szóló nélkül mér, hogy a többi rész aránya ne változzon
    e=e[e>e.max()*.03]; return float(20*np.log10(np.percentile(e,75)+1e-9))
CEL=dict(bogo=-19.5,tuba=-18.5,kfag=-18.5,harsona=-20.5,marimba=-23.5,utos=-19.5,zongora=-25.5,sepru=-24.5,ora=-32,cint=-24,enek=-28.5,hegedu=-21,klarinet=-19.5,trombita=-18,szax=-18.5,taps=-20)
# ---- a terem: 13 x 9 x 4,5 méter, két mikrofon középen elöl, mindenki a maga helyéről szól
TER=np.array([13.,9.,4.5]); MIK=np.array([[6.3,2.6,1.9],[6.7,2.6,1.9]])
HELY=dict(tuba=(4.0,7.6,1.4),kfag=(9.2,7.4,1.2),bogo=(7.0,7.9,1.0),zongora=(2.9,6.2,1.1),harsona=(6.3,7.2,1.5),marimba=(10.4,6.6,1.0),utos=(9.6,8.3,1.0),hegedu=(4.6,5.7,1.4),klarinet=(8.4,5.7,1.4),sepru=(8.2,8.2,.9),ora=(1.0,8.6,2.8),cint=(8.4,8.3,1.3),enek=(8.0,8.4,1.6),trombita=(5.6,5.6,1.6),szax=(7.4,5.5,1.4),taps=(6.5,1.0,1.3))
def terem(k,rend=3,elnyel=.36):
    """Korai visszaverődések a falakról (tükörforrások): ettől hallani, hogy egy szobában ülnek."""
    p=np.array(HELY[k]); h=np.zeros((int(.11*SR),2)); d0=np.linalg.norm(p-MIK.mean(0))
    for nx in range(-rend,rend+1):
        for ny in range(-rend,rend+1):
            for nz in range(-1,2):
                o=abs(nx)+abs(ny)+abs(nz)
                if o>rend: continue
                q=np.array([n*L+(p[i] if n%2==0 else L-p[i]) for i,(n,L) in enumerate(zip((nx,ny,nz),TER))])
                for c in (0,1):
                    v=q-MIK[c]; d=np.linalg.norm(v); irany=.62+.38*(v[0]*(1 if c else -1)*.75+v[1]*.66)/d; i=(d-d0)/343*SR+20
                    if i<len(h)-60: w=max(1,int(1+3*o)); g=max(irany,.1)*(1-elnyel)**o*d0/d; j=int(i); h[j:j+w,c]+=g/w
    return h/np.sqrt((h**2).sum()/2)
rng=np.random.default_rng(5); n=int(1.7*SR); u=np.arange(n)/SR; ir=np.stack([sosfilt(f(1,[180,900],'band'),rng.standard_normal(n))*np.exp(-u*4.6)+.8*sosfilt(f(1,[900,5200],'band'),rng.standard_normal(n))*np.exp(-u*6.2) for _ in (0,1)],1); ir/=np.sqrt((ir**2).sum(0)); ir=np.concatenate([np.zeros((int(.024*SR),2)),ir])
KOZEL=dict(taps=.35,ora=.7,sepru=.85,cint=.8,enek=.7); FIR={k:terem(k) for k in SZ}
KIM={n:[np.zeros((N,2),'f4'),np.zeros((N,2),'f4')] for n in ('EHVK','H')}; G={}; SZINT={}; VISSZ=lambda w: np.stack([fftconvolve(w[:,c],ir[:,c].astype('f4'))[:N] for c in (0,1)],1)
BE=[-2]+list(range(0,UTEM,2))
for k in SZ:                                                          # sávonként halad, hogy elférjen a memóriában
    x={r:sav(r,k) for r in RESZ if f'{r}_{k}' in K['savok']}; G[k]=10**((CEL[k]-akt(sum(x.values())))/20)
    for r in x: x[r]*=G[k]
    y=sum(x.values()); SZINT[k]=[rms(y[int(t_(b)*SR):int(t_(b+2)*SR)]) for b in BE]
    for r in x:
        m=x[r].mean(1); szoba=np.stack([fftconvolve(m,FIR[k][:,c].astype('f4'))[:N] for c in (0,1)],1)
        for n in KIM:
            if r in n: KIM[n][0]+=KOZEL.get(k,.8)*x[r]+.55*szoba; KIM[n][1]+=(.22 if k!='bogo' else .1)*szoba
def kever(n): d,w=KIM[n]; return d+VISSZ(w)
def ragaszt(x,k=.3):                                                  # enyhe busz-kompresszor: összefogja a zenekart
    e=np.sqrt(np.maximum(sosfilt(f(1,5,'low'),(x**2).mean(1)),1e-9)); th=np.percentile(e,78); return x*((np.maximum(e,th)/th)**-k)[:,None]
mester=lambda x,g: (lambda y: np.where(np.abs(y)<.72,y,np.sign(y)*(.72+.24*np.tanh((np.abs(y)-.72)/.24))))(x*g)
def csend(n): z=np.random.default_rng(9).standard_normal((n,2)); return sosfilt(f(1,[60,900],'band'),z,axis=0)*.0016      # a terem halk alapzaja
demo=ragaszt(kever('EHVK')); g=.9/np.percentile(np.abs(demo).max(1),99.97); demo=mester(demo+csend(len(demo))/g*1.0,g); v=int((t_(UTEM+.5)+5.9)*SR); demo=demo[:v]; a=int(.8*SR); demo[:a]*=np.linspace(0,1,a)[:,None]; q=int(1.8*SR); demo[-q:]*=np.linspace(1,0,q)[:,None]**1.4
E,L=int(t_(0)*SR),int((t_(UTEM)-t_(0))*SR); h=kever('H'); hur=h[E:E+L].copy(); m=min(len(h)-E-L,L); hur[:m]+=h[E+L:E+L+m]; k=min(E,L); hur[-k:]+=h[E-k:E]; hur=mester(ragaszt(hur),g)
for nev,x in (('demo',demo),('hurok',hur)): sf.write(nev+'.wav',x,SR)
if __name__=='__main__':
    print('csúcs',round(float(np.abs(demo).max()),3),'rms',round(rms(demo),1),'hossz',round(len(demo)/SR,1),'hurok',round(len(hur)/SR,2),'varrat',round(float(np.abs(hur[0]-hur[-1]).max()),4))
    for n,b in enumerate(BE):
        i,j=int(t_(b)*SR),int(t_(b+2)*SR); t=i/SR; print(f'{b:4d} {int(t//60)}:{t%60:04.1f} össz',round(rms(demo[i:j]),1),{k:round(SZINT[k][n]) for k in SZ if SZINT[k][n]>-60})
