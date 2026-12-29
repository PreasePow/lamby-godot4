# Nyújtott trombita a mély rész hátterében: halk, távoli aláfestés. Nem a szaxofont követi, hanem kiegészíti:
# csak akkor vált hangot, amikor a szaxofon épp kitart vagy levegőt vesz, olyankor lassan, megnyúlva csúszik át a következőre,
# mindig jó messze marad a szaxofon hangjától (fölötte, vagy ha az nagyon magasra megy, alatta), és amíg az fut, elhalkul. Végig szól, és a szaxofon drámai magas hangjainál ő is kinyílik.
rt=np.random.default_rng(21)
def trumpet_line(notes,at0,be=.2,ki=.8,csucsok=()):           # notes: (kezdet mp, hossz mp, hang, csúszás mp, erő); be, ki: be- és kiúszás
    n=int((notes[-1][0]+notes[-1][1]-at0+ki+.1)*SR); t=np.arange(n)/SR
    m=np.zeros(n); loud=np.zeros(n); vib=np.zeros(n); start=np.zeros(n)
    for k,(a,d,note,gl,g) in enumerate(notes):
        i=int((a-at0)*SR); j=n if k==len(notes)-1 else int((notes[k+1][0]-at0)*SR); u=np.arange(j-i)/SR
        if k==0: m[i:j]=note-.8*np.exp(-u*7)        # alulról, puhán találja meg a hangot
        else:
            s=np.clip(u/max(gl,.05),0,1); s=s*s*(3-2*s); m[i:j]=notes[k-1][2]+(note-notes[k-1][2])*s
        still=np.clip((u-max(gl,.05)-.18)/.45,0,1); vib[i:j]=still
        # Csúszás közben kicsit erősödik, megérkezve kinyílik.
        e=g*(.84+.16*np.clip(u/max(gl,.12),0,1))
        if k==0: e=e*np.sin(np.pi/2*np.clip(u/be,0,1))**2
        if k==len(notes)-1: off=np.clip((u-d)/ki,0,1); e=e*(1-off)**2; m[i:j]-=.7*off**2
        loud[i:j]=e; start[i:j]=0
    low=lambda x,f: sosfilt(butter(1,f,fs=SR,output='sos'),x)
    for mikor,hossz,ero in csucsok:                 # nekifutva erősödik, a magas hangon a legerősebb, aztán visszahúzódik
        u=t-(mikor-at0); loud*=1+ero*np.where(u<0,np.clip(1+u/.7,0,1)**2,np.where(u<hossz,1,np.exp(-np.clip(u-hossz,0,9)*2.4)))
    loud=low(loud,22); vib=low(vib,3); wob=np.sin(2*np.pi*np.cumsum(5.2+.4*np.sin(t*1.3))/SR)*vib
    f=hz(m+.4*wob+.4*low(rt.standard_normal(n),4)); p=np.cumsum(f)/SR
    push=np.clip(low(loud,9)*(1+.12*wob),0,1.25)    # a fényesség késve követi a hangerőt: ettől rezes
    y=np.zeros(n)
    for h in range(1,25):
        fh=f*h
        body=.75+.6*np.exp(-((np.log2(fh/900))/.8)**2)
        y+=body*np.exp(-(h-1)*(1.15-.55*np.clip(push,0,1)))*(fh<11000)*np.sin(2*np.pi*h*p+.9*h*h*.12)
    y=y*push*(1+.5*start)+.09*start*sosfilt(butter(2,[900,5200],'band',fs=SR,output='sos'),rt.standard_normal(n))
    y+=.012*push*sosfilt(butter(2,[2500,8000],'band',fs=SR,output='sos'),rt.standard_normal(n))
    # Tompítóval, távolabbról szól.
    return sosfilt(butter(1,2600,fs=SR,output='sos'),np.tanh(y*.7))*env(n,.004,.05)
SKALA={1,3,4,6,8,9,11}
AKKORD=dict(zip(range(28,44),('B','B','G#m','E','C#m','C#m','F#m','A','A','F#m','F#m','C#m','C#m','E','F#m','B')))   # deep.py választotta
HANGOK={'C#m':(1,4,8),'A':(9,1,4),'B':(11,3,6),'G#m':(8,11,3),'F#m':(6,9,1),'E':(4,8,11)}
TS=lambda s: T(s/16.0//1,0)+(s%16)*S
szax={}                                            # melyik lépésben milyen hangot fúj a szaxofon
for iv in IVEK:
    for at,l,m in iv:
        for q in range(at,at+l): szax[q]=m
def illik(p,tol,ig):                               # mennyire szép ez a kitartott hang a szaxofon futama és az akkordok fölött
    v=0
    for q in range(tol,ig):
        ch=HANGOK[AKKORD[min(q//16,43)]]
        v+=1.0 if p%12 in ch else -1.2 if (p-1)%12 in ch else -.2
        if q in szax:
            d=abs(p-szax[q])
            v-=6.0 if d<4 else 0                   # ne érjen hozzá
            v+={0:-.7,1:-1.0,11:-.8,2:-.3,10:-.2,6:-.4}.get(d%12,.35)
    return v/max(1,ig-tol)
vegek=[iv[-1][0]+iv[-1][1] for iv in IVEK]; kezdet=[iv[0][0] for iv in IVEK]
indul=sorted(at for iv in IVEK for at,l,m in iv)
# A szaxofon kitartott hangjainak közepén vált hangot, így a szüneteit az ő csúszásai töltik ki.
valt=[at+(l-1 if m>=73 else max(1,round(l*.5))) for iv in IVEK for at,l,m in iv if l>=3 and at%16>=4]
ritka=[]                                                                 # legalább nyolc-kilenc tizenhatod kell egy hangnak, hogy lassú maradjon
for v in valt:
    if v-(ritka[-1] if ritka else 28*16-6)>=10: ritka.append(v)
valt=ritka
CSUCS=[]                                                                 # a szaxofon drámai magas hangjai; ami közel van egymáshoz, egy nagy csúcs
for at,l in [(at,l) for iv in IVEK for at,l,m in iv if m>=76]:
    if CSUCS and at-sum(CSUCS[-1])<14: CSUCS[-1]=(CSUCS[-1][0],at+l-CSUCS[-1][0])
    else: CSUCS.append((at,l))
KOR=42*16                                                                # itt vált a kör a befejezésre, ezért ott új levegőt vesz
hatar=[28*16+1]+[v for v in valt if v<KOR-6]+[KOR]
sor=[(a,b,0 if n==0 else min(6,max(4,min(q for q in indul if q>a)-a+1))) for n,(a,b) in enumerate(zip(hatar,hatar[1:]))]
ut={None:(0,[])}
for tol,ig,gl in sor:
    uj={}; drama=any(tol+gl<=at<ig for at,_ in CSUCS)
    for p in range(68,83):
        if p%12 not in SKALA: continue
        for q,(v,lista) in ut.items():
            w=v+2.0*illik(p,tol+gl//2,ig)-.03*abs(p-77)+0
            if q is not None: d=abs(p-q); w-=1.7 if d==0 else .3 if d<2 else .12*max(0,d-7)
            if p not in uj or uj[p][0]<w: uj[p]=(w,lista+[p])
    ut=uj
hangok=max(ut.values(),key=lambda x:x[0])[1]
HATTER=[[(tol,ig,p,gl) for (tol,ig,gl),p in zip(sor,hangok)]]
# A befejezésben ugyanarról a hangról folytatja, és ő cseng le utoljára.
HATTER.append([(KOR,KOR+11,hangok[-1],0),(KOR+11,KOR+23,78 if hangok[-1]!=78 else 81,6),(KOR+23,KOR+30,75,5)])
def halkit(at0,n):                                 # a szaxofon futamai alatt hátrébb lép, a szüneteiben és a csúcsokon előjön
    g=np.ones(int((T(44,8)-T(28,0))*SR)); hol=lambda q: int(max(0,TS(q)-T(28,0))*SR)
    for at,iv in zip(kezdet,IVEK): g[hol(at):hol(iv[-1][0]+iv[-1][1]*.5)]=.55
    for at,l in CSUCS: g[hol(at-4):hol(at+min(l,8)+2)]=1.0
    g=sosfilt(butter(1,2.2,fs=SR,output='sos'),g); i=int(round((at0-T(28,0))*SR)); return g[i:i+n]
for k,sor in enumerate(HATTER):
    played=[(TS(tol),TS(ig)-TS(tol),p,gl*S,.52) for tol,ig,p,gl in sor]
    assert not played[0][0]<T(42,0)-.02<played[-1][0]+played[-1][1]-.03,(sor[0],'átlóg a 42. ütemen')
    hang=trumpet_line(played,played[0][0],*((.5,.1) if k==0 else (.08,.9)),csucsok=[(TS(at),min(l,8)*S+.16,1.3) for at,l in CSUCS])
    hang=hang*halkit(played[0][0],len(hang))
    put('tr',hang,played[0][0])
