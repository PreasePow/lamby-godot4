"""A kepek/k_*.png állóképeket egy lapra rakja: python3 lap.py HÁNY OSZLOP SZÉLESSÉG"""
import os,sys
from PIL import Image
K=os.path.dirname(os.path.abspath(__file__))+'/kepek/'; n,o,w=(int(a) for a in (sys.argv[1:]+['1','2','960'][len(sys.argv)-1:])[:3])
I=[Image.open(f'{K}k_{i}.png').convert('RGB') for i in range(n)]; h=I[0].height*w//I[0].width; s=(n+o-1)//o; W=Image.new('RGB',(o*w+(o-1)*6,s*h+(s-1)*6))
for i,m in enumerate(I): W.paste(m.resize((w,h),Image.LANCZOS),((i%o)*(w+6),(i//o)*(h+6)))
W.save(K+'lap.png')
