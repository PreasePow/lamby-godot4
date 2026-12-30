"""A bolt zenéjéből kiírja, melyik zenész mikor mit csinál: ebből mozog a zenekar. Nem találgat: a make_bolt.py valódi eseményeit naplózza.
Futtatás: python3 kotta.py   ->  godot/adat.json (kb. fél perc)"""
import json,os,sys,tempfile,numpy as np
ITT=os.path.dirname(os.path.abspath(__file__)); BOLT=os.path.abspath(ITT+'/../shop_music/make_bolt.py'); s=open(BOLT).read()
for mit,mire in (
    ("def put(k,y,t,g=1.0,pan=0.0,r=None):","NAPLO=[]; _c={}\ndef put(k,y,t,g=1.0,pan=0.0,r=None):"),
    ("    i=int(t*SR)\n    if y.ndim==1: a=(pan+1)","    NAPLO.append([k,float(t),float(g),_c.get(k,_c.get('rr','')),len(y)/SR])\n    i=int(t*SR)\n    if y.ndim==1: a=(pan+1)"),
    ("def rr(nev):\n","def rr(nev):\n    _c['rr']=nev\n"),
    ("put('sepru',s[a:a+L]","_c['rr']='simit'; put('sepru',s[a:a+L]"),
    ("def bogo(t,m,d,g=1.0,cs=0.0,tompa=False,vib=0.0,cst=.045):\n","def bogo(t,m,d,g=1.0,cs=0.0,tompa=False,vib=0.0,cst=.045):\n    _c['bogo']=[int(m),float(d)]\n"),
    ("def heg(b,q,m,g=1.0):\n","def heg(b,q,m,g=1.0):\n    _c['hegedu']=[int(m),.3]\n"),
    ("def mar(t,m,g):\n","def mar(t,m,g):\n    _c['marimba']=[int(m),float(g)]\n"),
    ("def zong(t,k,d,g=1.0,dy=1,pan=0.0):\n","def zong(t,k,d,g=1.0,dy=1,pan=0.0):\n    _c['zongora']=[int(k),float(d)]\n")):
    assert s.count(mit)==1,('a make_bolt.py megváltozott, itt kell igazítani:',mit); s=s.replace(mit,mire)
with tempfile.TemporaryDirectory() as d:
    sys.argv=[BOLT,d]; ns={'__file__':BOLT,'__name__':'__main__'}; ki=os.getcwd(); exec(compile(s,BOLT,'exec'),ns); os.chdir(ki)
    L=sorted(ns['NAPLO'],key=lambda e:e[1]); K=json.load(open(d+'/kotta.json')); SR=ns['SR']; A={}
    cin=[]                                                          # a kendős cintányér hangereje másodpercenként 30-szor
    x=np.zeros(K['N'],'f4')
    for r in 'EH':
        if f'{r}_cint' in K['savok']: i=K['savok'][f'{r}_cint'][0]; y=np.load(f'{d}/sav_{r}_cint.npy').mean(1); x[i:i+len(y)]+=y
r3=lambda *a: [round(float(v),4 if n==0 else 3) if not isinstance(v,int) else v for n,v in enumerate(a)]
for k in ('szax','trombita','klarinet','harsona','tuba','kfag'): A[k]=[[round(a,3),round(b,3),int(m)] for a,b,m in sorted(K['kotta'][k])]
for k in ('bogo','marimba','hegedu','zongora'): A[k]=[r3(t,c[1],c[0]) for b,t,g,c,h in L if b==k]
for nev,busz,mi in (('simit','sepru','simit'),('pergo','sepru','pergo'),('ride','sepru','ride'),('lab','sepru','lab'),('dob','sepru','labdob'),('taps','sepru','csattan'),('nagydob','utos','nagydob'),('fadob','utos','fadob'),('ullo','utos','ullo'),('vasdob','utos','vasdob')):
    A[nev]=[r3(t,g) for b,t,g,c,h in L if b==busz and (c==mi or mi in('pergo','ride') and c.startswith(mi)) and not (mi=='csattan' and t<100)]
A['ora']=[r3(t,g) for b,t,g,c,h in L if b=='ora' and h<1]; A['csengo']=[r3(t,g) for b,t,g,c,h in L if b=='ora' and h>=1]
q=SR//30; e=np.sqrt(np.array([(x[i:i+q]**2).mean() for i in range(0,len(x)-q,q)])); A['cint']=[round(float(v),3) for v in e/e.max()]
A['utem']=[round(v,3) for v in K['utem']]
if __name__=='__main__': json.dump(A,open(ITT+'/godot/adat.json','w'),separators=(',',':')); print({k:len(v) for k,v in A.items()})
