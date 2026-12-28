# Plüss Lamby: a játékbeli fej alakja, ülő testtel. x jobbra, y fel, z a néző felé.
import numpy as np
def V(*a): return np.array(a,float)
def smin(a,b,k): h=np.maximum(k-np.abs(a-b),0)/k; return np.minimum(a,b)-h*h*k*.25
def cone(p,a,b,ra,rb):
    a,b=V(*a),V(*b); d=b-a; h=np.clip((p-a)@d/(d@d),0,1); return np.linalg.norm(p-a-h[...,None]*d,axis=-1)-(ra+(rb-ra)*h)
def ball(p,c,r): return np.linalg.norm(p-V(*c),axis=-1)-r
HC=V(0,43.6,1.5); HS=1.30; TILT=.05
def headp(p):
    q=(p-HC)/HS; c,s=np.cos(TILT),np.sin(TILT); return np.stack([c*q[...,0]+s*q[...,1],-s*q[...,0]+c*q[...,1],q[...,2]],-1)
def unhead(q):
    c,s=np.cos(TILT),np.sin(TILT); return np.stack([c*q[...,0]-s*q[...,1],s*q[...,0]+c*q[...,1],q[...,2]],-1)*HS+HC
PUFFS=[(0,10.2,4.6,4.2),(-4.6,9.6,4.4,3.9),(4.6,9.6,4.4,3.9),(-8.4,7.4,1.4,3.7),(8.4,7.4,1.4,3.7),(-3.4,12.4,-.5,4.4),(3.4,12.4,-.5,4.3),(-7.4,9.6,-4,4.3),(7.4,9.6,-4,4.3),(0,10,-7,5.),(-6,5,-8.4,4.6),(6,5,-8.4,4.6),(0,1,-10,4.8),(-5.4,-1,-8.6,4.),(5.4,-1,-8.6,4.)]
TUFTS=[((-2.2,14.6,1),(-.9,18.0,2.0),2.4),((1.,14.8,.5),(4.6,19.2,1.),2.7),((4.6,13.8,0),(8.8,16.2,.2),2.3),((-5.2,13.2,.5),(-8.2,15.8,1.2),2.3),((8.4,10.,0),(11.8,10.8,-1),2.1),((-8.4,9.8,0),(-11.6,10.2,-1),2.1),((.8,10.6,7.4),(2.8,8.2,9.6),2.4),((-3.8,10.2,7.2),(-2.4,8.,9.4),2.3)]
def skin(q):
    d=np.linalg.norm(q,axis=-1)-11.5; d=smin(d,ball(q,(0,-4,3),8.8),5.)
    for s in (-1,1): d=smin(d,ball(q,(4.8*s,-4.8,2.8),6.4),5.)
    return d
def wool(q):
    d=np.full(q.shape[:-1],99.)
    for x,y,z,r in PUFFS: d=smin(d,ball(q,(x,y,z),r),1.5)
    for a,b,r in TUFTS:
        a_,b_=V(*a),V(*b); m=(a_+b_)/2+V((b_[0]-a_[0])*.24,-.7,0); d=smin(d,np.minimum(cone(q,a_,m,r,r*.72),cone(q,m,b_,r*.72,.75)),1.6)
    return d
def earp(q):
    a=.12; r=np.stack([np.abs(q[...,0]),q[...,1],q[...,2]],-1)-V(8.6,0,-1.8); c,s=np.cos(a),np.sin(a); return np.stack([c*r[...,0]-s*r[...,2]*1,r[...,1],s*r[...,0]+c*r[...,2]],-1)+V(9,0,-1)
def hollow(q): e=earp(q); return cone(e,(13.4,-.6,3.4),(20.4,-4.4,1.9),2.9,1.5)
def ear(q):
    e=earp(q); e=np.stack([e[...,0],e[...,1],(e[...,2]+1)*1.45],-1); d=cone(e,(9,1.4,0),(15.2,-.2,0),3.1,4.9); d=smin(d,cone(e,(15.2,-.2,0),(21.2,-4.8,0),4.9,2.9),2.)*.72; return -smin(-d,hollow(q),1.)
face=lambda p:smin(skin(headp(p)),ear(headp(p)),2.4)*HS
# apró, göndör csomók a bundán
curls=lambda p:wool(headp(p))*HS-.30*(np.sin(p[...,0]*2.5+1.1*np.sin(p[...,1]*1.3))*np.sin(p[...,1]*2.6+1.2*np.sin(p[...,2]*1.2))*np.sin(p[...,2]*2.4+np.sin(p[...,0]*1.4)))
# --- test: ülő póz ---
def torso(p):
    d=cone(p*V(1,1,1.06),(0,26.8,0),(0,9.5,.2),7.6,11.8); d=smin(d,ball(p,(0,7.7,2.5),10.9),4.)
    for s in (-1,1): d=smin(d,ball(p,(7.2*s,26.0,.4),4.35),3.)
    return np.maximum(d,-p[...,1]+.15)
SH=lambda s:V(8.6*s,26.6,.8); HA=lambda s:V(21.4*s,12.4,6.2); HI=lambda s:V(6.2*s,6.,4.5); FO=lambda s:V(12.0*s,5.85,19.6)
def sleeves(p): return np.minimum(*[cone(p,SH(s),SH(s)+(HA(s)-SH(s))*.80,4.15,4.75) for s in (-1,1)])
def hands(p):
    d=99.
    for s in (-1,1):
        a=SH(s)+(HA(s)-SH(s))*.74; h=smin(cone(p,a,HA(s),4.1,4.7),cone(p,HA(s)+V(-1.2*s,.6,1.),HA(s)+V(-2.6*s,1.6,4.4),2.1,1.8),1.8); d=np.minimum(d,h)
    return d
def legs(p): return np.minimum(*[np.maximum(cone(p,HI(s),HI(s)+(FO(s)-HI(s))*.72,6.3,6.1),-p[...,1]+.1) for s in (-1,1)])
def hoof(p):
    d=99.
    for s in (-1,1):
        c=FO(s)+V(.2*s,.5,1.4); q=(p-c)/V(6.3,6.4,4.9); b=(np.linalg.norm(q,axis=-1)-1)*5.6; g=np.hypot(p[...,0]-c[0],(p[...,2]-c[2]-5.6)*.8)-.62; g=np.maximum(g,p[...,1]-c[1]-1.6); b=-smin(-b,g,1.0); d=np.minimum(d,np.maximum(b,-p[...,1]+.1))
    return d
def ring(p,c,R,r,tilt,sq=1.):
    q=p-V(*c); y=q[...,1]-tilt*q[...,2]; return np.hypot(np.hypot(q[...,0],q[...,2]*sq)-R,y)-r
def scarf(p):
    d=smin(ring(p,(0,28.9,.8),9.0,3.05,-.16),ring(p,(0,31.8,.8),7.9,2.7,.10),.6)
    k=ball(p,(4.8,27.9,10.0),3.0)                                                                  # csomó
    def tail(P,w): 
        d=99.
        for a,b in zip(P[:-1],P[1:]):
            a_,b_=V(*a),V(*b); e=b_-a_; h=np.clip((p-a_)@e/(e@e),0,1); q=p-a_-h[...,None]*e; t=e/np.linalg.norm(e); sx=np.cross(t,V(0,0,1)); sx/=np.linalg.norm(sx); n=np.cross(sx,t); u=np.stack([q@sx,q@n,q@t],-1); b2=np.abs(u)-V(w,.35,0); d=np.minimum(d,np.linalg.norm(np.maximum(b2,0),axis=-1)+np.minimum(b2.max(-1),0)-.75)
        return d
    d=smin(d,k,1.4); d=smin(d,tail([(5.4,26.8,10.7),(7.4,21.4,11.8),(8.4,15.8,12.6)],1.85),1.); return smin(d,tail([(4.0,26.6,10.9),(2.8,22.2,12.1),(1.9,18.4,13.0)],1.75),1.)
PARTS=dict(face=face,wool=curls,torso=torso,sleeves=sleeves,hands=hands,legs=legs,hoof=hoof,scarf=scarf)
BOX=dict(face=((-33,23,-16),(33,61,19)),wool=((-20,30,-19),(20,72,17)),torso=((-15,-1,-15),(15,37,16)),sleeves=((-27,5,-6),(27,33,13)),hands=((-29,5,-3),(29,23,18)),legs=((-21,-1,-4),(21,15,26)),hoof=((-22,-1,12),(22,16,30)),scarf=((-15,13,-14),(15,37,18)))
