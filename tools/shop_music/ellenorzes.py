"""A bolt zenéjének mérése hallgatás nélkül: python3 ellenorzes.py MAPPA [KORÁBBI_MAPPA]
A MAPPA-ban a make_bolt.py és a keveres.py kimenete legyen. Kell hozzá: numpy, scipy, soundfile, librosa, matplotlib.

Megnézi, hogy
- mi változott a korábbi változathoz képest, és mikortól;
- súrlódnak-e a hangszerek (félhangnyira egymástól, negyed másodpercnél tovább);
- mennyi időt tölt a trombita két hang között (0,12 mp fölött már szirénának hallatszik);
- mennyire hasonlít a zene egy-egy része az 1:06-os szaxofonos részre.
A trombita hangmagasságát és erejét a MAPPA/trombita.png mutatja."""
import json,os,sys,glob
import numpy as np,soundfile as sf,librosa
SR=44100
def olvas(d):
    K=json.load(open(d+'/kotta.json')); U=np.array(K['utem']); return K,U,(lambda t: float(np.interp(t,U,np.arange(len(U))-K['ELO'])))
def ido(t): return f'{int(t//60)}:{t%60:05.2f}'

def valtozas(uj,regi):
    A,_,_=olvas(regi); B,_,_=olvas(uj); print('Változás a korábbihoz képest:'); volt=False
    for f in sorted(glob.glob(uj+'/sav_*.npy')):
        n=os.path.basename(f)[4:-4]
        if n not in A['savok']: print('  új sáv:',n); continue
        p,q=np.load(f'{regi}/sav_{n}.npy',mmap_mode='r'),np.load(f,mmap_mode='r'); a,b=A['savok'][n][0],B['savok'][n][0]; lo,hi=max(a,b),min(a+len(p),b+len(q))
        d=np.abs(np.asarray(p[lo-a:hi-a])-np.asarray(q[lo-b:hi-b])).max(1)
        if (d>1e-3).any(): volt=True; print('  ',n,'innen:',ido((lo+int(np.argmax(d>1e-3)))/SR))
    if not volt: print('  a közös szakaszon semmi')

def surlodas(K,ut):
    L=[(k,t,d,m) for k,l in K['kotta'].items() for t,d,m in l]; n=0
    for i,p in enumerate(L):
        for q in L[i+1:]:
            if p[0]==q[0] or (p[3]-q[3])%12 not in (1,11): continue
            kozos=min(p[1]+p[2],q[1]+q[2])-max(p[1],q[1])
            if kozos>.25: n+=1; print(f'  {ido(max(p[1],q[1]))} {p[0]} {p[3]} – {q[0]} {q[3]}, {kozos:.2f} mp')
    print('Súrlódás:',n)

def trombita(d,K):
    N=sorted(K['kotta'].get('trombita',[])); nev='H_trombita'
    if not N or nev not in K['savok']: return
    x=np.load(f'{d}/sav_{nev}.npy').mean(1).astype('f4'); o=K['savok'][nev][0]/SR
    f,_,_=librosa.pyin(x,fmin=150,fmax=1200,sr=SR,frame_length=1536,hop_length=256); m=librosa.hz_to_midi(f); t=np.arange(len(m))*256/SR+o; baj=[]
    for i,(a,l,p) in enumerate(N):
        e=N[i-1][2] if i else p; k=(t>a-.2)&(t<a+min(l,.6)); r=np.nan_to_num(np.minimum(np.abs(m-p),np.abs(m-e))); baj.append((float((r[k]>.5).sum()*256/SR),a,e,p))
    baj.sort(reverse=True); print('Trombita, leghosszabb átmenetek:',', '.join(f'{ido(a)} {e}→{p} {s*1000:.0f} ms' for s,a,e,p in baj[:4]))
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    er=librosa.feature.rms(y=x,frame_length=1024,hop_length=256)[0][:len(m)]; n=int(np.ceil((t[-1]-t[0])/12)); fig,ax=plt.subplots(n,1,figsize=(16,3.6*n),squeeze=False)
    for i,a in enumerate(ax[:,0]):
        t0=t[0]+12*i; a.plot(t,m,lw=1.5); [a.plot([s,s+l],[p,p],c='r',alpha=.4,lw=5) for s,l,p in N]; a.set_xlim(t0,t0+12); a.set_ylim(58,86); a.grid(alpha=.4); b=a.twinx(); b.fill_between(t,er/er.max(),color='g',alpha=.18); b.set_ylim(0,2)
    plt.tight_layout(); plt.savefig(d+'/trombita.png',dpi=60)

def hasonlit(d,K,U):
    y,s=sf.read(d+'/demo.wav'); y=librosa.resample(y.mean(1).astype('f4'),orig_sr=s,target_sr=22050); u=lambda a,b: [U[k+K['ELO']] for k in range(a,b+1)]
    def jell(ut):
        z=y[int(ut[0]*22050):int(ut[-1]*22050)]; c=librosa.feature.chroma_cqt(y=z,sr=22050).mean(1); return c,librosa.feature.mfcc(y=z,sr=22050,n_mfcc=14)[1:].mean(1)
    c0,m0=jell(u(32,40)); print('Hasonlóság az 1:06-os részhez (hangkészlet: 1 a legjobb, hangszín: 0 a legjobb):')
    for a in range(40,K['UTEM']-2,8): b=min(a+8,K['UTEM']); c,m=jell(u(a,b)); print(f'  {ido(U[a+K["ELO"]])} hangkészlet {np.corrcoef(c0,c)[0,1]:.2f}, hangszín {np.linalg.norm(m0-m):.0f}')

if __name__=='__main__':
    d=sys.argv[1].rstrip('/'); K,U,ut=olvas(d)
    if len(sys.argv)>2: valtozas(d,sys.argv[2].rstrip('/'))
    surlodas(K,ut); trombita(d,K); hasonlit(d,K,U)
