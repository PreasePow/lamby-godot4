// Térfaragó: Segéd. Egy kész zenét szed szét: énekre és zenére, vagy énekre, dobra, basszusra és a többire.
// Minden a gépen történik, nem kell hozzá se bejelentkezés, se net. Az éneket a Spleeter hálózata választja le.
const SZEDO = (() => {
  const SRZ = 44100, N = 512 * 1024 + 3072, LEP = 448 * 1024, ELO = 32768, KEZD = 24576, SZEL = 16384;
  const RESZ = { 2: [['Ének', 'mikrofon', '#f29fa9', 0, 1.2, .1], ['Zene', 'sajat', '#7fd0c4', 0, 2.2, .7]], 4: [['Ének', 'mikrofon', '#f29fa9', 0, 1.2, .1], ['Dob', 'dobszett', '#8bc98a', -55, 1.8, .35], ['Basszus', 'basszus', '#ab86d6', 55, 1.8, 0], ['Többi hangszer', 'sajat', '#f2c464', 0, 2.6, .8]] };
  let allj = false, megy = false, sav = null, mibe = 4, csapat = null;
  const nyitva = () => AB.open && !!AB.querySelector('#szedo');

  // A munkások: annyi szál, amennyit a gép elbír. Mindegyiknek kell kb. 200 MB memória.
  const munkasok = async jelez => {
    if (csapat) return csapat; const le = async (n, a, b) => { const v = await fetch('szetszedo/' + n); if (!v.ok) throw Error('Hiányzik a Segéd egyik fájlja.'); const t = await v.arrayBuffer(); jelez(b); return t; };
    jelez(.05); const wasm = await le('szetszedo.wasm', 0, .1), sulyok = [await le('enek.bin', 0, .5), await le('kiseret.bin', 0, .9)];
    const db = Math.max(1, Math.min(4, (navigator.hardwareConcurrency || 2) >> 1, (navigator.deviceMemory || 8) <= 4 ? 2 : 4)), l = [];
    for (let i = 0; i < db; i++) try {
      const w = new Worker('szetszedo/munkas.js'); let var_ = null; const hiv = (uz, at) => new Promise((ok, rossz) => { var_ = [ok, rossz]; w.postMessage(uz, at || []); });
      w.onmessage = e => { const [ok, rossz] = var_; e.data.hiba ? rossz(Error(e.data.hiba)) : ok(e.data); }; w.onerror = e => { e.preventDefault(); var_?.[1](Error('munkas')); };
      await hiv({ wasm, sulyok }); l.push({ darab: async (hang, reszek) => (await hiv({ hang, reszek, i: 0 }, [hang.buffer])).ki, vege: () => w.terminate() });
    } catch (h) { console.warn('Külön szál nem indult:', h.message); break; }
    if (!l.length) { if (typeof SZMAG === 'undefined') await new Promise((ok, rossz) => { const s = document.createElement('script'); s.src = 'szetszedo/munkas.js'; s.onload = ok; s.onerror = () => rossz(Error('Nem indul a Segéd.')); document.head.append(s); }); const m = SZMAG(); await m.indit(wasm, sulyok); l.push({ darab: async (h, r) => { await new Promise(e => setTimeout(e, 30)); return m.darab(h, r); }, vege() {} }); }
    return csapat = l;
  };

  // A zenét egymásba érő darabokban szedi szét, a határokon áttűnéssel, és rögtön tömörítve teszi el, így hosszú zenénél sem fogy el a memória.
  const szetszed = async (adat, reszek, jelez) => {
    jelez(0, 'Betöltöm a Segédet…'); const m = await munkasok(f => jelez(f * .08)); if (allj) return null;
    jelez(.08, 'Kibontom a zenét…'); const b = await new OfflineAudioContext(2, 1, SRZ).decodeAudioData(adat), l = b.getChannelData(0), r = b.numberOfChannels > 1 ? b.getChannelData(1) : l, L = l.length;
    const db = Math.max(1, Math.ceil((L + ELO - KEZD) / LEP)), irok = []; for (let i = 0; i < reszek; i++) irok.push(await KH.fajliro('ogg', SRZ));
    const kesz = new Map(), farok = Array.from({ length: reszek * 2 }, () => new Float32Array(SZEL)); let kov = 0, ki = 0, hiba = null, sor = Promise.resolve(); const t0 = performance.now();
    const elrak = async (c, v) => {
      const a = c * LEP - ELO + KEZD, tol = Math.max(0, a), ig = Math.min(L, a + LEP);
      for (let i = 0; i < reszek; i++) { const p = [0, 1].map(q => { const k = 2 * i + q, o = v.subarray(k * N + KEZD, k * N + KEZD + LEP + SZEL), f = farok[k], e = new Float32Array(o.subarray(0, LEP)); if (c) for (let j = 0; j < SZEL; j++) e[j] = e[j] * (j / SZEL) + f[j]; for (let j = 0; j < SZEL; j++) f[j] = o[LEP + j] * (1 - j / SZEL); return e.subarray(tol - a, ig - a); }); if (ig > tol) await irok[i].ir(p[0], p[1]); }
      const mult = (performance.now() - t0) / 1000, hatra = mult / (c + 1) * (db - c - 1); jelez(.1 + .88 * (c + 1) / db, `Szétszedem: ${Math.round(100 * (c + 1) / db)}%${c && hatra > 3 ? `, még kb. ${hatra > 90 ? Math.round(hatra / 60) + ' perc' : Math.round(hatra / 5) * 5 + ' mp'}` : ''}`);
    };
    jelez(.1, 'Szétszedem: 0%');
    await Promise.all(m.map(async w => { while (kov < db && !allj && !hiba) { const c = kov++, a = c * LEP - ELO, h = new Float32Array(2 * N), x = Math.max(0, -a), y = Math.min(N, L - a); if (y > x) { h.set(l.subarray(a + x, a + y), x); h.set(r.subarray(a + x, a + y), N + x); } try { kesz.set(c, await w.darab(h, reszek)); } catch (e) { hiba = e; return; }
      sor = sor.then(async () => { while (kesz.has(ki) && !allj) { const v = kesz.get(ki); kesz.delete(ki); await elrak(ki, v); ki++; } }); await sor; } }));
    await sor; if (hiba) throw hiba; if (allj) return null; jelez(.99, 'Mentem a sávokat…'); return Promise.all(irok.map(i => i.vege()));
  };

  const indul = async () => {
    megy = true; allj = false; const s = sav, r = mibe; M.all(); playGomb(); rajz();
    const jelez = (f, t) => { const p = $('#szhalad'); if (p) p.value = f; if (t && $('#szszov')) $('#szszov').textContent = t; };
    let kesz = false; try {
      const adat = s.fajl ? await s.fajl.arrayBuffer() : await (await tar('get', s.id)).arrayBuffer(), l = await szetszed(adat, r, jelez);
      if (l) { await felvesz(s, r, l); kesz = true; }
    } catch (h) { console.warn(h); uzen('Nem sikerült szétszedni: ' + (h.message || h)); }
    csapat?.forEach(w => w.vege()); csapat = null; megy = false; if (nyitva()) kesz ? AB.close() : rajz(); if (kesz) uzen(`Kész: ${r} sáv lett belőle.`);
  };
  // Az új sávok a figura köré kerülnek, az eredeti zene elnémul, de megmarad.
  const felvesz = async (s, r, l) => {
    T.elo.push(pillanatkep()); T.uto = []; const uj = [];
    for (let i = 0; i < r; i++) { const [nev, ik, szin, fok, d, szel] = RESZ[r][i], id = 'sajat-' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6); await tar('put', id, l[i]); await M.old(id, await l[i].arrayBuffer()); const q = { ...ujSav(id, `${nev}: ${s.nev}`.slice(0, 40), szin, ik), sajat: true, szel }; helyez(q, fok, d); A.savok.push(q); uj.push(q); }
    const e = A.savok.find(q => q.id === s.id); if (e) e.nema = true; A.savok.forEach(q => { if (!q.sajat) q.nema = true; }); kiv.clear(); kiv.add(uj[0].id); hosszat(); M.valtozott(); frissit(); mentKesobb(); $('#lista .kiv')?.scrollIntoView({ block: 'center' });
  };

  const rajz = () => {
    const l = A.savok.filter(s => s.sajat); if (!sav || !sav.fajl && !l.some(s => s.id === sav.id)) sav = kivalok().find(s => s.sajat) || l.at(-1) || null;
    ablak('Segéd: zene szétszedése', '<div id="szedo">' + (megy ? '<p id="szszov" style="margin-bottom:10px">Indulok…</p><progress id="szhalad" max="1" value="0" style="width:100%;margin-bottom:16px"></progress><button class="szoveges szeles" data-sz="allj">Megállítom</button>'
      : `<div class="valaszto"><h3>Melyik zenét</h3><div>${l.slice(-6).map(s => `<button data-sz="sav" data-k="${esc(s.id)}" aria-pressed="${sav?.id === s.id}">${esc(s.nev)}</button>`).join('')}${sav?.fajl ? `<button aria-pressed="true">${esc(sav.nev)}</button>` : ''}<button data-sz="fajl">${ikon('plusz', 18)}Másik fájl</button></div></div>`
        + `<div class="valaszto"><h3>Mire szedjem szét</h3><div>${[[2, 'Ének és zene'], [4, 'Ének, dob, basszus, többi']].map(([k, n]) => `<button data-sz="mibe" data-k="${k}" aria-pressed="${mibe === k}">${n}</button>`).join('')}</div></div>`
        + `<p class="magy">${mibe === 4 ? 'Az éneket betanított hálózat választja le, az lesz a legtisztább. A dobot és a basszust csak számolással lehet különvenni, azokban marad egy kicsi a többi hangszerből is.' : 'Az éneket betanított hálózat választja le a zenéről.'} Minden a gépeden történik, nem kell hozzá net.</p><button class="szoveges fo szeles" data-sz="indul" ${sav ? '' : 'disabled'}>${sav ? 'Szétszedem' : 'Előbb válassz egy zenét'}</button>`) + '</div>');
  };
  return {
    nyitva, get megy() { return megy; }, szetszed,
    nyit(s) { if (!megy && s) sav = s; rajz(); },
    hozza(fajlok) { const f = [...fajlok].find(f => /^audio\//.test(f.type) || /\.(mp3|wav|ogg|flac|m4a|opus|aac)$/i.test(f.name)); if (f && !megy) sav = { id: '', nev: f.name.replace(/\.[^.]+$/, '').slice(0, 40), fajl: f }; if (nyitva()) rajz(); },
    // Betöltés után: ha egész zenének tűnik, felajánlja.
    egesz: s => { const h = M.hangok.get(s.id); return s.sajat && h?.cs > 1 && h.hossz > 40 && ['ismeretlen', 'sajat'].includes(s.ikon); },
    indul() {
      $('#szed').onclick = () => SZEDO.nyit(kivalok().find(s => s.sajat));
      AB.addEventListener('click', e => { const b = e.target.closest('[data-sz]'); if (!b) return; const k = b.dataset.sz; if (k === 'sav') sav = A.savok.find(s => s.id === b.dataset.k); else if (k === 'mibe') mibe = +b.dataset.k; else if (k === 'allj') { allj = true; return uzen('Megállítom.'); } else if (k === 'indul') return indul(); else if (k === 'fajl') { const f = document.createElement('input'); f.type = 'file'; f.accept = 'audio/*,.mp3,.wav,.ogg,.flac,.m4a,.opus'; f.onchange = () => this.hozza(f.files); return f.click(); } rajz(); });
    }
  };
})();
