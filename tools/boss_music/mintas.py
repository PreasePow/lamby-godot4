# Fúvós hangszer felvett hangokból (mintak/): egy lélegzettel fújt ívek. Nem hangonként indítja újra a felvételt, hanem kötésnél
# a következő hang kitartott részébe úszik át, miközben a magassága végig egy görbén halad: ettől beszél, és nem orgonál.
import glob as _g, os as _o
def bank(jel):
    t=[]
    for f in sorted(_g.glob(f'mintak/{jel}_*.flac')):
        y,_=sf.read(f); t.append((float(_o.path.basename(f)[:-5].split('_')[-1]),y))
    return t
LEVEGO=[sf.read(f)[0] for f in sorted(_g.glob('mintak/levego_*.flac'))]
rm=np.random.default_rng(31); sima=lambda x,f: sosfilt(butter(1,f,fs=SR,output='sos'),x)
def fujas(hangok,lagy,eros,csusz=.045,vibmely=.3,vibseb=5.0,levego=.0,elo=.35,atnyul=False):
    """hangok: (kezdet, hossz, hang, erő, díszek, csúszás mp) – az első kezdethez képest. Díszek: rip, bend, fall, ny (nyelvvel indítja), morog, ki (végén elhal).
    Vissza: (jel, mennyivel kezdődik az első hang előtt)."""
    veg=hangok[-1][0]+hangok[-1][1]+.5; n=int((veg+elo)*SR); o=int(elo*SR); t=np.arange(n)/SR-elo
    m=np.zeros(n); ero=np.zeros(n); vib=np.zeros(n); morog=np.zeros(n); kotve=[]
    for k,(a,d,h,g,fx,cs) in enumerate(hangok):
        i=0 if k==0 else int(a*SR)+o; j=n if k==len(hangok)-1 else int(hangok[k+1][0]*SR)+o; u=t[i:j]-a
        q=k>0 and a-(hangok[k-1][0]+hangok[k-1][1])<.03 and 'ny' not in fx; kotve.append(q)
        uv=np.clip(u,0,None)
        if q and atnyul:                           # úgy köt, mint egy igazi trombitás: közeli hangra átcsúszik, nagy ugrásnál gyorsan vált, és csak az utolsó félhangot simítja rá
            e_=hangok[k-1][2]; I=h-e_; v_=I if abs(I)<=2.2 else np.sign(I)*.8; S=lambda z: np.clip(z,0,1)**2*(3-2*np.clip(z,0,1)); m[i:j]=e_+(I-v_)*S(uv/.045)+v_*S(uv/max(cs or csusz,.01))
        elif q: e_=hangok[k-1][2]; s=np.clip(uv/max(cs or csusz,.01),0,1); m[i:j]=e_+(h-e_)*s*s*(3-2*s)
        else: m[i:j]=h-(3.2 if 'rip' in fx else 1.7 if 'bend' in fx else .45)*np.exp(-(uv/min(d*.3,.07 if 'rip' in fx else .13 if 'bend' in fx else .04))**1.4)
        if q and 'bend' in fx and not atnyul: m[i:j]-=1.1*np.exp(-((uv-.05)/.09)**2)
        if 'fall' in fx: m[i:j]-=5.5*np.clip((uv-d+.1)/.3,0,1.2)**1.6
        m[i:j]+=rm.normal(0,.035)
        vib[i:j]=np.clip((uv-.2)/.4,0,1)*(d>.38)
        # A hosszú hang kinyílik a közepéig, aztán visszaenged.
        iv=np.sin(np.pi*np.clip(uv/max(d,.05),0,1)*.85+.25) if d>.42 else 1.0
        e=g*(.8+.2*iv if d>.42 else 1.0)
        utolso=k==len(hangok)-1 or hangok[k+1][0]-(a+d)>=.03 or 'ny' in hangok[k+1][4]
        if utolso: lecs=.22 if 'ki' in fx else .16 if 'fall' in fx else .055; e=e*np.clip(1-(uv-d+(.02 if d<.3 else .04))/lecs,0,1)**1.3
        ero[i:j]=e; morog[i:j]=('morog' in fx)*np.clip(uv/.12,0,1)
    simaero=sima(ero,26); morog=sima(morog,12); vib=sima(vib,4)
    m=sima(m-m[0],40)+m[0]+vibmely*vib*np.sin(2*np.pi*np.cumsum(vibseb+.5*sima(rm.standard_normal(n),1.5)*30)/SR)+.03*sima(rm.standard_normal(n),3)*40
    y=np.zeros(n+SR); veg_=None
    for k,(a,d,h,g,fx,cs) in enumerate(hangok):
        tar=eros if g>.78 else lagy; jo=sorted(range(len(tar)),key=lambda x: abs(tar[x][0]-h)+(.9 if abs(tar[x][0]-h)>.5 else 0)+rm.random()*.02)[0]
        # Ismétlésnél a szomszédos felvételt használja, hogy ne legyen géppuska.
        if k and abs(hangok[k-1][2]-h)<.1 and len(tar)>12: jo=min(len(tar)-1,max(0,jo+(1 if k%2 else -1)))
        alap,x=tar[jo]; xf=.03
        i=max(0,int((a-(xf*.5 if kotve[k] else 0))*SR)+o); kov=k+1<len(hangok)
        j=int((hangok[k+1][0]+(xf*.5 if kotve[k+1] else .0))*SR)+o if kov and hangok[k+1][0]-(a+d)<.03 else int(min(a+d+.35,hangok[k+1][0]+.004 if kov else 9e9)*SR)+o
        j=min(j,n); rata=2**((m[i:j]-alap)/12); ut=np.cumsum(rata); tol=.004*SR
        if kotve[k] and veg_ is not None:           # úgy illeszti a két felvételt, hogy a rezgésük egybeessen: így nem kattan és nem halkul el
            c=min(len(veg_),len(ut),int(xf*SR)); per=SR/hz(alap); proba=.095*SR+np.arange(0,per*1.05,3)
            tol=max(proba,key=lambda p: float(np.dot(np.interp(p+ut[:c],np.arange(len(x)),x),veg_[:c])))
        # Ha a hang hosszabb a felvételnél, a kitartott részén ingázik oda-vissza.
        hol=tol+ut; lo,hi=.9*SR,len(x)-.12*SR; tul=np.mod(hol-lo,2*(hi-lo)); hol=np.where(hol<hi,hol,lo+np.where(tul<hi-lo,tul,2*(hi-lo)-tul))
        z=np.interp(hol,np.arange(len(x)),x); L=len(z)
        be=int((xf if kotve[k] else .003)*SR); z[:be]*=np.linspace(0,1,be); veg_=None
        if kov and hangok[k+1][0]-(a+d)<.03:
            ki=int((xf if kotve[k+1] else .012)*SR); veg_=z[L-ki:].copy(); z[L-ki:]*=np.linspace(1,0,ki)
        else: ki=min(L,int(.035*SR)); z[L-ki:]*=np.linspace(1,0,ki)
        y[i:j]+=z
    if atnyul:                                    # a felvételek saját erőhullámzását kisimítja, hogy a hang egyenletesen énekeljen
        from scipy.signal import filtfilt
        b_,a_=butter(1,9,fs=SR); k_=np.sqrt(np.maximum(filtfilt(b_,a_,y**2),0))+1e-9; sz=simaero>.15; kozep=np.median(k_[:n][sz]); y=y*np.clip(kozep/k_,.45,2.2)**.85
    y=y[:n]*simaero*10
    # Halkan sötétebb, erősen fényesebb; a morgás a torokból jön.
    f=np.clip((simaero-.35)/.6,0,1)*.75+.25; y=y*f+sosfilt(butter(1,1500,fs=SR,output='sos'),y)*(1-f)
    if morog.any(): r=np.sin(2*np.pi*np.cumsum(62+6*sima(rm.standard_normal(n),8)*20)/SR); y=y*(1+.38*morog*r)
    y=np.tanh(y*(.75+.5*morog))/.75
    if levego:
        l=LEVEGO[int(rm.integers(len(LEVEGO)))]; l=l[:int(min(elo-.03,.3)*SR)]*np.linspace(0,1,int(min(elo-.03,.3)*SR))[:len(l)]; i=o-len(l)-int(.02*SR); y[max(0,i):max(0,i)+len(l)]+=l*levego
    return y*env(n,.002,.03),elo
