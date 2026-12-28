# a mélyebb rész: a dúdolt ív vonóson, egy oktávval lejjebb, a csúszásaival együtt
import librosa
from scipy.signal import medfilt
d=np.load('pitch.npz'); f0=d['f0']; fps=22050/256
m=librosa.hz_to_midi(f0); v=~np.isnan(m); first=np.argmax(v); last=len(v)-np.argmax(v[::-1]); m=m[first:last]; v=v[first:last]
m=np.where(m>63,m-12,m)                                  # téves oktávugrás
filled=np.interp(np.arange(len(m)),np.flatnonzero(v),m[v]); filled=medfilt(filled,15)
scale=np.array([p for o in range(2,7) for p in (np.array([1,3,4,6,8,9,11])+12*o)])
snap=scale[np.abs(filled[:,None]-scale).argmin(1)].astype(float)
runs=[]
for i,x in enumerate(snap):                               # túl rövid hangok összevonása
    if runs and (x==runs[-1][2] or not v[i]): runs[-1][1]=i+1
    elif v[i]: runs.append([i,i+1,x])
merged=[]
for r in runs:
    if merged and r[1]-r[0]<0.2*fps: merged[-1][1]=r[1]
    else: merged.append(r)
curve=np.zeros(len(m))
for a,b,x in merged: curve[a:b]=x
curve=np.where(curve==0,filled,curve)
gate=medfilt(v.astype(float),31)
DEEP=16; dur=len(m)/fps; stretch=(DEEP-1)*BAR/dur; stretch=min(stretch,1.05)
n=int(dur*stretch*SR); x=np.linspace(0,len(m)-1,n); idx=np.arange(len(m))
pit=np.interp(x,idx,curve); amp=np.interp(x,idx,gate)
pit=sosfilt(butter(1,7,fs=SR,output='sos'),pit-pit[0])+pit[0]
amp=np.clip(sosfilt(butter(1,9,fs=SR,output='sos'),amp),0,1)
def legato(shift,body,cut):
    t=np.arange(n)/SR; y=np.zeros(n)
    for det in (-.08,0,.07): y+=saw(hz(pit+shift+det+.16*np.sin(2*np.pi*(5+det*4)*t)))
    out=sosfilt(butter(2,cut,fs=SR,output='sos'),y)*.5
    for f,q,g in body:
        b,a=iirpeak(f,q,fs=SR); out+=g*lfilter(b,a,y)*.5
    return out*amp/3
D0=T(28,8)
put('solo',legato(-12,*VLC),D0,.1); put('solo',legato(0,*VLA),D0,-.3,.35)
chords={'C#m':(37,[61,64,68]),'A':(33,[61,64,69]),'B':(35,[59,63,66]),'G#m':(32,[59,63,68]),'F#m':(30,[61,66,69]),'E':(40,[59,64,68])}
for k in range(DEEP):
    bar=28+k; a=int((T(bar,0)-D0)*SR); b=int((T(bar+1,0)-D0)*SR); seg=pit[max(a,0):max(b,0)]
    pcs=np.bincount(np.round(seg).astype(int)%12,minlength=12) if len(seg) else np.zeros(12)
    name=max(chords,key=lambda c: sum(pcs[p%12] for p in chords[c][1])+(1 if c=='C#m' else 0))
    root,ch=chords[name]
    put('bass',bassn(root,S*10),T(bar,0)); put('bass',bassn(root+7 if root<36 else root-5,S*5),T(bar,10))
    put('vlc',bowed(ch[0]-24,BAR*.97,*VLC),T(bar,0),.35,.7); put('vla',bowed(ch[1]-12,BAR*.97,*VLA),T(bar,0),-.4,.6)
    put('kick',kick(1.1),T(bar,8))
    for j,note in enumerate(ch): put('uke',pluck(note,.9,.3),T(bar,12)+j*.05,.4,.5)
    for j in range(2): glug(T(bar,int(rng.integers(0,14))),int(rng.integers(4,9)),.8)
    if k%4==3: put('tom',tom(40),T(bar,12)); put('tom',tom(35),T(bar,14))
glug(T(28,0),30,1.1); put('kick',kick(1.4),T(28,0))
# visszavezetés: emelkedő szinti és dobroll
for i,note in enumerate([61,64,68,73,76,80,83,85]): put('syn',scream(note,S*1.9),T(43,i*2),.15,.4+i*.08)
for s in range(8,16): put('tom',tom(40+(s-8)),T(43,s),0,.5+(s-8)*.08)
