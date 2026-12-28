# Valósághű láb: emberi izomzat, csontok, öt lábujj. Rajz-egység; -x előre, y le, z>0 a külső oldal.
import numpy as np, xatlas, fast_simplification
from scipy.interpolate import PchipInterpolator as PI, CubicSpline
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def cap(p,a,b,ra,rb):
    a,b=np.array(a,float),np.array(b,float); d=b-a; t=np.clip(((p-a)@d)/(d@d),0,1); return np.linalg.norm(p-a-t[...,None]*d,axis=-1)-(ra+(rb-ra)*t)
def ell(p,c,r): r=np.array(r,float); q=p-np.array(c,float); k0=np.linalg.norm(q/r,axis=-1); return k0*(k0-1)/np.maximum(np.linalg.norm(q/r**2,axis=-1),1e-6)
Yk=[640,720,780,840,890,940,985,1030,1080,1125,1170,1210,1250,1285,1330]
sp=lambda v:CubicSpline(Yk,v)     # a comb és a vádli íve egyetlen sima görbe, lépcső nélkül
FR=sp([1040,1034,1030,1031,1037,1047,1056,1062,1067,1069,1073,1079,1084,1086,1086]); BK=sp([1204,1208,1208,1204,1196,1184,1173,1169,1178,1185,1177,1163,1153,1150,1152])
RZ=sp([62,66,69,68,64.5,59,53.5,50,50,51,45,38,32,31,30])
FX=[868,900,930,960,1000,1040,1080,1120,1160,1188]
FT=PI(FX,[1372,1360,1351,1343,1328,1308,1284,1268,1290,1335]); FZ=PI(FX,[40,46,51,53,47,41,37,36,34,24]); FC=PI(FX,[2,1,0,-1,1,3,2,0,0,0])
#        tő                  bütyök              begy               sugár
TOES=[((960,1364,-31),(918,1361,-35),(888,1369,-35),19,18.5),((958,1361,-5),(914,1355,-6),(889,1371,-5),12.5,12),((964,1362,14),(921,1357,15),(898,1372,15),12,11.5),((972,1364,31),(932,1360,33),(911,1374,32),11.5,11),((984,1366,45),(949,1363,49),(931,1375,47),11,10.5)]
TENDON=[((1080,1290,-10),(935,1343,-32)),((1078,1290,-3),(932,1340,-6)),((1078,1291,5),(938,1341,14)),((1080,1293,12),(950,1344,32))]
def curve(P,n=60): P=np.array(P,float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; return CubicSpline(t,P)(np.linspace(0,t[-1],n))
VEINS=[curve([(985,1336,22),(1010,1322,16),(1030,1312,22),(1058,1296,14),(1080,1270,22),(1092,1230,30),(1100,1185,36)]),curve([(990,1334,-14),(1022,1314,-18),(1050,1298,-24),(1088,1270,-28),(1098,1225,-30),(1110,1170,-40),(1118,1110,-47)]),curve([(1010,1322,16),(1016,1318,0),(1022,1314,-18)]),curve([(1130,1165,42),(1140,1130,40),(1136,1090,44),(1146,1055,42)])]
VT=cKDTree(np.vstack(VEINS))
def leg(p,fine=True):
    x,y,z=p[...,0],p[...,1],p[...,2]
    a,b=FR(np.clip(y,640,1330)),BK(np.clip(y,640,1330)); up=((742-y)/96).clip(0,1); dome=np.sqrt(np.clip(1-up**2,.02,1)); c=(a+b)/2; rx=(b-a)/2*(.25+.75*dome); rz=RZ(np.clip(y,640,1330))*dome; zz=z+up*46-3*ss(900,700,y)
    k=(np.abs((x-c)/rx)**2.15+np.abs(zz/rz)**2.15)**(1/2.15); d=(k-1)*np.minimum(rx,rz); d=np.maximum(d,np.maximum(648-y,y-1335))
    for q,r,s in (((1158,1108,-21),(29,66,31),26),((1156,1096,22),(28,58,28),26),((1096,1105,26),(22,75,24),20)):                                                             # vádli
        d=smin(d,ell(p,q,r),s)
    ang=np.arctan2(z,x-c); m=ss(1010,930,y)*ss(700,790,y)               # combizmok: csak lágy domborzat a sima íven
    d=d-m*(2.6*np.cos(ang*3+.5)*ss(.2,1.2,np.abs(ang))+1.8*np.exp(-((y-935)/34)**2-((ang+2.45)/.42)**2)*2)
    d=smin(d,cap(p,(1160,1150,0),(1158,1330,0),10,11),14)                                    # Achilles-ín
    d=smin(d,cap(p,(1070,1055,-2),(1090,1262,-14),9,9),15)                                   # sípcsont
    d=smin(d,ell(p,(1070,1002,0),(18,30,26)),16); d=smin(d,ell(p,(1070,1052,0),(10,14,12)),12)     # térdkalács
    d=smin(d,ell(p,(1100,1004,-42),(28,30,14)),16); d=smin(d,ell(p,(1100,1002,42),(28,30,14)),16)
    # lábfej: lapos talp, boltív belül
    fx=np.clip(x,868,1188); t=FT(fx); w=FZ(fx); zc=FC(fx); arch=17*np.exp(-((x-1066)/48)**2)*ss(2,-34,z); fl=1388-arch; yc=fl-15; ry=np.where(y<yc,yc-t,15.); k=(np.abs((y-yc)/np.maximum(ry,4))**2.3+np.abs((z-zc)/w)**2.3)**(1/2.3)
    ft=(k-1)*np.minimum(np.maximum(ry,4),w); ft=np.maximum(ft,np.maximum(948-x,x-1172)); d=smin(d,ft,16); d=smin(d,ell(p,(1146,1348,0),(40,42,35)),18)
    d=smin(d,ell(p,(962,1366,-34),(26,20,21)),12); d=smin(d,ell(p,(986,1370,42),(26,17,15)),12)      # talppárnák
    d=smin(d,ell(p,(1116,1270,-33),(15,17,9)),9); d=smin(d,ell(p,(1126,1283,32),(13,18,9)),9)        # bokacsontok
    toes=None
    for a_,m_,e_,r0,r1 in TOES:
        tt=smin(cap(p,a_,m_,r0*.92,r0*.90),cap(p,m_,e_,r0*.90,r1*.92),7); tt=smin(tt,ell(p,(e_[0]+2,e_[1]+1,e_[2]),(r1*1.12,r1*.98,r1*1.04)),5); toes=tt if toes is None else smin(toes,tt,1.6)
    d=smin(d,toes,8)
    if fine:
        for q,r in TENDON:
            q,r=np.array(q,float),np.array(r,float); e=r-q; s=np.clip(((p-q)@e)/(e@e),0,1); g=np.linalg.norm(p-q-s[...,None]*e,axis=-1); d=d-2.3*np.exp(-(g/8)**2)*np.sin(np.pi*np.clip(s*1.05,0,1))**.5
        near=(np.abs(d)<16); g=np.full(d.shape,99.)
        if near.any(): g[near]=VT.query(p[near])[0]
        d=d-1.5*np.exp(-(g/7)**2)
    return np.maximum(d,y-1389)
def gradn(p,e=1.5):
    g=np.stack([leg(p+np.eye(3)[i]*e)-leg(p-np.eye(3)[i]*e) for i in range(3)],-1); return g/(np.linalg.norm(g,axis=-1,keepdims=True)+1e-9)
def chunks(fn,p,n=250000): return np.concatenate([fn(p[i:i+n]) for i in range(0,len(p),n)])
def build(target=18000):
    H=4.; lo=(862,632,-96); ax=[np.arange(lo[0],1226,H),np.arange(lo[1],1400,H),np.arange(lo[2],98,H)]
    D=np.stack([leg(np.stack(np.meshgrid([gx],ax[1],ax[2],indexing='ij'),-1)[0]) for gx in ax[0]]); v,f,_,_=marching_cubes(D,0,spacing=(H,)*3); v+=np.array(lo)
    v,f=fast_simplification.simplify(v.astype(np.float32),f.astype(np.int32),target_count=target,agg=3); v=v.astype(float)
    for _ in range(2): v-=gradn(v)*leg(v)[:,None]*.8
    return v,f,gradn(v,2.)
# hajszálak: gyökér, ív; ugyanaz adja a térbeli szálakat és a bőrre festett pihéket
def hairs(v,f,n,count,rng,lmin,lmax,lay):
    tri=v[f]; ar=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)/2; c=tri.mean(1); x,y,z=c.T; nm=n[f].mean(1)
    dens=ss(690,730,y)*ss(1300,1235,y); dens*=1-.86*np.exp(-(((c-np.array((1056,1002,0)))/np.array((32,40,40)))**2).sum(1)); dens*=1-.35*ss(20,45,-z)*ss(980,900,y); dens*=1-.7*np.exp(-((y-1010)/40)**2)*(x>1130); dens*=.75+.5*ss(1040,1090,y)*ss(1240,1190,y)
    dens+=.55*(y>1280)*ss(-.35,-.7,nm[:,1])*ss(935,960,x)*ss(1080,1040,x)
    for i,(a_,m_,e_,r0,_) in enumerate(TOES): dens+=(2.6 if i==0 else 1.6)*np.exp(-(((c-np.array(((a_[0]+m_[0])/2,m_[1]-r0*.9,m_[2])))/np.array((13,8,8)))**2).sum(1))
    w=ar*dens; k=rng.choice(len(f),count,p=w/w.sum()); bc=rng.dirichlet((1,1,1),count); P=(tri[k]*bc[...,None]).sum(1); N=(n[f[k]]*bc[...,None]).sum(1); N/=np.linalg.norm(N,axis=1,keepdims=True)
    foot=P[:,1]>1270; flow=np.stack([np.where(foot,-.9,.30),np.where(foot,.25,1.),np.sign(P[:,2])*.22],1)+rng.normal(0,.17,(count,3)); flow-=N*(flow*N).sum(1,keepdims=True); flow/=np.linalg.norm(flow,axis=1,keepdims=True)
    side=np.cross(N,flow)*rng.normal(0,.22,(count,1)); L=rng.uniform(lmin,lmax,count)*np.where(foot,.42,1); s=np.linspace(0,1,4)[:,None,None]
    return (P-N*1.0+N*(L[:,None]*(lay*s*1.5-lay*.75*s**2))+flow*(L[:,None]*(.55*s+.40*s**2))+side*(L[:,None]*s**2)).transpose(1,0,2),L,N
def noise3(p,scale,seed):
    r=np.random.default_rng(seed).standard_normal((48,48,48)); r=gaussian_filter(r,.8,mode='wrap'); r/=r.std(); return map_coordinates(r,((p/scale)%48).T,order=1,mode='wrap')
mix=lambda c,col,a:c+(np.array(col,float)-c)*np.asarray(a)[...,None]
def skin_color(p,n,peach,strand):
    x,y,z=p.T; c=np.ones((len(p),3))*np.array((217,172,142.)); c+= (noise3(p,13,1)*5+noise3(p,4.5,2)*3.2+noise3(p,1.6,3)*3.4)[:,None]*np.array((.8,1,1.05)); c=mix(c,(205,120,100),np.clip(noise3(p,7,4)*.5,0,1)*.17)
    c=mix(c,(188,140,108),ss(800,900,y)*ss(1290,1200,y)*.30); G=lambda q,r:np.exp(-(((p-np.array(q,float))/np.array(r,float))**2).sum(1))
    c=mix(c,(212,130,106),G((1052,1002,0),(26,36,34))*.36); c=mix(c,(206,112,92),G((1180,1350,0),(26,34,40))*.55); c=mix(c,(208,122,104),(G((1116,1270,-42),(16,18,10))+G((1126,1284,41),(15,18,10)))*.45)
    for a_,m_,e_,r0,r1 in TOES: c=mix(c,(214,110,94),G((e_[0]-4,e_[1],e_[2]),(r1*1.5,)*3)*.55); c=mix(c,(202,112,92),G((m_[0],m_[1]-r0*.8,m_[2]),(9,8,r0))*.5); c=mix(c,(158,92,74),np.exp(-((np.abs(((x-m_[0]+1)/3.2+1)%2-1)-0)/.32)**2)*G((m_[0],m_[1]-r0*.9,m_[2]),(6,6,r0*.8))*.55)
    c=mix(c,(226,166,142),ss(1378,1388,y)*.8); vd=VT.query(p)[0]; c=mix(c,(128,136,148),np.exp(-(vd/4.2)**2)*.34)
    crease=np.exp(-((np.abs(x-1164-3*np.sin(z/9))-0)/40)**2)*(np.exp(-((y-1000-2*np.sin(z/8))/1.6)**2)+.6*np.exp(-((y-1012-2*np.sin(z/7+1))/1.4)**2))*(np.abs(z)<44); c=mix(c,(150,96,78),crease*.6)
    kn=np.exp(-((np.abs((y-985+.012*z*z)/7%2-1))/.22)**2)*G((1048,992,0),(20,26,26)); c=mix(c,(160,98,80),kn*.35)
    ao=np.ones(len(p))
    for h in (2.5,6,14,30): ao-=np.clip((h-chunks(lambda q:leg(q,False),p+n*h))/h,0,1)*.27
    ao=np.clip(ao,0,1); c*=(1-(1-ao)[:,None]*np.array((.62,.78,.84)))
    d,_=peach.query(p,distance_upper_bound=3); c=mix(c,(128,92,68),ss(1.1,.15,np.where(np.isfinite(d),d,9))*.42)
    d,_=strand.query(p,distance_upper_bound=8); c=mix(c,(138,98,74),np.exp(-(np.where(np.isfinite(d),d,99)/5.5)**2)*.34)
    c*=(1-.20*ss(752,700,y))[:,None]; return c.clip(0,255)
def unwrap(v,f,n,peach,strand,size=2048):
    at=xatlas.Atlas(); at.add_mesh(v.astype(np.float32),f.astype(np.uint32),n.astype(np.float32)); co=xatlas.ChartOptions(); co.max_iterations=2; po=xatlas.PackOptions(); po.padding=6; po.resolution=size; po.bilinear=True; at.generate(co,po); vm,fi,uv=at[0]; V,N=v[vm],n[vm]
    if at.width!=size or at.height!=size: uv=uv*np.array((at.width,at.height))/max(at.width,at.height)
    T=uv*size-.5; pos=np.zeros((size,size,3),np.float32); nor=np.zeros((size,size,3),np.float32); hit=np.zeros((size,size),bool)
    for a,b,c in fi:
        A,B,C=T[a],T[b],T[c]; x0,y0=np.maximum(np.floor(np.minimum(np.minimum(A,B),C)-1),0).astype(int); x1,y1=np.minimum(np.ceil(np.maximum(np.maximum(A,B),C)+1),size-1).astype(int); den=(B[1]-C[1])*(A[0]-C[0])+(C[0]-B[0])*(A[1]-C[1])
        if abs(den)<1e-9: continue
        gx,gy=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1)); wa=((B[1]-C[1])*(gx-C[0])+(C[0]-B[0])*(gy-C[1]))/den; wb=((C[1]-A[1])*(gx-C[0])+(A[0]-C[0])*(gy-C[1]))/den; wc=1-wa-wb; m=(wa>-.02)&(wb>-.02)&(wc>-.02)
        yy,xx=gy[m],gx[m]; w=np.stack([wa[m],wb[m],wc[m]],1); pos[yy,xx]=w@V[[a,b,c]]; nor[yy,xx]=w@N[[a,b,c]]; hit[yy,xx]=True
    P=pos[hit].astype(float); Nn=nor[hit].astype(float); Nn/=np.linalg.norm(Nn,axis=1,keepdims=True); img=np.zeros((size,size,3)); img[hit]=chunks_color(P,Nn,peach,strand); idx=distance_transform_edt(~hit,return_distances=False,return_indices=True); img=img[tuple(idx)]
    print('láb textúra kitöltés',round(hit.mean(),2)); return V,fi,N,np.stack([uv[:,0],1-uv[:,1]],1),img.astype(np.uint8)
def chunks_color(P,N,a,b,n=300000): return np.concatenate([skin_color(P[i:i+n],N[i:i+n],a,b) for i in range(0,len(P),n)])
def nails():                               # körmök a lábujjbegyek tetején
    out=[]
    for i,(a_,m_,e_,r0,r1) in enumerate(TOES):
        L,W=(18,13) if i==0 else (r1*.95,r1*.70); s,t=np.meshgrid(np.linspace(-1,1,13),np.linspace(-1,1,13),indexing='ij'); r=np.maximum(np.abs(s),np.abs(t)); q=np.maximum(np.hypot(s,t),1e-6); k=(np.abs(s/q)**3.4+np.abs(t/q)**3.4)**(-1/3.4); k=np.where(np.isfinite(k),k,0); s2,t2=s/q*r*k,t/q*r*k
        X=e_[0]-r1*(.62 if i==0 else .55)+L*.5+s2*L*.5; W=W*(.72 if i==4 else 1); Z=e_[2]+(2.5 if i==4 else 0)+t2*W; Y=np.full_like(X,m_[1]-r0-14)
        for _ in range(40): Y+=leg(np.stack([X,Y,Z],-1),False).clip(-3,6)*.8
        P=np.stack([X,Y,Z],-1); n=gradn(P.reshape(-1,3),2.5).reshape(P.shape); lift=1.5*(1-r**6)-.6*r**8; P=P+n*lift[...,None]
        c=np.ones(X.shape+(3,))*np.array((214,164,142.)); c=mix(c,(232,212,190),ss(.62,.9,-s2)); c=mix(c,(228,192,174),np.exp(-(np.hypot((s2-.85)/.4,t2/.55))**2)*.7); c=mix(c,(170,112,94),ss(.86,1.,r)*.8)
        g=np.arange(12); I,J=np.meshgrid(g,g,indexing='ij'); a=(I*13+J).ravel(); out.append((P.reshape(-1,3),n.reshape(-1,3),np.r_[np.c_[a,a+1,a+13],np.c_[a+1,a+14,a+13]],c.reshape(-1,3)))
    return out
