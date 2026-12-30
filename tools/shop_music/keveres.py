# Keverés: sávszintek, szoba-visszhang, hurok és próbahallgatás. A make_bolt.py kimeneti mappájában kell futtatni.
import numpy as np,soundfile as sf,json
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100; K=json.load(open('kotta.json')); BAR=K['BAR']; E=int(K['ELO']*BAR*SR); L=int(K['UTEM']*BAR*SR); Z=dict(np.load('bus.npz')); SZ=['bogo','zongora','zszolo','sepru','ora','cint','enek','trombita','szax']
f=lambda n,hz,t: butter(n,hz,t,fs=SR,output='sos')
for r in 'EHV':                                                       # hangszínek
    x=Z[r+'trombita']; Z[r+'trombita']=.5*x+.5*sosfilt(f(1,2600,'low'),x,axis=0)
    Z[r+'zszolo']=sosfilt(f(1,140,'high'),Z[r+'zszolo'],axis=0); Z[r+'bogo']=sosfilt(f(2,34,'high'),Z[r+'bogo'],axis=0)
rms=lambda x: float(20*np.log10(np.sqrt((x**2).mean())+1e-9))
akt=lambda x: float(20*np.log10(np.percentile(np.sqrt(np.convolve((x**2).mean(1),np.ones(4410)/4410,'same')[::441]),92)+1e-9))
CEL=dict(bogo=-15.2,zongora=-23.5,zszolo=-24,sepru=-24.5,ora=-28,cint=-21.5,enek=-26,trombita=-18,szax=-18)     # a sáv hangosabb részeinek szintje dB-ben
SEND=dict(bogo=.05,zongora=.16,zszolo=.18,sepru=.1,ora=.22,cint=.2,enek=.4,trombita=.24,szax=.2)
G={k:10**((CEL[k]-akt(sum(Z[r+k] for r in 'EHV')))/20) for k in SZ}; G['ora']*=1.0
rng=np.random.default_rng(5); n=int(1.1*SR); ir=rng.standard_normal((n,2))*np.exp(-np.arange(n)/SR*5.8)[:,None]; ir=sosfilt(butter(1,[260,4800],'band',fs=SR,output='sos'),ir,axis=0); ir/=np.sqrt((ir**2).sum(0)); el=int(.018*SR); ir=np.concatenate([np.zeros((el,2)),ir])
def kever(resz,csak=None):
    s=sum(Z[r+k]*G[k] for r in resz for k in (csak or SZ)); w=sum(Z[r+k]*G[k]*SEND[k] for r in resz for k in (csak or SZ)); return s+np.stack([fftconvolve(w[:,c],ir[:,c])[:len(s)] for c in (0,1)],1)
def ragaszt(x,k=.35):                                                 # enyhe busz-kompresszor: összefogja a zenekart
    e=np.sqrt(np.maximum(sosfilt(f(1,6,'low'),(x**2).mean(1)),1e-9)); th=np.percentile(e,75); return x*((np.maximum(e,th)/th)**-k)[:,None]
mester=lambda x,g: (lambda y: np.where(np.abs(y)<.72,y,np.sign(y)*(.72+.24*np.tanh((np.abs(y)-.72)/.24))))(x*g)
demo=ragaszt(kever('EHV')); g=.9/np.percentile(np.abs(demo).max(1),99.97); demo=mester(demo,g); v=int((K['ELO']+K['UTEM']+4.1)*BAR*SR); demo=demo[:v]; demo[-int(.8*SR):]*=np.linspace(1,0,int(.8*SR))[:,None]
h=kever('H'); hur=h[E:E+L].copy(); hur[:len(h)-E-L]+=h[E+L:]; hur[-E:]+=h[:E]                       # ami a végén lecseng, az a hurok elejére kerül
hur=mester(ragaszt(hur),g); sf.write('demo.wav',demo,SR); sf.write('hurok.wav',hur,SR)
def reszlet(nev,sav,a,b): c=kever('EHV',sav)[int((a+K['ELO'])*BAR*SR):int((b+K['ELO'])*BAR*SR)]; c=c*.85/np.abs(c).max(); m=int(.05*SR); c[:m]*=np.linspace(0,1,m)[:,None]; c[-10*m:]*=np.linspace(1,0,10*m)[:,None]; sf.write(nev,c,SR)
reszlet('bogo.wav',['bogo','ora','cint','enek'],39.9,48.2)
if __name__=='__main__':
    print('csúcs',round(float(np.abs(demo).max()),3),'rms',round(rms(demo),1),'hossz',round(len(demo)/SR,1),'hurok',round(len(hur)/SR,2),'varrat',round(float(np.abs(hur[0]-hur[-1]).max()),4))
    for b in range(-4,68,4):
        i,j=int((b+4)*BAR*SR),int((b+8)*BAR*SR); print(f'{b:3d} {i/SR/60:4.0f}:{i/SR%60:04.1f} össz',round(rms(demo[i:j]),1),{k:round(rms(sum(Z[r+k][i:j] for r in "EHV")*G[k])) for k in SZ})
