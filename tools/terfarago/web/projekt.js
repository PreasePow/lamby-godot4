// Térfaragó: külön projektek, importálás, exportálás és küldés.
// Minden projekt a gépen marad (IndexedDB). A kivitt projekt egy zip: benne a beállítások és a saját hangok.
const ZIP = (() => {
  const T = new Uint32Array(256).map((_, i) => { for (let k = 0; k < 8; k++) i = i & 1 ? i >>> 1 ^ 0xedb88320 : i >>> 1; return i; });
  const crc = b => { let c = ~0; for (let i = 0; i < b.length; i++) c = T[(c ^ b[i]) & 255] ^ c >>> 8; return ~c >>> 0; };
  return {
    async ir(l) {
      const ki = [], tart = []; let hely = 0;
      for (const { nev, adat } of l) {
        const b = new Uint8Array(await adat.arrayBuffer()), n = new TextEncoder().encode(nev), c = crc(b);
        const f = (k, kozp) => { const d = new DataView(new ArrayBuffer(k)); let o = 0; d.setUint32(o, kozp ? 0x02014b50 : 0x04034b50, true); o += 4; if (kozp) { d.setUint16(o, 20, true); o += 2; } d.setUint16(o, 20, true); d.setUint16(o + 2, 0x800, true); d.setUint16(o + 8, 0x5c21, true); d.setUint32(o + 10, c, true); d.setUint32(o + 14, b.length, true); d.setUint32(o + 18, b.length, true); d.setUint16(o + 22, n.length, true); if (kozp) d.setUint32(42, hely, true); return d; };
        tart.push(f(46, true), n); ki.push(f(30, false), n, b); hely += 30 + n.length + b.length;
      }
      const m = tart.reduce((a, t) => a + t.byteLength, 0), v = new DataView(new ArrayBuffer(22)); v.setUint32(0, 0x06054b50, true); v.setUint16(8, l.length, true); v.setUint16(10, l.length, true); v.setUint32(12, m, true); v.setUint32(16, hely, true);
      return new Blob([...ki, ...tart, v], { type: 'application/zip' });
    },
    async olvas(blob) {
      const veg = new DataView(await blob.slice(-65557).arrayBuffer()); let i = veg.byteLength - 22; while (i >= 0 && veg.getUint32(i, true) !== 0x06054b50) i--; if (i < 0) throw Error('Ez nem Térfaragó-projekt.');
      const db = veg.getUint16(i + 10, true), k = new DataView(await blob.slice(veg.getUint32(i + 16, true), veg.getUint32(i + 16, true) + veg.getUint32(i + 12, true)).arrayBuffer()), ki = new Map(); let o = 0;
      for (let j = 0; j < db; j++) {
        const mod = k.getUint16(o + 10, true), h = k.getUint32(o + 20, true), nl = k.getUint16(o + 28, true), hol = k.getUint32(o + 42, true), nev = new TextDecoder().decode(new Uint8Array(k.buffer, o + 46, nl)); o += 46 + nl + k.getUint16(o + 30, true) + k.getUint16(o + 32, true);
        const f = new DataView(await blob.slice(hol, hol + 30).arrayBuffer()), a = hol + 30 + f.getUint16(26, true) + f.getUint16(28, true), r = blob.slice(a, a + h);
        ki.set(nev, mod === 0 ? r : await new Response(r.stream().pipeThrough(new DecompressionStream('deflate-raw'))).blob());
      }
      return ki;
    }
  };
})();
const fajlnev = n => (n.normalize('NFC').replace(/[^\p{L}\p{N} ._-]+/gu, '').trim() || 'terfarago').slice(0, 60);

// ---- Küldés: a rendszer saját listája jön fel (Messenger, Discord, Drive, e-mail…)
const kuldheto = (blob, nev) => { if (window.TerfaragoAndroid?.kuld) return true; if (window.claude?.use) return false; try { return !!navigator.canShare?.({ files: [new File([blob], nev, { type: blob.type })] }); } catch { return false; } };
const kuldes = async (blob, nev) => { if (window.TerfaragoAndroid?.kuld) return androidra(blob, nev, true); try { await navigator.share({ files: [new File([blob], nev, { type: blob.type })], title: nev }); } catch (h) { if (h.name !== 'AbortError') uzen('Innen most nem lehet küldeni. Mentsd el, és onnan küldd tovább.'); } };
const androidra = async (blob, nev, kuld) => {
  try { TerfaragoAndroid.kezd(nev, blob.type || 'application/octet-stream'); const l = 393216; for (let i = 0; i < blob.size; i += l) { const u = new Uint8Array(await blob.slice(i, i + l).arrayBuffer()); let s = ''; for (let k = 0; k < u.length; k += 8192) s += String.fromCharCode(...u.subarray(k, k + 8192)); TerfaragoAndroid.darab(btoa(s)); } kuld ? TerfaragoAndroid.kuld() : TerfaragoAndroid.vege(); } catch (h) { uzen('Nem sikerült: ' + h.message); }
};
// Ami egy kész fájllal tehető: mentés, és ahol lehet, küldés.
let keszFajl = null;
const keszGombok = (blob, nev) => { keszFajl = { blob, nev }; return `<div class="sor" style="flex-wrap:wrap"><button class="szoveges fo" data-ki="ment">${ikon('ment')}Mentés a gépemre</button>${kuldheto(blob, nev) ? `<button class="szoveges fo kuld" data-ki="kuld">${ikon('kuld')}Küldés valakinek</button>` : ''}</div>`; };

// ---- Projektek
const PROJ = (() => {
  let most = null, ora, torlendo = null, tolt = false; // most: { id, nev, ido, irat }
  const uj = () => 'p' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6);
  const mind = async () => (await tar('getAll', null, null, 'projekt') || []).sort((a, b) => b.ido - a.ido);
  const ment = async () => {
    clearTimeout(ora); if (!most || tolt) return; most.irat = irat(); most.ido = Date.now();
    // A böngésző gyors tárába is beírja, mert az bezáráskor sem vész el. Ha ott nem fér el, a régit sem hagyja ott.
    if (!LS.set('korhang', { ...most.irat, proj: most.id })) try { localStorage.removeItem('korhang'); } catch {}
    LS.set('korhang-most', most.id); await tar('put', most.id, { ...most }, 'projekt');
  };
  const cimke = () => { $('#projnev').textContent = most?.nev || ''; };
  const nyit = async p => {
    tolt = true; M.all(true); kiv.clear(); T.elo = []; T.uto = []; T.kulcs = ''; M.hurok = null; $('#hurok').setAttribute('aria-pressed', false); M.itt = 0;
    $('#tolt').hidden = false; $('#toltszoveg').textContent = 'Megnyitom: ' + p.nev; $('#toltes').value = 0;
    try {
      most = { ...p }; await dalt(p.irat?.dal || p.dal || 'bolt'); alapra(true);
      if (p.irat) await beolvas(p.irat); else hosszat();
      // Ami ehhez a projekthez nem kell, annak a hangja ne foglalja a memóriát.
      for (const id of [...M.hangok.keys()]) if (!A.savok.some(s => s.id === id)) { M.elt(id); M.hangok.delete(id); }
      if (A.savok.length) kiv.add((A.savok.find(s => s.id === 'szax') || A.savok[0]).id);
    } finally { $('#tolt').hidden = true; tolt = false; }
    cimke(); meret(); frissit(); if (!A.savok.length && !KEPERNYO.nyitva.savok) KEPERNYO.nyit('savok', true); await ment();
  };
  const letrehoz = async (nev, dal, be) => { if (most) await ment(); const p = { id: uj(), nev: nev.trim().slice(0, 40) || 'Névtelen projekt', ido: Date.now(), dal, irat: be || null }; await tar('put', p.id, p, 'projekt'); await nyit(p); return p; };
  const torol = async id => {
    const l = await mind(), p = l.find(q => q.id === id); if (!p) return; await tar('delete', id, null, 'projekt');
    // Azokat a hangokat is törli, amiket már egyik projekt sem használ.
    const kell = new Set(l.filter(q => q.id !== id).flatMap(q => (q.irat?.savok || []).map(s => s.id))); for (const s of p.irat?.savok || []) if (s.sajat && !kell.has(s.id)) await tar('delete', s.id);
    if (most?.id === id) { most = null; const m = l.find(q => q.id !== id); m ? await nyit(m) : await letrehoz('A bolt zenéje', 'bolt'); }
  };
  const csomag = async p => {
    const d = structuredClone(p.irat), l = [];
    for (const s of d.savok) if (s.sajat) { const h = await tar('get', s.id); if (h) { s.fajl = `hangok/${s.id}`; l.push({ nev: s.fajl, adat: h }); } }
    return ZIP.ir([{ nev: 'projekt.json', adat: new Blob([JSON.stringify({ nev: p.nev, irat: d })]) }, ...l]);
  };
  const behoz = async f => {
    let d, nev = f.name.replace(/(\.terfarago|\.korhang)?\.(zip|json)$|\.(terfarago|korhang)$/i, '');
    if (/json$/i.test(f.name)) d = JSON.parse(await f.text());
    else { const z = await ZIP.olvas(f), j = JSON.parse(await (z.get('projekt.json') || new Blob(['{}'])).text()); d = j.irat; nev = j.nev || nev; for (const s of d?.savok || []) if (s.sajat && z.has(s.fajl)) await tar('put', s.id, z.get(s.fajl)); }
    if (!d?.korhang || !Array.isArray(d.savok)) throw Error('Ez nem Térfaragó-projekt.');
    await letrehoz(String(nev), d.dal, d); uzen(`Importálva: ${most.nev}`);
  };
  const ido = t => new Date(t).toLocaleString('hu-HU', { month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' });
  const rajz = async () => {
    await ment(); const l = await mind();
    ablak('Projektek', `<div class="sor" style="margin-bottom:8px"><input type="text" id="projmezo" maxlength="40" placeholder="Az új projekt neve" aria-label="Az új projekt neve"></div><div class="sor" style="flex-wrap:wrap;margin-bottom:18px"><button class="szoveges fo" data-p="ures">${ikon('plusz')}Új, üres projekt</button><button class="szoveges" data-p="bolt">Új a boltzenével</button><button class="szoveges" data-p="behoz">${ikon('nyit')}Importálás</button></div><ul class="lista">${l.map(p => `<li data-id="${esc(p.id)}" class="${p.id === most.id ? 'ez' : ''}"><span><b>${esc(p.nev)}</b><small>${ido(p.ido)}, ${(p.irat?.savok || []).length} sáv${p.id === most.id ? ', most ez van nyitva' : ''}</small></span>${p.id === most.id ? '' : '<button class="kis" data-p="nyit">Megnyitás</button>'}${torlendo === p.id ? '<button class="kis veszely" data-p="torolbiztos">Biztosan törlöd?</button>' : `<button class="kerek" data-p="nevez" aria-label="Átnevezés">${ikon('ceruza', 18)}</button><button class="kerek" data-p="masol" aria-label="Másolat">${ikon('masol', 18)}</button><button class="kerek" data-p="visz" aria-label="Exportálás">${ikon('ment', 18)}</button><button class="kerek" data-p="torol" aria-label="Törlés">${ikon('kuka', 18)}</button>`}</li>`).join('')}</ul><p class="magy">Minden változtatás magától mentődik. A projektek ezen a gépen vannak, ha máshol folytatnád, exportáld.</p>`);
  };
  const visz = async p => { ablak('Projekt exportálása', '<p>Összecsomagolom…</p>'); const b = await csomag(p); ablak('Projekt exportálása', `<p class="magy">${esc(p.nev)}, ${szam(b.size / 1048576, 2)} MB. Benne vannak a saját hangjaid és minden beállítás. Másik gépen az Importálás gombbal lehet folytatni.</p>${keszGombok(b, fajlnev(p.nev) + '.terfarago')}`); };
  return {
    ment, rajz, visz, behoz, get most() { return most; }, get tolt() { return tolt; },
    kesobb() { clearTimeout(ora); ora = setTimeout(ment, 700); },
    async kezd() {
      const l = await mind(), regi = LS.get('korhang');
      if (!l.length) {
        // Első indulás ezzel a változattal: a korábbi munka és a mentések projektként élnek tovább.
        for (const m of LS.get('korhang-mentesek') || []) { const p = { id: uj(), nev: String(m.nev).slice(0, 40), ido: Date.now() - 1000, irat: m.adat }; await tar('put', p.id, p, 'projekt'); }
        return letrehoz('A bolt zenéje', 'bolt', regi?.korhang ? regi : null);
      }
      const p = l.find(q => q.id === LS.get('korhang-most')) || l[0]; if (regi?.proj === p.id) p.irat = regi; await nyit(p);
    },
    indul() {
      $('#proj').onclick = () => rajz(); addEventListener('pagehide', () => { if (most) ment(); });
      AB.addEventListener('click', async e => {
        const b = e.target.closest('[data-p]'), k = e.target.closest('[data-ki]')?.dataset.ki;
        if (k && keszFajl) return k === 'ment' ? menteni(keszFajl.blob, keszFajl.nev) : kuldes(keszFajl.blob, keszFajl.nev);
        if (!b) return; const id = b.closest('li')?.dataset.id, t = b.dataset.p, p = id && (await mind()).find(q => q.id === id), n = $('#projmezo')?.value || ''; if (t !== 'torol') torlendo = null;
        try {
          if (t === 'ures' || t === 'bolt') { AB.close(); await letrehoz(n || (t === 'bolt' ? 'A bolt zenéje' : 'Új projekt'), t); uzen(t === 'ures' ? 'Kész az üres projekt. Kezdd az Új hang gombbal.' : 'Kész az új projekt.'); }
          if (t === 'nyit') { AB.close(); await ment(); await nyit(p); }
          if (t === 'masol') { await tar('put', (p.id = uj()), { ...p, nev: (p.nev + ' másolata').slice(0, 40), ido: Date.now() - 1 }, 'projekt'); rajz(); }
          if (t === 'torol') { torlendo = id; rajz(); } if (t === 'torolbiztos') { await torol(id); rajz(); }
          if (t === 'visz') visz(p);
          if (t === 'nevez') { const s = b.closest('li').querySelector('span'); s.innerHTML = `<input type="text" maxlength="40" value="${esc(p.nev)}" aria-label="Új név">`; const m = s.firstChild; m.focus(); m.select(); m.onkeydown = q => { if (q.key === 'Enter') m.blur(); }; m.onblur = async () => { const u = m.value.trim(); if (u) { p.nev = u; if (most.id === p.id) { most.nev = u; cimke(); } else await tar('put', p.id, p, 'projekt'); } rajz(); }; }
          if (t === 'behoz') { const f = document.createElement('input'); f.type = 'file'; f.accept = '.terfarago,.korhang,.zip,.json,application/zip,application/json,application/octet-stream'; f.onchange = async () => { try { const q = f.files[0]; AB.close(); await behoz(q); } catch (h) { console.warn(h); uzen(h.message || 'Nem sikerült importálni.'); } }; f.click(); }
        } catch (h) { console.warn(h); uzen('Nem sikerült: ' + h.message); }
      });
    }
  };
})();
