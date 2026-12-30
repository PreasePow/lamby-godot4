# Keverés: sávszintek, szoba-visszhang, hurok és próbahallgatás. A make_bolt.py kimeneti mappájában kell futtatni.
import numpy as np,soundfile as sf,subprocess
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100; HUROK=32*4*.6; Z=dict(np.load('bus.npz')); _m=butter(1,2600,fs=SR,output='sos'); Z.update({p+'trombita':.45*Z[p+'trombita']+.55*sosfilt(_m,Z[p+'trombita'],axis=0) for p in ('','v_')}); SZ=['bogo','zongora','sepru','cint','enek','trombita','szax']
rms=lambda x: float(20*np.log10(np.sqrt((x**2).mean())+1e-9))
akt=lambda x: float(20*np.log10(np.percentile(np.sqrt(np.convolve((x**2).mean(1),np.ones(4410)/4410,'same')[::441]),90)+1e-9))
CEL=dict(bogo=-19.5,zongora=-21.5,sepru=-26.5,cint=-21,enek=-25,trombita=-17.5,szax=-18)   # a sáv hangosabb részeinek szintje dB-ben
rng=np.random.default_rng(5); n=int(1.1*SR); ir=rng.standard_normal((n,2))*np.exp(-np.arange(n)/SR*5.6)[:,None]; ir=sosfilt(butter(1,[240,4800],'band',fs=SR,output='sos'),ir,axis=0); ir/=np.sqrt((ir**2).sum(0))
SEND=dict(bogo=.04,zongora=.2,sepru=.1,cint=.2,enek=.4,trombita=.24,szax=.2)
G={k:10**((CEL[k]-akt(Z[k]))/20) for k in SZ}; print({k:round(v,2) for k,v in G.items()})
def kever(pre,csak=None):
    s=sum(Z[pre+k]*G[k] for k in (csak or SZ)); w=sum(Z[pre+k]*G[k]*SEND[k] for k in (csak or SZ))
    return s+np.stack([fftconvolve(w[:,c],ir[:,c])[:len(s)] for c in (0,1)],1)*1.0
def mester(x,g): 
    x=x*g; return np.where(np.abs(x)<.7,x,np.sign(x)*(.7+.25*np.tanh((np.abs(x)-.7)/.25)))
a=kever(''); v=kever('v_'); L=int(HUROK*SR); E=int(8*.6*SR); demo=np.zeros((E+len(a),2)); hr=a[:L].copy(); hr[:len(a)-L]+=a[L:]; demo[E:E+L]=hr; b=kever('',['cint','enek','sepru'])[L-E:L+SR*0]; kk=int(2.4*SR); demo[:E]+=b*np.minimum(1,np.arange(E)/(1.2*SR))[:,None]; demo[E-kk:E]+=kever('',['bogo'])[L-kk:L]; 
farok=a[L:].copy(); demo[E+L:]+=farok*np.linspace(1,0,len(farok))[:,None]**.5+v[L:]
g=.86/np.percentile(np.abs(demo).max(1),99.98); demo=mester(demo,g); demo=demo[:int((HUROK+4.8+6.2)*SR)]; demo[-int(1.8*SR):]*=np.linspace(1,0,int(1.8*SR))[:,None]**1.3
hur=a[:L].copy(); hur[:len(a)-L]+=a[L:]; hur=mester(hur,g)
sf.write('demo.wav',demo,SR); sf.write('hurok.wav',hur,SR)
c=kever('',['cint','enek']); c=c[int(26*SR):int(46*SR)]; c*=.8/np.abs(c).max(); f=int(.8*SR); c[:f]*=np.linspace(0,1,f)[:,None]; c[-f:]*=np.linspace(1,0,f)[:,None]; sf.write('cintanyer.wav',c,SR)
print('csúcs',np.abs(demo).max().round(3),'rms',round(rms(demo),1),'hossz',len(demo)/SR,'hurok varrat',np.abs(hur[0]-hur[-1]).max().round(4))
for b in range(0,32,4): i=int(b*2.4*SR); j=int((b+4)*2.4*SR); i+=E; j+=E; print(b,'össz',round(rms(demo[i:j]),1),{k:round(rms(Z[k][i-E:j-E]*G[k])) for k in SZ})
