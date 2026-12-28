# tik-ti-tik - tí-tik-ti-tik - tik, majd fél mp szünet: pontosan egy ütem
def click(f):
    n=int(.06*SR); t=np.arange(n)/SR
    y=(np.sin(2*np.pi*f*t)+.6*np.sin(2*np.pi*f*1.71*t))*np.exp(-t*130)
    y+=.8*sosfilt(butter(2,[1500,9000],'band',fs=SR,output='sos'),rng.standard_normal(n))*np.exp(-t*260)
    return y*env(n,.0004,.01)
def bongo(f,g):
    n=int(.2*SR); t=np.arange(n)/SR
    p=2*np.pi*np.cumsum(f*(1+.35*np.exp(-t*60)))/SR
    y=(np.sin(p)+.3*np.sin(2.3*p)*np.exp(-t*40))*np.exp(-t*19)
    y+=.6*sosfilt(butter(2,[700,3500],'band',fs=SR,output='sos'),rng.standard_normal(n))*np.exp(-t*90)
    return y*g*env(n,.001,.03)
for bar in range(28,44):
    for step,g in [(0,1),(2,.6),(3,.85),(5,1),(7,.85),(8,.6),(9,.85),(11,1)]:
        put('cast',click(2250),T(bar,step),.2,g)
    for step in range(0,16,4):
        put('bongo',bongo(330,1.0 if step%8==0 else .75),T(bar,step),-.2)
