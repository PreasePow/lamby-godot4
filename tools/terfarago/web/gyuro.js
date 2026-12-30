// Térfaragó: összegyúrás. Két vagy akár több száz hangfájlból egyet csinál: egymás után áttűnéssel, vagy egyszerre.
// Egyszerre mindig csak egy fájl van kibontva, ezért a sok hosszú zene is belefér.
const GYURO = (() => {
  const B = { l: [], mod: 'utan', att: 3, egyforma: true, csend: true, fajta: 'mp3' };
  let megy = false, allj = false, kesz = null, sorszam = 0;
  const HANG = /\.(mp3|wav|ogg|flac|m4a|opus|aac|webm)$/i, alv = () => new Promise(e => setTimeout(e));
  const hozza = fajlok => { const j = [...fajlok].filter(f => /^audio\//.test(f.type) || HANG.test(f.name)); for (const f of j) B.l.push({ id: ++sorszam, nev: f.name.replace(/\.[^.]+$/, ''), adat: f, kezd: 0 }); if (!j.length) uzen('Hangfájlt válassz: MP3, WAV, OGG, FLAC vagy M4A.'); };

  const kibont = async e => {
    const b = await new OfflineAudioContext(1, 1, SR).decodeAudioData(await e.adat.arrayBuffer()), l = b.getChannelData(0).slice(), r = (b.numberOfChannels > 1 ? b.getChannelData(1) : l).slice();
    if (!B.csend) return [l, r];
    let i = 0, j = l.length; const hangos = k => Math.abs(l[k]) > .0012 || Math.abs(r[k]) > .0012;
    while (i < j && !hangos(i)) i += 32; while (j > i && !hangos(j - 1)) j -= 32;
    return j - i < SR / 10 ? [l, r] : [l.slice(Math.max(0, i - 480), j + 2400), r.slice(Math.max(0, i - 480), j + 2400)];
  };
  const szint = (l, r, cel) => dB(KH.fog(cel - KH.lufs(l, r), -24, 18));

  // Egymás után: minden zene vége belecsúszik a következő elejébe.
  const utan = async (ir, jelez) => {
    let farok = null;
    for (let k = 0; k < B.l.length; k++) {
      if (allj) return; const e = B.l[k]; jelez(k / B.l.length, `${k + 1}/${B.l.length}: ${e.nev}`); await alv();
      let [l, r] = await kibont(e);
      if (farok && l.length < farok[0].length) [l, r] = [l, r].map(x => { const u = new Float32Array(farok[0].length); u.set(x); return u; });
      KH.hangosit(l, r, B.egyforma ? szint(l, r, -16) : 1, .89);
      if (farok) { const n = farok[0].length; for (let i = 0; i < n; i++) { const w = Math.sin(Math.PI / 2 * i / n); l[i] = l[i] * w + farok[0][i]; r[i] = r[i] * w + farok[1][i]; } KH.hangosit(l, r, 1, .95); }
      const n = k < B.l.length - 1 ? Math.min(B.att * SR | 0, l.length >> 1) : 0; farok = null;
      if (n) { farok = [l.slice(l.length - n), r.slice(r.length - n)]; for (let i = 0; i < n; i++) { const w = Math.cos(Math.PI / 2 * i / n); farok[0][i] *= w; farok[1][i] *= w; } }
      await ir.ir(l.subarray(0, l.length - n), r.subarray(0, r.length - n), f => jelez((k + f) / B.l.length));
    }
  };
  // Egyszerre: egymásra keveri őket, mindegyiket onnan, ahonnan indulnia kell.
  const egyszerre = async (ir, jelez) => {
    let L = new Float32Array(0), R = new Float32Array(0);
    for (let k = 0; k < B.l.length; k++) {
      if (allj) return; const e = B.l[k]; jelez(k / B.l.length * .8, `${k + 1}/${B.l.length}: ${e.nev}`); await alv();
      const [l, r] = await kibont(e), a = e.kezd * SR | 0, g = B.egyforma ? szint(l, r, -20) : 1;
      if (a + l.length > L.length) [L, R] = [L, R].map(x => { const u = new Float32Array(a + l.length); u.set(x); return u; });
      for (let i = 0; i < l.length; i++) { L[a + i] += l[i] * g; R[a + i] += r[i] * g; }
    }
    KH.hangosit(L, R, B.egyforma ? szint(L, R, -16) : 1, .89); await ir.ir(L, R, f => jelez(.8 + f * .2, 'Fájlba írom…'));
  };
  const gyur = async () => {
    megy = true; allj = false; kesz = null; M.all(); playGomb(); rajz();
    const jelez = (f, t) => { const p = $('#gyhalad'); if (p) p.value = f; if (t && $('#gyszov')) $('#gyszov').textContent = t; };
    try {
      const ir = await KH.fajliro(B.fajta); await (B.mod === 'utan' ? utan : egyszerre)(ir, jelez);
      if (!allj) { const blob = await ir.vege(); kesz = { blob, nev: `Összegyúrt zene.${B.fajta}`, cim: URL.createObjectURL(blob) }; }
    } catch (h) { console.warn(h); uzen('Nem sikerült: ' + ($('#gyszov')?.textContent || '') + ' Ezt a fájlt talán nem lehet lejátszani.'); }
    megy = false; if (nyitva()) rajz(); else if (kesz) uzen('Elkészült az összegyúrt zene.');
  };

  const nyitva = () => AB.open && !!AB.querySelector('#gyuro');
  const v = (k, l) => `<div>${l.map(([a, n]) => `<button data-g="${k}" data-k="${a}" aria-pressed="${String(B[k]) === String(a)}">${n}</button>`).join('')}</div>`;
  const kapcs = (k, n) => `<button class="kapcsolo" role="switch" data-g="${k}" aria-checked="${B[k]}"><span>${n}</span><i></i></button>`;
  const rajz = () => {
    const gorget = $('#gylista')?.scrollTop || 0, n = B.l.length;
    ablak('Összegyúrás', `<div id="gyuro">` + (megy ? `<p id="gyszov" style="margin-bottom:8px">Kezdem…</p><progress id="gyhalad" max="1" value="0" style="width:100%;margin-bottom:16px"></progress><button class="szoveges szeles" data-g="allj">Megállítom</button>`
      : kesz ? `<p class="magy">${n} hangból egy lett, ${szam(kesz.blob.size / 1048576)} MB.</p><audio controls src="${kesz.cim}"></audio>${keszGombok(kesz.blob, kesz.nev)}<div class="sor" style="flex-wrap:wrap;margin-top:8px"><button class="szoveges" data-g="ide">${ikon('plusz')}Betöltöm a projektbe</button><button class="szoveges" data-g="megint">Másképp gyúrom</button></div>`
      : `<p class="magy">Két vagy akár rengeteg hangfájlból egy lesz.</p><ul class="lista" id="gylista">${B.l.map((e, i) => `<li data-id="${e.id}"><span><b>${i + 1}.</b> ${esc(e.nev)}</span>${B.mod === 'egyszerre' ? `<label class="gykezd">indul <input type="number" min="0" max="7200" step="0.5" value="${e.kezd}" data-gk="${e.id}" aria-label="Hányadik másodpercben induljon"> mp</label>` : `<button class="kerek" data-g="fel" ${i ? '' : 'disabled'} aria-label="Előrébb">${ikon('fel', 19)}</button><button class="kerek" data-g="le" ${i < n - 1 ? '' : 'disabled'} aria-label="Hátrébb">${ikon('le', 19)}</button>`}<button class="kerek" data-g="ki" aria-label="Kiveszem">${ikon('bezar', 18)}</button></li>`).join('')}</ul>`
        + `<div class="sor" style="flex-wrap:wrap;margin-bottom:16px"><button class="szoveges" data-g="add">${ikon('plusz')}Hangfájlok</button>${n > 1 ? '<button class="kis" data-g="urit">Lista ürítése</button>' : ''}</div>`
        + `<div class="valaszto"><h3>Hogyan</h3>${v('mod', [['utan', 'Egymás után'], ['egyszerre', 'Egyszerre szóljanak']])}</div>` + (B.mod === 'utan' ? `<label class="csuszka"><span>Áttűnés két zene között</span><output for="gyatt">${B.att ? szam(B.att) + ' mp' : 'nincs'}</output><input type="range" id="gyatt" min="0" max="15" step="0.5" value="${B.att}"></label>` : '')
        + kapcs('egyforma', 'Legyenek egyforma hangosak') + kapcs('csend', 'Az elején és a végén vágd le a csendet') + `<div class="valaszto" style="margin-top:10px"><h3>Fájl</h3>${v('fajta', [['mp3', 'MP3'], ['ogg', 'OGG'], ['wav', 'WAV']])}</div><button class="szoveges fo szeles" data-g="gyur" ${n > 1 ? '' : 'disabled'}>${n > 1 ? `Összegyúrom a ${n} hangot` : 'Adj hozzá legalább két hangot'}</button>`) + '</div>');
    if ($('#gylista')) $('#gylista').scrollTop = gorget; if ($('#gyatt')) teli($('#gyatt'));
  };
  return {
    B, hozza, nyitva, rajz,
    // A kijelölt saját sávok rögtön a listára kerülnek.
    async nyit(savok = kivalok(), beall = {}) {
      if (!megy) { kesz = null; Object.assign(B, beall); for (const s of savok.filter(q => q.sajat)) if (!B.l.some(e => e.sav === s.id)) { const adat = await tar('get', s.id); if (adat) B.l.push({ id: ++sorszam, sav: s.id, nev: s.nev, adat, kezd: 0 }); } }
      rajz();
    },
    indul() {
      $('#gyur').onclick = () => GYURO.nyit();
      AB.addEventListener('input', e => { if (e.target.id === 'gyatt') { B.att = +e.target.value; teli(e.target); e.target.previousElementSibling.textContent = B.att ? szam(B.att) + ' mp' : 'nincs'; } const k = e.target.dataset?.gk; if (k) B.l.find(q => q.id === +k).kezd = KH.fog(+e.target.value || 0, 0, 7200); });
      AB.addEventListener('click', async e => {
        const b = e.target.closest('[data-g]'); if (!b) return; const k = b.dataset.g, i = B.l.findIndex(q => q.id === +b.closest('li')?.dataset.id);
        if (k === 'mod' || k === 'fajta') B[k] = b.dataset.k; else if (k === 'egyforma' || k === 'csend') B[k] = !B[k];
        else if (k === 'fel') B.l.splice(i - 1, 2, B.l[i], B.l[i - 1]); else if (k === 'le') B.l.splice(i, 2, B.l[i + 1], B.l[i]); else if (k === 'ki') B.l.splice(i, 1); else if (k === 'urit') B.l = [];
        else if (k === 'add') { const f = document.createElement('input'); f.type = 'file'; f.multiple = true; f.accept = 'audio/*,.mp3,.wav,.ogg,.flac,.m4a,.opus'; f.onchange = () => { hozza(f.files); if (nyitva()) rajz(); }; return f.click(); }
        else if (k === 'gyur') return gyur(); else if (k === 'allj') { allj = true; return uzen('Megállítom ennél a fájlnál.'); } else if (k === 'megint') kesz = null;
        else if (k === 'ide') { const f = new File([kesz.blob], `Összegyúrt zene.${B.fajta}`, { type: kesz.blob.type }); AB.close(); return betolt([f]); }
        rajz();
      });
    }
  };
})();
