import sys,time; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
import numpy as np, bpy, cairo, math
from sdf import *
from scipy.ndimage import gaussian_filter, map_coordinates
ARG=sys.argv[1:]; OUT=ARG[0]; RX,RY,SPP=int(ARG[1]),int(ARG[2]),int(ARG[3]); DENS=float(ARG[4]); VIEW=ARG[5] if len(ARG)>5 else 'elol'
rng=np.random.default_rng(7); T0=time.time()
lin=lambda c:np.where(np.asarray(c,float)<=.04045,np.asarray(c,float)/12.92,((np.asarray(c,float)+.055)/1.055)**2.4)
B=lambda p:np.stack([p[...,0],-p[...,2],p[...,1]],-1)                 # y fel -> Blender z fel
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
SKIN,FLEECE,INNER=(.975,.905,.84),(.995,.97,.905),(.90,.72,.49); CLOTH,TRIM,HOOF=(.165,.165,.195),(.66,.67,.71),(.52,.37,.36); RED=(.66,.055,.075); PATCH=(.63,.64,.73); INK=(.075,.055,.085); BLOOD=(.52,.03,.045)
def noise(p,s,seed):
    r=np.random.default_rng(seed).standard_normal((40,)*3); r=gaussian_filter(r,.8,mode='wrap'); r/=r.std(); return map_coordinates(r,((p/s)%40).reshape(-1,3).T,order=1,mode='wrap').reshape(p.shape[:-1])
def grad(f,p,e=.05): g=np.stack([f(p+np.eye(3)[i]*e)-f(p-np.eye(3)[i]*e) for i in range(3)],-1); return g/(np.linalg.norm(g,axis=-1,keepdims=True)+1e-9)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); mix=lambda a,b,t:np.asarray(a)+(np.asarray(b)-np.asarray(a))*np.asarray(t)[...,None]
# --- arc-koordináták ---
def ang(q): return np.arctan2(q[...,0],q[...,2]),np.arctan2(q[...,1],np.hypot(q[...,0],q[...,2]))
def onface(a,b,off):
    a,b=np.broadcast_arrays(np.asarray(a,float),np.asarray(b,float)); d=np.stack([np.sin(a)*np.cos(b),np.sin(b),np.cos(a)*np.cos(b)],-1); lo,hi=np.full(a.shape,6.),np.full(a.shape,20.)
    for _ in range(26): m=(lo+hi)/2; inn=skin(d*m[...,None])<0; lo,hi=np.where(inn,m,lo),np.where(inn,hi,m)
    p=d*lo[...,None]; return unhead(p)+headn(p)*np.asarray(off)[...,None]
def headn(q): n=grad(skin,q); c,s=np.cos(TILT),np.sin(TILT); return np.stack([c*n[...,0]-s*n[...,1],s*n[...,0]+c*n[...,1],n[...,2]],-1)
def seg(a,b,P,Q): d=(Q[0]-P[0],Q[1]-P[1]); t=np.clip(((a-P[0])*d[0]+(b-P[1])*d[1])/(d[0]**2+d[1]**2),0,1); return np.hypot(a-P[0]-t*d[0],b-P[1]-t*d[1])
def rrect(x,y,w,h,r): qx,qy=np.abs(x)-w,np.abs(y)-h; return np.hypot(np.maximum(qx,0),np.maximum(qy,0))+np.minimum(np.maximum(qx,qy),0)-r
EYE=(.43,-.05); lid=lambda x:.26-.1*x-.5*x*x
eye_d=lambda a,b:np.maximum((np.hypot((a-EYE[0])/.30,(b-EYE[1])/.36)-1)*.3,b-EYE[1]-lid(a-EYE[0]))
PADC=(-.45,.07); pad_d=lambda a,b:rrect(a-PADC[0],b-PADC[1],.25,.18,.08)
STRAPS=[((-.7,.27),(-1.9,.40)),((-.7,-.11),(-1.0,-.21)),((-.16,-.13),(1.45,-.80)),((1.45,-.80),(2.1,-.95)),((-.2,.27),(.85,1.05)),((-1.0,-.21),(-1.3,-.43)),((-1.3,-.43),(-1.8,-.64)),((-1.8,-.64),(-2.3,-.66))]
# --- anyagok ---
def bsdf(name,col=None,rough=.9,sheen=.3,attr=None,spec=.2,bump=None,sheen_r=.4):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=rough; b.inputs['Sheen Weight'].default_value=sheen; b.inputs['Sheen Roughness'].default_value=sheen_r; b.inputs['Specular IOR Level'].default_value=spec
    if col is not None: b.inputs['Base Color'].default_value=(*lin(col),1)
    if attr: a=nt.nodes.new('ShaderNodeAttribute'); a.attribute_name=attr; nt.links.new(a.outputs['Color'],b.inputs['Base Color'])
    if bump:
        w=nt.nodes.new('ShaderNodeTexNoise'); w.inputs['Scale'].default_value=bump[0]; tc=nt.nodes.new('ShaderNodeTexCoord'); nt.links.new(tc.outputs['Object'],w.inputs['Vector']); u=nt.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value=bump[1]; u.inputs['Distance'].default_value=.12; nt.links.new(w.outputs['Fac'] if 'Fac' in w.outputs else w.outputs[0],u.inputs['Height']); nt.links.new(u.outputs['Normal'],b.inputs['Normal'])
    return m
def mesh(name,v,f,mat,col=None,uv=None,smooth=True):
    me=bpy.data.meshes.new(name); me.from_pydata(B(np.asarray(v)).tolist(),[],np.asarray(f).tolist()); me.update()
    if smooth: me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    if col is not None: a=me.color_attributes.new('szin','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[lin(col),np.ones(len(col))].astype(np.float32).ravel())
    if uv is not None:
        l=me.uv_layers.new(name='uv'); idx=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',idx); l.data.foreach_set('uv',np.asarray(uv,np.float32)[idx].ravel())
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); me.materials.append(mat); return o
FIB=bsdf('szal',attr='szin',rough=.85,sheen=.15,spec=.12); BASE=bsdf('alap',attr='szin',rough=1,sheen=0)
allP,allR,allC,K=[],[],[],7
def fibers(name,colfn,dens,L,rad,curl,lay,avoid=(),keep=None,flow=V(0,-1,.12),clump=0.,dark=.84):
    z=np.load(f'm_{name}.npz'); v,f=z['v'],z['f']; fn=PARTS[name]; v=v-grad(fn,v)*fn(v)[:,None]; mesh(name,v,f,BASE,col=np.clip(colfn(v)*dark,0,1))
    tri=v[f]; ar=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)/2; n=int(ar.sum()*dens*DENS); k=rng.choice(len(f),n,p=ar/ar.sum()); w=rng.dirichlet((1,1,1),n); P=(tri[k]*w[...,None]).sum(1); P-=grad(fn,P)*fn(P)[:,None]; N=grad(fn,P)
    cam=V(-30,36,210)-P; ok=(N*cam).sum(1)/np.linalg.norm(cam,axis=1)>-.45
    for g in avoid: ok&=PARTS[g](P+N*.25)>.05
    if keep is not None: ok&=keep(P)
    P,N=P[ok],N[ok]; n=len(P); ln=L*rng.uniform(.65,1.2,n)*(1+.18*noise(P,2.6,3)); fl=flow+.55*np.stack([noise(P,3.2,s) for s in (11,12,13)],-1)+rng.normal(0,.35,(n,3)); fl-=N*(fl*N).sum(1,keepdims=True); fl/=np.linalg.norm(fl,axis=1,keepdims=True)+1e-9; sd=np.cross(N,fl)
    s=np.linspace(0,1,K)[None,:,None]; l=ln[:,None,None]; ph=rng.uniform(0,6.28,(n,1,1)) if not clump else (noise(P,clump,21)*3)[:,None,None]+rng.normal(0,.5,(n,1,1)); tw=curl*np.array(1.)
    path=P[:,None]+N[:,None]*l*(s*(1-lay*.55)-lay*.35*s*s)+fl[:,None]*l*lay*(s*.5+s*s*.5)+(fl[:,None]*np.cos(ph+s*9.)+sd[:,None]*np.sin(ph+s*9.)-fl[:,None]*np.cos(ph)-sd[:,None]*np.sin(ph))*tw*np.minimum(1,s*2.2)
    c=colfn(P)*rng.normal(1,.055,(n,1))*(1+.05*noise(P,1.7,5))[:,None]; allP.append(path); allR.append(np.broadcast_to(rad*(1-.55*s[...,0]**2),(n,K)).copy()); allC.append(np.clip(c,0,1)); print(name,n,round(time.time()-T0)); return v
const=lambda c:lambda p:np.broadcast_to(np.array(c),p.shape).copy()
def facecol(p):
    q=headp(p); c=const(SKIN)(p); a,b=ang(q); onskin=ear(q)>skin(q)
    for ca,cb in ((-.76,-.50),(.74,-.54)): c=mix(c,(.95,.62,.58),.62*np.exp(-((a-ca)/.23)**2-((b-cb)/.15)**2)*onskin)
    return mix(c,INNER,ss(1.0,-.5,hollow(q))*(np.abs(q[...,0])>10.4))
def facekeep(p):
    q=headp(p); a,b=ang(q); fr=(q[...,2]>-3)&(ear(q)>.15)
    d=np.minimum(eye_d(a,b)+.012,pad_d(a,b)+.015); d=np.minimum(d,seg(a,b,(-.05,-.255),(.05,-.255))-.045); st=np.min([seg(a,b,*s) for s in STRAPS],0)-.036
    return ~(fr&(np.minimum(d,st)<0))
def clothcol(p): 
    c=const(CLOTH)(p); fr=(p[...,2]>5); c=mix(c,TRIM,ss(.62,.42,np.abs(p[...,0]))*fr*1.0); return c
fibers('face',facecol,165,.98,.029,.20,.50,avoid=('wool','scarf'),keep=facekeep)
fibers('wool',const(FLEECE),290,1.25,.027,.30,.42,avoid=('scarf',),clump=1.5)
fibers('torso',clothcol,95,.42,.024,.07,.8,avoid=('scarf','sleeves','legs','face'))
def cuffcol(p):
    s=np.sign(p[...,0]); t=np.empty(p.shape[:-1])
    for k in (-1,1): e=HA(k)-SH(k); m=s==k; t[m]=((p[m]-SH(k))@e)/(e@e)
    return mix(const(CLOTH)(p),TRIM,ss(.80,.83,t))
fibers('sleeves',cuffcol,95,.42,.024,.07,.8,avoid=('scarf','torso','hands'))
fibers('hands',const(SKIN),165,.95,.029,.20,.50,avoid=('sleeves','legs'))
def legcol(p):
    s=np.sign(p[...,0]); t=np.empty(p.shape[:-1]); u=np.empty(p.shape[:-1])
    for k in (-1,1): e=FO(k)-HI(k); m=s==k; t[m]=((p[m]-HI(k))@e)/(e@e); x=np.cross(e/np.linalg.norm(e),V(0,1,0)); c=p[m]-HI(k)-t[m][:,None]*e; u[m]=np.arctan2(c[:,1],(c@x)*(-k)*-1)
    c=const(CLOTH)(p); side=np.abs(np.arctan2(p[...,1]-6.0,(np.abs(p[...,0])-9.6))-.55); c=mix(c,TRIM,ss(.17,.11,side)); return mix(c,TRIM,ss(.60,.63,t))
fibers('legs',legcol,95,.42,.024,.07,.8,avoid=('torso','hoof'))
def hoofcol(p):
    c=const(HOOF)(p); d=99.
    for s in (-1,1): c0=FO(s)+V(.2*s,.5,1.4); d=np.minimum(d,np.where(p[...,1]<c0[1]+1.4,np.abs(p[...,0]-c0[0]),9))
    return mix(c,np.array(HOOF)*.42,ss(.95,.45,d)*(p[...,2]>21))
fibers('hoof',hoofcol,150,.75,.029,.15,.5,avoid=('legs',))
fibers('scarf',const(RED),140,.75,.030,.16,.6,avoid=('face',))
P=np.concatenate(allP); R=np.concatenate(allR); C=np.concatenate(allC); n=len(P); hc=bpy.data.hair_curves.new('bolyh'); hc.add_curves([K]*n); hc.attributes['position'].data.foreach_set('vector',B(P).astype(np.float32).ravel())
(hc.attributes.get('radius') or hc.attributes.new('radius','FLOAT','POINT')).data.foreach_set('value',R.astype(np.float32).ravel()); a=hc.attributes.new('szin','FLOAT_COLOR','CURVE'); a.data.foreach_set('color',np.c_[lin(C),np.ones(n)].astype(np.float32).ravel()); ho=bpy.data.objects.new('bolyh',hc); sc.collection.objects.link(ho); hc.materials.append(FIB); print('szál összesen',n,round(time.time()-T0))
# --- hímzés és filc ---
def disc(fn_edge,ctr,off,nr=26,na=120):
    t=np.linspace(0,2*np.pi,na,endpoint=False); rad=np.zeros(na); lo,hi=np.zeros(na),np.full(na,.7)
    for _ in range(24): m=(lo+hi)/2; i=fn_edge(ctr[0]+np.cos(t)*m,ctr[1]+np.sin(t)*m)<0; lo,hi=np.where(i,m,lo),np.where(i,hi,m)
    s=np.linspace(0,1,nr); a=ctr[0]+np.cos(t)[None]*lo[None]*s[:,None]; b=ctr[1]+np.sin(t)[None]*lo[None]*s[:,None]; v=onface(a,b,off(s)[:,None]*np.ones_like(a)).reshape(-1,3); f=[]
    for i in range(nr-1):
        for j in range(na): k=(j+1)%na; f.append((i*na+j,(i+1)*na+j,(i+1)*na+k,i*na+k))
    return v,f,np.stack([a.ravel(),b.ravel()],-1)
dome=lambda h,lowr:lambda s:lowr+h*np.sqrt(np.clip(1-s**6,0,1))
def image(name,arr):
    im=bpy.data.images.new(name,arr.shape[1],arr.shape[0]); im.pixels.foreach_set(np.dstack([arr[::-1],np.ones(arr.shape[:2])]).astype(np.float32).ravel()); im.pack(); return im
def textured(name,arr,stripes,rough,bump=.5):
    m=bsdf(name,rough=rough,sheen=.05,spec=.5); nt=m.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=image(name,arr); nt.links.new(t.outputs['Color'],nt.nodes['Principled BSDF'].inputs['Base Color']); h=nt.nodes.new('ShaderNodeTexImage'); h.image=image(name+'_b',np.dstack([stripes]*3)); h.image.colorspace_settings.name='Non-Color'; u=nt.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value=bump; u.inputs['Distance'].default_value=.10; nt.links.new(h.outputs['Color'],u.inputs['Height']); nt.links.new(u.outputs['Normal'],nt.nodes['Principled BSDF'].inputs['Normal']); return m
S=1400; gx,gy=np.meshgrid(np.linspace(-.42,.42,S),np.linspace(.42,-.42,S)); wob=gaussian_filter(np.random.default_rng(1).standard_normal((S,S)),(60,6)); wob/=wob.std()
thr=.5+.5*np.sin((gx+.10*gy)*2*np.pi/.0125+wob*.7)
def star(x,y,r): x,y=np.abs(x)/r,np.abs(y)/r; return x**.62+y**.62<1
iris=mix(np.array((.055,.035,.09)),np.array((.36,.19,.55)),ss(-.02,-.34,gy)); iris=mix(iris,np.array((.62,.42,.80)),.75*np.exp(-((gx-.02)/.15)**2-((gy+.27)/.07)**2)); iris*=(.80+.32*thr)[...,None]
wh=star(gx+.085,gy-.075,.125)|star(gx-.12,gy+.085,.082)|(np.hypot(gx-.13,gy-.12)<.026); thr2=.5+.5*np.sin((gy+.2*gx)*2*np.pi/.0115); iris=np.where(wh[...,None],np.array((.97,.965,.94))*(.86+.14*thr2)[...,None],iris)
v,f,uv=disc(eye_d,(EYE[0],EYE[1]-.03),dome(.40,.12)); mesh('szem',v,f,textured('szemhimzes',iris,np.where(wh,.55+.45*thr2,.7*thr),.38),uv=(uv-np.array(EYE)+.42)/.84)
nose_d=lambda a,b:np.maximum((np.sqrt(a*a+.0009)-.10*(b+.27+.075)/.1)*.72,b+.27-.03+a*a*.8)-.048
v,f,uv=disc(nose_d,(0,-.262),dome(.55,.15),14,60); mesh('orr',v,f,textured('orrhimzes',np.array((.10,.065,.13))*(.8+.35*thr)[...,None],thr,.42),uv=(uv-np.array((0,-.27))+.42)/.84)
def tube(P,R,mat,name,sides=10,flat=1.,nrm=None):
    P=np.asarray(P,float); T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); N_=nrm if nrm is not None else np.broadcast_to(V(0,0,1),P.shape); X=np.cross(T,N_); X/=np.linalg.norm(X,axis=1,keepdims=True); Y=np.cross(X,T); t=np.linspace(0,2*np.pi,sides,endpoint=False); R=np.broadcast_to(np.asarray(R,float),(len(P),)); v=P[:,None]+X[:,None]*(np.cos(t)[None,:,None]*R[:,None,None])+Y[:,None]*(np.sin(t)[None,:,None]*R[:,None,None]*flat); f=[]
    for i in range(len(P)-1):
        for j in range(sides): k=(j+1)%sides; f.append((i*sides+j,i*sides+k,(i+1)*sides+k,(i+1)*sides+j))
    f+= [list(range(sides))[::-1],[(len(P)-1)*sides+j for j in range(sides)]]; return mesh(name,v.reshape(-1,3),f,mat) if False else _poly(name,v.reshape(-1,3),f,mat)
def _poly(name,v,f,mat):
    me=bpy.data.meshes.new(name); me.from_pydata(B(v).tolist(),[],[list(map(int,q)) for q in f]); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); me.materials.append(mat); return o
def rope(pts,r,mat,name,off=.5,strands=3,twist=9,taper=None):              # sodrott hímzőfonal
    pts=np.array(pts,float); t=np.r_[0,np.cumsum(np.hypot(*np.diff(pts,axis=0).T))]; n=max(24,int(t[-1]*420)); s=np.linspace(0,t[-1],n); a,b=np.interp(s,t,pts[:,0]),np.interp(s,t,pts[:,1]); C=onface(a,b,np.full(n,off)); q=headp(C); N_=headn(q); T=np.gradient(C,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); X=np.cross(T,N_); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C,axis=0),axis=1))]; tp=np.ones(n) if taper is None else np.interp(s/t[-1],[0,1],taper)
    for k in range(strands): ph=L/r/twist*2*np.pi+k*2*np.pi/strands; tube(C+(X*np.cos(ph)[:,None]+N_*np.sin(ph)[:,None])*(r*.52*tp)[:,None],r*.56*tp,mat,f'{name}{k}',7)
TINK=bsdf('fekete_fonal',INK,.45,.1,spec=.5); TRED=bsdf('piros_fonal',BLOOD,.4,.1,spec=.5); TGREY=bsdf('sotet_fonal',(.23,.22,.29),.5,.1,spec=.4)
x=np.linspace(-.315,.33,26); rope(np.c_[EYE[0]+x,EYE[1]+lid(x)],.36,TINK,'szempilla',.62,taper=(.75,1.15))
for p,q in (((.29,.0),(.45,.12)),((.19,.0),(.30,.145)),((.31,.0),(.50,.015))): rope([(EYE[0]+p[0],EYE[1]+lid(p[0])),(EYE[0]+q[0],EYE[1]+lid(p[0])+q[1])],.27,TINK,'pilla',.62,taper=(1.1,.5))
rope([(.24,.47),(.40,.50),(.57,.47)],.27,TINK,'szemoldok',.55,taper=(1.2,.6)); rope([(-.125,-.53),(0,-.535),(.125,-.53)],.27,TINK,'szaj',.55)
for pts,r in (([(-.62,-.16),(-.625,-.31)],.34),([(-.45,-.16),(-.49,-.38),(-.50,-.50)],.40),([(-.29,-.16),(-.30,-.34)],.32)):
    rope(pts,r,TRED,'csik',.5,taper=(.85,1.1)); a,b=pts[-1]; v,f,_=disc(lambda A,Bb:np.hypot(A-a,Bb-b)-.034,(a,b),dome(.42,.25),8,28); mesh('csepp',v,f,TRED)
FELT=bsdf('filc',PATCH,.95,.5,bump=(5.,.55)); BAND=bsdf('pant',tuple(np.array(PATCH)*.90),.9,.4,bump=(6.,.45))
def ribbon(pts,w,mat,name,off=.62):
    pts=np.array(pts,float); t=np.r_[0,np.cumsum(np.hypot(*np.diff(pts,axis=0).T))]; s=np.linspace(0,t[-1],90); C=onface(np.interp(s,t,pts[:,0]),np.interp(s,t,pts[:,1]),np.full(90,off)); q=headp(C); hid=np.nonzero(np.minimum(ear(q),wool(q))<-.12)[0]; m=max(2,hid[0]) if len(hid) else len(C); tube(C[:m],w,mat,name,14,flat=.30,nrm=headn(q[:m]))
# Kötöző: valódi szálakból szőtt, rugalmas géz. Hosszanti és keresztszálak bújnak át egymáson.
GAUZE=[bsdf(f'geszal{i}',tuple(np.array(PATCH)*k+.02),.95,.55,spec=.08) for i,k in enumerate((1.02,.95,1.09))]; UNDER=bsdf('gezalja',tuple(np.array(PATCH)*.60),1.,.2,spec=.05)
def bandage(pts,name,w=.74,off=.60,nw=7,gap=.235,seed=3):
    rg=np.random.default_rng(seed); pts=np.array(pts,float); t=np.r_[0,np.cumsum(np.hypot(*np.diff(pts,axis=0).T))]; s=np.linspace(0,t[-1],160); C=onface(np.interp(s,t,pts[:,0]),np.interp(s,t,pts[:,1]),np.full(160,off)); q=headp(C); hid=np.nonzero(np.minimum(ear(q),wool(q))<-.35)[0]; m=max(8,hid[0]) if len(hid) else len(C)
    C,N_=C[:m],headn(q[:m]); T=np.gradient(C,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); X=np.cross(T,N_); X/=np.linalg.norm(X,axis=1,keepdims=True); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C,axis=0),axis=1))]
    tube(C-N_*.10,w*.95,UNDER,name+'a',14,flat=.10,nrm=N_)
    at=lambda l,A:np.stack([np.interp(l,L,A[:,k]) for k in range(3)],-1); wob=gaussian_filter(rg.standard_normal(400),14); wob/=wob.std()
    edge=lambda l:w*(1+.045*np.interp(l*8%399,np.arange(400),wob))                      # kicsit hullámos szél, ahogy a géz megfeszül
    crinkle=lambda l:.045*np.sin(l*2.3+seed)*np.interp((l*5+90)%399,np.arange(400),wob)   # gyűrődés
    for k in range(nw):
        l=np.linspace(0,L[-1],int(L[-1]/gap*6)); u=(k/(nw-1)*2-1); lift=.055*np.cos(np.pi*l/gap+np.pi*k)+crinkle(l); tube(at(l,C)+at(l,X)*(u*edge(l))[:,None]+at(l,N_)*(.05+lift)[:,None],.105 if k in (0,nw-1) else .085,GAUZE[k%3],name+f'h{k}',6)
    for jn,l0 in enumerate(np.arange(gap*.5,L[-1],gap)):
        u=np.linspace(-1.04,1.04,34); l=np.clip(l0+.03*rg.normal()+.02*u*rg.normal(),0,L[-1])*np.ones(34); lift=-.055*np.cos(np.pi*jn+np.pi*(u+1)/2*(nw-1))+crinkle(l); tube(at(l,C)+at(l,X)*(u*edge(l))[:,None]+at(l,N_)*(.05+lift)[:,None],.090,GAUZE[rg.integers(3)],name+f'k{jn}',6)
        if rg.random()<.55:                                                               # kibomló szálvég a szélén
            sg=rg.choice((-1,1)); e=np.linspace(0,1,7); ln=rg.uniform(.15,.42); p0=at(l0,C)+at(l0,X)*sg*edge(l0); d=at(l0,X)*sg+at(l0,T)*rg.normal(0,.6)+at(l0,N_)*rg.uniform(-.1,.5); b=at(l0,T)*rg.normal(0,.5)-at(l0,N_)*.3; tube(p0+d*ln*e[:,None]+b*ln*(e**2)[:,None],np.linspace(.035,.012,7),GAUZE[rg.integers(3)],name+f'sz{jn}',5)
bandage(STRAPS[0],'pant1',seed=3); bandage([(-.7,-.11),(-.86,-.15),(-1.0,-.21),(-1.15,-.31),(-1.3,-.43),(-1.5,-.55),(-1.8,-.64),(-2.3,-.66)],'pant2',seed=4); bandage([STRAPS[2][0],STRAPS[2][1],STRAPS[3][1]],'pant3',seed=5); bandage([(-.2,.27),(.30,.66),(.85,1.05)],'pant4',seed=6)
# --- a tapasz: több réteg géz, fekete cérnával összevarrva ---
SW,SH_=.255,.185; per=np.array([(-SW,-SH_),(SW,-SH_),(SW,SH_),(-SW,SH_),(-SW,-SH_)]); tt=np.r_[0,np.cumsum(np.hypot(*np.diff(per,axis=0).T))]; NST=30
stc=(np.arange(NST)+.47)/NST*tt[-1]; stx,sty=PADC[0]+np.interp(stc,tt,per[:,0]),PADC[1]+np.interp(stc,tt,per[:,1])
def padh(a,b):                                                               # párnás magasság: a varrás lehúzza az anyagot, közte kidudorodik
    x,y=np.abs(a-PADC[0]),np.abs(b-PADC[1]); line=np.abs(np.maximum(x-SW,y-SH_)); line=np.where((x>SW)&(y>SH_),np.hypot(x-SW,y-SH_),line)
    near=np.min(np.hypot(np.asarray(a)[...,None]-stx,np.asarray(b)[...,None]-sty),-1); d=np.clip(-pad_d(a,b)/.06,0,1); inside=np.clip(np.minimum(SW-x,SH_-y)/.16,0,1)
    return .62*np.sqrt(d)+.42*np.sqrt(inside)-.34*np.exp(-(line/.017)**2)-.16*np.exp(-(near/.016)**2)
v,f,_=disc(pad_d,PADC,lambda s:np.full_like(s,.45),36,160); av,bv=ang(headp(np.asarray(v))); v=onface(av,bv,.42+.93*padh(av,bv)); mesh('parna',v,f,UNDER)
R0=11.5*HS; cell=.235/R0; prng=np.random.default_rng(12)
for lay,(grow,base,rot) in enumerate(((.016,.50,.05),(.005,.63,-.035),(-.008,.76,.0))):
    cr,sr=math.cos(rot),math.sin(rot)
    for fam in (0,1):
        for jn,c0 in enumerate(np.arange(-.40,.40,cell)):
            t=np.linspace(-.42,.42,430); x,y=(np.full_like(t,c0),t) if fam==0 else (t,np.full_like(t,c0)); x=x+.0009*np.sin(t*37+jn)+prng.normal(0,.0007); a,b=PADC[0]+cr*x-sr*y,PADC[1]+sr*x+cr*y
            m=pad_d(a,b)<grow+prng.uniform(-.003,.007)
            if m.sum()<4: continue
            a,b,t=a[m],b[m],t[m]; wave=.055*np.cos(np.pi*(t+.40)/cell+np.pi*jn+np.pi*fam); tube(onface(a,b,base+.93*padh(a,b)+wave),.085,GAUZE[prng.integers(3)],f'gez{lay}{fam}{jn}',6)
for k in range(NST):                                                         # sodrott fekete cérna, a szövetbe húzva
    s_=np.linspace((k+.10)/NST,(k+.84)/NST,13)*tt[-1]; a,b=PADC[0]+np.interp(s_,tt,per[:,0]),PADC[1]+np.interp(s_,tt,per[:,1]); u=np.linspace(0,1,13); C=onface(a,b,.80+.93*padh(a,b)+.30*np.sin(np.pi*u)**.6-.12); N_=headn(headp(C)); T=np.gradient(C,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); X=np.cross(T,N_); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C,axis=0),axis=1))]
    fi=np.linspace(0,12,40); I=lambda A:np.stack([np.interp(fi,np.arange(13),A[:,q]) for q in range(3)],-1); C2,X2,N2,L2=I(C),I(X),I(N_),np.interp(fi,np.arange(13),L)
    for q in range(3): ph=L2/.16+q*2*np.pi/3; tube(C2+(X2*np.cos(ph)[:,None]+N2*np.sin(ph)[:,None])*.095,.098,TINK,f'cerna{k}{q}',6)
# cipzárhúzó és varrás a kabáton
zz=np.linspace(3.2,15.2,60)
# --- stúdió ---
BG=bsdf('hatter',(.955,.95,.94),.95,0,spec=.0); prof=[(-160,0)]; R_=38; bk=62
prof=[(150,0),(-bk+R_,0)]+[(-bk+R_-R_*math.sin(t),R_-R_*math.cos(t)) for t in np.linspace(0,math.pi/2,24)[1:]]+[(-bk,220)]; v=[]; f=[]
for z,y in prof: v+=[(-260,y,z),(260,y,z)]
for i in range(len(prof)-1): f.append((2*i,2*i+1,2*i+3,2*i+2))
mesh('hatter',np.array(v,float),f,BG)
def area(name,at,to,size,power,col=(1,1,1)):
    l=bpy.data.lights.new(name,'AREA'); l.shape='RECTANGLE'; l.size,l.size_y=size; l.energy=power; l.color=col; o=bpy.data.objects.new(name,l); sc.collection.objects.link(o); from mathutils import Vector; p,t=Vector(B(V(*at))),Vector(B(V(*to))); o.location=p; o.rotation_euler=(t-p).to_track_quat('-Z','Y').to_euler(); o.visible_camera=False
area('fo',(-66,104,80),(0,32,2),(64,64),178000,(1,.965,.92)); area('derito',(92,54,76),(0,30,0),(80,80),46000,(.93,.96,1)); area('hatso',(34,100,-44),(0,44,0),(44,44),26000,(1,.98,.95))
lc=bpy.data.collections.new('csak_figura'); sc.collection.children.link(lc)
for o in list(sc.collection.objects):
    if o.type in ('MESH','CURVES') and o.name!='hatter': lc.objects.link(o)
bpy.data.objects['hatso'].light_linking.receiver_collection=lc
wo=bpy.data.worlds.new('w'); sc.world=wo; wo.use_nodes=True; wo.node_tree.nodes['Background'].inputs['Color'].default_value=(.95,.96,1,1); wo.node_tree.nodes['Background'].inputs['Strength'].default_value=.42
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; from mathutils import Vector
VW=dict(elol=((8,46,248),(0,33.8,2),85),arc=((16,58,140),(1.2,48,6),110),felold=((-124,54,210),(0,33.4,2),85))[VIEW]; p,t=Vector(B(V(*VW[0]))),Vector(B(V(*VW[1]))); co.location=p; co.rotation_euler=(t-p).to_track_quat('-Z','Y').to_euler(); cam.lens=VW[2]; cam.sensor_fit='VERTICAL'; cam.sensor_height=36; cam.clip_end=2000; cam.dof.use_dof=True; cam.dof.focus_distance=(p-Vector(B(V(3,42,15)))).length; cam.dof.aperture_fstop=.35
r=sc.render; r.engine='CYCLES'; r.resolution_x,r.resolution_y,r.resolution_percentage=RX,RY,100; c=sc.cycles; c.device='CPU'; c.samples=SPP; c.use_adaptive_sampling=True; c.adaptive_threshold=.03; c.use_denoising=True; c.max_bounces=6; c.diffuse_bounces=3; c.glossy_bounces=2; c.transmission_bounces=0; r.threads_mode='FIXED'; r.threads=2; sc.view_settings.view_transform='Standard'; sc.view_settings.look='None'; sc.view_settings.exposure=float(ARG[6]) if len(ARG)>6 else 0.
if len(ARG)>7: bpy.data.objects['hatter'].hide_render=True; r.film_transparent=True; r.image_settings.color_mode='RGBA'; cam.dof.use_dof=False
r.image_settings.file_format='PNG'; r.filepath=OUT; bpy.ops.render.render(write_still=True); print('kész',round(time.time()-T0),'mp')
