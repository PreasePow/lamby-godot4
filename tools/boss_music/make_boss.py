import numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt,iirpeak,lfilter,fftconvolve
SR=44100; S=60/150/4; BAR=16*S; rng=np.random.default_rng(3)
END=46; LEN=int((END*BAR+4)*SR)
bus={k:np.zeros((LEN,2)) for k in ['vln','vla','vlc','syn','bub','kick','tom','bass','uke','org','steel','hat','rim','solo','cast','bongo','beat','sax','tr']}
end_={}
# térbeli elhelyezés fülhallgatóra: 0 = elöl, +90 = jobbra, 180 = hátul
_hi=butter(2,3800,'high',fs=SR,output='sos'); _lo=butter(1,1800,fs=SR,output='sos'); _pr=butter(2,[2200,4500],'band',fs=SR,output='sos')
def place(sig,az):
    a=np.radians(az); side=np.sin(a); front=np.cos(a); x=np.asarray(sig,float)
    x=x+0.25*max(front,0)*sosfilt(_pr,x)              # elöl: jelenlét
    if front<0: x=0.9*(x+0.7*front*sosfilt(_hi,x))    # hátul: tompább
    lat=np.arcsin(abs(side)); d=int(round(0.0875/343*(lat+np.sin(lat))*SR))
    near=x*(1+0.2*abs(side))
    far=(x*(1-abs(side))+abs(side)*sosfilt(_lo,x))*(1-0.3*abs(side))
    near=np.concatenate([near,np.zeros(d)]); far=np.concatenate([np.zeros(d),far])
    return np.stack((far,near) if side>0 else (near,far),1)*0.707
def spots(name,at):
    odd=int(at/(16*S)+0.02)%2
    if name=='syn':  return [(0,0,1.0),(180,.013,.8)]          # csak elöl és hátul
    if name=='solo': return [(0,0,1.0),(180,.017,.85)]         # a mély szólam elöl és hátul
    if name=='cast': return [(135 if odd else -135,0,1.3)]     # ütemenként bal hátul / jobb hátul
    if name=='bongo':return [(-135 if odd else 135,0,1.3)]     # mindig a másik oldalon
    wide={'uke':[(-90,0,.75),(90,.011,.75)],'org':[(-90,0,.7),(90,.014,.7)],'hat':[(-75,0,.8),(75,.009,.6)],
          'vla':[(-80,0,.75),(80,.012,.75)],'vln':[(0,0,.9),(-70,.014,.4),(70,.019,.4)],'vlc':[(-45,0,.8),(45,.01,.8)],
          'steel':[(70,0,.9),(-70,.02,.45)],'sax':[(14,0,.95),(-55,.019,.3)],'tr':[(-48,.006,.8),(105,.027,.5)],'bub':[(90 if rng.random()<.5 else -90,0,1.0)],'tom':[(-40,0,.8),(40,.006,.6)],'rim':[(20,0,1.0)]}
    return wide.get(name,[(0,0,1.0)])                          # basszus, nagy dob: elöl
def put(name,sig,at,pan=0,g=1.0):
    if name not in end_: end_[name]=np.zeros((LEN,2))
    for az,delay,gain in spots(name,at):
        y=place(sig,az)*g*gain; i=int((at+delay)*SR); y=y[:max(0,LEN-i)]
        bus[name][i:i+len(y)]+=y
        if at>=T(42,0)-.02: end_[name][i:i+len(y)]+=y

def hz(m): return 440*2**((m-69)/12)
def env(n,a,r):
    e=np.ones(n); a=min(int(a*SR),n//2); r=min(int(r*SR),n-a)
    e[:a]=np.linspace(0,1,a); e[n-r:]*=np.linspace(1,0,r); return e
def saw(f):                                     # sávkorlátozott fűrészfog (polyBLEP)
    dt=f/SR; p=(np.cumsum(dt)+rng.random())%1.0; y=2*p-1
    k=p<dt; x=p[k]/dt[k]; y[k]-=x+x-x*x-1
    k=p>1-dt; x=(p[k]-1)/dt[k]; y[k]-=x*x+x+x+1
    return y
def bowed(m,dur,body,cut,prev=None):
    n=int((dur+0.09)*SR); t=np.arange(n)/SR; y=np.zeros(n)
    for det in (-0.09,0.0,0.08):
        vib=0.18*np.clip((t-0.12)/0.25,0,1)*np.sin(2*np.pi*(5.4+det*3)*t+rng.random()*6)
        y+=saw(hz(m+det+vib))
    y+=0.35*sosfilt(butter(2,[800,5000],'band',fs=SR,output='sos'),rng.standard_normal(n))*np.exp(-t*9)  # vonózaj
    out=sosfilt(butter(2,cut,fs=SR,output='sos'),y)*0.5
    for f,q,g in body:
        b,a=iirpeak(f,q,fs=SR); out+=g*lfilter(b,a,y)*0.5
    return out*env(n,0.028,0.09)/3
VLN=([(290,4,.9),(460,5,.6),(2600,3,.5)],5200); VLA=([(230,4,.9),(380,5,.6),(1600,3,.4)],3200); VLC=([(105,3,1.0),(220,4,.8),(700,3,.4)],1900)
def scream(m,dur):
    n=int((dur+0.12)*SR); t=np.arange(n)/SR
    slide=-4*np.exp(-t*28); vib=0.45*np.clip(t/0.18,0,1)*np.sin(2*np.pi*7*t)
    f=hz(m+slide+vib); y=saw(f)+saw(f*1.006)+0.5*np.sin(2*np.pi*np.cumsum(f*2)/SR)
    y=np.tanh(y*3); y=sosfilt(butter(2,[500,6500],'band',fs=SR,output='sos'),y)
    return y*env(n,0.012,0.11)
def kick(a=1.0):
    n=int(0.7*SR); t=np.arange(n)/SR
    f=42+95*np.exp(-t*28); y=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*6)
    y+=0.3*sosfilt(butter(2,900,fs=SR,output='sos'),rng.standard_normal(n))*np.exp(-t*60)
    return np.tanh(y*1.8)*a
def tom(m):                                     # magasabb, hangolt dob: a basszus dallamát üti
    n=int(0.32*SR); t=np.arange(n)/SR; f=hz(m)*(1+0.5*np.exp(-t*45))
    p=2*np.pi*np.cumsum(f)/SR; y=np.sin(p)+0.35*np.sin(1.59*p)*np.exp(-t*25)
    y+=0.25*sosfilt(butter(2,[300,2500],'band',fs=SR,output='sos'),rng.standard_normal(n))*np.exp(-t*40)
    return y*np.exp(-t*11)*env(n,0.001,0.04)
def bubble(f,size):
    n=int(size*SR); t=np.arange(n)/SR; fr=f*(1+1.6*(t/size)**2)
    y=np.sin(2*np.pi*np.cumsum(fr)/SR)*np.sin(np.pi*np.minimum(t/size,1))**0.7*np.exp(-t/size*1.5)
    pop=sosfilt(butter(2,2500,'high',fs=SR,output='sos'),rng.standard_normal(int(.012*SR)))*np.linspace(1,0,int(.012*SR))**3
    return np.concatenate([y,pop*0.35])          # a végén szétpukkan a felszínen
def glug(at,count,g=1.0):
    for i in range(count):
        put('bub',bubble(rng.uniform(130,420),rng.uniform(.06,.14)),at,rng.uniform(-.7,.7),g*rng.uniform(.5,1))
        at+=rng.uniform(.05,.13)

# tempó: 3,5 ütemig 145, onnan a 7. ütemig fokozatosan 160 BPM
_bpm=np.interp(np.arange(0,(END+4)*16,0.25),[56,112],[150,150])
_time=np.concatenate([[0],np.cumsum(0.25*60/_bpm/4)])
def T(bar,step): return float(np.interp(bar*16+step,np.arange(len(_time))*0.25,_time))
def pluck(m,dur,bright=.5):                    # Karplus-Strong húr
    n=int(dur*SR); p=int(round(SR/hz(m))); exc=rng.uniform(-1,1,p); exc=lfilter([bright],[1,bright-1],exc); exc-=exc.mean()
    x=np.zeros(n); x[:p]=exc; a=np.zeros(p+2); a[0]=1; a[p]=-0.4985; a[p+1]=-0.4985
    return lfilter([1],a,x)*env(n,.001,.05)
def bassn(m,dur):
    n=int((dur+.05)*SR); t=np.arange(n)/SR; p=2*np.pi*hz(m)*t
    y=np.sin(p)+0.45*np.sin(2*p)*np.exp(-t*4)+0.2*np.sin(3*p)*np.exp(-t*9)
    return np.tanh(y*1.3)*env(n,.008,.05)*(0.75+0.25*np.exp(-t*6))
def organ(m,dur):
    n=int(dur*SR); t=np.arange(n)/SR; p=2*np.pi*hz(m)*t
    return (np.sin(p)+.5*np.sin(2*p)+.3*np.sin(4*p))*(1+.15*np.sin(2*np.pi*6.5*t))*env(n,.006,.03)
def steel(m,dur,frm=-3):
    n=int((dur+.1)*SR); t=np.arange(n)/SR
    f=hz(m+frm*np.exp(-t*9)+0.3*np.clip((t-.15)/.2,0,1)*np.sin(2*np.pi*5*t)); p=2*np.pi*np.cumsum(f)/SR
    return (np.sin(p)+.35*np.sin(2*p)+.18*np.sin(3*p))*env(n,.02,.15)*np.exp(-t*1.2)
def noise(dur,lo,hi,decay):
    n=int(dur*SR); t=np.arange(n)/SR
    return sosfilt(butter(2,[lo,hi],'band',fs=SR,output='sos'),rng.standard_normal(n))*np.exp(-t*decay)
def rim(): 
    t=np.arange(int(.09*SR))/SR
    return noise(.09,1200,5000,60)+np.sin(2*np.pi*430*t)*np.exp(-t*55)
# akkordok (basszus-alaphang, ukulele-fogás): C#m - A - B - G#m
CH=[(37,[61,64,68,73]),(33,[61,64,69,73]),(35,[59,63,66,71]),(32,[59,63,68,71])]
# a dúdolt dallam, E-dúr / C#-moll hangsorra igazítva: (ütem, lépés, hossz, hang)
TH=[(0,0,2,63),(0,2,1,61),(0,4,4,59)]
TH+=[(1,i*2,2,m) for i,m in enumerate([68,69,66,68,64,66,63,64])]
TH+=[(2,i*2,2,m) for i,m in enumerate([61,63,59,61])]+[(2,8,6,59)]
TH+=[(3,0,2,59),(3,2,2,57),(3,4,4,59),(3,8,2,73),(3,10,2,71),(3,12,2,71),(3,14,2,64)]
def theme(bar,inst):
    for b,s,l,m in TH:
        t=T(bar+b,s); d=l*S*.95
        if inst=='vln': put('vln',bowed(m,d,*VLN),t,-.35)
        if inst=='syn': put('syn',scream(m+12,d),t,.15)
for bar in range(END-2):
    root,chord=CH[bar%4]; intro=bar<4
    if bar>=28: continue
    # basszus: a "dam dam" motívum az akkord hangjain
    if bar>=2:
        for s,l,iv in [(0,2,0),(3,2,0),(6,2,7),(10,2,12),(12,2,7),(14,2,3 if bar%4==0 else 4)]:
            put('bass',bassn(root+iv,l*S*.95),T(bar,s))
    # ukulele a hangsúlytalan negyedeken, plusz visszapengetés
    for s,g in [(4,1.0),(7,.45),(12,1.0),(14,.5),(15,.4)]:
        order=chord if s!=14 else chord[::-1]
        for j,m in enumerate(order): put('uke',pluck(m,.32 if s in (4,12) else .2,.65),T(bar,s)+j*.011,.4,g)
    if not intro:
        for s in (2,6,10,14):
            for m in chord[:3]: put('org',organ(m,S*1.1),T(bar,s),-.45)
        for m,n,v,pan in [(chord[0]-12,'vlc',VLC,.3),(chord[1],'vla',VLA,.5),(chord[2],'vla',VLA,-.5)]:
            put(n,bowed(m,BAR*.97,*v),T(bar,0),pan,.8)
    # one drop: nagy dob és peremütés a harmadik negyeden
    if bar<2: put('kick',kick(),T(bar,8))         # onnantól a lábdob viszi (labdob_szax.py)
    put('rim',rim(),T(bar,8),.1)
    for s in range(0,16,2): put('hat',noise(.06,7000,14000,70),T(bar,s),.3,1.0 if s%4==2 else .55)
    if bar%4==3:                                # ütemzáró dobroll és steelgitár-díszítés
        for s,m in [(10,52),(11,52),(12,49),(13,47),(14,44),(15,40)]: put('tom',tom(m),T(bar,s),(s-12)*.2)
        if not (12<=bar<20):
            put('steel',steel(chord[2]+12,S*6),T(bar,8),-.2); put('steel',steel(chord[1]+12,S*6,-5),T(bar,12),-.2)
    if bar in (4,12,20): put('kick',kick(1.3),T(bar,0))
theme(4,'vln'); theme(8,'vln')
theme(12,'syn'); theme(16,'syn')
theme(20,'vln'); theme(20,'syn'); theme(24,'vln'); theme(24,'syn')
for i,(b,s,m) in enumerate([(1,0,68),(1,8,71),(2,0,73),(3,0,75)]): put('steel',steel(m,S*7),T(b,s),-.25)
def glug(at,count,g=1.0):
    for i in range(count):
        put('bub',bubble(rng.uniform(130,420),rng.uniform(.06,.14)),at,rng.uniform(-.7,.7),g*rng.uniform(.5,1)); at+=rng.uniform(.05,.13)
glug(0,24)
exec(open('deep.py').read())
exec(open('percussion.py').read())
exec(open('mintas.py').read())
exec(open('labdob_szax.py').read())
exec(open('trombita.py').read())

for bar in range(3,28,4): glug(T(bar,int(rng.integers(0,6))),8,.7)
e=T(END-2,0); put('kick',kick(1.3),e); put('bass',bassn(37,2.2),e)
for j,m in enumerate(CH[0][1]): put('uke',pluck(m,2.0,.65),e+j*.04,.3)
put('vln',bowed(73,2.2,*VLN),e,-.35); put('syn',scream(85,1.6),e,.15,.7); glug(e+1.0,22)
level={'vln':.22,'vla':.075,'vlc':.09,'syn':.14,'bub':.12,'kick':.3,'tom':.15,'bass':.27,'uke':.19,'org':.07,'steel':.13,'hat':.06,'rim':.14,'solo':.23,'cast':.17,'bongo':.18,'beat':.44,'sax':.255,'tr':.125}
wet={'vln':.25,'vla':.3,'vlc':.15,'syn':.3,'bub':.35,'kick':.03,'tom':.12,'bass':0,'uke':.18,'org':.15,'steel':.45,'hat':.05,'rim':.25,'solo':.3,'cast':.15,'bongo':.1,'beat':.02,'sax':.42,'tr':.95}
ir=rng.standard_normal((int(1.8*SR),2))*np.exp(-np.arange(int(1.8*SR))/SR*3.6)[:,None]
ir=sosfilt(butter(2,5000,fs=SR,output='sos'),ir,axis=0); ir/=np.sqrt((ir**2).sum(0))
for k,db in {'bass': -3.5, 'kick': -3, 'syn': 2.5, 'vln': 1, 'vla': 2, 'vlc': 1, 'org': 2, 'hat': 1.5, 'cast': 1.5, 'bongo': 5, 'solo': 0, 'uke': 0}.items(): level[k]*=10**(db/20)
duck=np.ones(LEN); duck[int(T(28,0)*SR):int(T(44,0)*SR)]=10**(-2.5/20)
for k in ('bass','solo','kick'): bus[k]*=duck[:,None]
for k in end_: end_[k]*=duck[:,None] if k in ('bass','solo','kick') else 1
# a lábdob ütéseinél a többi hangszer egy pillanatra hátralép, ettől szól erősnek
dip=np.zeros(LEN); _t=np.arange(int(.3*SR))/SR; _c=np.minimum(1,_t/.006)*np.exp(-_t*13)
for b_,s_,g_ in beats:
    i=int((T(b_,s_)-.004)*SR); dip[i:i+len(_c)]=np.maximum(dip[i:i+len(_c)],_c*min(g_,1))
for k,amount in {'bass':.6,'uke':.42,'org':.5,'vlc':.45,'vla':.45,'steel':.35,'hat':.25,'solo':.3,'vln':.2,'syn':.18,'sax':.16,'tr':.14}.items():
    bus[k]*=(1-amount*dip)[:,None]
    if k in end_: end_[k]*=(1-amount*dip)[:,None]
endmix=np.zeros((LEN,2)); endsend=np.zeros((LEN,2))
mix=np.zeros((LEN,2)); send=np.zeros((LEN,2))
for k,v in bus.items():
    pk=np.percentile(np.abs(v[np.abs(v).max(1)>1e-4]),99.5); v=v/pk*level[k]*1.6
    mix+=v; send+=v*wet[k]
    e_=end_.get(k,np.zeros((LEN,2)))/pk*level[k]*1.6; endmix+=e_; endsend+=e_*wet[k]
for c in (0,1): mix[:,c]+=fftconvolve(send[:,c],ir[:,c])[:LEN]*0.6
for c in (0,1): endmix[:,c]+=fftconvolve(endsend[:,c],ir[:,c])[:LEN]*0.6
endmix=sosfilt(butter(2,30,'high',fs=SR,output='sos'),endmix,axis=0)
mix=sosfilt(butter(2,30,'high',fs=SR,output='sos'),mix,axis=0); # finom összenyomás és a részek hangerejének kiegyenlítése
from scipy.ndimage import uniform_filter1d
r=np.sqrt(uniform_filter1d((mix**2).mean(1),int(.15*SR))+1e-9); ref=np.percentile(r,75)
G=(np.minimum(1,(ref/r))**0.3)[:,None]; mix*=G
lv=lambda a_,b_: np.sqrt((mix[int(a_*SR):int(b_*SR)]**2).mean())
main=lv(T(4,0),T(28,0)); g=np.ones(LEN)
for a_,b_,t in [(0,T(4,0),-1.5),(T(28,0),T(44,0),-0.3),(T(44,0),LEN/SR,-1.0)]:
    g[int(a_*SR):int(b_*SR)]=main*10**(t/20)/lv(a_,b_)
G*=uniform_filter1d(g,int(.4*SR))[:,None]; mix*=uniform_filter1d(g,int(.4*SR))[:,None]
k1=1.1/np.percentile(np.abs(mix),99.9); k2=0.89/np.abs(np.tanh(mix*k1*.9)).max()
fin=lambda x: np.tanh(x*k1*.9)*k2
cut=int(round(T(42,0)*SR)); tail=int(3*SR); stop=int((T(44,0)+3.5)*SR)
body=(mix-endmix*G)                              # a befejezés hangjai nélkül
loop=body[:cut].copy(); loop[:tail]+=body[cut:cut+tail]; loop=fin(loop)
outro=fin((endmix*G)[cut:stop]); outro[-int(.6*SR):]*=np.linspace(1,0,int(.6*SR))[:,None]
sf.write('full.wav',np.clip(np.concatenate([loop[:int(T(42,0)*SR)],outro]),-1,1),SR); sf.write('loop.wav',loop,SR); sf.write('outro.wav',outro,SR)
# bemutató: a kör vége, újrakezdés, majd a boss a 8. ütemnél elbukik
