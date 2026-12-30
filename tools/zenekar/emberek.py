# Valósághű zenészek a CC0-s MakeHuman-adatokból: test, arc, ruha, haj → egy saját, lapos csontváz a mozdulatokhoz
# Az adatot az epits.sh tölti le az adat/ mappába. Futtatás: python3 emberek.py [név…]  ->  godot/ember/
import sys,json,os,re,gzip,struct,numpy as np
from PIL import Image,ImageFilter
ITT=os.path.dirname(os.path.abspath(__file__))+'/'; A=ITT+'adat/package/assets/'; KI=ITT+'godot/ember/'; os.makedirs(KI,exist_ok=True); open(KI+'.gdignore','w').close()
def be(f):
    b=gzip.open(A+f).read(); assert b[:4]==b'MHP1'; n=struct.unpack('<I',b[4:8])[0]; h=json.loads(b[8:8+n]); d=b[8+n:]; T=dict(Uint32Array='u4',Float32Array='f4',Uint16Array='u2',Uint8Array='u1',Int16Array='i2',Int32Array='i4',Int8Array='i1')
    return h['meta'],{a['name']:np.frombuffer(d,T[a['type']],a['length'],a['offset']) for a in h['arrays']}
MB,B=be('base.pack'); MT,TA=be('targets.pack'); T=MT['targets']; P0=B['positions'].reshape(-1,3).astype('f8'); CAT=json.load(open(A+'catalog.json'))
def cel(n):
    a,c,s=T[n]; i=np.cumsum(TA['idx'][a:a+c].astype('i8'))&65535; f=lambda k:(((np.cumsum((TA[k+'lo'][a:a+c].astype('u2')|(TA[k+'hi'][a:a+c].astype('u2')<<8)).astype('i2').astype('i8'))+32768)&65535)-32768)*s
    return i,np.stack([f('x'),f('y'),f('z')],1)
def ad(P,n,w):
    if abs(w)>1e-4: i,d=cel(n); np.add.at(P,i,d*w)
def test(p):
    P=P0.copy(); o=p['kor']; g=p['nem']
    ko={'young':1-o,'old':o}
    for e,w in p['etn'].items():
        for a,wa in ko.items(): ad(P,f'macrodetails/{e}-{g}-{a}',w*wa)
    iz={k:v for k,v in zip(('minmuscle','averagemuscle','maxmuscle'),(max(0,1-2*p['izom']),1-abs(2*p['izom']-1),max(0,2*p['izom']-1)))}; su={k:v for k,v in zip(('minweight','averageweight','maxweight'),(max(0,1-2*p['suly']),1-abs(2*p['suly']-1),max(0,2*p['suly']-1)))}
    for a,wa in ko.items():
        for i,wi in iz.items():
            for s,ws in su.items():
                w=wa*wi*ws
                if w<1e-4: continue
                n=f'macrodetails/universal-{g}-{a}-{i}-{s}'; n in T and ad(P,n,w); h=p['mag']*2-1; n=f"macrodetails/height/{g}-{a}-{i}-{s}-{'maxheight' if h>0 else 'minheight'}"; n in T and ad(P,n,w*abs(h)); n=f'macrodetails/proportions/{g}-{a}-{i}-{s}-idealproportions'; n in T and ad(P,n,w*.30)
    for n,w in p.get('arc',{}).items():
        for q in ([n] if '/' in n and n in T else [n.replace('*','l'),n.replace('*','r')]): ad(P,q,w)
    return P
CS=['med','der','has','mell','nyak','fej']; 
for s in 'RL': CS+=[f'{b}.{s}' for b in ('kulcs','szem','fk1','fk2','ak1','ak2','kez')]+[f'u{i}{j}.{s}' for i in range(5) for j in range(3)]+[f'{b}.{s}' for b in ('comb','labsz','labf')]
CI={c:i for i,c in enumerate(CS)}
def hova(n):
    s=n[-2:] if n[-2:] in('.L','.R') else ''; b=n[:-2] if s else n
    m=re.match(r'finger(\d)-(\d)',b)
    if m: return f'u{int(m[1])-1}{int(m[2])-1}{s}'
    for a,c in (('metacarpal','kez'),('wrist','kez'),('upperarm01','fk1'),('upperarm02','fk2'),('lowerarm01','ak1'),('lowerarm02','ak2'),('clavicle','kulcs'),('shoulder01','kulcs'),('upperleg','comb'),('lowerleg','labsz'),('foot','labf'),('toe','labf'),('eye','szem')):
        if b.startswith(a): return c+s
    if b in('root','pelvis'): return 'med'
    if b in('spine05','spine04'): return 'der'
    if b=='spine03': return 'has'
    if b in('spine02','spine01','breast'): return 'mell'
    if b.startswith('neck'): return 'nyak'
    return 'fej'
SW=np.zeros((len(P0),len(CS)),'f4'); vi=np.repeat(np.arange(len(P0)),np.diff(B['wOff'].astype('i8'))); mp=np.array([CI[hova(b['name'])] for b in MB['bones']]); np.add.at(SW,(vi,mp[B['wBone']]),B['wVal'])
def norm(v): return v/max(1e-9,np.linalg.norm(v))
def bz(z,up): z=norm(z); x=norm(np.cross(up,z)); return np.stack([x,np.cross(z,x),z],1)
def keret(b,o): M=np.eye(4); M[:3,:3]=b; M[:3,3]=o; return M
def csontok(P):
    J=lambda n: P[MB['joints'][n]].mean(0); R={c:np.eye(4) for c in CS}; I={}
    for s,sg in (('R',1),('L',-1)):
        h=lambda b,e='head': J(f'{b}.{s}____{e}'); S,E,W=h('upperarm01'),h('lowerarm01'),h('wrist'); hat=np.array([0,-.35,-1.0])
        for c in('fk1','fk2'): R[f'{c}.{s}']=keret(bz(E-S,hat),S)
        for c in('ak1','ak2'): R[f'{c}.{s}']=keret(bz(W-E,hat),E)
        mb=[h(f'finger{i}-1') for i in range(1,6)]; z=norm(mb[2]-W); x=norm(sg*(mb[1]-mb[4])); y=norm(np.cross(z,x)); x=np.cross(y,z); H=np.stack([x,y,z],1); R[f'kez.{s}']=keret(H,W); uj=[]
        for i in range(1,6):
            q=[h(f'finger{i}-1'),h(f'finger{i}-2'),h(f'finger{i}-3'),h(f'finger{i}-3','tail')]
            for j in range(3): R[f'u{i-1}{j}.{s}']=keret(bz(q[j+1]-q[j],y),q[j])
            uj.append(dict(b=(H.T@(q[0]-W)).tolist(),l=[float(np.linalg.norm(q[j+1]-q[j])) for j in range(3)]))
        C,Kn,F=h('upperleg01'),h('lowerleg01'),h('foot'); el=np.array([0,0,1.0]); R[f'comb.{s}']=keret(bz(Kn-C,el),C); R[f'labsz.{s}']=keret(bz(F-Kn,el),Kn); R[f'labf.{s}']=keret(np.eye(3),F); R[f'szem.{s}']=keret(np.eye(3),h('eye')); R[f'kulcs.{s}']=keret(np.eye(3),h('clavicle'))
        I[s]=dict(S=S.tolist(),V1=float(np.linalg.norm(E-S)),V2=float(np.linalg.norm(W-E)),uj=uj,csipo=C.tolist(),comb=float(np.linalg.norm(Kn-C)),labsz=float(np.linalg.norm(F-Kn)),boka=F.tolist(),kulcs=h('clavicle').tolist(),szem=h('eye').tolist())
    I['fej']=J('head____head').tolist(); I['nyak']=J('neck01____head').tolist(); I['szaj']=((J('oris01____tail')+J('oris05____tail'))/2 if 'oris01____tail' in MB['joints'] else J('jaw____tail')).tolist(); return R,I
def normalok(P,q):
    n=np.zeros_like(P); 
    for a,b,c in ((0,1,2),(0,2,3)): t=np.cross(P[q[:,b]]-P[q[:,a]],P[q[:,c]]-P[q[:,a]]); [np.add.at(n,q[:,k],t) for k in (a,b,c)]
    return n/np.maximum(1e-12,np.linalg.norm(n,axis=1))[:,None]
def halo(P,W,q,uvq,uv,alakok=(),n=None):                           # csúcsok szétválasztása a textúra varratainál
    n=normalok(P,q) if n is None else n; k=np.stack([q.ravel(),uvq.ravel()],1); u,inv=np.unique(k,axis=0,return_inverse=True); f=inv.reshape(-1,4); tri=np.concatenate([f[:,[0,2,1]],f[:,[0,3,2]]]); tri=tri[(tri[:,0]!=tri[:,1])&(tri[:,1]!=tri[:,2])&(tri[:,0]!=tri[:,2])]
    w=W[u[:,0]]; bi=np.argsort(-w,1)[:,:4]; bw=np.take_along_axis(w,bi,1); bw/=np.maximum(1e-9,bw.sum(1))[:,None]; t=uv[u[:,1]].copy(); t[:,1]=1-t[:,1]
    return dict(p=P[u[:,0]].astype('f4'),n=n[u[:,0]].astype('f4'),uv=t.astype('f4'),i=tri.astype('i4'),b=bi.astype('i4'),w=bw.astype('f4'),a=[(a[u[:,0]]).astype('f4') for a in alakok])
def ruha(f,P):
    m,a=be(f); r=a['refs'].reshape(-1,3).astype('i8'); w=a['weights'].reshape(-1,3); sc=np.array([abs(P[s[0]][k]-P[s[1]][k])*10/s[2] if s else 1.0 for k,s in enumerate(m['scale'] or [None]*3)])*.1; Q=(P[r]*w[:,:,None]).sum(1)+a['offsets'].reshape(-1,3)*sc
    return Q,(SW[r]*w[:,:,None]).sum(1).clip(0),a['faceVerts'].reshape(-1,4).astype('i8'),a['faceUVs'].reshape(-1,4).astype('i8'),a['uvs'].reshape(-1,2),a['deleteVerts'].astype('i8'),m
kt=set()
def tex(n,mi='',mer=2048,**k):
    ki=re.sub(r'\.(png|jpg)$','',n)+mi
    if ki in kt: return ki
    kt.add(ki); im=Image.open(A+'textures/'+n); im=im.convert('RGBA') if n.endswith('png') else im.convert('RGB')
    if mi=='_nm':                                                      # finom bőrdomborzat a bőr képéből
        g=np.asarray(im.convert('L').resize((mer,mer),Image.LANCZOS),'f4'); g=g-np.asarray(Image.fromarray(g.clip(0,255).astype('u1')).filter(ImageFilter.GaussianBlur(9)),'f4'); gx=(np.roll(g,-1,1)-np.roll(g,1,1)); gy=(np.roll(g,-1,0)-np.roll(g,1,0)); s=k.get('ero',.055); v=np.stack([-gx*s,gy*s,np.ones_like(g)],2); v/=np.linalg.norm(v,axis=2)[:,:,None]; Image.fromarray(((v*.5+.5)*255).astype('u1')).save(KI+ki+'.jpg',quality=93); return ki
    if max(im.size)>mer: im=im.resize((mer,mer),Image.LANCZOS)
    im.save(KI+ki+('.png' if im.mode=='RGBA' else '.jpg'),**({} if im.mode=='RGBA' else dict(quality=94))); return ki
def epit(nev,p):
    P=test(p); al={}
    e=max(p['etn'],key=p['etn'].get); kif=lambda n,w,Q: ad(Q,f'expression/units/{e}/{n}',w)
    for n,w in p.get('mim',{}).items(): kif(n,w,P)
    KAR=1.15
    for n,w in (('*-upperarm-scale-vert-incr',KAR),('*-lowerarm-scale-vert-incr',KAR*.8)):
        for o in 'lr': 'armslegs/'+n.replace('*',o) in T and ad(P,'armslegs/'+n.replace('*',o),w)
    P[:,1]-=P[:13380,1].min(); P*=.1; sk0=p['cm']/100/P[:13380,1].max(); P*=sk0; R,I=csontok(P)
    def alak(d):
        Q=np.zeros_like(P)
        for n,w in d.items(): kif(n,w,Q)
        return Q*.1*sk0
    AL=[alak({'eye-left-closure':1.0,'eye-right-closure':1.0}),alak({'mouth-pursing':.75,'mouth-protusion':.25,'mouth-compression':.25})]
    H=[]; tor=set(); Q=B['faceVerts'].reshape(-1,4).astype('i8'); UQ=B['faceUVs'].reshape(-1,4).astype('i8'); N=normalok(P,Q)
    for t in p['ruha']:
        V,w,q,uq,uv,d,m=ruha('proxies/'+t['f']+'.pack',P); tor|=set(d.tolist()); mt=m['material']; ny=np.ones(1)
        H.append((halo(V,w,q,uq,uv),dict(nev='ruha',tex=tex(t.get('tex') or mt['diffuse'],mer=1024),nm=tex(mt['normal'],mer=1024) if 'normal' in mt else '',szin=t.get('szin',[1,1,1]),erd=t.get('erd',.85),fajta='ruha')))
    j=~np.isin(Q,np.array(sorted(tor),'i8') if tor else np.array([-1])).any(1); sk=p['bor']
    H.insert(0,(halo(P,SW,Q[j],UQ[j],B['uvs'].reshape(-1,2),AL,N),dict(nev='bor',tex=tex(sk),nm=tex(sk,'_nm'),szin=p.get('borszin',[1,1,1]),erd=.5,fajta='bor')))
    V,w,q,uq,uv,d,m=ruha('proxies/eyes_high-poly.pack',P); H.append((halo(V,w,q,uq,uv),dict(nev='szem',tex=tex('eyes_'+p['szem']+'.png',mer=1024),nm='',szin=[1,1,1],erd=.08,fajta='szem')))
    for f,sz,fa in [('eyebrows_'+p['szemold'],p.get('hajszin'),'szor'),('eyelashes_eyelashes0%d'%p.get('pilla',1),None,'szor')]+([('hair_'+p['haj'],p.get('hajszin'),'haj')] if p.get('haj') else []):
        V,w,q,uq,uv,d,m=ruha('proxies/'+f+'.pack',P); a=[ruha('proxies/'+f+'.pack',P+x)[0]-V for x in AL]; dy=m['material']['diffuse']; dy2=dy.replace('.png','_dye.png').replace('.jpg','_dye.jpg'); fe=fa=='haj' and sz and os.path.exists(A+'textures/'+dy2)
        H.append((halo(V,w,q,uq,uv,a),dict(nev=fa,tex=tex(dy2 if fe else dy),nm='',szin=(sz or [1,1,1]) if fa=='haj' or f.startswith('eyebrow') else [1,1,1],erd=.55 if fa=='haj' else .8,fajta=fa)))
    fej=dict(csontok=CS,rest=[R[c].T.ravel().tolist() for c in CS],I=I,mag=float(P[:13380,1].max()),h=[]); by=b''
    ka=[h for h,m in H if m['fajta']=='ruha' and 'fedora' in m['tex']]                          # kalap alól ne lógjon ki a haj
    if ka:
        kp=np.asarray(ka[0]['p']); zk=np.linspace(-np.pi,np.pi,25); kx=kp[:,0].mean(); kz=kp[:,2].mean(); ks=np.arctan2(kp[:,0]-kx,kp[:,2]-kz); al_=np.array([kp[(ks>=zk[i])&(ks<zk[i+1]),1].min() if ((ks>=zk[i])&(ks<zk[i+1])).any() else kp[:,1].min() for i in range(24)])
        for h,m in H:
            if m['fajta']=='haj':
                p_=np.asarray(h['p']); sz_=np.clip(np.digitize(np.arctan2(p_[:,0]-kx,p_[:,2]-kz),zk)-1,0,23); fel_=p_[:,1]>al_[sz_]+.012; I3=np.asarray(h['i']).reshape(-1,3); h['i']=I3[~fel_[I3].any(1)].ravel().astype(np.asarray(h['i']).dtype)
    for h,m in H:
        r=dict(m); r['vn'],r['in']=len(h['p']),h['i'].size
        for k in('p','n','uv','i','b','w'): r['o_'+k]=len(by); by+=h[k].tobytes()
        r['alak']=[]
        for a in h['a']: r['alak'].append(len(by)); by+=a.tobytes()
        fej['h'].append(r)
    open(KI+nev+'.bin','wb').write(by); json.dump(fej,open(KI+nev+'.json','w')); print(nev,'magas',round(fej['mag'],2),'száj',np.round(I['szaj'],3),'váll',np.round(I['R']['S'],3),'kar',round(I['R']['V1'],3),round(I['R']['V2'],3),'kéz',np.round(I['R']['uj'][2]['b'],3),np.round(I['R']['uj'][2]['l'],3),'háló',sum(len(h['p']) for h,_ in H))
EL='outfit_male_elegantsuit01'; CSO='outfit_toigo_suit_with_jacket_and_bowtie'; SZM='outfit_toigo_suit_with_dinner_jacket'; KET='outfit_toigo_male_double-breasted_suit'; NK='outfit_toigo_female_double-breasted_suit'; NO='outfit_toigo_female_suit'; c4=dict(f='shoes_shoes04')
def f(n,**k): return dict(f=n,**k)
Z={
 'szax':dict(cm=182,nem='male',kor=.30,etn={'african':1},izom=0.42,suly=0.48,mag=.5,bor='skin_middleage_african_male.jpg',szem='darkbrown',szemold='eyebrow006',haj=None,ruha=[f(SZM),c4,f('hat_fedora_cocked',szin=[.23,.22,.23])],arc={'head/head-square':.4,'nose/nose-scale-horiz-incr':.25,'chin/chin-width-incr':.3}),
 'trombita':dict(cm=179,nem='male',kor=.12,etn={'caucasian':1},izom=0.38,suly=0.38,mag=.5,bor='skin_young_caucasian_male2.jpg',szem='blue',szemold='eyebrow002',haj='short02',hajszin=[.25,.15,.085],ruha=[f(CSO),c4],arc={'head/head-rectangular':.4,'nose/nose-hump-incr':.3,'chin/chin-prominent-incr':.3}),
 'klarinet':dict(cm=166,nem='female',kor=.12,etn={'caucasian':1},izom=0.30,suly=0.38,mag=.5,bor='skin_young_caucasian_female.jpg',szem='green',szemold='eyebrow010',pilla=2,haj='toigo_curled_under_bob',hajszin=[.40,.215,.10],ruha=[f(NO,szin=[1.35,.50,.50]),f('shoes_shoes03')],arc={'head/head-oval':.6,'nose/nose-point-up':.3}),
 'harsona':dict(cm=175,nem='male',kor=.28,etn={'asian':1},izom=0.35,suly=0.43,mag=.5,bor='skin_middleage_asian_male.jpg',szem='brown',szemold='eyebrow004',haj='short01',hajszin=[.09,.08,.08],ruha=[f(KET),c4],arc={'cheek/*-cheek-bones-incr':.3}),
 'tuba':dict(cm=178,nem='male',kor=.48,etn={'caucasian':1},izom=0.30,suly=0.62,mag=.5,bor='skin_middleage_caucasian_male.jpg',szem='grey',szemold='eyebrow003',haj='short04',hajszin=[.78,.76,.73],ruha=[f(EL,szin=[2.2,1.9,1.6]),c4],arc={'head/head-round':.25,'neck/neck-double-incr':.4,'nose/nose-volume-incr':.3}),
 'kfag':dict(cm=163,nem='female',kor=.32,etn={'asian':1},izom=0.30,suly=0.38,mag=.5,bor='skin_middleage_asian_female.jpg',szem='darkbrown',szemold='eyebrow009',pilla=2,haj='toigo_blunt_bob_with_bangs',hajszin=[.08,.07,.07],ruha=[f(NK,szin=[.7,.8,1.25]),c4],arc={'head/head-oval':.4}),
 'bogo':dict(cm=184,nem='male',kor=.66,etn={'african':1},izom=0.30,suly=0.38,mag=.5,bor='skin_old_african_male.jpg',szem='darkbrown',szemold='eyebrow007',haj='short04',hajszin=[.40,.385,.36],ruha=[f(KET,szin=[1.25,.95,.75]),c4,f('hat_fedora_cocked',szin=[.42,.34,.27])],arc={'nose/nose-scale-horiz-incr':.3,'cheek/*-cheek-bones-incr':.3}),
 'hegedu':dict(cm=168,nem='female',kor=.10,etn={'african':1},izom=0.30,suly=0.38,mag=.5,bor='skin_young_african_female.jpg',szem='brown',szemold='eyebrow011',pilla=3,haj='elvs_reverse_french_braid_bun',hajszin=[.12,.09,.075],ruha=[f(NO,szin=[.55,1.0,.95]),f('shoes_shoes03')],arc={'head/head-oval':.5}),
 'zongora':dict(cm=180,nem='male',kor=.45,etn={'african':.55,'caucasian':.45},izom=0.30,suly=0.43,mag=.5,bor='skin_middleage_african_male.jpg',szem='brown',szemold='eyebrow005',haj='short04',hajszin=[.11,.09,.08],ruha=[f(CSO,szin=[1.3,1.1,1.0]),c4],arc={'head/head-triangular':.3}),
 'marimba':dict(cm=165,nem='female',kor=.14,etn={'asian':.6,'caucasian':.4},izom=0.30,suly=0.38,mag=.5,bor='skin_young_asian_female.jpg',szem='brown',szemold='eyebrow012',pilla=2,haj='ponytail01',hajszin=[.16,.10,.07],ruha=[f(NK,szin=[1.1,.9,1.0]),c4],arc={'head/head-oval':.4}),
 'dob':dict(cm=178,nem='male',kor=.18,etn={'caucasian':.8,'african':.2},izom=0.42,suly=0.41,mag=.5,bor='skin_young_caucasian_male.jpg',szem='brownlight',szemold='eyebrow003',haj='culturalibre_hair_02',hajszin=[.20,.13,.09],ruha=[f(EL,szin=[1.4,1.4,1.5]),c4],arc={'head/head-square':.3,'nose/nose-scale-depth-incr':.3}),
 'cint':dict(cm=184,nem='male',kor=.50,etn={'caucasian':1},izom=0.30,suly=0.48,mag=.5,bor='skin_middleage_caucasian_male.jpg',szem='lightblue',szemold='eyebrow001',haj='short04',hajszin=[.40,.30,.19],ruha=[f(KET,szin=[.75,.8,.85]),c4],arc={'head/head-rectangular':.6,'nose/nose-scale-vert-incr':.4}),
 'uto':dict(cm=176,nem='male',kor=.40,etn={'asian':.45,'caucasian':.55},izom=0.46,suly=0.55,mag=.5,bor='skin_middleage_asian_male.jpg',szem='darkbrown',szemold='eyebrow006',haj=None,hajszin=[.1,.08,.07],ruha=[f(CSO,szin=[.9,.7,.7]),c4],arc={'head/head-round':.4,'chin/chin-width-incr':.3}),
}
if __name__=='__main__':
    for n in (sys.argv[1:] or Z): epit(n,Z[n])
