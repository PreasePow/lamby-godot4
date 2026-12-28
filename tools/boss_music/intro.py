import ast,numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt,iirpeak,lfilter,fftconvolve
SR=44100; rng=np.random.default_rng(5)
# a hangszerek a boss zene scriptjéből jönnek
src=open('make_boss.py').read(); tree=ast.parse(src)
keep=[]
for n in tree.body:
    names=[t.id for t in getattr(n,'targets',[]) if isinstance(t,ast.Name)]
    if isinstance(n,ast.FunctionDef) and n.name not in ('put','T','theme'): keep.append(n)
    elif any(x in ('_hi','_lo','_pr','VLN','VLA','VLC') for x in names): keep.append(n)
exec(compile(ast.Module(body=keep,type_ignores=[]),'fn','exec'))
BEAT=0.6; S=BEAT/4; BAR=4*BEAT; LEN=int(25*SR); FIGHT=9*BAR
bus={}
def put(name,sig,at,az=0,g=1.0):
    b=bus.setdefault(name,np.zeros((LEN,2))); y=place(sig,az)*g; i=int(at*SR); y=y[:LEN-i]; b[i:i+len(y)]+=y
# lágy alap: tartott vonósok, ritka basszus és ukulele
CH=[(37,[61,64,68]),(33,[61,64,69]),(35,[59,63,66]),(32,[59,63,68])]
for bar in range(8):
    root,ch=CH[bar%4]; t=bar*BAR
    put('vlc',bowed(ch[0]-12,BAR*.98,*VLC),t,-40); put('vla',bowed(ch[1],BAR*.98,*VLA),t,70); put('vla',bowed(ch[2],BAR*.98,*VLA),t+.012,-70)
    put('bass',bassn(root,BEAT*1.8),t); put('bass',bassn(root+7,BEAT*.9),t+2.5*BEAT)
    for beat in (1,3):
        for j,m in enumerate(ch): put('uke',pluck(m,.9,.35),t+beat*BEAT+j*.04,90 if beat==1 else -90)
# a boss téma lassan, steelgitáron, majd halkan hegedűn
for beat,dur,m in [(4,1,68),(5,1,69),(6,2,66),(8,1,68),(9,1,64),(10,2,66),(12,1,63),(13,1,64),(14,2,61),(16,1,63),(17,1,59),(18,2,61),(20,4,59)]:
    put('steel',steel(m,dur*BEAT*.95),beat*BEAT,40); put('vln',bowed(m,dur*BEAT*.95,*VLN),beat*BEAT,-30,.45)
# bugyborékolás: 3 mp, csend, 2 mp, csend
for a,b in ((0,3),(6,8)):
    t=a
    while t<b-.15:
        put('bub',bubble(rng.uniform(130,420),rng.uniform(.06,.14)),t,90 if rng.random()<.5 else -90,rng.uniform(.5,1)); t+=rng.uniform(.04,.12)
# mezítlábas, vizes lépések, ahogy kisétál (10–15 mp), egyre közelebbről
def slap(g):
    t=np.arange(int(.22*SR))/SR
    return (noise(.22,120,900,26)*.9+np.sin(2*np.pi*(52+40*np.exp(-t*30))*t)*np.exp(-t*16)*1.2)*g
for i in range(9): put('slap',slap(.35+i*.08),10+i*BEAT,-25 if i%2 else 25)
# körülnéz: kérdő hang balról, majd jobbról
for t,az,m in ((15.6,-90,(61,68)),(17.4,90,(63,69))):
    put('steel',steel(m[0],.4),t,az,1.2); put('steel',steel(m[1],.9),t+.4,az,1.2)
# négy hatalmas trappolás, egyre erősebben
for i in range(4):
    t=8*BAR+i*BEAT; g=.55+.15*i
    put('kick',kick(1.0),t,0,g); put('kick',kick(1.0),t+.012,0,g*.6); put('slap',slap(1.0),t,0,g); put('tom',tom(32),t,0,g)
level={'vlc':.1,'vla':.07,'bass':.16,'uke':.12,'steel':.17,'vln':.12,'bub':.06,'slap':.2,'kick':.42,'tom':.2}
ir=rng.standard_normal((int(2.4*SR),2))*np.exp(-np.arange(int(2.4*SR))/SR*2.8)[:,None]
ir=sosfilt(butter(2,4500,fs=SR,output='sos'),ir,axis=0); ir/=np.sqrt((ir**2).sum(0))
mix=np.zeros((LEN,2))
for k,v in bus.items():
    v=v/np.percentile(np.abs(v[np.abs(v).max(1)>1e-4]),99.5)*level[k]
    if k not in ('bub','slap','kick','tom'):     # csak a zene: halk, 15 mp-től visszaerősödik
        v=v*(10**(np.interp(np.arange(LEN)/SR,[0,15,19.2],[-9,-9,0])/20))[:,None]
    mix+=v
    if k not in ('bass','kick'):
        for c in (0,1): mix[:,c]+=fftconvolve(v[:,c],ir[:,c])[:LEN]*.22
mix=sosfilt(butter(2,30,'high',fs=SR,output='sos'),mix,axis=0); mix=np.tanh(mix*1.1)
mix*=0.8/np.abs(mix).max()
n=int(FIGHT*SR); intro=mix[:n+int(.25*SR)].copy(); intro[n:]*=np.linspace(1,0,len(intro)-n)[:,None]
sf.write('intro.wav',intro,SR)
# bemutató: a film zenéje, utána a harci zene eleje
boss,_=sf.read('loop.wav'); boss=boss[:int(9*SR)].copy(); boss[-SR:]*=np.linspace(1,0,SR)[:,None]
demo=np.zeros((n+len(boss),2)); demo[:len(intro)]+=intro; demo[n:]+=boss
sf.write('demo.wav',np.clip(demo,-1,1),SR)
db=lambda x: round(float(10*np.log10((x**2).mean()+1e-12)),1)
print('film',round(FIGHT,1),'mp; hangerő film',db(mix[:int(19*SR)]),'harc',db(boss))
