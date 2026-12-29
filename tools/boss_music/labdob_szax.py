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
def sax_line(notes,at0):
    end=max(a+d for a,d,_,_ in notes)-at0; n=int((end+.35)*SR); t=np.arange(n)/SR
    m=np.zeros(n); loud=np.zeros(n); vib=np.zeros(n); puff=np.zeros(n); sung=0
    for k,(a,d,note,g) in enumerate(notes):
        i=int((a-at0)*SR); joined=k>0 and a-(notes[k-1][0]+notes[k-1][1])<.05
        tail=n if k==len(notes)-1 else int((notes[k+1][0]-at0)*SR); u=np.arange(tail-i)/SR
        # Kötve az előző hangról csúszik át, frissen fújva alulról érkezik.
        m[i:tail]=note+((sung-note)*np.exp(-u*(56 if abs(sung-note)<4 else 36)) if joined else -1.2*np.exp(-u*24))
        hold=np.clip((u-.26)/.4,0,1)*(d>.4); vib[i:tail]=hold
        e=(1-np.exp(-u/(.024 if joined else .018)))*(.86+.14*np.clip(u/max(d*.45,.05),0,1))*np.exp(-np.clip(u-d*.8,0,None)*(1.2 if d>.4 else .3))
        if joined: e=np.maximum(e,.72*loud[i-1]/g*np.exp(-u*38))   # a kötött hangokat is érinti a nyelvével, ettől lesz ritmusa
        rest=k==len(notes)-1 or notes[k+1][0]-(a+d)>.05
        if rest:                                        # ív vége: lejjebb hajlik és elfogy a levegő
            off=np.clip((u-d+.1)/.24,0,1); e=e*(1-off)**1.6; m[i:tail]-=.9*off*(d>.3)
        loud[i:tail]=e*g; puff[i:tail]+=np.exp(-u*(24 if joined else 14))*(.5 if joined else 1.0)*g*(1 if not rest else (u<d))
        sung=note
    smooth=lambda x,f: sosfilt(butter(1,f,fs=SR,output='sos'),x)
    loud=np.clip(smooth(loud,34),0,1.3); wob=np.sin(2*np.pi*np.cumsum(4.7+.5*np.sin(t*.9))/SR)*vib
    f=hz(m+.24*wob+.06*smooth(rk.standard_normal(n),5)*9); p=np.cumsum(f)/SR
    push=np.clip(loud*(1+.16*wob),0,1.3)
    y=np.zeros(n)
    for h in range(1,27):                               # a tenor testének rezonanciái fölött fújáserőtől függően nyílnak a felhangok
        fh=f*h; body=.55+1.25*np.exp(-((np.log2(fh/430))/.62)**2)+.7*np.exp(-((np.log2(fh/1050))/.34)**2)+.42*np.exp(-((np.log2(fh/2500))/.3)**2)
        fall=np.exp(-(h-1)*(.62-.36*np.clip(push,0,1)))*(1.25 if h==2 else 1.0)*(fh<9000)
        y+=body*fall*np.sin(2*np.pi*h*p+1.7*np.sin(h*2.1)+.05*h*smooth(rk.standard_normal(n),9)*3)
    air=sosfilt(butter(2,[700,4800],'band',fs=SR,output='sos'),rk.standard_normal(n))
    y=y*push+air*(.55*puff+.2*np.sqrt(np.clip(push,0,1)))*(.75+.25*np.sin(2*np.pi*p))
    y*=1+.1*np.clip(push-.75,0,1)*np.sin(2*np.pi*27*t)
    return np.tanh(y*.62)*env(n,.004,.05)

# lábdob: a bevezető végén közeledik, aztán végig minden negyeden
beats=[(b,s,.45+.13*(b-2)+.03*s/4) for b in (2,3) for s in (0,4,8,12)]
beats+=[(b,s,1.0 if s%8==0 else .94) for b in range(4,28) for s in (0,4,8,12) if not (b%4==3 and s==12)]
beats+=[(b,s,.9 if s%8==0 else .8) for b in range(28,43) for s in (0,4,8,12)]+[(43,s,.9+.02*s) for s in (0,4,8,10,12,14)]
for b,s,g in beats: put('beat',labdob(),T(b,s),0,g)

def phrase(notes):                                  # (ütem, lépés, hossz lépésben, hang, erő); egy hívás = egy levegő
    played=[(T(b,s)-.006,(T(b,s+l)-T(b,s))*(.995 if l>1 else .9),m,g[0] if g else .85) for b,s,l,m,*g in notes]
    # A kör a 42. ütemnél ér véget, onnan a befejezés szól: egy ív sem lóghat át rajta, különben ott elhallgatna.
    assert not played[0][0]<T(42,0)-.02<played[-1][0]+played[-1][1]-.03,(notes[0],'átlóg a 42. ütemen')
    put('sax',sax_line(played,played[0][0]),played[0][0])
# A dúdolt dallam díszítve, kétszeres tempóban, pontosan a dob rácsán: végigfújja, aztán a legszebb ívei még egyszer visszajönnek.
IV={'A':[(54,1),(56,1),(59,6),(57,1),(61,1),(66,2),(68,4)],'A2':[(66,1),(64,1),(63,2),(59,4)],
 'B':[(56,1),(59,1),(63,1),(64,5),(66,1),(64,2),(63,2),(62,1),(61,5)],'C':[(56,1),(61,1),(68,3),(67,1),(66,4)],
 'D':[(64,1),(66,1),(68,3),(69,4),(71,1),(73,3),(71,1),(69,4)],'E':[(64,1),(66,1),(68,2),(69,2),(73,3),(71,1),(69,4),(66,4)],
 'F':[(68,2),(66,3),(65,1),(64,5)],'G':[(56,1),(59,1),(63,1),(61,3),(63,1),(64,1),(63,2),(61,4)],
 'H':[(59,2),(66,1),(68,3),(64,4)],'I':[(69,3),(68,2),(67,1),(66,2),(64,2),(63,4)],
 'VEGE':[(69,4),(68,3),(67,1),(66,4),(64,4),(63,8)]}
IVEK=[]                                            # ezekhez igazodik a trombita (trombita.py)
for name,bar,st in [('A',28,6),('A2',29,10),('B',30,5),('C',31,10),('D',32,6),('E',33,10),('F',34,14),('G',35,13),('H',36,14),('I',37,12),
                    ('A',38,14),('D',40,2),('A2',41,6),('VEGE',42,0)]:
    row=[]
    for m,l in IV[name]:
        row.append((bar,st,l,m,(1.05 if m>=73 else .8 if m<58 else .93)*(1.08 if st%4==0 else .96))); st+=l
    phrase(row); IVEK.append([(b*16+q,l,m) for b,q,l,m,_ in row])
