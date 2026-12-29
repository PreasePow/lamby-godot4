# erős, hangolt lábdob minden negyeden ("dum-dum-dum-dum"), és a mély részben füstös tenorszaxofon
rk=np.random.default_rng(8)                       # saját véletlen, így a többi hangszer nem változik
def labdob(a=1.0):
    n=int(.44*SR); t=np.arange(n)/SR
    sub=np.sin(2*np.pi*np.cumsum(50+120*np.exp(-t*42))/SR)*np.exp(-t*7.5)          # a mély ütés
    dum=np.sin(2*np.pi*np.cumsum(132+330*np.exp(-t*30))/SR)*np.exp(-t*15)          # a "dum" hangja: 300 Hz fölül csúszik 130-ra
    click=sosfilt(butter(2,[1600,7000],'band',fs=SR,output='sos'),rk.standard_normal(n))*np.exp(-t*330)
    return np.tanh((sub*1.15+dum*.62+click*.55)*2.3)*a*env(n,.0006,.05)
# Tenorszaxofon, egy levegővel végigfújt dallamívek: a hangok egymásba csúsznak, alulról érkeznek, a hosszúak később kezdenek
# rezegni. Felhangonként rakja össze: halkan sötét és levegős, erősebben kinyílik és kicsit megreszelődik.
# Hangonként kérhető: rip = mélyről felrántja, bend = alulról húzza be, fall = a végén lezuhan, growl = belemorog, shake = gyorsan rázza.
def sax_line(notes,at0):
    end=max(x[0]+x[1] for x in notes)-at0; n=int((end+.35)*SR); t=np.arange(n)/SR
    m=np.zeros(n); loud=np.zeros(n); vib=np.zeros(n); puff=np.zeros(n); growl=np.zeros(n); shake=np.zeros(n); sung=0
    for k,(a,d,note,g,fx) in enumerate(notes):
        i=int((a-at0)*SR); joined=k>0 and a-(notes[k-1][0]+notes[k-1][1])<.05
        tail=n if k==len(notes)-1 else int((notes[k+1][0]-at0)*SR); u=np.arange(tail-i)/SR
        # Kötve az előző hangról csúszik át, frissen fújva alulról érkezik.
        m[i:tail]=note+((sung-note)*np.exp(-u*(56 if abs(sung-note)<4 else 36)) if joined else -1.2*np.exp(-u*24))
        if 'rip' in fx: m[i:tail]-=9*np.exp(-(u/.055)**1.6)
        if 'bend' in fx: m[i:tail]-=1.8*np.exp(-(u/.13)**2)
        if 'fall' in fx: m[i:tail]-=7*np.clip((u-d+.16)/.3,0,1.3)**1.7
        if 'growl' in fx: growl[i:tail]=np.clip(u/.05,0,1)
        if 'shake' in fx: shake[i:tail]=np.clip((u-.12)/.12,0,1)
        hold=np.clip((u-.26)/.4,0,1)*(d>.4)*('shake' not in fx); vib[i:tail]=hold
        e=(1-np.exp(-u/(.024 if joined else .018)))*(.86+.14*np.clip(u/max(d*.45,.05),0,1))*np.exp(-np.clip(u-d*.8,0,None)*(1.2 if d>.4 else .3))
        if joined: e=np.maximum(e,(.25 if note==sung else .72)*loud[i-1]/g*np.exp(-u*(60 if note==sung else 38)))   # a kötött hangokat is érinti a nyelvével, az ismételtet élesen
        rest=k==len(notes)-1 or notes[k+1][0]-(a+d)>.05
        if rest:                                        # ív vége: lejjebb hajlik és elfogy a levegő
            off=np.clip((u-d+.1)/.24,0,1); e=e*(1-off)**1.6; m[i:tail]-=.9*off*(d>.3)
        loud[i:tail]=e*g; puff[i:tail]+=np.exp(-u*(24 if joined else 14))*(.5 if joined else 1.0)*g*(1 if not rest else (u<d))
        sung=note
    smooth=lambda x,f: sosfilt(butter(1,f,fs=SR,output='sos'),x)
    loud=np.clip(smooth(loud,34),0,1.3); wob=np.sin(2*np.pi*np.cumsum(4.7+.5*np.sin(t*.9))/SR)*vib
    growl=smooth(growl,18); m=m+2.0*shake*(.5+.5*np.tanh(3*np.sin(2*np.pi*7.4*t)))
    f=hz(m+.24*wob+.06*smooth(rk.standard_normal(n),5)*9); p=np.cumsum(f)/SR
    push=np.clip(loud*(1+.16*wob),0,1.3)
    y=np.zeros(n)
    for h in range(1,27):                               # a tenor testének rezonanciái fölött fújáserőtől függően nyílnak a felhangok
        fh=f*h; body=.55+1.25*np.exp(-((np.log2(fh/430))/.62)**2)+.7*np.exp(-((np.log2(fh/1050))/.34)**2)+.42*np.exp(-((np.log2(fh/2500))/.3)**2)
        fall=np.exp(-(h-1)*(.62-.36*np.clip(push,0,1)))*(1.25 if h==2 else 1.0)*(fh<9000)
        y+=body*fall*np.sin(2*np.pi*h*p+1.7*np.sin(h*2.1)+.05*h*smooth(rk.standard_normal(n),9)*3)
    air=sosfilt(butter(2,[700,4800],'band',fs=SR,output='sos'),rk.standard_normal(n))
    y=y*push+air*(.55*puff+.2*np.sqrt(np.clip(push,0,1)))*(.75+.25*np.sin(2*np.pi*p))
    rasp=np.sin(2*np.pi*np.cumsum(36+5*smooth(rk.standard_normal(n),6)*6)/SR)       # a torokhang
    y*=1+.1*np.clip(push-.75,0,1)*np.sin(2*np.pi*27*t)+.55*growl*rasp
    y+=.1*growl*push*sosfilt(butter(2,[1200,6000],'band',fs=SR,output='sos'),rk.standard_normal(n))*(1+rasp)
    return np.tanh(y*.62*(1+.7*growl))/(1+.25*growl)*env(n,.004,.05)

# lábdob: a bevezető végén közeledik, aztán végig minden negyeden
beats=[(b,s,.45+.13*(b-2)+.03*s/4) for b in (2,3) for s in (0,4,8,12)]
beats+=[(b,s,1.0 if s%8==0 else .94) for b in range(4,28) for s in (0,4,8,12) if not (b%4==3 and s==12)]
beats+=[(b,s,.9 if s%8==0 else .8) for b in range(28,43) for s in (0,4,8,12)]+[(43,s,.9+.02*s) for s in (0,4,8,10,12,14)]
for b,s,g in beats: put('beat',labdob(),T(b,s),0,g)

def phrase(notes):                                  # (ütem, lépés, hossz lépésben, hang, erő); egy hívás = egy levegő
    played=[(T(b,s)-.006,(T(b,s+l)-T(b,s))*(.995 if l>1 else .9),m,g[0] if g else .85,g[1] if len(g)>1 else '') for b,s,l,m,*g in notes]
    # A kör a 42. ütemnél ér véget, onnan a befejezés szól: egy ív sem lóghat át rajta, különben ott elhallgatna.
    assert not played[0][0]<T(42,0)-.02<played[-1][0]+played[-1][1]-.03,(notes[0],'átlóg a 42. ütemen')
    put('sax',sax_line(played,played[0][0]),played[0][0])
# A szóló a zene legelejének (a hegedű) témájából nő ki: három lelépő hang – cikcakkozó futam – válasz – ugrás fel a magas hangra.
# Négyszer kerül sorra, és körről körre merészebb: felrántott hangok, morgás, oktávugrások, mély böffenés, végül a futam dupla tempóban.
Z=lambda st,hangok,l=1: [(st+k*l,l,m) for k,m in enumerate(hangok)]
SOLO={28:[(0,2,63,'rip'),(2,1,61),(3,1,61),(4,3,59,'bend'),(9,1,66),(10,3,71,'growl'),(13,1,68),(14,1,66)],
 29:[(0,2,66),(2,2,68),(4,2,64),(6,2,66)]+Z(8,[63,64,63,61,63,64,66,67]),
 30:[(0,2,68,'rip'),(2,2,71),(4,2,66),(6,2,68),(8,5,63,'growl fall')],
 31:[(0,2,59),(2,1,57),(3,3,59,'bend'),(6,1,64),(7,1,68),(8,3,76,'rip growl'),(11,1,73),(12,2,71),(14,1,68),(15,.8,64)],
 32:[(0,2,63,'rip'),(2,1,61),(3,1,63),(4,2.5,61,'fall'),(8,2,75,'rip'),(10,1,73),(11,1,75),(12,2.5,73,'growl fall')],
 33:[(0,2,68),(2,2,69),(4,2,66),(6,2,68)]+Z(8,[64,66,67,68,71,73,76,78]),
 34:[(0,4,81,'growl shake'),(4,2,78),(6,2,76),(8,2,73),(10,1,72),(11,1,71),(12,2.5,69,'fall')],
 35:[(0,2,61),(2,1,59),(3,3,61,'bend'),(6,1,64),(7,1,69),(8,3,76,'rip'),(11,1,73),(12,1,71),(13,1,73),(14,1.6,69)],
 36:[(0,1,76,'growl'),(1,1,76,'growl'),(2,1,75),(3,2.4,73,'growl fall'),(7,1,64),(8,1,64),(9,1,63),(10,2.4,61,'fall'),(14,1,76),(15,1,78)],
 37:[(0,2,81,'growl'),(2,2,83),(4,2,80),(6,2,81),(8,2,78),(10,2,80),(12,2,76),(14,1.6,78)],
 38:[(0,2,61,'growl'),(2,2,63),(4,2,59),(6,2,61),(8,3.6,54,'growl bend'),(13,1,61),(14,1,66),(15,1,69)],
 39:[(0,2,73,'rip'),(2,1,71),(3,3,73,'growl'),(7,1,75),(8,3,80,'rip growl'),(11,1,78),(12,2,76),(14,1,75),(15,.8,73)],
 40:[(0,6,85,'rip growl shake'),(6,2,83),(8,2,80),(10,1,78),(11,1,76),(12,1,75),(13,1,76),(14,1.6,73)],
 41:Z(0,[76,78,75,76,73,75,71,73,69,71,68,69,66,68,64])+[(15,.8,66)],
 42:[(0,2,69,'rip'),(2,2,71),(4,2,66),(6,2,69),(8,4,78,'growl shake'),(12,1,76),(13,1,73),(14,1,71),(15,1,69)],
 43:[(0,2,71),(2,1,69),(3,7,83,'rip growl shake fall')]}
IVEK=[]; row=[]                                    # az IVEK-hez igazodik a trombita (trombita.py)
def lefuj():
    global row
    if row: phrase(row); IVEK.append([(b*16+int(st),max(1,int(np.ceil(l))),m) for b,st,l,m,*_ in row])
    row=[]
for bar,hangok in SOLO.items():
    for st,l,m,*fx in hangok:
        if row and ((bar-row[-1][0])*16+st-row[-1][1]-row[-1][2]>=1.4 or (bar,st)==(42,0)): lefuj()
        row.append((bar,st,l,m,(1.12 if m>=76 else .96)*(1.1 if st%8==0 else 1.0 if st%4==0 or l>2 else .88),' '.join(fx)))
lefuj()
