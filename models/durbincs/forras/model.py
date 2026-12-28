import numpy as np, trimesh, cv2
from PIL import Image
from skimage.measure import marching_cubes
from paint import *
S=.01; CX=1120.; GY=1390.
def world(p):                              # rajz (jobbra, le, a néző felé) -> modell (Y fel, +Z előre)
    p=np.asarray(p,float); return np.stack([p[...,2]*S,(GY-p[...,1])*S,(CX-p[...,0])*S],-1)
def wdir(n): n=np.asarray(n,float); return np.stack([n[...,2],-n[...,1],-n[...,0]],-1)
def rgba(im): return Image.fromarray(im)
def mat(img,name,blend=False,rough=.6):
    m=trimesh.visual.material.PBRMaterial(name=name,baseColorTexture=img,metallicFactor=0,roughnessFactor=rough,doubleSided=blend)
    if blend: m.alphaMode='BLEND'
    return m
scene=trimesh.Scene()
def add(name,v,f,n=None,uv=None,m=None,col=None,flip=False,parent=None,pivot=None):
    f=np.asarray(f); V=world(v); wn=wdir(n); fn=np.cross(V[f[:,1]]-V[f[:,0]],V[f[:,2]]-V[f[:,0]])
    if (fn*wn[f].mean(1)).sum()<0: f=f[:,::-1]
    if pivot is not None: V=V-world(pivot)
    me=trimesh.Trimesh(V,f,process=False,vertex_normals=None if n is None else wdir(n))
    if uv is not None: me.visual=trimesh.visual.TextureVisuals(uv=uv,material=m)
    else: me.visual=trimesh.visual.ColorVisuals(me,vertex_colors=np.c_[col,np.full(len(col),255)].astype(np.uint8))
    T=np.eye(4)
    if pivot is not None: T[:3,3]=world(pivot)
    scene.add_geometry(me,node_name=name,geom_name=name,transform=T); print(name,len(V),'csúcs',len(f),'háromszög')
def grid(nu,nv,wrap=False):
    i,j=np.meshgrid(np.arange(nu-1),np.arange(nv-1),indexing='ij'); a=(i*nv+j).ravel(); return np.r_[np.c_[a,a+1,a+nv],np.c_[a+1,a+nv+1,a+nv]]
# --- test ---
half_w=PchipInterpolator([524,532,560,620,700,780,860,960,1080,1200,1330,1450,1570,1680,1790],[4,24,44,66,88,106,121,128,124,113,92,68,44,26,9])
OP=smooth(OPER); PR=smooth(PREO); MO=smooth(MOUTH)
def relief(x,y):                           # kopoltyúfedő-lépcső, pofa, száj, szemgödör
    op=dist(x,y,OP); d=np.where((op<0)&(op>-90),8*(1+op/90),0)*ss(425,455,y)*ss(655,625,y)
    pr=dist(x,y,PR); d=d+np.where((pr<0)&(pr>-60),5*(1+pr/60),0)*ss(430,455,y)*ss(604,585,y)
    m=dist(x,y,MO); near=ss(600,575,x); d=d+near*(3.5*np.exp(-((m-9)/7)**2)+4.5*np.exp(-((m+8)/6)**2)-5*np.exp(-(m/3.2)**2))
    return d-6*np.exp(-(np.hypot(x-660,y-450)/50)**4)
NX,NA=150,34
u=np.linspace(0,1,NX); xs=525+(1786-525)*(u**1.55*.45+u*.55)
def skin(x,a,side):
    t,b=top_y(x),bot_y(x); q=np.sqrt(np.clip(1-((x-1735).clip(0)/54)**2,.0004,1)); m_=(t+b)/2; t,b=m_+(t-m_)*q,m_+(b-m_)*q; yc=(t+b)/2+(b-t)*.04; sn,cs=np.sin(a),np.cos(a)
    y=np.where(sn>0,yc-(yc-t)*np.abs(sn)**.92,yc+(b-yc)*np.abs(sn)**.92); w=half_w(x)*np.maximum(cs,0)**.82*(1-.10*np.maximum(sn,0))
    return x,y,side*(w+relief(x,y)*np.clip(cs*2.2,0,1)*np.clip(w/20,0,1))
for si,(side,name) in enumerate(((1,'bal'),(-1,'jobb'))):
    X,A=np.meshgrid(xs,np.linspace(-np.pi/2,np.pi/2,NA),indexing='ij'); e=.5
    P=np.stack(skin(X,A,side),-1); e=1e-2
    du=np.stack(skin(np.minimum(X+1,1788),A,side),-1)-np.stack(skin(np.maximum(X-1,524.2),A,side),-1); ea=.02
    ext=lambda a: skin(X,a,side)
    def around(a):                         # a gerincen és a hason átfordulva is sima normál
        fl=np.abs(a)>np.pi/2; a2=np.where(fl,np.sign(a)*np.pi-a,a); q=np.stack(skin(X,a2,side),-1); q[...,2]=np.where(fl,-q[...,2],q[...,2]); return q
    dv=around(A+ea)-around(A-ea); n=np.cross(du,dv); n/=np.linalg.norm(n,axis=-1,keepdims=True)+1e-9; ctr=np.stack([X,(top_y(X)+bot_y(X))/2,0*X],-1); n*=np.sign((n*(P-ctr)).sum(-1,keepdims=True)+1e-9)
    n[0]=(-1,0,0)
    P[0]=P[0].mean(0)*[1,1,0]
    uv=np.stack([(X-X0)/(X1-X0),1-(np.clip((P[...,1]-Y0)/(Y1-Y0),0,1)+si)/2],-1).reshape(-1,2)
    if name=='bal': tex=mat(rgba(np.vstack([body(0),body(1)])),'test',rough=.55)
    f=grid(NX,NA); v=P.reshape(-1,3); fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); good=(fn*n.reshape(-1,3)[f].mean(1)).sum(1).mean()>0
    add('test_'+name,v,f,n.reshape(-1,3),uv,tex,flip=not good)
# --- szem ---
E=512; yy,xx=np.mgrid[0:E,0:E]; r=np.hypot(xx-E/2+.5,yy-E/2+.5)/(E/2); ey=np.ones((E,E,3))*np.array((150,146,116.)); an=np.arctan2(yy-E/2,xx-E/2)
ey=mix(ey,(196,192,164),ss(.52,.62,r)*ss(.86,.72,r)*(.7+.3*np.sin(an*31+3*np.sin(an*7)))); ey=mix(ey,(110,106,82),ss(.74,.84,r)); ey=mix(ey,(228,230,220),ss(.42,.45,r)*ss(.53,.49,r)); ey=mix(ey,(12,12,16),ss(.44,.41,r)); ey=mix(ey,(24,24,28),ss(.86,.90,r)); ey=mix(ey,(104,92,48),ss(.955,.985,r))
ey=mix(ey,(255,255,255),ss(.11,.07,np.hypot((xx-E*.43)/(E/2),(yy-E*.40)/(E/2)))); eyem=mat(rgba(ey.clip(0,255).astype(np.uint8)),'szem',rough=.12)
for side,name in ((1,'bal'),(-1,'jobb')):
    a,b=np.meshgrid(np.linspace(0,np.pi*.55,14),np.linspace(0,2*np.pi,33),indexing='ij'); loc=np.stack([np.sin(a)*np.cos(b),np.sin(a)*np.sin(b),np.cos(a)],-1)
    ang=np.array(np.arcsin(.50)); at=lambda x,g: np.stack(skin(np.array(x*1.),np.array(g),1)); c0=at(662,ang); fx=at(690,ang)-at(634,ang); fy=at(662,ang-.12)-at(662,ang+.12)
    N=np.cross(fx,fy); N/=np.linalg.norm(N); N*=np.sign(N[2]); N=N+np.array((0,0,.75)); N/=np.linalg.norm(N); U=np.array((1.,0,0)); U-=N*(U@N); U/=np.linalg.norm(U); V_=np.cross(N,U); V_*=np.sign(V_[1]); B=np.stack([U,V_,N]); ctr=np.array((661,452,c0[2]))-N*11
    v=ctr+(loc*np.array((43,43,31.)))@B; nn=(loc/np.array((43,43,31.)))@B; nn/=np.linalg.norm(nn,axis=-1,keepdims=True); v=v*[1,1,side]; nn=nn*[1,1,side]
    uv=np.stack([.5+.5*np.sin(a)*np.cos(b),.5-.5*np.sin(a)*np.sin(b)],-1)
    add('szem_'+name,v.reshape(-1,3),grid(14,33),nn.reshape(-1,3),uv.reshape(-1,2),eyem)
# --- úszók: hajlított lapok ---
F=fins(); rngf=np.random.default_rng(1)
def fin(key,name,zf,nu=22,nv=16):
    x0,y0,x1,y1=F[key].box; a,b=np.meshgrid(np.linspace(0,1,nu),np.linspace(0,1,nv),indexing='ij'); X,Y=x0+(x1-x0)*a,y0+(y1-y0)*b; Z=zf(X,Y); e=1.
    n=np.stack([-(zf(X+e,Y)-zf(X-e,Y))/2,-(zf(X,Y+e)-zf(X,Y-e))/2,np.ones_like(X)],-1)*(-1 if name.endswith('jobb') else 1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
    if key not in M: M[key]=mat(rgba(F[key].image()),'uszo_'+key,True,.7)
    add('uszo_'+name,np.stack([X,Y,Z],-1).reshape(-1,3),grid(nu,nv),n.reshape(-1,3),np.stack([a,1-b],-1).reshape(-1,2),M[key])
M={}
wave=lambda amp,L,ph: lambda X,Y: amp*np.sin(X/L+Y/(L*1.7)+ph)
fin('dorsal','hat_tuskes',lambda X,Y:0*X,30,10)
fin('dorsal2','hat_lagy',lambda X,Y:9*np.sin(X/34)*ss(480,330,Y))
fin('tail','farok',lambda X,Y:14*np.sin(Y/38)*ss(1740,2000,X))
fin('anal','farok_alatti',lambda X,Y:10*np.sin(X/40)*ss(650,800,Y))
pz=abs(float(skin(np.array(842.),np.array(-.35),1)[2]))
for side,name in ((1,'bal'),(-1,'jobb')):
    fin('pect','mell_'+name,lambda X,Y:side*(pz-3+.36*np.maximum(X-836,0)+7*np.sin((Y-560)/26)*ss(860,1080,X)))
    fin('pelv','has_'+name,lambda X,Y:side*(74+.50*np.maximum(Y-690,-20)+.28*np.maximum(X-880,0)+5*np.sin(X/30)))
# --- hátúszó tüskéi ---
def tube(P,R,col,sides=6):
    T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9; ref=np.array((0,0,1.)) if abs(T[:,2]).max()<.9 else np.array((1.,0,0)); A=np.cross(T,ref); A/=np.linalg.norm(A,axis=1,keepdims=True); B=np.cross(T,A)
    an=np.linspace(0,2*np.pi,sides+1)[:-1]; n=A[:,None]*np.cos(an)[None,:,None]+B[:,None]*np.sin(an)[None,:,None]; v=P[:,None]+n*np.asarray(R)[:,None,None]; k=len(P)
    f=[]
    for i in range(k-1):
        for j in range(sides): a,b=i*sides+j,i*sides+(j+1)%sides; f+=[(a,b,a+sides),(b,b+sides,a+sides)]
    return v.reshape(-1,3),n.reshape(-1,3),np.array(f),np.repeat(col,sides,0)
def join(parts):
    V,N,Fc,C,o=[],[],[],[],0
    for v,n,f,c in parts: V.append(v);N.append(n);Fc.append(f+o);C.append(c);o+=len(v)
    return np.vstack(V),np.vstack(N),np.vstack(Fc),np.vstack(C)
def outward(v,n,f): fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); return (fn*n[f].mean(1)).sum()>0
parts=[]
for i in range(len(TIPS)):
    p=spine(i)[::3]; p=np.vstack([p,spine(i)[-1]]); s=np.linspace(0,1,len(p)); P=np.c_[p,0*s]; c=mix(np.ones((len(p),3))*np.array((186,176,146.)),(26,24,26),ss(.80,.88,s)); parts.append(tube(P,6.5*(1-s)**.7+.6,c))
v,n,f,c=join(parts); add('tuskek',v,f,n,col=c,flip=not outward(v,n,f))
# --- láb ---
import leg as LG
from scipy.spatial import cKDTree
v,f,n=LG.build(); rng=np.random.default_rng(12)
HP,HL,HN=LG.hairs(v,f,n,2900,rng,34,62,.20); fuzz,_,_=LG.hairs(v,f,n,9000,rng,8,17,.0)
q=np.linspace(0,3,14); dens_=lambda A:np.concatenate([A[:,int(t)]*(1-t%1)+A[:,min(int(t)+1,3)]*(t%1) for t in q])
V,Fi,N,uvl,img=LG.unwrap(v,f,n,cKDTree(dens_(fuzz)),cKDTree(dens_(HP)[:len(HP)*8])); skinm=mat(rgba(img),'bor',rough=.62)
# szőr: puha, áttetsző tincsek; egy lapon 8-12 hajszálvékony, elhegyesedő szál
CW,CH,NC=128,512,12
def tufts():
    r=np.random.default_rng(3); sf=cairo.ImageSurface(cairo.FORMAT_ARGB32,CW*NC,CH); c=cairo.Context(sf); c.set_line_cap(cairo.LINE_CAP_ROUND); base=[]
    for k in range(NC):
        shade=np.array((80,55,38))*r.uniform(.85,1.2); base.append(shade)
        for _ in range(r.integers(9,14)):
            x0=r.uniform(8,120); y0=CH-r.uniform(4,270); top=max(6,y0-r.uniform(190,330)); bend=r.normal(0,15); curl=r.normal(0,7); w=r.uniform(1.9,3.3); col=shade*r.uniform(.70,1.5)/255; m=40
            t=np.linspace(0,1,m); X=np.clip(x0+bend*t**1.6+curl*np.sin(t*np.pi),4,CW-4)+k*CW; Y=y0+(top-y0)*t
            for a in range(m-1):
                c.set_line_width(w*(1-t[a])**.75+.7); c.set_source_rgba(*np.clip(col*(1+.35*t[a]),0,1),.84*min(1,t[a]*5+.05)*(1-t[a]**3*.8)); c.set_line_cap(cairo.LINE_CAP_BUTT); c.move_to(X[a],Y[a]); c.line_to(X[a+1],Y[a+1]); c.stroke()
    a=np.ndarray((CH,CW*NC,4),np.uint8,sf.get_data()).astype(float); out=np.zeros((CH,CW*NC,4))
    for k in range(NC): out[:,k*CW:(k+1)*CW,:3]=base[k]
    al=a[...,3:]; rgb=np.where(al>0,a[...,:3]*255/np.maximum(al,1),0)[...,::-1]; out[...,:3]=np.where(al>30,rgb,out[...,:3]); out[...,3]=al[...,0]; return out.clip(0,255).astype(np.uint8)
hairm=mat(rgba(tufts()),'szor',True,.8)
cnt=len(HP); W=rng.uniform(17,27,cnt)*np.where(HP[:,0,1]>1270,.5,1); T=np.gradient(HP,axis=1); T/=np.linalg.norm(T,axis=2,keepdims=True); B=np.cross(T,HN[:,None]); B/=np.linalg.norm(B,axis=2,keepdims=True)+1e-9; C=np.cross(B,T); tw=rng.normal(0,.5,cnt)[:,None,None]; Sd=B*np.cos(tw)+C*np.sin(tw)
hv=np.stack([HP-Sd*W[:,None,None]/2,HP+Sd*W[:,None,None]/2],2).reshape(-1,3); hn=np.repeat(HN,8,0); col_=rng.integers(0,NC,cnt); fl=rng.random(cnt)<.5
uu=np.stack([col_+np.where(fl,.97,.03),col_+np.where(fl,.03,.97)],1)/NC; vv=np.linspace(0,1,4); huv=np.stack([np.repeat(uu[:,None],4,1),np.broadcast_to(vv[None,:,None],(cnt,4,2))],-1).reshape(-1,2)
o=(np.arange(cnt)*8)[:,None]+(np.arange(3)*2)[None]; o=o.ravel(); hf=np.r_[np.c_[o,o+1,o+2],np.c_[o+1,o+3,o+2]]
nv,nn_,nf,nc=join(LG.nails()); HIP=np.array((1120.,700,0))
for side,name,dx in ((1,'bal',0),(-1,'jobb',-175)):    # a rajzon a túlsó láb előrébb áll
    m=np.array((1,1,side)); off=np.array((dx,0,side*54)); piv=HIP+off
    add('lab_'+name,V*m+off,Fi,N*m,uvl,skinm,pivot=piv); add('szor_'+name,hv*m+off,hf,hn*m,huv,hairm,pivot=piv); add('korom_'+name,nv*m+off,nf,nn_*m,col=nc.clip(0,255),pivot=piv)
scene.export('durbincs.glb'); print('összesen',sum(len(g.faces) for g in scene.geometry.values()),'háromszög')
