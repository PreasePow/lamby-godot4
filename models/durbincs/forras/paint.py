# A durbincs festése: minden folt, sugár és pikkely itt, kódból készül.
import numpy as np, cairo, cv2
from scipy.interpolate import PchipInterpolator, CubicSpline
from scipy.ndimage import gaussian_filter, map_coordinates
K=2.5                                   # textúra-pixel / rajz-egység
X0,X1,Y0,Y1=510,1790,270,740            # a test festett területe
top=np.array([(524,528),(532,508),(560,480),(620,436),(700,392),(780,346),(860,311),(940,294),(1040,293),(1150,309),(1260,336),(1370,379),(1470,427),(1570,472),(1660,494),(1730,496),(1780,493)],float)
bot=np.array([(524,532),(532,552),(560,572),(620,604),(700,645),(780,678),(860,702),(940,716),(1040,722),(1150,724),(1260,723),(1330,716),(1400,692),(1480,655),(1570,625),(1660,612),(1730,612),(1780,616)],float)
top_y=PchipInterpolator(*top.T); bot_y=PchipInterpolator(*bot.T)
OPER=np.array([(752,428),(778,452),(812,500),(843,543),(822,590),(790,628),(748,652)],float)   # kopoltyúfedő széle
PREO=np.array([(708,428),(722,470),(724,530),(706,582),(668,606),(628,598)],float)
MOUTH=np.array([(524,539),(548,552),(572,566),(590,581)],float)
LATERAL=PchipInterpolator([700,860,1050,1250,1450,1600,1790],[430,424,421,440,486,520,548])
def smooth(pts,n=80):
    t=np.r_[0,np.cumsum(np.hypot(*np.diff(pts,axis=0).T))]; s=CubicSpline(t,pts); return s(np.linspace(0,t[-1],n))
def dist(px,py,pts):                    # előjeles távolság egy vonaltól (+ = jobbra tőle)
    best=np.full(px.shape,1e9); sign=np.ones(px.shape)
    for a,b in zip(pts[:-1],pts[1:]):
        d=b-a; t=np.clip(((px-a[0])*d[0]+(py-a[1])*d[1])/(d@d),0,1); ex=px-a[0]-t*d[0]; ey=py-a[1]-t*d[1]; q=np.hypot(ex,ey)
        m=q<best; best=np.where(m,q,best); sign=np.where(m,np.sign(d[1]*ex-d[0]*ey),sign)
    return best*sign
ss=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def mix(c,col,a): return c+(np.array(col,float)-c)*a[...,None]
def body(side):
    rng=np.random.default_rng(20+side); W=int((X1-X0)*K); H=int((Y1-Y0)*K)
    px,py=np.meshgrid(X0+(np.arange(W)+.5)/K,Y0+(np.arange(H)+.5)/K)
    def noise(s,sy=None):
        n=gaussian_filter(rng.standard_normal((H//2,W//2)),(( sy or s)*K/2,s*K/2)); n=cv2.resize(n,(W,H),interpolation=cv2.INTER_CUBIC); return n/n.std()
    n1,n2,n3,n4=noise(3),noise(9),noise(1.1),noise(28)
    t,b=top_y(px[0]),bot_y(px[0]); v=np.clip((py-t)/(b-t),-.1,1.1); lat=LATERAL(px[0]); rel=(py-lat)
    c=np.ones((H,W,3))*np.array((160,141,88.))
    c=mix(c,(140,124,72),ss(-30,-130,rel)*.8)
    c=mix(c,(217,187,146),ss(-3,10,rel)); c=mix(c,(224,192,164),ss(20,90,rel)*ss(1150,1400,px)*.9)
    c=c+(n2*3+n4*4)[...,None]
    # pikkelyháló: két irányú finom vonalka
    k=9.; g=np.minimum(np.abs(((px+py*1.25)/k)%1-.5),np.abs(((px-py*1.25)/k)%1-.5)); net=(1-ss(0,.13,g))*ss(720,800,px)
    c=mix(c,(118,98,60),net*.22)
    # nagy, rojtos szélű foltok
    B=[(836,376,42,72),(918,398,36,46),(1040,335,34,64),(1216,372,44,74),(1362,398,38,34),(1482,470,38,56),(1684,540,30,46),
       (866,506,36,70),(918,512,30,46),(990,452,36,30),(985,528,40,28),(1068,540,44,52),(1202,474,46,74),(1192,594,76,62),(1456,530,42,48),(1318,540,32,22),(1605,556,30,14),(1690,585,32,16),(1756,520,20,18),(1762,572,20,18)]
    f=np.full((H,W),-9.)
    for cx,cy,rx,ry in B:
        cx+=rng.uniform(-9,9)*side; cy+=rng.uniform(-6,6)*side
        f=np.maximum(f,1-np.sqrt(((px-cx)/rx)**2+((py-cy)/ry)**2)**1.5)
    S=[(1090,432,44,18),(1265,575,18,20),(1295,628,32,10),(1365,625,30,11),(1432,600,40,12),(1545,562,20,12),(1535,604,24,6),(1320,488,24,7),(1130,372,60,36),(1555,518,22,6),(1120,480,50,30),(1580,600,30,8)]
    f2=np.full((H,W),-9.)
    for cx,cy,rx,ry in S:
        cx+=rng.uniform(-14,14)*side; f2=np.maximum(f2,1-np.sqrt(((px-cx)/rx)**2+((py-cy)/ry)**2))
    a=ss(-.05,.28,f+n1*.13+n3*.07); core=ss(.25,.85,f+n1*.12)
    a2=ss(.35,.62,f2*.6+n1*.22+n3*.05)*(f2>-.2)
    c=mix(c,(74,54,33),a2*.92); c=mix(c,(70,55,38),a*.93)
    grey=core*ss(640,560,py)*(.55+.25*np.sin((px*.9-py*1.3)*.9+n1)); c=mix(c,(112,108,98),grey*.85)
    # apró pettyek
    dots=ss(2.05,2.5,noise(1.9))*ss(-.2,.5,n2+.2)*ss(730,800,px)*ss(655,600,py); c=mix(c,(78,56,32),dots*.85)
    # a has felé sűrű, függőleges ecsetvonások, alatta kékesfehér has
    str_=noise(1.0,7); edge=ss(.80,.93,v+str_*.022+ss(1330,1480,px)*-.02); c=mix(c,(228,236,238),edge)
    fr=ss(.4,1.5,str_)*np.exp(-((v-.845)/.05)**2)*ss(1080,1130,px)*ss(1500,1380,px); c=mix(c,(88,62,34),fr*.8)
    c=mix(c,(176,198,208),ss(.95,1.0,v)*.75); c=mix(c,(52,46,30),ss(.05,0,v)*ss(560,760,px)*.9)
    c=mix(c,(120,98,52),np.exp(-(rel/1.6)**2)*.55*ss(760,820,px))
    # fej
    op=dist(px,py,smooth(OPER)); pre=dist(px,py,smooth(PREO)); head=ss(-2,-26,px-np.interp(py,[300,392,428,500,543,590,652,700],[800,770,765,812,843,822,748,700]))
    hc=np.ones((H,W,3))*np.array((168,152,84.)); hc=mix(hc,(108,92,48),ss(.34,.02,v)*.85); hc=mix(hc,(150,146,60),np.exp(-((v-.56)/.17)**2)*(.75+.2*n2))
    hc=mix(hc,(232,234,222),ss(.70,.9,v+n1*.015)); hc=mix(hc,(196,210,216),ss(.93,1.0,v))
    hc=mix(hc,(98,100,34),ss(.7,1.9,n1+.35*n2)*np.exp(-((v-.55)/.2)**2)*.7)
    hc=mix(hc,(64,54,24),np.exp(-(((px-600)*.85+(py-478)*.5)/42)**2-(((py-478)*.85-(px-600)*.5+18)/13)**2)*.85)   # sötét csík a szem előtt
    hc=mix(hc,(236,238,226),np.exp(-((pre-9)/11)**2)*.75*(px>600)); hc=mix(hc,(226,232,226),np.exp(-((op+12)/9)**2)*.7)
    hc=mix(hc,(74,56,28),ss(.3,1.4,n1+.4)*np.exp(-((px-745)/34)**2-((py-412)/17)**2)*.9)
    c=c*(1-head[...,None])+hc*head[...,None]
    line=lambda d,w:np.exp(-(d/w)**2)
    ends=lambda P: ss(0,26,np.hypot(px-P[0,0],py-P[0,1]))*ss(0,26,np.hypot(px-P[-1,0],py-P[-1,1]))
    c=mix(c,(112,126,134),line(op,2.6)*ends(OPER)*.95); c=mix(c,(128,142,146),line(pre,2.2)*ends(PREO)*.9)
    c=mix(c,(70,60,40),np.exp(-np.maximum(op,0)/13)*(op>0)*ss(0,30,np.hypot(px-752,py-428))*(np.abs(py-545)<110)*(px<880)*.38)
    gill=dist(px,py,smooth(np.array([(775,470),(782,540),(774,600)],float))); c=mix(c,(168,194,206),line(gill,3)*ss(462,490,py)*ss(612,580,py)*.8)
    lip=dist(px,py,smooth(MOUTH)); near=ss(596,584,px)
    c=mix(c,(186,200,206),ss(17,9,np.abs(lip+1))*near*.9); c=mix(c,(70,74,80),line(lip,2.3)*near)
    c=mix(c,(60,48,24),np.exp(-((px-583)/7)**2-((py-478)/3.4)**2)*.8)
    c=mix(c,(236,222,176),ss(1738,1784,px)*.92)
    return c.clip(0,255).astype(np.uint8)
# --- úszók: cairo, saját rajz ---
CREAM=(.965,.925,.80); PALE=(.93,.945,.93); EDGE=(.50,.545,.58); DOT=(.27,.21,.13); INK=(.09,.085,.09)
FK=3.0
class Fin:
    def __init__(s,box): 
        s.box=box; x0,y0,x1,y1=box; s.w=int((x1-x0)*FK); s.h=int((y1-y0)*FK); s.sf=cairo.ImageSurface(cairo.FORMAT_ARGB32,s.w,s.h); c=s.c=cairo.Context(s.sf); c.scale(FK,FK); c.translate(-x0,-y0); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
    def poly(s,p): s.c.new_path(); [s.c.line_to(*q) for q in p]; s.c.close_path()
    def fill(s,p,g): s.poly(p); s.c.set_source(g); s.c.fill()
    def line(s,p,col,w,a=1): s.c.new_path(); [s.c.line_to(*q) for q in p]; s.c.set_source_rgba(*col,a); s.c.set_line_width(w); s.c.stroke()
    def blob(s,x,y,rx,ry,ang,col,a=1):
        c=s.c; c.save(); c.translate(x,y); c.rotate(ang); c.scale(rx,ry); c.new_path(); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgba(*col,a); c.fill()
    def image(s):
        a=np.ndarray((s.h,s.w,4),np.uint8,s.sf.get_data()).astype(float); al=a[...,3:]; rgb=np.where(al>0,a[...,:3]*255/np.maximum(al,1),0)[...,::-1]
        m=(al[...,0]>8).astype(np.uint8)                        # a szélek színe kifut, hogy ne legyen sötét perem
        _,idx=cv2.distanceTransformWithLabels(1-m,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)[0:2]; lut=np.zeros((idx.max()+1,3)); lut[idx[m>0]]=rgb[m>0]; rgb=np.where(m[...,None]>0,rgb,lut[idx])
        return np.dstack([rgb,al*1.06]).clip(0,255).astype(np.uint8)
def grad(p,q,*st):
    g=cairo.LinearGradient(*p,*q)
    for o,c,a in st: g.add_color_stop_rgba(o,*c,a)
    return g
def closed(pts,n=14):
    p=np.array(pts,float); out=[]
    for i in range(len(p)):
        a,b,c,d=p[i-1],p[i],p[(i+1)%len(p)],p[(i+2)%len(p)]
        for t in np.linspace(0,1,n,endpoint=False): out.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(out)
TIPS=[(903,220),(946,148),(1018,84),(1094,66),(1160,66),(1217,90),(1260,113),(1300,134),(1338,160),(1368,192),(1396,224),(1420,258),(1446,288)]
BASE=[912,946,984,1030,1080,1130,1176,1220,1262,1302,1340,1376,1410,1444]
def spine(i):                             # enyhén hátrahajló tüske
    b=np.array((BASE[i],float(top_y(BASE[i]))+16)); t=np.array(TIPS[i],float); m=(b+t)/2+np.array((-(t[0]-b[0])*.28-3,0))
    s=np.linspace(0,1,24)[:,None]; return (1-s)**2*b+2*s*(1-s)*m+s*s*t
def dorsal():
    rng=np.random.default_rng(5); f=Fin((880,50,1500,470)); n=len(TIPS)
    for i in reversed(range(n)):
        a=spine(i); nxt=spine(i+1) if i+1<n else np.linspace((1444,float(top_y(1444))+16),(1476,330),24)
        k=int(24*(.74 if i>1 else .6)); hook=nxt[k]; t=a[-1]; s=np.linspace(0,1,14)[:,None]; m=t*.35+hook*.65+np.array((9,-16)); back=(1-s)**2*t+2*s*(1-s)*m+s*s*hook
        p=np.vstack([a,back,nxt[:k][::-1]]); f.fill(p,grad(a[8],nxt[8],(0,(.98,.93,.78),1),(.55,CREAM,1),(1,(.90,.90,.86),1)))
        L=np.hypot(*(a[-1]-a[0])); cnt=max(2,int(L/33))
        f.c.save(); f.poly(p); f.c.clip()
        for j in range(cnt):                                  # foltsor a hártyán
            q=(j+.75)/(cnt+.9); A=a[int(q*23)]; Bq=nxt[int(min(q*L/np.hypot(*(nxt[-1]-nxt[0])),.95)*23)]; c=A*.42+Bq*.58; w=max(3.5,(Bq[0]-A[0])*.21)*(1-.35*q)
            f.blob(*(c+rng.normal(0,1.5,2)),w,w*1.35,rng.uniform(-.2,.5),DOT,.85); f.blob(*(c+rng.normal(0,3,2)+(2,-w)),w*.5,w*.7,.3,DOT,.7)
        f.c.restore(); c=f.c; c.save(); f.poly(p); c.clip(); d=(a[-1]-a[-6]); f.blob(*(t+(2,8)),15,30,.25,INK,.95); c.restore()     # fekete csúcs
        f.line(back,EDGE,2.4); f.line(a+(3,0),(.72,.70,.62),2.2,.8); f.line(a,(.42,.42,.40),3.2)
    return f
def soft(box,outline,rays,dash,gradient,seed,ray_a=.75,skip=0.,da=1.):
    rng=np.random.default_rng(seed); f=Fin(box); p=closed(outline); f.fill(p,gradient); c=f.c; c.save(); f.poly(p); c.clip()
    for r in rays:
        r=np.array(r); f.line(r+(0,2),(1,1,.97),1.6,.8); f.line(r,(.60,.57,.48),1.5,ray_a)
        if dash:
            L=np.r_[0,np.cumsum(np.hypot(*np.diff(r,axis=0).T))]; at=L[-1]*skip+dash*rng.uniform(.4,1)
            while at<L[-1]-10:
                x=np.interp(at,L,r[:,0]); y=np.interp(at,L,r[:,1]); x2=np.interp(at+4,L,r[:,0]); y2=np.interp(at+4,L,r[:,1]); f.blob(x,y,rng.uniform(5,9)*(.6+.4*da),rng.uniform(2.2,3.8)*(.5+.5*da),np.arctan2(y2-y,x2-x),DOT,rng.uniform(.6,.9)*da); at+=dash*rng.uniform(.8,1.2)
    c.restore(); f.line(np.vstack([p,p[:1]]),EDGE,3.4); return f
def fan(a0,a1,ends,n,bend=0):
    a0,a1=np.array(a0,float),np.array(a1,float); e=smooth(np.array(ends,float),n); out=[]
    for i,q in enumerate(e):
        s=np.linspace(0,1,16)[:,None]; a=a0+(a1-a0)*i/(n-1); m=(a+q)/2+np.array((0,bend)); out.append((1-s)**2*a+2*s*(1-s)*m+s*s*q)
    return out
def fins():
    F={'dorsal':dorsal()}
    F['dorsal2']=soft((1420,280,1710,520),[(1440,430),(1468,335),(1520,309),(1590,300),(1645,304),(1672,345),(1690,420),(1682,470),(1655,500),(1600,500),(1520,470)],
        fan((1452,440),(1640,500),[(1478,325),(1540,304),(1600,296),(1650,304),(1680,360),(1692,430),(1684,480)],17,-4),21,grad((1500,440),(1640,320),(0,CREAM,1),(1,(.95,.95,.92),.97)),6)
    F['tail']=soft((1680,370,2030,740),[(1700,515),(1752,488),(1850,436),(1930,394),(1972,392),(1998,428),(1994,490),(1977,546),(1993,602),(2008,662),(1998,704),(1962,718),(1905,702),(1822,658),(1748,618),(1700,592)],
        fan((1712,530),(1712,582),[(1938,384),(1996,410),(2002,470),(1982,546),(2000,610),(2014,680),(1950,724)],25),24,grad((1700,550),(1990,550),(0,(.97,.90,.68),1),(.5,CREAM,1),(1,(.93,.95,.95),.97)),7,.75,.16)
    F['anal']=soft((1300,600,1660,830),[(1318,712),(1400,676),(1490,634),(1562,630),(1606,646),(1630,700),(1641,768),(1626,798),(1550,804),(1470,784),(1390,746)],
        fan((1330,716),(1530,640),[(1520,806),(1580,806),(1630,800),(1645,760),(1636,700),(1612,648)],10,6),0,grad((1420,690),(1620,770),(0,CREAM,1),(1,PALE,.97)),8)
    F['pect']=soft((815,520,1130,765),[(832,604),(880,566),(955,546),(1035,553),(1090,586),(1110,642),(1096,700),(1058,736),(1005,742),(945,718),(888,676),(842,636)],
        fan((838,606),(846,632),[(930,546),(1030,548),(1096,584),(1114,645),(1096,706),(1050,742),(990,742),(930,714)],19),26,grad((850,610),(1100,680),(0,(.97,.91,.74),1),(.6,(.95,.93,.86),.98),(1,(.94,.95,.94),.97)),9,.75,.42,.45)
    F['pelv']=soft((850,680,1205,870),[(872,694),(960,700),(1060,712),(1130,728),(1170,762),(1183,806),(1158,836),(1080,848),(990,842),(934,812),(898,756)],
        fan((880,700),(960,706),[(960,836),(1030,850),(1100,850),(1165,836),(1186,800),(1170,756),(1130,724)],11),0,grad((900,700),(1120,830),(0,PALE,1),(.45,(.99,.95,.83),1),(1,PALE,.97)),10)
    return F
if __name__=='__main__':
    L=body(0); R=body(1); cv2.imwrite('t_body.png',np.vstack([L,R])[...,::-1]); print(L.shape)
    for k,f in fins().items(): cv2.imwrite(f't_{k}.png',cv2.cvtColor(f.image(),cv2.COLOR_RGBA2BGRA)); print(k,f.w,f.h)
    # próba: oldalnézet összerakva
    W=1600*2; bg=np.ones((900*2,W,3))*255
    def over(im,x0,y0,k):
        w=int(im.shape[1]*2/k); h=int(im.shape[0]*2/k); im=cv2.resize(im,(w,h),interpolation=cv2.INTER_AREA).astype(float); x=int((x0-480)*2); y=int((y0-20)*2); a=im[...,3:]/255; r=bg[y:y+h,x:x+w]; r[:]=r*(1-a)+im[...,:3]*a
    F={k:f.image() for k,f in fins().items()}
    for k in ('dorsal','dorsal2','tail','anal','pelv'): over(F[k],*fins()[k].box[:2],FK)
    px=X0+np.arange(L.shape[1])/K; py=(Y0+np.arange(L.shape[0])/K)[:,None]; m=(py>top_y(px))&(py<bot_y(px)); over(np.dstack([L,(m*255).astype(np.uint8)]),X0,Y0,K); over(F['pect'],*fins()['pect'].box[:2],FK)
    cv2.imwrite('side.png',bg.astype(np.uint8)[...,::-1])
