# A Play Áruház képei: ikon, borítókép, képernyőképek telefonra és tabletre. Futtatás: python3 bolt.py KIMENET (közben a szerver.py megy).
import sys, os, base64, subprocess
from PIL import Image
from playwright.sync_api import sync_playwright
K = sys.argv[1]; os.makedirs(K, exist_ok=True); CIM = 'http://127.0.0.1:8123/'
s = open('web/ikon.svg').read(); assert ' rx="112"' in s
subprocess.run(['rsvg-convert', '-w', '512', '-h', '512', '-o', f'{K}/ikon_512.png'], input=s.replace(' rx="112"', '').encode(), check=True)
Image.open(f'{K}/ikon_512.png').convert('RGBA').save(f'{K}/ikon_512.png')
KESZ = "document.querySelector('#tolt').hidden && PROJ.most && !PROJ.tolt"
with sync_playwright() as p:
    b = p.chromium.launch(args=['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--autoplay-policy=no-user-gesture-required'])
    def lap(w, h, n, ujj=True):
        g = b.new_context(viewport={'width': w, 'height': h}, device_scale_factor=n, has_touch=ujj, is_mobile=ujj, screen={'width': w, 'height': h}).new_page()
        g.goto(CIM); g.wait_for_function(KESZ, timeout=120000); g.evaluate("document.fonts.ready"); return g
    def var(g, ms=1500): g.wait_for_timeout(ms)
    BUB = "document.querySelector('[data-e=bubor]').click()"
    # A hangszerek szétosztva a buborékon, lejátszás közben.
    SZET = """(()=>{const S=A.savok.filter(s=>!s.nema),M8=[0,-1.1,1.5,.4,-.6,.9,1.9,-1.3,.2,1.2,-.4,.7,-1.6,1.4,.1];S.forEach((s,i)=>{const m=s.reszek[0].m,k=KH.terkepre([1.6*Math.sin(i*2.4),1.6*Math.cos(i*2.4),0]);m.mod='all';m.x=k[0];m.y=k[1];m.mag=M8[i%15]*.8});frissit()})()"""
    MEGY = "M.ugrik(84);document.querySelector('#play').click()"
    for nev, w, h, n in [('telefon', 960, 540, 2), ('tablet', 1280, 800, 2)]:
        g = lap(w, h, n); g.evaluate(SZET); g.evaluate(BUB); g.wait_for_function('GOMB.be()', timeout=60000); g.evaluate(MEGY); var(g, 3000); g.screenshot(path=f'{K}/{nev}_1_buborek.jpg', type='jpeg', quality=92)
        g.evaluate(BUB); g.evaluate("(()=>{for(const s of A.savok)if(s.id!=='szax')s.reszek[0].m.mag=0;const m=van('szax').reszek[0].m;m.mod='kor';m.mag=0;frissit()})()"); var(g, 900)
        if nev == 'telefon':
            g.screenshot(path=f'{K}/{nev}_2_felulrol.jpg', type='jpeg', quality=92); g.evaluate("KEPERNYO.nyit('panel',true)"); var(g, 600); g.screenshot(path=f'{K}/{nev}_3_mozgas.jpg', type='jpeg', quality=92)
            g.evaluate("KEPERNYO.nyit('panel',false);KEPERNYO.nyit('ido',true)"); var(g, 600); g.screenshot(path=f'{K}/{nev}_4_idovonal.jpg', type='jpeg', quality=92)
        else:
            g.screenshot(path=f'{K}/{nev}_2_mozgas.jpg', type='jpeg', quality=92); g.evaluate("SZEDO.nyit()"); var(g, 700); g.screenshot(path=f'{K}/{nev}_3_szetszedes.jpg', type='jpeg', quality=92)
        g.context.close()
    # Borítókép: a buborék közelről, mellette a név.
    g = lap(960, 540, 2); g.evaluate(SZET); g.evaluate(BUB); g.wait_for_function('GOMB.be()', timeout=60000); g.evaluate(MEGY); g.evaluate("kiv.clear();frissit()"); var(g, 2500)
    g.add_style_tag(content='#app *{visibility:hidden}#ter,#ter3d,#szinpad canvas{visibility:visible!important}')
    r = g.evaluate("(()=>{const r=V.getBoundingClientRect(),h=KEPERNYO.hely(r.width,r.height);return [r.left+h.x,r.top+h.y,h.r]})()"); f = r[2] + 30
    g.screenshot(path='/tmp/borito_bub.png', clip={'x': r[0] - f - 24, 'y': r[1] - f, 'width': 2 * f + 48, 'height': 2 * f}); szin = g.evaluate("getComputedStyle(document.querySelector('#szinpad')).backgroundColor")
    kep = base64.b64encode(open('/tmp/borito_bub.png', 'rb').read()).decode()
    g = b.new_context(viewport={'width': 1024, 'height': 500}).new_page(); g.goto(CIM + 'stilus.css'); css = open('web/stilus.css').read(); import re
    betu = ''.join(re.findall(r'@font-face\{[^}]*\}', css))
    g.set_content(f'''<base href="{CIM}"><style>{betu}body{{margin:0;width:1024px;height:500px;background:#1c2021;overflow:hidden;position:relative;color:#f2f3ee}}
      .b{{position:absolute;right:16px;top:4px;width:540px;height:492px;background:url(data:image/png;base64,{kep}) center/contain no-repeat}}
      .n{{position:absolute;left:70px;top:150px;font:800 104px/1 SofiaC,sans-serif}} .s{{position:absolute;left:73px;top:268px;width:360px;font:600 31px/1.25 Sofia,sans-serif;color:#ffc61a}}</style>
      <div class="b"></div><div class="n">Térfaragó</div><div class="s">Te döntöd el, honnan szóljon a zene.</div>'''); var(g, 1200); g.evaluate("document.fonts.ready"); g.screenshot(path=f'{K}/borito_1024x500.png')
    print(szin); b.close()
