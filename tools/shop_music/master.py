#!/usr/bin/env python3
"""A bolt zenéjének masterelése a Térfaragóval: a kész keverés hangereje -16 LUFS lesz, csúcsvédelemmel, OGG-ban.

A program saját hangosságmérője, csúcsvédelme és OGG-kódolója dolgozik (ugyanaz az út, mint az Összegyúrás ablaké),
a keverés arányaihoz és a hangszínéhez nem nyúl. Futtatás:
python3 master.py KEVERES.wav KIMENET.ogg [CÍM]   (a CÍM a futó Térfaragó címe, alapból http://127.0.0.1:8000/)"""
import base64, sys
from playwright.sync_api import sync_playwright
be, ki = sys.argv[1:3]; cim = sys.argv[3] if len(sys.argv) > 3 else 'http://127.0.0.1:8000/'
with sync_playwright() as p:
    b = p.chromium.launch(); g = b.new_page(); g.on('pageerror', lambda e: print('HIBA', e)); g.goto(cim)
    g.wait_for_function("document.querySelector('#tolt').hidden && PROJ.most && !PROJ.tolt", timeout=120000)
    g.route('**/__keveres', lambda r: r.fulfill(path=be, content_type='audio/wav'))
    print(g.evaluate("""async () => {
      const f = await MIDI.kibont(await (await fetch('__keveres')).arrayBuffer(), 48000), l = f.getChannelData(0).slice(), r = f.getChannelData(1).slice(), volt = KH.lufs(l, r);
      KH.hangosit(l, r, 10 ** ((-16 - volt) / 20), .89); const lett = KH.lufs(l, r), x = new Uint8Array(await (await KH.tomorit(l, r, 'ogg', () => {})).arrayBuffer());
      let s = ''; for (let i = 0; i < x.length; i += 32768) s += String.fromCharCode(...x.subarray(i, i + 32768)); window.masterOgg = btoa(s);
      return { mp: l.length / 48000, volt: +volt.toFixed(2), lett: +lett.toFixed(2), MB: +(x.length / 1e6).toFixed(2) }; }"""))
    open(ki, 'wb').write(base64.b64decode(g.evaluate('masterOgg'))); b.close()
