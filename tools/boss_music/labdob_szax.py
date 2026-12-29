# erős, hangolt lábdob minden negyeden ("dum-dum-dum-dum"), és a mély részben tenorszaxofon, valódi felvett hangokból (mintas.py)
rk=np.random.default_rng(8)                       # saját véletlen, így a többi hangszer nem változik
def labdob(a=1.0):
    n=int(.44*SR); t=np.arange(n)/SR
    sub=np.sin(2*np.pi*np.cumsum(50+120*np.exp(-t*42))/SR)*np.exp(-t*7.5)          # a mély ütés
    dum=np.sin(2*np.pi*np.cumsum(132+330*np.exp(-t*30))/SR)*np.exp(-t*15)          # a "dum" hangja: 300 Hz fölül csúszik 130-ra
    click=sosfilt(butter(2,[1600,7000],'band',fs=SR,output='sos'),rk.standard_normal(n))*np.exp(-t*330)
    return np.tanh((sub*1.15+dum*.62+click*.55)*2.3)*a*env(n,.0006,.05)
# lábdob: a bevezető végén közeledik, aztán végig minden negyeden
beats=[(b,s,.45+.13*(b-2)+.03*s/4) for b in (2,3) for s in (0,4,8,12)]
beats+=[(b,s,1.0 if s%8==0 else .94) for b in range(4,28) for s in (0,4,8,12) if not (b%4==3 and s==12)]
beats+=[(b,s,.9 if s%8==0 else .8) for b in range(28,43) for s in (0,4,8,12)]+[(43,s,.9+.02*s) for s in (0,4,8,10,12,14)]
for b,s,g in beats: put('beat',labdob(),T(b,s),0,g)

TEN_F,TEN_P=bank('ten_f'),bank('ten_p')
def phrase(notes):                                  # (ütem, lépés, hossz lépésben, hang, erő, díszek); egy hívás = egy levegő
    played=[(T(b,s)+rk.normal(.004,.005),(T(b,s+l)-T(b,s))*(1.0 if 'ny' not in ' '.join(x) else .9),m,g,' '.join(x)) for b,s,l,m,g,*x in notes]
    # A kör a 42. ütemnél ér véget, onnan a befejezés szól: egy ív sem lóghat át rajta, különben ott elhallgatna.
    assert not played[0][0]<T(42,0)-.02<played[-1][0]+played[-1][1]-.03,(notes[0],'átlóg a 42. ütemen')
    a0=played[0][0]; ki,elo=fujas([(a-a0,(played[k+1][0]-a if k+1<len(played) and played[k+1][0]-a-d<.03 else d),m,g,fx,0) for k,(a,d,m,g,fx) in enumerate(played)],TEN_P,TEN_F,levego=.05)
    put('sax',ki,a0-elo)
# Amit a jó szólókból tanultam: énekelhető téma kevés hanggal, utána levegő; ugyanaz a fordulat visszatér, mindig egy kicsit másképp;
# a legmagasabb hang egyszer jön, és oda vezet minden; a végén visszaérünk a kezdő három hanghoz.
SOLO=[ # 1. kör: a zene elejének témája, egyszerűen
 (28,[(0,2,63,.8,'bend'),(2,2,61,.72),(4,6,59,.8,'ki')]),
 (29,[(0,2,66,.8),(2,2,68,.85),(4,2,64,.74),(6,2,66,.78),(8,2,63,.72),(10,2,64,.76),(12,2,61,.7),(14,2,63,.74)]),
 (30,[(0,2,61,.72),(2,2,63,.8),(4,2,59,.7),(6,2,61,.74),(8,6,63,.82,'ki')]),
 (31,[(6,2,68,.74),(8,3,73,.92,'bend'),(11,1,71,.78),(12,2,71,.8,'ny'),(14,1.5,64,.74,'ki')]),
 # 2. kör: ugyanaz, válasszal, és fölfelé nyit
 (32,[(0,2,63,.82,'bend'),(2,2,61,.74),(4,4,59,.8,'ki'),(10,1,64,.7),(11,1,66,.76)]),
 (33,[(0,2,68,.9),(2,2,69,.92),(4,2,66,.78),(6,2,68,.84),(8,2,64,.76),(10,2,66,.8),(12,2,63,.74),(14,2,64,.8)]),
 (34,[(0,2,69,.9),(2,2,71,.94),(4,2,66,.8),(6,2,69,.86),(8,7,73,1.0,'bend ki')]),
 (35,[(4,2,69,.8),(6,2,71,.86),(8,4,73,.96),(12,2,71,.84),(14,1.5,69,.8,'ki')]),
 # 3. kör: egy rövid, háromhangos hívás, lépcsőnként lejjebb, köztük csend
 (36,[(0,3,76,1.02,'rip'),(3,1,73,.84),(4,6,69,.9,'ki')]),
 (37,[(0,3,73,.96,'bend'),(3,1,69,.8),(4,6,66,.86,'ki')]),
 (38,[(0,3,69,.9,'bend'),(3,1,66,.76),(4,5,61,.8,'ki'),(12,2,61,.72),(14,2,63,.78)]),
 (39,[(0,2,64,.8),(2,2,66,.82),(4,2,68,.86),(6,2,69,.88),(8,2,71,.92),(10,2,73,.96),(12,2,71,.9),(14,2,73,.98)]),
 # 4. kör: a csúcs, egyetlen hosszú hang, aztán a téma futama lefelé és a kezdő három hang
 (40,[(0,11,76,1.1,'bend morog'),(11,1,75,.94),(12,2,73,.92),(14,2,71,.88)]),
 (41,[(0,2,71,.9),(2,2,73,.94),(4,2,69,.84),(6,2,71,.88),(8,2,68,.8),(10,2,69,.84),(12,2,66,.76),(14,1.5,68,.8,'ki')]),
 (42,[(0,2,69,.88,'bend'),(2,2,71,.92),(4,2,66,.8),(6,2,69,.84),(8,5,66,.82,'ki')]),
 (43,[(0,2,63,.8,'bend'),(2,2,61,.72),(4,8,59,.78,'ki')])]
IVEK=[]; row=[]                                    # az IVEK-hez igazodik a trombita (trombita.py)
def lefuj():
    global row
    if row: phrase(row); IVEK.append([(b*16+int(st),max(1,int(np.ceil(l))),m) for b,st,l,m,*_ in row])
    row=[]
for bar,hangok in SOLO:
    for h in hangok:
        if row and ((bar-row[-1][0])*16+h[0]-row[-1][1]-row[-1][2]>=1.4 or (bar,h[0])==(42,0)): lefuj()
        row.append((bar,*h))
lefuj()
