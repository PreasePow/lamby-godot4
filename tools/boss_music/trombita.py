# Nyújtott trombita a mély részben: hosszan tartott hangok, amik lassan, megnyúlva csúsznak át egymásba, a szaxofon gyors futamai fölött.
rt=np.random.default_rng(21)
def trumpet_line(notes,at0):                       # notes: (kezdet mp, hossz mp, hang, csúszás mp, erő)
    n=int((notes[-1][0]+notes[-1][1]-at0+.3)*SR); t=np.arange(n)/SR
    m=np.zeros(n); loud=np.zeros(n); vib=np.zeros(n); start=np.zeros(n)
    for k,(a,d,note,gl,g) in enumerate(notes):
        i=int((a-at0)*SR); j=n if k==len(notes)-1 else int((notes[k+1][0]-at0)*SR); u=np.arange(j-i)/SR
        if k==0: m[i:j]=note-1.1*np.exp(-u*17)      # alulról találja meg a hangot
        else:
            s=np.clip(u/max(gl,.05),0,1); s=s*s*(3-2*s); m[i:j]=notes[k-1][2]+(note-notes[k-1][2])*s
        still=np.clip((u-max(gl,.05)-.18)/.45,0,1); vib[i:j]=still
        # Csúszás közben kicsit erősödik, megérkezve kinyílik.
        e=g*(.84+.16*np.clip(u/max(gl,.12),0,1))
        if k==0: e=e*(1-np.exp(-u/.03))
        if k==len(notes)-1: off=np.clip((u-d+.06)/.26,0,1); e=e*(1-off)**1.5; m[i:j]-=1.4*off**2
        loud[i:j]=e; start[i:j]=np.exp(-u*(22 if k==0 else 30))*(1.0 if k==0 else .35 if gl<.2 else 0)
    low=lambda x,f: sosfilt(butter(1,f,fs=SR,output='sos'),x)
    loud=low(loud,22); vib=low(vib,3); wob=np.sin(2*np.pi*np.cumsum(5.2+.4*np.sin(t*1.3))/SR)*vib
    f=hz(m+.4*wob+.4*low(rt.standard_normal(n),4)); p=np.cumsum(f)/SR
    push=np.clip(low(loud,9)*(1+.12*wob),0,1.25)    # a fényesség késve követi a hangerőt: ettől rezes
    y=np.zeros(n)
    for h in range(1,25):
        fh=f*h
        body=.5+1.0*np.exp(-((np.log2(fh/1250))/.75)**2)+.45*np.exp(-((np.log2(fh/2600))/.4)**2)
        y+=body*np.exp(-(h-1)*(.8-.5*np.clip(push,0,1)))*(1.35 if h==2 else 1.0)*(fh<11000)*np.sin(2*np.pi*h*p+.9*h*h*.12)
    y=y*push*(1+.5*start)+.09*start*sosfilt(butter(2,[900,5200],'band',fs=SR,output='sos'),rt.standard_normal(n))
    y+=.012*push*sosfilt(butter(2,[2500,8000],'band',fs=SR,output='sos'),rt.standard_normal(n))
    return np.tanh(y*.7)*env(n,.004,.05)
def trumpet(notes):                                # (ütem, lépés, hossz, hang, csúszás lépésben, erő)
    played=[(T(b,s),T(b,s+l)-T(b,s),m,gl*S,g) for b,s,l,m,gl,g in notes]
    assert not played[0][0]<T(42,0)-.02<played[-1][0]+played[-1][1]-.03,(notes[0],'átlóg a 42. ütemen')
    put('tr',trumpet_line(played,played[0][0]),played[0][0])
trumpet([(28,8,8,66,0,.7),(29,0,8,71,6,.8),(29,8,8,71,0,.85),(30,0,6,71,0,.8),(30,6,8,68,3,.75)])
trumpet([(31,2,6,68,0,.75),(31,8,8,76,8,.9),(32,0,10,76,0,1.0),(32,10,2,75,1,.85),(32,12,8,73,1.5,.85)])
trumpet([(33,8,6,68,0,.75),(33,14,2,69,2,.8),(34,0,8,78,7,.95),(34,8,4,76,2,.9),(34,12,4,73,2,.85),(35,0,8,81,8,1.0),(35,8,8,81,0,1.1),(36,0,4,81,0,1.0),(36,4,10,76,4,.85)])
trumpet([(37,0,8,78,0,.85),(37,8,6,73,3,.8),(37,14,2,69,2,.75),(38,0,6,69,0,.75),(38,6,10,78,9,.95),(39,0,14,76,2,1.0)])
trumpet([(40,0,8,73,0,.8),(40,8,8,68,4,.75),(41,0,8,76,8,.9),(41,8,7,76,0,.95)])
trumpet([(42,0,8,78,0,.9),(42,8,4,76,2,.9),(42,12,4,73,2,.85),(43,0,8,75,3,.9)])
