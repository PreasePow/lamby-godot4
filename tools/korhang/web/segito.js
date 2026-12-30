// Körhang: Claude mint segítő. Leírod, mit szeretnél, ő lépéseket ad vissza, a program pedig elvégzi őket.
// A Claude alkalmazásban megnyitva a saját Claude-fiókoddal megy; a letöltött programban API-kulcs kell hozzá.
const SEGITO = (() => {
  const MODELL = 'claude-sonnet-5-6', KULCS = 'korhang-kulcs', beszelgetes = [];
  let minta = null, dolgozik = false;
  const kulcs = () => { try { return localStorage.getItem(KULCS) || ''; } catch { return ''; } };

  const LEIRAS = `You are the assistant inside Körhang, a spatial (3D, headphone) music mixing app. A listener sits in the middle, the instruments of a song sit or move around them. The user tells you in their own words (usually Hungarian) what they want to hear; you answer briefly in the user's language, in a friendly, plain tone, and return the steps the app must do.

Return ONLY one JSON object, no code fence, no text around it:
{"valasz": "one to three short sentences to the user", "lepesek": [step, ...]}
If the user only asks something, leave "lepesek" empty and answer in "valasz". Never claim a change that is not in "lepesek". If something can't be done with these steps, say so.

A step for tracks: {"savok": ["id", ...] or "mind", ...any of the keys below}
- "mozgas": {"mod": "all"|"kor"|"leng"|"pont"|"kob", ...} all = stands still, kor = circles around the head, leng = swings to and fro on an arc, pont = visits points, kob = wanders by itself.
  Common: "tavolsag": metres from the head 0.15-4.4 (0.3 = by the ear, 2 = normal), "magassag": metres from ear height -1.5..1.2.
  all: "fok": direction. Degrees: 0 front, 90 right, 180 behind, 270 left.
  kor: "mp": seconds per circle 0.7-60 or "utem": bars per circle (0.25,0.5,1,2,4,8,16), "irany": "jobbra" (clockwise) or "balra", "fok": where it starts, "hullam": up-down metres 0-1.2, "lapos": 0-0.85.
  leng: "fok": middle, "iv": arc width in degrees 20-350, "mp" 0.5-40 or "utem".
  pont: "pontok": [{"fok":-90,"tavolsag":1}, ...] up to 12, "mp": seconds from one point to the next 0.1-20 or "utem", "ugrik": true = jumps, false = glides, "vissza": true = turns back at the end.
  kob: "mp" 0.4-20 or "utem".
  "eloszt": true spreads several tracks evenly along the same path; without it they move together.
  "ettol": song time in seconds; the movement is only used from there on (the earlier one stays before it). Leave it out to set the whole song.
- "hang": {"hangero": dB -30..12, "visszhang": 0-1, "mely": dB -12..12, "magas": dB -12..12, "tompitas": 0-1, "vekonyitas": 0-1, "szelesseg": 0-1}
- "nema": true/false (mute the whole track), "szolo": true/false
- "hallgat": [[from, to], ...] song seconds where the track is silent; [] clears it.
Other steps:
- {"terem": "szabad"|"szoba"|"terem"|"templom"|"barlang"} room echo: none, small room, concert hall, church, cave
- {"zona": "zold"|"piros", "savok": ["id"] or "mind", "foltok": [{"fok": 90, "tavolsag": 1.5, "sugar": 0.2}]} paints an area: zold = the sound is heard only inside, piros = the sound fades out inside. sugar 0.05-0.6, where 1 is the radius of the whole map (4.6 m). Several overlapping spots make bigger shapes. Empty "foltok" clears that colour.
- {"alaphelyzet": true} puts everything back to the original seating.
Change only what the user asked for.`;

  const allapot = () => {
    const ido = t => Math.round(t * 10) / 10, r = A.dal.reszek;
    const kiir = m => m.mod === 'all' ? { mod: 'all', fok: Math.round(KH.szog(m.x, m.y)), tavolsag: ido(KH.meter(Math.hypot(m.x, m.y))) } : { mod: m.mod, ...(m[m.mod].utem ? { utem: m[m.mod].utem } : { mp: ido(m[m.mod].per) }), ...(m[m.mod].r ? { tavolsag: ido(KH.meter(m[m.mod].r)) } : {}) };
    const szol = s => { const c = M.hangok.get(s.id)?.csucs, l = []; if (!c) return l; let max = 0; for (const v of c) max = Math.max(max, v); r.forEach(([a, n], i) => { let m = 0; for (let k = a * 40 | 0; k < (r[i + 1]?.[0] ?? A.hossz) * 40; k++) m = Math.max(m, c[k] || 0); if (m > max * .12) l.push(n); }); return l; };
    return JSON.stringify({ song: A.dal.nev, length: ido(A.hossz), now: ido(most()), barSeconds: A.dal.utemek.length > 2 ? 1.935 : null, sections: r.map(([t, n]) => [ido(t), n]), room: A.terem, selected: [...kiv], tracks: A.savok.map(s => ({ id: s.id, name: s.nev, playsIn: r.length ? szol(s) : undefined, muted: s.nema || undefined, volume: s.ero || undefined, movement: s.reszek.map(q => ({ from: ido(q.t), ...kiir(q.m) })) })) });
  };

  // Minden kapott számot a megengedett határok közé szorít, ismeretlen dolgot nem hajt végre.
  const sz = (v, a, b, alap) => Number.isFinite(+v) && v !== null && v !== '' ? KH.fog(+v, a, b) : alap;
  const UT = [.25, .5, 1, 2, 4, 8, 16];
  const mozgasra = (regi, q, i, n) => {
    const m = JSON.parse(JSON.stringify(regi)), mod = ['all', 'kor', 'leng', 'pont', 'kob'].includes(q.mod) ? q.mod : m.mod, itt = m.mod === 'all' ? [KH.szog(m.x, m.y), Math.hypot(m.x, m.y)] : [m[m.mod].kezd ?? m[m.mod].kozep ?? 0, m[m.mod].r ?? .6];
    const r = q.tavolsag === undefined ? KH.fog(itt[1], .2, .98) : KH.egyseg(sz(q.tavolsag, .15, 4.4, 2)), f = sz(q.fok, -720, 720, itt[0]), tempo = (b, a, c) => { if (q.utem && A.dal.utemek.length > 2) b.utem = UT.reduce((x, y) => Math.abs(y - q.utem) < Math.abs(x - q.utem) ? y : x); else if (q.mp !== undefined) { b.utem = 0; b.per = sz(q.mp, a, c, b.per); } };
    m.mod = mod; m.mag = sz(q.magassag, -1.5, 1.2, m.mag); m.faz = q.eloszt && n > 1 ? i / n : 0;
    if (mod === 'all') [m.x, m.y] = KH.pol(q.eloszt && n > 1 ? f + 360 * i / n : f, r);
    if (mod === 'kor') { m.kor.r = r; m.kor.kezd = f; tempo(m.kor, .7, 60); if (q.irany) m.kor.ir = q.irany === 'balra' ? -1 : 1; m.kor.hull = sz(q.hullam, 0, 1.2, m.kor.hull); m.kor.lapit = sz(q.lapos, 0, .85, m.kor.lapit); }
    if (mod === 'leng') { m.leng.r = r; m.leng.kozep = f; m.leng.iv = sz(q.iv, 20, 350, m.leng.iv); tempo(m.leng, .5, 40); }
    if (mod === 'pont') { if (Array.isArray(q.pontok)) m.pont.p = q.pontok.slice(0, 12).map(p => KH.pol(sz(p?.fok, -720, 720, 0), KH.egyseg(sz(p?.tavolsag, .15, 4.4, 1.5)))); tempo(m.pont, .1, 20); if (q.ugrik !== undefined) m.pont.ugrik = !!q.ugrik; if (q.vissza !== undefined) m.pont.vissza = !!q.vissza; }
    if (mod === 'kob') tempo(m.kob, .4, 20);
    return m;
  };
  const vegrehajt = lepesek => {
    let db = 0; const kik = l => l === 'mind' ? A.savok : Array.isArray(l) ? A.savok.filter(s => l.includes(s.id)) : [];
    for (const q of lepesek.slice(0, 40)) {
      if (!q || typeof q !== 'object') continue;
      if (q.alaphelyzet) { alapra(); db++; continue; }
      if (q.terem && ['szabad', 'szoba', 'terem', 'templom', 'barlang'].includes(q.terem)) { A.terem = q.terem; M.asztalValt(); db++; }
      if (q.zona === 'zold' || q.zona === 'piros') {
        for (const c of q.savok === 'mind' || !q.savok ? [A.zona] : kik(q.savok)) {
          const z = Array.isArray(q.foltok) && q.foltok.length ? KH.ures() : null;
          if (z) for (const f of q.foltok.slice(0, 40)) KH.fest(z, ...KH.pol(sz(f?.fok, -720, 720, 0), KH.egyseg(sz(f?.tavolsag, 0, 4.6, 1.5))), sz(f?.sugar, .05, .6, .2), .5, false);
          c[q.zona] = z;
        } db++; continue;
      }
      const l = kik(q.savok);
      l.forEach((s, i) => {
        if (q.mozgas && typeof q.mozgas === 'object') {
          const t = sz(q.mozgas.ettol, 0, A.hossz, 0);
          if (t > .3) { const k = KH.resz(s, t), m = mozgasra(s.reszek[k].m, q.mozgas, i, l.length); if (Math.abs(s.reszek[k].t - t) < .3) s.reszek[k].m = m; else s.reszek.splice(k + 1, 0, { t, m }); } else s.reszek = [{ t: 0, m: mozgasra(s.reszek[0].m, q.mozgas, i, l.length) }];
        }
        const h = q.hang; if (h && typeof h === 'object') { s.ero = sz(h.hangero, -30, 12, s.ero); s.vissz = sz(h.visszhang, 0, 1, s.vissz); s.mely = sz(h.mely, -12, 12, s.mely); s.magas = sz(h.magas, -12, 12, s.magas); s.tompa = sz(h.tompitas, 0, 1, s.tompa); s.vekony = sz(h.vekonyitas, 0, 1, s.vekony); s.szel = sz(h.szelesseg, 0, 1, s.szel); }
        if (typeof q.nema === 'boolean') s.nema = q.nema; if (typeof q.szolo === 'boolean') s.szolo = q.szolo;
        if (Array.isArray(q.hallgat)) { s.ki = []; for (const p of q.hallgat.slice(0, 40)) if (Array.isArray(p) && p[1] > p[0]) s.ki = KH.kiBe(s.ki, sz(p[0], 0, A.hossz, 0), sz(p[1], 0, A.hossz, 0), true); }
      });
      if (l.length) db++;
    }
    return db;
  };
  const kiolvas = t => { const a = t.indexOf('{'), b = t.lastIndexOf('}'); try { const j = JSON.parse(t.slice(a, b + 1)); return { valasz: String(j.valasz || ''), lepesek: Array.isArray(j.lepesek) ? j.lepesek : [] }; } catch { return { valasz: a < 0 ? t.trim() : 'Ezt most nem sikerült lépésekre bontanom. Megfogalmaznád másképp?', lepesek: [] }; } };

  const kerdez = async uzenetek => {
    if (minta) return (await minta(uzenetek, { cache: false })).text;
    const v = await fetch('https://api.anthropic.com/v1/messages', { method: 'POST', headers: { 'content-type': 'application/json', 'x-api-key': kulcs(), 'anthropic-version': '2023-06-01', 'anthropic-dangerous-direct-browser-access': 'true' }, body: JSON.stringify({ model: MODELL, max_tokens: 4000, messages: uzenetek }) });
    const j = await v.json().catch(() => ({}));
    if (!v.ok) throw Object.assign(Error(j.error?.message || `Hiba: ${v.status}`), { code: v.status });
    return (j.content || []).filter(c => c.type === 'text').map(c => c.text).join('');
  };
  const HIBA = e => ({ 401: 'Ezt a kulcsot nem fogadta el az Anthropic. Nézd meg, hogy az egészet bemásoltad-e.', 429: 'Most túl sok a kérés, várj egy percet.', 529: 'Claude most túlterhelt, próbáld újra egy perc múlva.', rate_limited: 'Most túl sok a kérés, várj egy percet.', not_granted: 'Nem kaptam engedélyt, hogy Claude-ot kérdezzem.' })[e.code] || (navigator.onLine === false ? 'Ehhez internet kell.' : 'Nem sikerült elérnem Claude-ot: ' + (e.message || e.code || 'ismeretlen hiba'));

  const OTLETEK = ['A szaxofon menjen körbe lassan a fejem körül', 'A dobok legyenek mögöttem, a dallam elöl', 'A középrésztől minden kerüljön közelebb', 'Úgy szóljon, mintha templomban lennék'];
  const sorok = () => beszelgetes.map(b => `<p class="${b.en ? 'en' : ''}">${esc(b.t)}</p>`).join('') + (dolgozik ? '<p>Dolgozom rajta…</p>' : '');
  const rajz = () => {
    if (!minta && !kulcs()) return ablak('Claude segít', `<p style="margin-bottom:10px">Leírod, mit szeretnél hallani, Claude pedig beállítja. A letöltött programban ehhez egy saját API-kulcs kell az Anthropictól. A használatát az Anthropic külön számlázza, a Claude-előfizetésed itt nem érvényes.</p><p class="magy">Kulcsot a <a href="https://platform.claude.com/" target="_blank" rel="noopener" style="color:var(--papir)">platform.claude.com</a> oldalon tudsz készíteni. Csak ezen a gépen marad, és csak az Anthropicnak küldjük el.</p><div class="sor"><input type="password" id="kulcsmezo" placeholder="sk-ant-…" autocomplete="off" aria-label="API-kulcs"><button class="szoveges fo" data-s="kulcs">Rendben</button></div>`);
    ablak('Claude segít', `<div class="uzenetek" id="uzik">${beszelgetes.length || dolgozik ? sorok() : '<p>Szia! Írd le, mit szeretnél hallani, és beállítom. Ha nem tetszik, a Visszavonás gombbal egy lépésben vissza tudod csinálni.</p>'}</div>${beszelgetes.length ? '' : `<div class="kerd">${OTLETEK.map(o => `<button class="kis" data-s="otlet">${o}</button>`).join('')}</div>`}<div class="sor"><input type="text" id="kerdes" maxlength="800" placeholder="Mit szeretnél?" aria-label="Üzenet Claude-nak"><button class="szoveges fo" data-s="kuld" ${dolgozik ? 'disabled' : ''}>Küldés</button></div>${minta ? '' : '<details><summary>API-kulcs</summary><button class="kis" data-s="kulcstorol">Kulcs törlése erről a gépről</button></details>'}`);
    const u = $('#uzik'); u.scrollTop = u.scrollHeight; if (matchMedia('(pointer:fine)').matches) $('#kerdes').focus();
  };
  const nyitva = () => AB.open && (AB.querySelector('#uzik') || AB.querySelector('#kulcsmezo'));
  const kuld = async t => {
    t = t.trim(); if (!t || dolgozik) return; beszelgetes.push({ en: true, t }); dolgozik = true; rajz();
    try {
      const elozo = beszelgetes.slice(-9, -1).map(b => ({ role: b.en ? 'user' : 'assistant', content: b.en ? b.t : JSON.stringify({ valasz: b.t, lepesek: b.l || [] }) })); while (elozo.length && elozo[0].role !== 'user') elozo.shift();
      const v = kiolvas(await kerdez([...elozo, { role: 'user', content: `${LEIRAS}\n\nThe state of the app now:\n${allapot()}\n\nThe user's message:\n${t}` }]));
      let db = 0; if (v.lepesek.length) valt('', () => db = vegrehajt(v.lepesek)); if (db) { M.valtozott(); frissit(); }
      beszelgetes.push({ t: (v.valasz || 'Kész.') + (v.lepesek.length && !db ? '\n(Végül semmi nem változott, mert nem találtam ilyen hangszert.)' : ''), l: v.lepesek });
    } catch (e) { console.warn(e); beszelgetes.push({ t: HIBA(e) }); }
    dolgozik = false; if (nyitva()) rajz(); else uzen('Claude válaszolt.');
  };
  return {
    kiolvas, vegrehajt, allapot,
    async indul() {
      $('#segit').onclick = async () => { if (!minta && window.claude?.use) { ablak('Claude segít', '<p>Kapcsolódom…</p>'); minta = await claudeTol('sample'); if (!minta && !kulcs()) return ablak('Claude segít', '<p>Itt most nem érhető el Claude. Nyisd meg ezt az oldalt a Claude alkalmazásban, a saját fiókodba belépve.</p>'); } rajz(); };
      AB.addEventListener('click', e => { const b = e.target.closest('[data-s]'); if (!b) return; const k = b.dataset.s; if (k === 'kuld') kuld($('#kerdes').value); if (k === 'otlet') kuld(b.textContent); if (k === 'kulcs') { const v = $('#kulcsmezo').value.trim(); if (!/^sk-ant-/.test(v)) return uzen('A kulcs sk-ant- betűkkel kezdődik.'); try { localStorage.setItem(KULCS, v); } catch {} rajz(); } if (k === 'kulcstorol') { try { localStorage.removeItem(KULCS); } catch {} beszelgetes.length = 0; rajz(); } });
      AB.addEventListener('keydown', e => { if (e.key === 'Enter' && e.target.id === 'kerdes') { e.preventDefault(); kuld(e.target.value); } });
      if (window.claude?.use) claudeTol('sample').then(m => minta ||= m);
    }
  };
})();
