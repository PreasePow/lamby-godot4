# Nyújtott trombita a mély részben, a szaxofon párja: vele együtt vesz levegőt, vele együtt érkezik meg minden hosszú hangra
# (terccel vagy szexttel fölötte), és amíg a szaxofon fut, ő megnyúlva, lassan csúszik át a következő hangra.
rt=np.random.default_rng(21)
def trumpet_line(notes,at0):                       # notes: (kezdet mp, hossz mp, hang, csúszás mp, erő)
    n=int((notes[-1][0]+notes[-1][1]-at0+.3)*SR); t=np.arange(n)/SR
    m=np.zeros(n); loud=np.zeros(n); vib=np.zeros(n); start=np.zeros(n)
    for k,(a,d,note,gl,g) in enumerate(notes):
        i=int((a-at0)*SR); j=n if k==len(notes)-1 else int((notes[k+1][0]-at0)*SR); u=np.arange(j-i)/SR
        if k==0: m[i:j]=note-1.1*np.exp(-u*17)      # alulról találja meg a hangot
        else:
            s=np.clip(u/max(gl,.05),0,1); s=s*s*(3-2*s); m[i:j]=notes[k-1][2]+(note-notes[k-1][2])*s
        still=np.clip((u-max(gl,.05)-.18)/.45,0,1); vib[i:j]=still
        # Csúszás közben kicsit erősödik, megérkezve kinyílik.
        e=g*(.84+.16*np.clip(u/max(gl,.12),0,1))
        if k==0: e=e*(1-np.exp(-u/.03))
        if k==len(notes)-1: off=np.clip((u-d+.06)/.26,0,1); e=e*(1-off)**1.5; m[i:j]-=1.4*off**2
        loud[i:j]=e; start[i:j]=np.exp(-u*(22 if k==0 else 30))*(1.0 if k==0 else .35 if gl<.2 else 0)
    low=lambda x,f: sosfilt(butter(1,f,fs=SR,output='sos'),x)
    loud=low(loud,22); vib=low(vib,3); wob=np.sin(2*np.pi*np.cumsum(5.2+.4*np.sin(t*1.3))/SR)*vib
    f=hz(m+.4*wob+.4*low(rt.standard_normal(n),4)); p=np.cumsum(f)/SR
    push=np.clip(low(loud,9)*(1+.12*wob),0,1.25)    # a fényesség késve követi a hangerőt: ettől rezes
    y=np.zeros(n)
    for h in range(1,25):
        fh=f*h
        body=.5+1.0*np.exp(-((np.log2(fh/1250))/.75)**2)+.45*np.exp(-((np.log2(fh/2600))/.4)**2)
        y+=body*np.exp(-(h-1)*(.8-.5*np.clip(push,0,1)))*(1.35 if h==2 else 1.0)*(fh<11000)*np.sin(2*np.pi*h*p+.9*h*h*.12)
    y=y*push*(1+.5*start)+.09*start*sosfilt(butter(2,[900,5200],'band',fs=SR,output='sos'),rt.standard_normal(n))
    y+=.012*push*sosfilt(butter(2,[2500,8000],'band',fs=SR,output='sos'),rt.standard_normal(n))
    return np.tanh(y*.7)*env(n,.004,.05)
SKALA={1,3,4,6,8,9,11}
AKKORD=dict(zip(range(28,44),('B','B','G#m','E','C#m','C#m','F#m','A','A','F#m','F#m','C#m','C#m','E','F#m','B')))   # deep.py választotta
HANGOK={'C#m':(1,4,8),'A':(9,1,4),'B':(11,3,6),'G#m':(8,11,3),'F#m':(6,9,1),'E':(4,8,11)}
def parok(dallam):                                 # (hely, hang) sorhoz a trombita szólama: szép hangköz, és együtt mozog a szaxofonnal
    allapot={None:(0,[])}; elozo_m=None
    for at,m in dallam:
        ch=HANGOK[AKKORD[min(int(at)//16,43)]]; uj={}
        for k,szep in ((3,1.0),(4,1.0),(8,.95),(9,.95),(5,.3),(7,.4),(12,.3)):
            p=m+k
            if p%12 not in SKALA or not 63<=p<=81: continue
            for q,(v,ut) in allapot.items():
                w=v+szep+(.7 if p%12 in ch else 0)
                if q is not None: w-=.11*abs((p-q)-(m-elozo_m))+(.5 if (p-q)*(m-elozo_m)<0 else 0)
                if p not in uj or uj[p][0]<w: uj[p]=(w,ut+[p])
        allapot=uj; elozo_m=m
    return max(allapot.values(),key=lambda x:x[0])[1]
TS=lambda s: T(s/16.0//1,0)+(s%16)*S-.006          # a szaxofonnal azonos pillanat
PAROK=[(at,m) for iv in IVEK for at,l,m in iv if l>=2]; PAROK=[(at,m,p) for (at,m),p in zip(PAROK,parok(PAROK))]; hang={at:p for at,m,p in PAROK}
for iv in IVEK:
    cel=[]                                          # a szaxofon hosszú hangjai: ezekre érkeznek együtt
    for at,l,m in iv:
        if l>=2:
            cel.append((at,l,hang[at]))
    kezd=iv[0][0]; veg=iv[-1][0]+iv[-1][1]
    if cel[0][0]>kezd: notes=[(TS(kezd),.04,cel[0][2]-(5 if (cel[0][2]-5)%12 in SKALA else 4),0,.62)]; elso=0
    else: notes=[(TS(kezd),0,cel[0][2],0,.85)]; elso=1
    for k in range(elso,len(cel)):
        at,l,p=cel[k]
        if k==0: indul=TS(kezd)+.04
        else:
            e_at,e_l,_=cel[k-1]; indul=max(TS(e_at+e_l*.45),TS(at-6))   # az előző hang közepétől már nyúlik a következő felé
        notes.append((indul,0,p,TS(at)+.015-indul,.8+.05*min(l,4)))
    kesz=[]
    for k,(a,d,p,gl,g) in enumerate(notes): kesz.append((a,(notes[k+1][0] if k+1<len(notes) else TS(veg))-a,p,gl,g))
    assert not kesz[0][0]<T(42,0)-.02<kesz[-1][0]+kesz[-1][1]-.03,(iv[0],'átlóg a 42. ütemen')
    played=kesz
    put('tr',trumpet_line(played,played[0][0]),played[0][0])
