// Körhang: a felület. Az állapot az "A" objektumban van, a hangot a Motor szólaltatja meg.
const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)];
const esc = t => String(t).replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);
const perc = t => `${t / 60 | 0}:${String(Math.floor(t % 60)).padStart(2, '0')}`;
const szam = (v, j = 1) => v.toFixed(j).replace('.', ',').replace(/,0$/, '');
const SZIN = { szax: '#f0895f', trombita: '#f2c464', klarinet: '#e3a673', harsona: '#d9b24c', tuba: '#d2963f', kfag: '#c58a5c', bogo: '#ab86d6', zongora: '#86a3e6', marimba: '#6fb7d6', hegedu: '#d48bb8', sepru: '#8bc98a', utos: '#6fae8d', cint: '#c4d37a', enek: '#dfe0a8', ora: '#c3b6a2' };
const SAJATSZIN = ['#7fd0c4', '#f29fa9', '#b9a6f2', '#f2d06b', '#8fd18f', '#f0a56b'];

const A = { savok: [], zona: { zold: null, piros: null }, terem: 'terem', fej: true, terhat: true, hossz: 60, dal: { nev: '', utemek: [], reszek: [] } };
const M = new Motor(); M.allas = A;
A.kor = { zona: A.zona, utem: t => t / 2 };
const kiv = new Set();
const N = { eszkoz: 'kez', lap: 'mozgas', kinek: 'kiv', ecset: .16, lagy: .5, vonal: 'lep', minden: false, tol: 0, ig: 60 };
const kivalok = () => A.savok.filter(s => kiv.has(s.id));
const elso = () => kivalok()[0];
const most = () => M.ido;
const resze = s => s.reszek[KH.resz(s, most())];

// ---- Állapot, visszavonás, mentés
const mozgMas = m => JSON.parse(JSON.stringify(m));
const savMas = s => ({ ...s, ki: s.ki.map(k => [...k]), reszek: s.reszek.map(r => ({ t: r.t, m: mozgMas(r.m) })) });
const pillanatkep = () => ({ savok: A.savok.map(savMas), zona: { ...A.zona }, terem: A.terem, fej: A.fej, terhat: A.terhat });
const visszaallit = p => {
  const uj = p.savok.map(savMas);
  for (const s of A.savok) if (!uj.some(e => e.id === s.id)) M.elt(s.id);
  A.savok.splice(0, A.savok.length, ...uj); Object.assign(A.zona, p.zona); Object.assign(A, { terem: p.terem, fej: p.fej, terhat: p.terhat });
  for (const id of [...kiv]) if (!A.savok.some(s => s.id === id)) kiv.delete(id);
  M.asztalValt(); M.valtozott(); frissit();
};
const T = { elo: [], uto: [], kulcs: '', ido: 0 };
// Minden változtatás ezen át megy: előtte eltárolja a régi állapotot. Egy csúszka húzása egyetlen lépés.
const valt = (kulcs, fn, savok) => {
  const n = performance.now();
  if (kulcs !== T.kulcs || n - T.ido > 900 || !kulcs) { T.elo.push(pillanatkep()); if (T.elo.length > 80) T.elo.shift(); T.uto = []; }
  T.kulcs = kulcs; T.ido = n; fn(); M.valtozott(savok); mentKesobb(); gombok(); R.kell = true;
};
const lepked = (a, b) => { if (!a.length) return; b.push(pillanatkep()); T.kulcs = ''; visszaallit(a.pop()); mentKesobb(); };
const alk = (kulcs, fn) => valt(kulcs + [...kiv], () => kivalok().forEach((s, i, l) => fn(resze(s).m, s, i, l.length)), kivalok());

const csomagol = z => { if (!KH.festett(z)) return null; const o = []; for (let i = 0; i < z.length;) { let j = i; while (j < z.length && z[j] === z[i] && j - i < 255) j++; o.push(j - i, z[i]); i = j; } let s = ''; for (const b of o) s += String.fromCharCode(b); return btoa(s); };
const kibont = t => { if (!t) return null; const s = atob(t), z = KH.ures(); let k = 0; for (let i = 0; i < s.length; i += 2) { z.fill(s.charCodeAt(i + 1), k, k += s.charCodeAt(i)); } return z; };
const irat = () => ({ korhang: 1, dal: A.dal.id, terem: A.terem, fej: A.fej, terhat: A.terhat, zona: { zold: csomagol(A.zona.zold), piros: csomagol(A.zona.piros) }, savok: A.savok.map(s => ({ ...savMas(s), zold: csomagol(s.zold), piros: csomagol(s.piros) })) });
const beolvas = async d => {
  if (!d || !d.korhang) throw Error('Ez nem Körhang-fájl.');
  const savok = [];
  for (const s of d.savok) {
    if (!M.hangok.has(s.id)) { const f = s.sajat && await tar('get', s.id); if (!f) continue; await M.old(s.id, await f.arrayBuffer()); }
    savok.push({ ...ujSav(s.id, s.nev, s.szin, s.ikon), ...s, zold: kibont(s.zold), piros: kibont(s.piros) });
  }
  visszaallit({ savok, zona: { zold: kibont(d.zona.zold), piros: kibont(d.zona.piros) }, terem: d.terem, fej: d.fej, terhat: d.terhat });
  hosszat();
  if (savok.length < d.savok.length) uzen('Egy saját hang hiányzik erről a gépről, töltsd be újra.');
};
const LS = { get: k => { try { return JSON.parse(localStorage.getItem(k)); } catch { return null; } }, set: (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); return true; } catch { return false; } } };
let mentOra; const mentKesobb = () => { clearTimeout(mentOra); mentOra = setTimeout(() => LS.set('korhang', irat()), 700); };
// A betöltött saját zenék a gépen maradnak.
const tar = (mit, k, v) => new Promise(ok => { try { const r = indexedDB.open('korhang', 1); r.onupgradeneeded = () => r.result.createObjectStore('hang'); r.onerror = () => ok(null); r.onsuccess = () => { const o = r.result.transaction('hang', 'readwrite').objectStore('hang'), q = mit === 'get' ? o.get(k) : mit === 'put' ? o.put(v, k) : o.delete(k); q.onsuccess = () => ok(q.result); q.onerror = () => ok(null); }; } catch { ok(null); } });

const ujSav = (id, nev, szin, ik) => ({ id, nev, szin, ikon: ik, ero: 0, nema: false, szolo: false, vissz: .28, vekony: 0, tompa: 0, mely: 0, magas: 0, szel: 0, alap: 1, ki: [], reszek: [{ t: 0, m: KH.ujMozgas() }], zold: null, piros: null });
const helyez = (s, fok, d) => { const u = KH.egyseg(d), [x, y] = KH.pol(fok, u), m = KH.ujMozgas(x, y); s.reszek = [{ t: 0, m }]; };
// Az eredeti színpad: ki honnan szólt a zene keverésekor.
const eredeti = s => { const t = s.terem; if (!t) return helyez(s, 0, 1.6); const fok = KH.szog(t[0] - 6.5, t[1] - 2.6) * 1.55, d = 1.2 + Math.hypot(t[0] - 6.5, t[1] - 2.6) * .24; helyez(s, fok, d); s.alap = 1 / KH.tavol(0, d, 0); };
// Amelyik két hangszer túl közel ülne egymáshoz, azt kicsit széthúzza.
const szethuz = l => {
  for (let k = 0; k < 60; k++) for (const a of l) for (const b of l) {
    if (a === b) continue; const p = a.reszek[0].m, q = b.reszek[0].m, dx = p.x - q.x, dy = p.y - q.y, d = Math.hypot(dx, dy) || .01, h = (.155 - d) / 2; if (h <= 0) continue;
    p.x += dx / d * h; p.y += dy / d * h; q.x -= dx / d * h; q.y -= dy / d * h;
  }
  for (const s of l) { const m = s.reszek[0].m, r = Math.min(.93, Math.hypot(m.x, m.y)), f = KH.szog(m.x, m.y); s.reszek[0].m = KH.ujMozgas(...KH.pol(f, r)); s.alap = 1 / KH.tavol(...KH.terben(...KH.pol(f, r), 0)); }
};
const hosszat = () => { A.hossz = Math.max(1, ...A.savok.map(s => M.hangok.get(s.id)?.hossz || 0)); N.tol = 0; N.ig = A.hossz; };

// Ha a Claude alkalmazásban fut, onnan kap mentést és Claude-ot.
const claudeTol = async k => { try { return window.claude?.use ? await Promise.race([claude.use(k), new Promise(o => setTimeout(o, 8000, null))]) : null; } catch { return null; } };

// ---- Kis segédek a felülethez
let uzenOra; const uzen = t => { const u = $('#uzenet'), h = $('#szinpad').getBoundingClientRect(); u.textContent = t; u.style.bottom = innerHeight - h.bottom + 7 + 'px'; try { u.hidePopover(); u.showPopover(); } catch {} u.classList.add('be'); clearTimeout(uzenOra); uzenOra = setTimeout(() => u.classList.remove('be'), 3200); };
const teli = i => i.style.setProperty('--t', (i.value - i.min) / (i.max - i.min) * 100 + '%');
const vez = {}; // csúszkák: azonosító → { ki(érték) szöveg, be(érték) }
const csuszka = (id, cimke, min, max, step, v, ki, be) => { vez[id] = { ki, be }; return `<label class="csuszka"><span>${cimke}</span><output for="${id}">${ki(v)}</output><input type="range" id="${id}" min="${min}" max="${max}" step="${step}" value="${v}" style="--t:${(v - min) / (max - min) * 100}%"></label>`; };
const valaszto = (id, cim, l, v) => `<div class="valaszto"><h3>${cim}</h3><div role="group" aria-label="${cim}">${l.map(([k, n]) => `<button data-v="${id}" data-k="${k}" aria-pressed="${String(k) === String(v)}">${n}</button>`).join('')}</div></div>`;
const kapcsolo = (id, n, v) => `<button class="kapcsolo" role="switch" data-kapcs="${id}" aria-checked="${v}"><span>${n}</span><i></i></button>`;

// ---- Sávok
const lista = () => {
  $('#lista').innerHTML = A.savok.map(s => `<li class="sav${kiv.has(s.id) ? ' kiv' : ''}${M.hallik(s) ? '' : ' nema'}" data-id="${esc(s.id)}" style="--sz:${s.szin}"><button class="jelol" data-t="jelol" aria-label="${esc(s.nev)} hozzávétele" aria-pressed="${kiv.has(s.id)}"><i><svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l5 5 9-10"/></svg></i></button><button class="nev" data-t="nev">${ikon(s.ikon)}<span>${esc(s.nev)}</span></button><button class="gomb" data-t="nema" aria-pressed="${s.nema}" aria-label="Némítás">${ikon(s.nema ? 'nema' : 'hang', 19)}</button><button class="gomb szolo" data-t="szolo" aria-pressed="${s.szolo}" aria-label="Csak ez szóljon">${ikon('szolo', 19)}</button><span class="mero"><i></i></span></li>`).join('');
};
$('#lista').onclick = e => {
  const b = e.target.closest('button'), id = e.target.closest('li')?.dataset.id; if (!b) return;
  const s = A.savok.find(q => q.id === id), t = b.dataset.t;
  if (t === 'nema' || t === 'szolo') return valt('', () => s[t] = !s[t], []), lista();
  if (t === 'jelol') kiv.has(id) ? kiv.delete(id) : kiv.add(id); else { kiv.clear(); kiv.add(id); }
  frissit();
};
$('#mind').onclick = () => { A.savok.forEach(s => kiv.add(s.id)); frissit(); };
$('#egysem').onclick = () => { kiv.clear(); frissit(); };

// ---- Beállítások
const FAJTA = [['all', 'Egy helyen'], ['kor', 'Körbejár'], ['leng', 'Ide-oda'], ['pont', 'Pontok'], ['rajz', 'Rajzolt út'], ['kob', 'Kóborol']];
const SUGO = {
  all: 'Húzd a hangszert oda, ahonnan szóljon, vagy koppints a helyére.', kor: 'A kör szélét húzva változik a távolság. A fehér jelölőnél indul.', leng: 'A két végét húzva állítod, meddig menjen.',
  pont: 'Koppints annyi helyre, amennyit szeretnél. Egy pontra koppintva törlöd.', rajz: 'Rajzolj egy utat a figura köré, azon fog menni.', kob: 'Magától jár. A zöld kijelölővel megadhatod, merre kóboroljon.',
  zold: 'Fesd be, hol szóljon. Ahol nincs zöld, ott elhallgat.', piros: 'Fesd be, hol tűnjön el a hang.', radir: 'Töröld le a zöldet vagy a pirosat.'
};
const UTEM = [.25, .5, 1, 2, 4, 8, 16], vanUtem = () => A.dal.utemek.length > 2;
const tavSzoveg = d => d < .45 ? `${Math.round(d * 100)} cm, a füled mellett` : `${szam(d)} m`;
const sebesseg = (kulcs, cimke, b, min, max) => {
  const log = v => Math.log(v / min) / Math.log(max / min) * 100;
  const cs = b.utem ? csuszka('seb', cimke, 0, UTEM.length - 1, 1, UTEM.indexOf(b.utem), v => `${UTEM[v] < 1 ? (UTEM[v] === .5 ? 'fél' : 'negyed') : UTEM[v]} ütem`, v => alk('seb', m => m[kulcs].utem = UTEM[v]))
    : csuszka('seb', cimke, 0, 100, .5, 100 - log(b.per), v => `${szam(min * (max / min) ** ((100 - v) / 100))} mp`, v => alk('seb', m => m[kulcs].per = min * (max / min) ** ((100 - v) / 100)));
  return cs + (vanUtem() ? kapcsolo('utem:' + kulcs, 'A zene ütemére menjen', !!b.utem) : '');
};
const mozgasPanel = (s, m) => {
  let h = `<div class="fajtak" role="group" aria-label="Hogyan mozogjon">${FAJTA.map(([k, n]) => `<button data-v="mod" data-k="${k}" aria-pressed="${m.mod === k}">${ikon(k, 26)}${n}</button>`).join('')}</div>`;
  const tav = (k, r) => csuszka('tav', 'Távolság a fejedtől', 0, 100, .5, 100 * (r - .2) / .8, v => tavSzoveg(KH.meter(.2 + .008 * v)), v => alk('tav', q => { const u = .2 + .008 * v; if (k === 'all') { const f = KH.szog(q.x, q.y); [q.x, q.y] = KH.pol(f, u); } else q[k].r = u; }));
  if (m.mod === 'all') h += tav('all', Math.hypot(m.x, m.y));
  if (m.mod === 'kor') h += sebesseg('kor', 'Gyorsaság, egy kör', m.kor, .7, 60) + valaszto('ir', 'Merre menjen', [[1, ikon('kor', 20) + ' Jobbra'], [-1, `<span style="transform:scaleX(-1);display:flex">${ikon('kor', 20)}</span> Balra`]], m.kor.ir) + valaszto('kezd', 'Honnan induljon', [[0, 'Elölről'], [90, 'Jobbról'], [180, 'Hátulról'], [270, 'Balról']], ((Math.round(m.kor.kezd) % 360) + 360) % 360) + tav('kor', m.kor.r)
    + csuszka('hull', 'Közben föl-le hullámzik', 0, 1.2, .05, m.kor.hull, v => +v ? `±${Math.round(v * 100)} cm` : 'nem', v => alk('hull', q => q.kor.hull = +v)) + csuszka('lapit', 'Kör vagy lapos ellipszis', 0, .85, .05, m.kor.lapit, v => +v ? `${Math.round(v * 100)}% lapos` : 'kör', v => alk('lapit', q => q.kor.lapit = +v));
  if (m.mod === 'leng') h += sebesseg('leng', 'Gyorsaság, oda-vissza', m.leng, .5, 40) + csuszka('iv', 'Milyen messzire menjen', 20, 350, 5, m.leng.iv, v => `${v}°`, v => alk('iv', q => q.leng.iv = +v)) + tav('leng', m.leng.r);
  if (m.mod === 'pont') h += sebesseg('pont', 'Egy ponttól a másikig', m.pont, .1, 20) + valaszto('ugrik', 'Hogyan váltson', [[false, 'Átsiklik'], [true, 'Átugrik']], m.pont.ugrik) + valaszto('pvissza', 'Az utolsó pont után', [[false, 'Elölről kezdi'], [true, 'Visszafordul']], m.pont.vissza) + `<p class="magy">${m.pont.p.length ? m.pont.p.length + ' pont van lerakva.' : 'Még nincs pont. Koppints a korongra.'}</p>` + (m.pont.p.length ? '<button class="szoveges szeles" data-t="ptorol">Pontok törlése</button>' : '');
  if (m.mod === 'rajz') h += sebesseg('rajz', 'Végigér rajta', m.rajz, .7, 60) + valaszto('rir', 'Merre menjen', [[1, 'Előre'], [-1, 'Visszafelé']], m.rajz.ir) + valaszto('rvissza', 'Az út végén', [[false, 'Körbeér'], [true, 'Visszafordul']], m.rajz.vissza) + (m.rajz.p.length ? '' : '<p class="magy">Még nincs út. Rajzolj egyet a korongra.</p>');
  if (m.mod === 'kob') h += sebesseg('kob', 'Egy helyről a másikra', m.kob, .4, 20);
  if (kiv.size > 1 && m.mod !== 'all') h += valaszto('faz', `A ${kiv.size} sáv`, [['egyutt', 'Együtt megy'], ['oszt', 'Egymást követi']], kivalok().every(q => resze(q).m.faz === 0) ? 'egyutt' : 'oszt');
  h += `<div class="magas"><svg id="magas" viewBox="0 0 84 150" width="84" height="150" role="slider" tabindex="0" aria-label="Magasság" aria-valuemin="-1.5" aria-valuemax="1.2" aria-valuenow="${m.mag}">${ember()}<g id="magjel"></g></svg><div><h3>Magasság</h3><b id="magszov"></b><p>Húzd a vonalat föl vagy le.</p></div></div>`;
  return h;
};
// Az emberi alak szemből: ezen látszik, milyen magasról szól a hang.
const ember = () => '<g fill="#7b4a8c"><path d="M27 58c2-9 8-12 15-12s13 3 15 12l3 30h-6l-3-18v22H33V70l-3 18h-6z"/></g><g fill="#3d2b49"><path d="M33 90h8l-1 46h-7zM43 90h8v46h-7z"/></g><rect x="38" y="38" width="8" height="10" fill="#d9a07c"/><circle cx="42" cy="30" r="12" fill="#e9b98f"/><path d="M29.500 30c-1-10 6-15 12.500-15s13.500 5 12.500 15c-2-5-5-7-8-7.500-4 2-12 2-17 7.500z" fill="#4a2f25"/><path d="M29 30a13 13 0 0 1 26 0" fill="none" stroke="#241a2b" stroke-width="3"/><rect x="26.500" y="26" width="6" height="11" rx="3" fill="#e4572e"/><rect x="51.500" y="26" width="6" height="11" rx="3" fill="#e4572e"/>'.replace(/\.500/g, '.5');
const magY = z => 31 - z * (z > 0 ? 21 : 69), magZ = y => KH.fog((31 - y) / (y < 31 ? 21 : 69), -1.5, 1.2);
const magRajz = z => { const g = $('#magjel'); if (!g) return; const y = magY(z); g.innerHTML = `<path d="M2 ${y}H82" stroke="#e4572e" stroke-width="2.5" stroke-dasharray="4 4"/><circle cx="74" cy="${y}" r="8" fill="#e4572e" stroke="#fff" stroke-width="2.5"/>`; $('#magszov').textContent = z > .75 ? 'A fejed fölött' : z > .2 ? 'Kicsit fentről' : z > -.2 ? 'Fülmagasságban' : z > -.8 ? 'A mellkasodnál' : 'A lábadnál'; };
const HATAS = [['tiszta', 'Tiszta'], ['szomszed', 'Másik szobából'], ['telefon', 'Telefonból'], ['viz', 'Víz alól'], ['suttog', 'Közelről, halkan']];
const HATASOK = { tiszta: { vekony: 0, tompa: 0, mely: 0, magas: 0, vissz: .28 }, szomszed: { vekony: 0, tompa: .78, mely: 2, magas: 0, vissz: .55 }, telefon: { vekony: .82, tompa: .42, mely: 0, magas: 0, vissz: .05 }, viz: { vekony: 0, tompa: .92, mely: 5, magas: -4, vissz: .8 }, suttog: { vekony: .35, tompa: 0, mely: -3, magas: 5, vissz: .04 } };
const hangPanel = s => {
  const cs = (k, n, a, b, l, f) => csuszka(k, n, a, b, l, s[k], f, v => alk(k, (m, q) => q[k] = +v)), sz = v => `${Math.round(v * 100)}%`, d = v => `${v > 0 ? '+' : ''}${szam(+v)} dB`;
  return '<div style="height:12px"></div>' + cs('ero', 'Hangerő', -30, 12, .5, d) + cs('vissz', 'Visszhang', 0, 1, .01, sz) + valaszto('hatas', 'Milyen legyen', HATAS, Object.entries(HATASOK).find(([, e]) => Object.entries(e).every(([k, v]) => s[k] === v))?.[0]) + cs('mely', 'Mély hangok', -12, 12, .5, d) + cs('magas', 'Magas hangok', -12, 12, .5, d) + cs('tompa', 'Tompítás', 0, 1, .01, sz) + cs('vekony', 'Vékonyítás', 0, 1, .01, sz) + cs('szel', 'Milyen széles legyen', 0, 1, .01, v => +v < .03 ? 'egy pont' : sz(v)) + (s.sajat ? '<button class="szoveges szeles" data-t="savtorol">Sáv törlése</button>' : '');
};
const panel = () => {
  const s = elso(), P = $('#panel');
  for (const k in vez) delete vez[k];
  if (!s) { P.innerHTML = '<h2>Válassz sávot</h2><p class="magy" style="margin-top:8px">Koppints egy hangszerre a listában vagy a korongon. A négyzettel egyszerre többet is kijelölhetsz.</p>'; return; }
  const m = resze(s).m, i = KH.resz(s, most()), tobb = s.reszek.length > 1;
  P.innerHTML = `<div class="kinek" style="--sz:${s.szin}"><span class="pont">${ikon(s.ikon)}</span><div><h2>${kiv.size > 1 ? kiv.size + ' sáv egyszerre' : esc(s.nev)}</h2>${kiv.size > 1 ? `<p>${kivalok().slice(0, 3).map(q => esc(q.nev)).join(', ')}${kiv.size > 3 ? '…' : ''}</p>` : ''}</div></div>`
    + (tobb ? `<div class="szakasz"><span>Ez a mozgás: ${perc(s.reszek[i].t)} – ${perc(s.reszek[i + 1]?.t ?? A.hossz)}</span>${i ? '<button class="kis" data-t="szaktorol">Törlés</button>' : ''}</div>` : '')
    + `<div class="lapok"><button data-lap="mozgas" aria-pressed="${N.lap === 'mozgas'}">Honnan szóljon</button><button data-lap="hang" aria-pressed="${N.lap === 'hang'}">Hogyan szóljon</button></div>` + (N.lap === 'mozgas' ? mozgasPanel(s, m) : hangPanel(s));
  magRajz(m.mag); P.dataset.resz = s.id + i;
};
$('#panel').addEventListener('input', e => { const v = vez[e.target.id]; if (!v) return; teli(e.target); e.target.previousElementSibling.textContent = v.ki(e.target.value); v.be(e.target.value); });
const modra = k => alk('', (m, s) => {
  const [x, y] = KH.hol(s, most(), A.kor), r = KH.fog(Math.hypot(x, y), .24, 1), f = KH.szog(x, y);
  m.mod = k;
  if (k === 'all') { m.x = x; m.y = y; } if (k === 'kor') { m.kor.r = r; m.kor.kezd = f; } if (k === 'leng') { m.leng.r = r; m.leng.kozep = f; }
});
const VAL = {
  mod: modra, ir: k => alk('', m => m.kor.ir = +k), kezd: k => alk('', m => m.kor.kezd = +k), ugrik: k => alk('', m => m.pont.ugrik = k === 'true'), pvissza: k => alk('', m => m.pont.vissza = k === 'true'), rir: k => alk('', m => m.rajz.ir = +k), rvissza: k => alk('', m => m.rajz.vissza = k === 'true'),
  faz: k => alk('', (m, s, i, n) => m.faz = k === 'oszt' ? i / n : 0), hatas: k => alk('', (m, s) => Object.assign(s, HATASOK[k])),
  terem: k => { valt('', () => A.terem = k, []); M.asztalValt(); }
};
$('#panel').onclick = e => {
  const b = e.target.closest('button'); if (!b) return; const d = b.dataset;
  if (d.v) { VAL[d.v](d.k); panel(); sugo(); }
  else if (d.lap) { N.lap = d.lap; panel(); }
  else if (d.kapcs?.startsWith('utem:')) { const k = d.kapcs.slice(5); alk('', m => { const q = m[k]; if (q.utem) { q.per = q.utem * 1.935; q.utem = 0; } else q.utem = UTEM.reduce((a, c) => Math.abs(c - q.per / 1.935) < Math.abs(a - q.per / 1.935) ? c : a); }); panel(); }
  else if (d.t === 'ptorol') { alk('', m => m.pont.p = []); panel(); }
  else if (d.t === 'szaktorol') { alk('', (m, s) => { const i = KH.resz(s, most()); if (i) s.reszek.splice(i, 1); }); panel(); }
  else if (d.t === 'savtorol') { const l = kivalok().filter(s => s.sajat).map(s => s.id); valt('', () => { for (const id of l) { M.elt(id); A.savok.splice(A.savok.findIndex(s => s.id === id), 1); kiv.delete(id); } }, []); hosszat(); frissit(); }
};
$('#panel').addEventListener('pointerdown', e => {
  const g = e.target.closest('#magas'); if (!g) return; e.preventDefault(); g.setPointerCapture(e.pointerId);
  const all = q => { const z = Math.round(magZ((q.clientY - g.getBoundingClientRect().top) / g.clientHeight * 150) * 20) / 20; alk('mag', m => m.mag = z); magRajz(z); };
  all(e); g.onpointermove = all; g.onpointerup = g.onpointercancel = () => g.onpointermove = null;
});

// ---- Eszközök a korong fölött
const eszkozok = () => {
  $('#eszkozok').innerHTML = [['kez', 'Mozgat', 'kez', ''], ['zold', 'Itt szóljon', 'kijelol', 'z'], ['piros', 'Itt tűnjön el', 'kijelol', 'p'], ['radir', 'Radír', 'radir', '']].map(([k, n, i, o]) => `<button data-e="${k}" class="${o}" aria-pressed="${N.eszkoz === k}" aria-label="${n}" ${o && N.eszkoz !== k ? `style="color:${o === 'z' ? '#8fdba4' : '#ff9d80'}"` : ''}>${ikon(i)}<span>${n}</span></button>`).join('');
  const f = N.eszkoz !== 'kez', E = $('#ecset'); E.classList.toggle('be', f);
  if (f) E.innerHTML = `<label>Vastag <input type="range" id="evast" min="0.05" max="0.4" step="0.01" value="${N.ecset}"></label><label>Lágy szél <input type="range" id="elagy" min="0.05" max="1" step="0.05" value="${N.lagy}"></label><button class="kis" data-k="kinek">${N.kinek === 'kiv' ? 'Csak a kijelölteké' : 'Mindenkié'}</button><button class="kis" data-k="torol">Mind törlése</button>`;
  $$('#ecset input').forEach(teli); sugo();
};
const sugo = () => { const s = elso(); $('#sugo').textContent = N.eszkoz !== 'kez' ? (N.kinek === 'kiv' && !s ? 'Előbb válassz egy sávot, vagy fesd mindenkinek.' : SUGO[N.eszkoz]) : s ? SUGO[resze(s).m.mod] : 'Koppints egy hangszerre.'; };
$('#eszkozok').onclick = e => { const b = e.target.closest('button'); if (b) { N.eszkoz = b.dataset.e; eszkozok(); R.kell = true; } };
$('#ecset').addEventListener('input', e => { teli(e.target); e.target.id === 'evast' ? N.ecset = +e.target.value : N.lagy = +e.target.value; });
$('#ecset').onclick = e => { const k = e.target.dataset.k; if (k === 'kinek') { N.kinek = N.kinek === 'kiv' ? 'mind' : 'kiv'; eszkozok(); R.kell = true; } if (k === 'torol') { valt('', () => { for (const c of festoCel()) c.zold = c.piros = null; }); R.kell = true; } };
const festoCel = () => N.kinek === 'mind' ? [A.zona] : kivalok();

// ---- A korong
const R = { kell: true }, V = $('#ter'), G = V.getContext('2d');
const utvonal = {}, jel = n => utvonal[n] ||= new Path2D(IKON[n]);
const meret = () => { const r = V.getBoundingClientRect(), d = Math.min(2, devicePixelRatio || 1); V.width = r.width * d; V.height = r.height * d; R.d = d; R.w = r.width; R.h = r.height; const alacsony = innerHeight < 560 && r.width > r.height * .8, fent = 60, lent = alacsony ? 4 : r.width < 430 ? 66 : 52; R.s = Math.max(60, Math.min(r.width / 2 - 26, (r.height - fent - lent) / 2 - 8)); R.x = r.width / 2; R.y = fent + (r.height - fent - lent) / 2; R.kell = true; vonalMeret(); };
const kepre = (x, y) => [R.x + x * R.s, R.y - y * R.s], terbe = (px, py) => [(px - R.x) / R.s, (R.y - py) / R.s];
const zonakep = new WeakMap();
const zonat = (z, r, g, b) => {
  let c = zonakep.get(z);
  if (!c || c.valt) {
    if (!c) { c = document.createElement('canvas'); c.width = c.height = KH.RACS; zonakep.set(z, c); }
    const k = c.getContext('2d'), k2 = k.createImageData(KH.RACS, KH.RACS), d = k2.data;
    for (let i = 0; i < z.length; i++) { d[i * 4] = r; d[i * 4 + 1] = g; d[i * 4 + 2] = b; d[i * 4 + 3] = z[i] * .62; }
    k.putImageData(k2, 0, 0); c.valt = false;
  }
  return c;
};
const kor = (x, y, r) => { G.beginPath(); G.arc(x, y, r, 0, 7); };
const figura = () => {
  const [x, y] = kepre(0, 0), s = R.s;
  G.save(); G.translate(x, y); G.scale(s, s);
  G.fillStyle = 'rgba(80,45,30,.18)'; G.beginPath(); G.ellipse(.012, .035, .2, .115, 0, 0, 7); G.fill();
  // Váll és kar felülről, a feje a kép teteje felé néz.
  G.fillStyle = '#7b4a8c'; G.beginPath(); G.moveTo(-.185, .02); G.bezierCurveTo(-.2, -.045, -.1, -.062, 0, -.06); G.bezierCurveTo(.1, -.062, .2, -.045, .185, .02); G.bezierCurveTo(.17, .085, .07, .095, 0, .095); G.bezierCurveTo(-.07, .095, -.17, .085, -.185, .02); G.fill();
  G.fillStyle = '#935ca6'; G.beginPath(); G.moveTo(-.18, 0); G.bezierCurveTo(-.17, -.045, -.09, -.055, 0, -.054); G.bezierCurveTo(.05, -.055, .02, -.02, -.05, -.02); G.bezierCurveTo(-.11, -.02, -.16, -.01, -.18, 0); G.fill();
  G.fillStyle = '#e9b98f'; G.beginPath(); G.moveTo(-.02, -.085); G.lineTo(0, -.118); G.lineTo(.02, -.085); G.fill();
  kor(-.083, 0, .02); G.fill(); kor(.083, 0, .02); G.fill();
  G.fillStyle = '#4a2f25'; G.beginPath(); G.ellipse(0, 0, .08, .092, 0, 0, 7); G.fill();
  G.strokeStyle = '#6a4636'; G.lineWidth = .009; G.lineCap = 'round'; for (const a of [-.045, -.015, .02, .05]) { G.beginPath(); G.moveTo(a * .5, -.07); G.quadraticCurveTo(a * 1.5, 0, a, .068); G.stroke(); }
  G.strokeStyle = '#241a2b'; G.lineWidth = .018; G.beginPath(); G.moveTo(-.088, 0); G.quadraticCurveTo(0, -.016, .088, 0); G.stroke();
  G.fillStyle = '#e4572e'; for (const a of [-1, 1]) { G.beginPath(); G.roundRect(a * .095 - .016, -.036, .032, .072, .014); G.fill(); }
  G.restore();
};
const nyil = (x, y, a, m) => { G.save(); G.translate(x, y); G.rotate(a); G.beginPath(); G.moveTo(-m, -m); G.lineTo(m * .7, 0); G.lineTo(-m, m); G.stroke(); G.restore(); };
const fogantyu = (x, y, t) => { kor(x, y, 11); G.fillStyle = '#fff'; G.fill(); G.lineWidth = 3; G.stroke(); if (t) { G.fillStyle = '#4a3427'; G.font = '650 13px Sofia'; G.textAlign = 'center'; G.fillText(t, x, y + 26); } };
const utat = (s, t) => {
  const m = resze(s).m; G.strokeStyle = s.szin; G.lineWidth = 4; G.lineCap = G.lineJoin = 'round'; G.setLineDash([]);
  const sotet = '#2b1d12';
  if (m.mod === 'kor') {
    const [x, y] = kepre(0, 0), r = m.kor.r * R.s; G.setLineDash([2, 10]); G.beginPath(); G.ellipse(x, y, r, r * (1 - m.kor.lapit), 0, 0, 7); G.strokeStyle = sotet; G.stroke(); G.setLineDash([]);
    for (const f of [30, 150, 270]) { const [a, b] = KH.pol(f + m.kor.kezd, m.kor.r), [p, q] = kepre(a, b * (1 - m.kor.lapit)), [c, d] = KH.pol(f + m.kor.kezd + m.kor.ir, m.kor.r), [u, v] = kepre(c, d * (1 - m.kor.lapit)); G.lineWidth = 4; nyil(p, q, Math.atan2(v - q, u - p), 7); }
    const [a, b] = KH.pol(m.kor.kezd, m.kor.r); fogantyu(...kepre(a, b * (1 - m.kor.lapit)), 'innen indul');
  } else if (m.mod === 'leng') {
    const [x, y] = kepre(0, 0), a = (m.leng.kozep - m.leng.iv / 2 - 90) * FOK, b = (m.leng.kozep + m.leng.iv / 2 - 90) * FOK; G.strokeStyle = sotet; G.setLineDash([2, 10]); G.beginPath(); G.arc(x, y, m.leng.r * R.s, a, b); G.stroke(); G.setLineDash([]);
    for (const e of [-.5, .5]) fogantyu(...kepre(...KH.pol(m.leng.kozep + e * m.leng.iv, m.leng.r)));
  } else if ((m.mod === 'pont' && m.pont.p.length) || (m.mod === 'rajz' && (R.rajz || m.rajz.p).length > 1)) {
    const p = m.mod === 'pont' ? m.pont.p : R.rajz || m.rajz.p, zart = m.mod === 'pont' ? !m.pont.vissza : !m.rajz.vissza && !R.rajz;
    G.strokeStyle = sotet; G.setLineDash([2, 10]); if (m.mod === 'rajz') { G.setLineDash([]); G.lineWidth = 5; G.strokeStyle = 'rgba(43,29,18,.45)'; }
    if (!(m.mod === 'pont' && m.pont.ugrik)) {
      G.beginPath();
      if (m.mod === 'rajz') p.forEach((q, i) => G[i ? 'lineTo' : 'moveTo'](...kepre(...q)));
      else { const n = p.length, l = zart ? n : n - 1, k = { ...m, faz: 0, pont: { ...m.pont, per: 1, utem: 0 } }; for (let i = 0; i <= l * 16; i++) { const [x, y] = KH.mozog(k, i / 16, 0, q => q, 1, null); G[i ? 'lineTo' : 'moveTo'](...kepre(x, y)); } }
      if (zart && m.mod === 'rajz') G.closePath(); G.stroke();
    }
    G.setLineDash([]);
    if (m.mod === 'pont') p.forEach((q, i) => { const [x, y] = kepre(...q); kor(x, y, 14); G.fillStyle = '#fff'; G.fill(); G.lineWidth = 3; G.strokeStyle = sotet; G.stroke(); G.fillStyle = sotet; G.font = '750 15px Sofia'; G.textAlign = 'center'; G.textBaseline = 'middle'; G.fillText(i + 1, x, y + 1); G.textBaseline = 'alphabetic'; });
  }
};
const rajzol = () => {
  const t = most(), d = R.d; G.setTransform(d, 0, 0, d, 0, 0); G.clearRect(0, 0, R.w, R.h);
  const [x, y] = kepre(0, 0);
  G.fillStyle = '#1a121f'; kor(x + 4, y + 9, R.s * 1.04); G.fill(); G.fillStyle = '#f3e5cb'; kor(x, y, R.s * 1.04); G.fill();
  G.save(); kor(x, y, R.s * 1.04); G.clip(); G.imageSmoothingEnabled = true;
  const h = KH.SUGAR * R.s, foto = N.eszkoz !== 'kez' && N.kinek === 'mind' ? null : elso();
  for (const c of [A.zona, foto]) if (c) { G.globalAlpha = c === A.zona && foto && KH.festett(foto.zold) ? .35 : 1; if (KH.festett(c.zold)) G.drawImage(zonat(c.zold, 74, 176, 96), x - h, y - h, 2 * h, 2 * h); G.globalAlpha = 1; if (KH.festett(c.piros)) G.drawImage(zonat(c.piros, 228, 70, 40), x - h, y - h, 2 * h, 2 * h); }
  G.restore();
  G.strokeStyle = '#cdb48a'; G.lineWidth = 1.5; G.font = '600 13px Sofia'; G.fillStyle = '#8a6f4c'; G.textAlign = 'center';
  for (const m of [.5, 1, 2, 4]) { const r = KH.egyseg(m) * R.s; G.setLineDash([3, 6]); kor(x, y, r); G.stroke(); G.setLineDash([]); G.fillStyle = '#f3e5cb'; const [a, b] = KH.pol(45, r); G.fillRect(x + a - 15, y - b - 8, 30, 16); G.fillStyle = '#8a6f4c'; G.fillText(m === .5 ? 'fél m' : m + ' m', x + a, y - b + 5); }
  G.font = '700 14px Sofia'; G.fillStyle = '#6d5236'; for (const [n, a, b] of [['elöl', 0, .965], ['hátul', 0, -1], ['bal', -.965, -.012], ['jobb', .965, -.012]]) { const [p, q] = kepre(a, b); G.fillText(n, p, q + 4); }
  figura();
  const s1 = kivalok(), epit = N.eszkoz === 'kez' && s1.length && ['pont', 'rajz'].includes(resze(s1[0]).m.mod);
  const m = Math.max(15, Math.min(23, R.s * .062)); R.m = m; R.hely = [];
  for (const s of [...A.savok.filter(q => !kiv.has(q.id)), null, ...s1]) {
    if (!s) { if (N.eszkoz === 'kez') for (const q of s1.slice(0, 4).reverse()) utat(q, t); continue; }
    const e = M.pillanat(s, t, A.kor, true, false), [p, q] = kepre(e.x, e.y), k = kiv.has(s.id), hang = M.hallik(s) && M.halad ? M.szint(s, t) * e.a : 0, r = k ? m * 1.18 : m;
    R.hely.push({ s, p, q });
    if (hang > .02 && A.terhat) { G.strokeStyle = s.szin; G.lineWidth = 3; for (let i = 0; i < 3; i++) { const f = (t * 1.1 + i / 3) % 1; G.globalAlpha = (1 - f) * hang * .9; kor(p, q, r + 4 + f * 34 * (.4 + hang)); G.stroke(); } G.globalAlpha = 1; }
    G.globalAlpha = !M.hallik(s) ? .25 : e.a < .15 || (epit && !k) ? .32 : 1;
    G.fillStyle = 'rgba(60,35,20,.28)'; kor(p + 1.5, q + 3.5, r); G.fill();
    G.fillStyle = s.szin; kor(p, q, r); G.fill(); G.lineWidth = k ? 4 : 2.5; G.strokeStyle = k ? '#2b1d12' : '#fff8ea'; G.stroke();
    G.save(); G.translate(p, q); G.scale(r / 17, r / 17); G.translate(-12, -12); G.strokeStyle = '#1d1424'; G.lineWidth = 1.7; G.lineCap = G.lineJoin = 'round'; G.stroke(jel(s.ikon)); G.restore();
    if (k && s1.length < 6) { G.font = '700 14px Sofia'; const w = G.measureText(s.nev).width + 16, ly = q - r - 27; G.fillStyle = '#2b1d12'; G.beginPath(); G.roundRect(p - w / 2, ly, w, 22, 11); G.fill(); G.fillStyle = '#fff8ea'; G.textAlign = 'center'; G.fillText(s.nev, p, ly + 16); }
    G.globalAlpha = 1;
  }
  if (R.ecset) { kor(R.ecset[0], R.ecset[1], N.ecset * R.s); G.strokeStyle = N.eszkoz === 'zold' ? '#2f7a45' : N.eszkoz === 'piros' ? '#c03c17' : '#2b1d12'; G.lineWidth = 2.5; G.stroke(); }
};

// ---- Húzás, koppintás, festés a korongon
const ujj = e => { const r = V.getBoundingClientRect(); return [e.clientX - r.left, e.clientY - r.top]; };
const benn = (x, y, h = 1) => { const r = Math.hypot(x, y); return r > h ? [x / r * h, y / r * h] : [x, y]; };
let huz = null;
V.onpointerdown = e => {
  if (huz) return; V.setPointerCapture(e.pointerId); const [p, q] = ujj(e), [x, y] = terbe(p, q), s = elso();
  if (N.eszkoz !== 'kez') {
    const c = festoCel(); if (!c.length) return uzen('Előbb válassz egy sávot.');
    valt('', () => { for (const o of c) for (const k of ['zold', 'piros']) if (o[k] || k === N.eszkoz) o[k] = o[k] ? o[k].slice() : KH.ures(); }, []);
    huz = { id: e.pointerId, fajta: 'fest', c, x, y }; return fest(x, y);
  }
  const kozel = (a, b, h) => { const [u, v] = kepre(a, b); return Math.hypot(u - p, v - q) < h; };
  const jeloles = [...(R.hely || [])].reverse().sort((a, b) => kiv.has(b.s.id) - kiv.has(a.s.id)).find(h => Math.hypot(h.p - p, h.q - q) < R.m + 8);
  if (s) {
    const m = resze(s).m;
    if (m.mod === 'pont') { const i = m.pont.p.findIndex(a => kozel(...a, 20)); if (i >= 0) return huz = { id: e.pointerId, fajta: 'pont', i, p, q }; }
    if (m.mod === 'leng') for (const v of [-1, 1]) if (kozel(...KH.pol(m.leng.kozep + v * m.leng.iv / 2, m.leng.r), 24)) return huz = { id: e.pointerId, fajta: 'veg', v };
    if (m.mod === 'kor') { const [a, b] = KH.pol(m.kor.kezd, m.kor.r); if (kozel(a, b * (1 - m.kor.lapit), 24)) return huz = { id: e.pointerId, fajta: 'indul' }; }
  }
  // Pontok és út rajzolásakor a korong csak a kijelölt sávé, a többi hangszer nem kapja el a koppintást.
  const utepit = s && ['pont', 'rajz'].includes(resze(s).m.mod);
  if (jeloles && !utepit) {
    if (!kiv.has(jeloles.s.id)) { kiv.clear(); kiv.add(jeloles.s.id); frissit(); }
    return huz = { id: e.pointerId, fajta: 'hang', s: jeloles.s, x, y, p, q };
  }
  if (!s) return;
  const m = resze(s).m;
  if (m.mod === 'rajz') { R.rajz = [benn(x, y)]; return huz = { id: e.pointerId, fajta: 'rajz' }; }
  if (m.mod === 'pont') { alk('', o => o.pont.p = [...o.pont.p, benn(x, y)]); panel(); return huz = { id: e.pointerId, fajta: 'pont', i: m.pont.p.length - 1, uj: true, p, q }; }
  if (m.mod === 'all') { const [a, b] = [x - m.x, y - m.y]; alk('', o => [o.x, o.y] = benn(o.x + a, o.y + b)); panel(); return huz = { id: e.pointerId, fajta: 'hang', s, x, y, p, q, mar: true }; }
  if (m.mod === 'kor' && Math.abs(Math.hypot(x, y / (1 - m.kor.lapit)) - m.kor.r) < .07) huz = { id: e.pointerId, fajta: 'sugar' };
};
const fest = (x, y) => {
  const l = Math.max(1, Math.ceil(Math.hypot(x - huz.x, y - huz.y) / (N.ecset * .35)));
  for (let i = 1; i <= l; i++) { const a = huz.x + (x - huz.x) * i / l, b = huz.y + (y - huz.y) * i / l; for (const o of huz.c) { if (N.eszkoz === 'radir') { for (const k of ['zold', 'piros']) if (o[k]) KH.fest(o[k], a, b, N.ecset, N.lagy, true); } else KH.fest(o[N.eszkoz], a, b, N.ecset, N.lagy, false); } }
  for (const o of huz.c) for (const k of ['zold', 'piros']) if (o[k] && zonakep.get(o[k])) zonakep.get(o[k]).valt = true;
  huz.x = x; huz.y = y; M.valtozott([]); R.kell = true;
};
V.onpointermove = e => {
  const [p, q] = ujj(e), [x0, y0] = terbe(p, q), [x, y] = benn(x0, y0);
  R.ecset = N.eszkoz !== 'kez' ? [p, q] : null; R.kell = true;
  if (!huz || huz.id !== e.pointerId) return;
  if (huz.fajta === 'fest') return fest(x0, y0);
  if (huz.fajta === 'rajz') { const u = R.rajz[R.rajz.length - 1]; if (Math.hypot(u[0] - x, u[1] - y) > .02) R.rajz.push([x, y]); return; }
  if (!huz.mar && huz.p !== undefined && Math.hypot(p - huz.p, q - huz.q) < 6) return; huz.mar = true;
  if (huz.fajta === 'pont') alk('phuz', (m, s, i) => { if (m.pont.p[huz.i] && (i === 0 || m.mod === 'pont')) m.pont.p = m.pont.p.map((a, j) => j === huz.i ? [x, y] : a); });
  if (huz.fajta === 'veg') alk('veg', m => { const f = KH.szog(x, y); let k = ((f - m.leng.kozep) * huz.v % 360 + 360) % 360; if (k > 300) k = 10; m.leng.iv = KH.fog(2 * k, 20, 350); m.leng.r = KH.fog(Math.hypot(x, y), .2, 1); });
  if (huz.fajta === 'indul') alk('indul', m => { m.kor.kezd = KH.szog(x, y / (1 - m.kor.lapit)); m.kor.r = KH.fog(Math.hypot(x, y / (1 - m.kor.lapit)), .2, 1); });
  if (huz.fajta === 'sugar') alk('sugar', m => m.kor.r = KH.fog(Math.hypot(x, y / (1 - m.kor.lapit)), .2, 1));
  if (huz.fajta === 'hang') {
    const dx = x0 - huz.x, dy = y0 - huz.y, fa = KH.szog(huz.x, huz.y), fb = KH.szog(x0, y0), dr = Math.hypot(x0, y0) - Math.hypot(huz.x, huz.y); huz.x = x0; huz.y = y0;
    alk('huz', m => {
      if (m.mod === 'all') [m.x, m.y] = benn(m.x + dx, m.y + dy);
      if (m.mod === 'kor') { m.kor.kezd += fb - fa; m.kor.r = KH.fog(m.kor.r + dr, .2, 1); }
      if (m.mod === 'leng') { m.leng.kozep += fb - fa; m.leng.r = KH.fog(m.leng.r + dr, .2, 1); }
      if (m.mod === 'pont') m.pont.p = m.pont.p.map(a => benn(a[0] + dx, a[1] + dy)); if (m.mod === 'rajz') m.rajz.p = m.rajz.p.map(a => benn(a[0] + dx, a[1] + dy));
    });
  }
};
V.onpointerup = V.onpointercancel = e => {
  if (!huz || huz.id !== e.pointerId) return; const h = huz; huz = null;
  if (h.fajta === 'rajz') {
    let p = R.rajz; R.rajz = null; if (p.length < 4) return R.kell = true;
    for (let k = 0; k < 2; k++) p = p.flatMap((a, i) => i ? [[p[i - 1][0] * .25 + a[0] * .75, p[i - 1][1] * .25 + a[1] * .75], [a[0] * .75 + (p[i + 1] || a)[0] * .25, a[1] * .75 + (p[i + 1] || a)[1] * .25]] : [a]).filter((a, i, l) => !i || Math.hypot(a[0] - l[i - 1][0], a[1] - l[i - 1][1]) > .008);
    p = p.map(a => a.map(v => Math.round(v * 1000) / 1000)); alk('', m => { m.rajz.p = p; const a = p[0], b = p[p.length - 1]; m.rajz.vissza = Math.hypot(a[0] - b[0], a[1] - b[1]) > .45; }); panel();
  }
  if (h.fajta === 'pont' && !h.mar && !h.uj) { alk('', m => m.pont.p = m.pont.p.filter((_, i) => i !== h.i)); panel(); }
  if (h.fajta === 'fest') mentKesobb(); else if (h.mar) panel();
  T.kulcs = ''; R.kell = true;
};
V.onpointerleave = () => { R.ecset = null; R.kell = true; };

// ---- Idővonal: hullámforma, mozgásszakaszok, némítás ütemenként
const I = $('#vonal'), J = I.getContext('2d');
const vonalMeret = () => { const r = I.getBoundingClientRect(), d = Math.min(2, devicePixelRatio || 1); if (!r.width) return; I.width = r.width * d; I.height = r.height * d; R.iw = r.width; R.ih = r.height; R.id = d; };
const idx = t => (t - N.tol) / (N.ig - N.tol) * R.iw, idt = x => N.tol + x / R.iw * (N.ig - N.tol);
const savjai = () => N.minden ? A.savok : (kivalok().length ? kivalok().slice(0, 2) : A.savok.slice(0, 1));
const FEJ = 26;
const idovonal = () => {
  if (!R.iw || !I.offsetParent) return; const t = most(), l = savjai(), sm = (R.ih - FEJ) / l.length; J.setTransform(R.id, 0, 0, R.id, 0, 0);
  J.fillStyle = '#241a2b'; J.fillRect(0, 0, R.iw, R.ih); J.font = '650 13px Sofia'; J.textBaseline = 'middle'; J.textAlign = 'left';
  const u = A.dal.utemek; if (u.length > 2) { const ritka = idx(u[2]) - idx(u[1]) < 9 ? 4 : 1; u.forEach((b, i) => { if (i % ritka) return; J.fillStyle = i % 4 ? 'rgba(255,255,255,.05)' : 'rgba(255,255,255,.12)'; J.fillRect(idx(b), FEJ, 1, R.ih); }); }
  const z = A.dal.reszek; if (z.length) z.forEach(([a, n], i) => { const p = idx(a), q = idx(z[i + 1]?.[0] ?? A.hossz); if (q < 0 || p > R.iw) return; J.fillStyle = i % 2 ? '#3b2d46' : '#4c3b59'; J.fillRect(p + 1, 0, q - p - 2, FEJ - 5); J.save(); J.beginPath(); J.rect(p, 0, q - p - 4, FEJ); J.clip(); J.fillStyle = '#e9dccb'; J.fillText(n, Math.max(p, 0) + 7, 11); J.restore(); });
  else for (let s = 0; s < A.hossz; s += 15) { J.fillStyle = '#c3b2ca'; J.fillText(perc(s), idx(s) + 4, 11); }
  l.forEach((s, k) => {
    const y = FEJ + k * sm, h = sm - 3, c = M.hangok.get(s.id)?.csucs; if (!c) return; let max = .02; for (const v of c) if (v > max) max = v;
    J.fillStyle = s.szin + '22'; J.fillRect(0, y, R.iw, h); J.fillStyle = s.szin;
    for (let x = 0; x < R.iw; x += 2) { const a = idt(x), b = idt(x + 2); let m = 0; for (let i = a * 40 | 0; i <= (b * 40 | 0); i++) if (c[i] > m) m = c[i]; const e = Math.max(.8, m / max * h * .48); J.globalAlpha = KH.szol(s, a) ? 1 : .16; J.fillRect(x, y + h / 2 - e, 1.5, e * 2); }
    J.globalAlpha = 1;
    for (const [a, b] of s.ki) { const p = Math.max(0, idx(a)), q = Math.min(R.iw, idx(b)); if (q <= p) continue; J.fillStyle = 'rgba(228,87,46,.26)'; J.fillRect(p, y, q - p, h); if (q - p > 46 && h > 18) { J.fillStyle = '#ffb9a4'; J.fillText('néma', p + 7, y + h / 2); } }
    if (s.reszek.length > 1 || !N.minden) s.reszek.forEach((r, i) => { const p = idx(r.t), q = idx(s.reszek[i + 1]?.t ?? A.hossz); if (q < 0 || p > R.iw) return; const n = FAJTA.find(f => f[0] === r.m.mod)[1], w = J.measureText(n).width + 14; if (i) { J.fillStyle = '#fff'; J.fillRect(p - 1, y, 2.5, h); } if (q - p > w && h > 22) { J.fillStyle = 'rgba(29,20,36,.86)'; J.beginPath(); J.roundRect(Math.max(p, 0) + 4, y + 4, w, 20, 10); J.fill(); J.fillStyle = '#fff'; J.fillText(n, Math.max(p, 0) + 11, y + 14.5); } });
    if (N.minden) { const w = J.measureText(s.nev).width + 14; J.fillStyle = 'rgba(29,20,36,.86)'; J.beginPath(); J.roundRect(R.iw - w - 6, y + h / 2 - 10, w, 20, 10); J.fill(); J.fillStyle = s.szin; J.fillText(s.nev, R.iw - w + 1, y + h / 2 + .5); }
  });
  if (M.hurok) { J.fillStyle = 'rgba(255,200,87,.9)'; J.fillRect(idx(M.hurok[0]), FEJ - 5, idx(M.hurok[1]) - idx(M.hurok[0]), 4); }
  const x = idx(t); J.fillStyle = '#fff'; J.fillRect(x - 1, 0, 2.5, R.ih); J.beginPath(); J.moveTo(x - 7, 0); J.lineTo(x + 7, 0); J.lineTo(x, 10); J.fill();
};
const utemre = t => { const u = A.dal.utemek; if (u.length < 3) return [Math.floor(t / 2) * 2, Math.floor(t / 2) * 2 + 2]; let i = 0; while (i < u.length - 1 && u[i + 1] <= t + 1e-3) i++; return i === 0 && t < u[0] ? [0, u[0]] : [u[i], u[i + 1] ?? A.hossz]; };
const mutatok = new Map(); let vh = null;
I.onpointerdown = e => {
  I.setPointerCapture(e.pointerId); const r = I.getBoundingClientRect(), x = e.clientX - r.left, y = e.clientY - r.top; mutatok.set(e.pointerId, x);
  if (mutatok.size === 2) { const [a, b] = [...mutatok.values()]; vh = { csip: Math.abs(a - b), kozep: idt((a + b) / 2), sz: N.ig - N.tol, o: (a + b) / 2 }; return; }
  const l = savjai(), s = l[Math.floor((y - FEJ) / ((R.ih - FEJ) / l.length))], t = KH.fog(idt(x), 0, A.hossz);
  if (y < FEJ && A.dal.reszek.length && M.hurok) { const z = A.dal.reszek, i = z.findLastIndex(([a]) => a <= t); M.hurok = [z[i][0], z[i + 1]?.[0] ?? A.hossz]; M.ugrik(M.hurok[0]); R.kell = true; return; }
  if (N.vonal === 'nema' && s && y > FEJ) { const [a, b] = utemre(t), nema = KH.szol(s, (a + b) / 2); vh = { nema, s, volt: -1 }; T.kulcs = ''; return nemit(t); }
  vh = { lep: true }; lepj(t);
};
const nemit = t => { const [a, b] = utemre(t); if (vh.volt === a) return; vh.volt = a; const cel = kiv.has(vh.s.id) && !N.minden ? kivalok() : [vh.s]; valt('nemit', () => { for (const s of cel) s.ki = KH.kiBe(s.ki, a, b, vh.nema); }, cel); };
let lepOra = 0; const lepj = t => { if (M.halad) { M.itt = t; const n = performance.now(); if (n - lepOra < 120) return; lepOra = n; } M.ugrik(t); R.kell = true; };
I.onpointermove = e => {
  if (!mutatok.has(e.pointerId)) return; const x = e.clientX - I.getBoundingClientRect().left; mutatok.set(e.pointerId, x); if (!vh) return;
  if (vh.csip) { const [a, b] = [...mutatok.values()]; if (b === undefined) return; const sz = KH.fog(vh.sz * vh.csip / Math.max(20, Math.abs(a - b)), 6, A.hossz), k = (a + b) / 2 / R.iw; N.tol = KH.fog(vh.kozep - k * sz, 0, A.hossz - sz); N.ig = N.tol + sz; R.kell = true; return; }
  const t = KH.fog(idt(x), 0, A.hossz); if (vh.lep) lepj(t); else if (vh.s) nemit(t);
};
I.onpointerup = I.onpointercancel = e => { mutatok.delete(e.pointerId); if (!mutatok.size) { if (vh?.lep) panel(); vh = null; } };
const nagyit = (f, kozep = most()) => { const sz = KH.fog((N.ig - N.tol) * f, 6, A.hossz), k = (kozep - N.tol) / (N.ig - N.tol); N.tol = KH.fog(kozep - KH.fog(k, 0, 1) * sz, 0, A.hossz - sz); N.ig = N.tol + sz; R.kell = true; };
I.addEventListener('wheel', e => { e.preventDefault(); const r = I.getBoundingClientRect(); if (e.shiftKey || Math.abs(e.deltaX) > Math.abs(e.deltaY)) { const d = (e.deltaX || e.deltaY) / R.iw * (N.ig - N.tol), sz = N.ig - N.tol; N.tol = KH.fog(N.tol + d, 0, A.hossz - sz); N.ig = N.tol + sz; } else nagyit(e.deltaY > 0 ? 1.18 : .85, idt(e.clientX - r.left)); R.kell = true; }, { passive: false });
const idogombok = () => { $('#idogombok').innerHTML = `<button class="kis" data-i="lep" aria-pressed="${N.vonal === 'lep'}">${ikon('elore', 17)}Léptetés</button><button class="kis" data-i="nema" aria-pressed="${N.vonal === 'nema'}">${ikon('nema', 17)}Hol hallgasson</button><button class="kis" data-i="mas" ${kiv.size ? '' : 'disabled'}>${ikon('ollo', 17)}Innentől másképp mozogjon</button><span class="ter"></span><button class="kis" data-i="ki" aria-label="Kicsinyítés">−</button><button class="kis" data-i="be" aria-label="Nagyítás">+</button><button class="kis" data-i="minden" aria-pressed="${N.minden}">${ikon('sorok', 17)}Minden sáv</button>`; };
$('#idogombok').onclick = e => {
  const k = e.target.closest('button')?.dataset.i; if (!k) return;
  if (k === 'lep' || k === 'nema') { N.vonal = k; if (k === 'nema') uzen('Koppints vagy húzz végig a hullámon ott, ahol hallgasson.'); }
  if (k === 'be') nagyit(.6); if (k === 'ki') nagyit(1.7);
  if (k === 'minden') { N.minden = !N.minden; $('#ido').classList.toggle('minden', N.minden); requestAnimationFrame(meret); }
  if (k === 'mas') {
    const u = A.dal.utemek; let t = most(); if (u.length > 2) t = u.reduce((a, b) => Math.abs(b - t) < Math.abs(a - t) ? b : a); if (t < .3) return uzen('Előbb lépj oda a zenében, ahol váltani szeretnél.');
    valt('', () => kivalok().forEach(s => { const i = KH.resz(s, t); if (Math.abs(s.reszek[i].t - t) > .3) s.reszek.splice(i + 1, 0, { t, m: mozgMas(s.reszek[i].m) }); }), kivalok()); if (!M.halad) M.itt = t + .001; uzen(`${perc(t)}-tól új mozgást állíthatsz be.`); frissit();
  }
  idogombok(); R.kell = true;
};

// ---- Fejléc
const gombok = () => { $('#vissza').disabled = !T.elo.length; $('#ujra').disabled = !T.uto.length; };
const playGomb = () => { $('#play').innerHTML = ikon(M.halad ? 'szunet' : 'play', 26); $('#play').setAttribute('aria-label', M.halad ? 'Megállítás' : 'Lejátszás'); };
const jatszik = () => { M.halad ? M.all() : M.jatszik(); playGomb(); R.kell = true; };
$('#eleje').innerHTML = ikon('elore'); $('#hurok').innerHTML = ikon('hurok'); $('#vissza').innerHTML = ikon('vissza'); $('#ujra').innerHTML = ikon('ujra');
$('#otletek').innerHTML = ikon('otlet') + '<span>Ötletek</span>'; $('#segit').innerHTML = ikon('claude') + '<span>Claude</span>'; $('#menu').innerHTML = ikon('menu') + '<span>Menü</span>'; $('#ment').innerHTML = ikon('ment') + '<span>Zene mentése</span>'; $('#hozzaad').innerHTML = ikon('plusz') + 'Saját zene betöltése';
$('#play').onclick = jatszik; $('#eleje').onclick = () => { M.ugrik(M.hurok ? M.hurok[0] : 0); R.kell = true; };
$('#vissza').onclick = () => lepked(T.elo, T.uto); $('#ujra').onclick = () => lepked(T.uto, T.elo);
$('#hurok').onclick = () => {
  if (M.hurok) M.hurok = null; else { const t = most(), z = A.dal.reszek, i = z.findLastIndex(([a]) => a <= t); M.hurok = z.length ? [z[Math.max(0, i)][0], z[Math.max(0, i) + 1]?.[0] ?? A.hossz] : [t, Math.min(A.hossz, t + 10)]; uzen(z.length ? 'Ez a rész ismétlődik. Fent a rész nevére koppintva másikat választhatsz.' : 'Ismétlem a következő 10 másodpercet.'); }
  $('#hurok').setAttribute('aria-pressed', !!M.hurok); if (M.halad) M.jatszik(most()); R.kell = true;
};
M.vege = () => { playGomb(); R.kell = true; };
document.addEventListener('keydown', e => {
  if (e.target.matches('input[type=text]') || $('#ablak').open) return; const k = e.key.toLowerCase();
  if (e.key === ' ') { e.preventDefault(); document.activeElement?.blur?.(); jatszik(); } else if ((e.ctrlKey || e.metaKey) && k === 'z') { e.preventDefault(); e.shiftKey ? $('#ujra').click() : $('#vissza').click(); } else if ((e.ctrlKey || e.metaKey) && k === 'y') { e.preventDefault(); $('#ujra').click(); }
  else if (e.target.id === 'magas' && /arrow(up|down)/.test(k)) { e.preventDefault(); alk('mag', m => { m.mag = KH.fog(m.mag + (k === 'arrowup' ? .1 : -.1), -1.5, 1.2); magRajz(m.mag); }); }
  else if (!e.target.matches('input') && /arrow(left|right)/.test(k)) M.ugrik(most() + (k === 'arrowleft' ? -5 : 5)), R.kell = true;
});

// ---- Ablakok
const AB = $('#ablak');
const ablak = (cim, h) => { AB.innerHTML = `<div class="sor fejlec"><h2>${cim}</h2><button class="kerek" data-zar aria-label="Bezárás">${ikon('bezar')}</button></div>${h}`; if (!AB.open) AB.showModal(); };
AB.addEventListener('click', e => { if (e.target === AB || e.target.closest('[data-zar]')) AB.close(); });
AB.addEventListener('close', () => { const a = AB.querySelector('audio'); if (a) { a.pause(); URL.revokeObjectURL(a.src); } AB.innerHTML = ''; });

const mindre = fn => { T.kulcs = ''; valt('', () => { A.zona.zold = A.zona.piros = null; A.savok.forEach((s, i, l) => { s.reszek = s.reszek.slice(0, 1); s.zold = s.piros = null; fn(s, i, l.length); }); }); };
const van = id => A.savok.find(s => s.id === id);
const OTLET = [
  ['Zenekar előtted', 'Mindenki ott ül, ahol a zene keverésekor.', () => { mindre(eredeti); szethuz(A.savok.filter(s => !s.sajat)); M.valtozott(); }],
  ['Te ülsz a zenekar közepén', 'A hangszerek egyenletesen körbevesznek.', () => mindre((s, i, n) => helyez(s, 360 * i / n, 1.8))],
  ['Az egész zenekar körbejár', 'Lassan, egymást követve forog körülötted minden.', () => mindre((s, i, n) => { helyez(s, 0, 1.8); const m = s.reszek[0].m; m.mod = 'kor'; m.kor.per = 24; m.kor.r = KH.egyseg(1.8); m.faz = i / n; })],
  ['Klasszikus 8D', 'Az egész zene egyben kering a fejed körül, 10 másodperces körökkel.', () => mindre(s => { helyez(s, 0, 1.2); const m = s.reszek[0].m; m.mod = 'kor'; m.kor.per = 10; m.kor.r = KH.egyseg(1.2); })],
  ['A dallam körbejár, a többi áll', 'A szaxofon, a trombita, a tuba és a klarinét kering, a kíséret a helyén marad.', () => mindre(s => { eredeti(s); if (['szax', 'trombita', 'tuba', 'klarinet', 'kfag', 'hegedu'].includes(s.id) || s.sajat) { const m = s.reszek[0].m; m.mod = 'kor'; m.kor.per = 8; if (vanUtem()) m.kor.utem = 4; m.kor.r = KH.egyseg(1.3); } })],
  ['Pingpong', 'A dobok és a cintányér ütemenként átugrik a másik füledhez.', () => mindre((s, i) => { eredeti(s); if (['sepru', 'utos', 'cint', 'enek', 'ora'].includes(s.id)) { const m = s.reszek[0].m; m.mod = 'pont'; m.pont.p = i % 2 ? [[-.55, 0], [.55, 0]] : [[.55, 0], [-.55, 0]]; m.pont.ugrik = true; m.pont.per = 2; if (vanUtem()) m.pont.utem = 1; } })],
  ['Kóborló hangok', 'Mindenki magától sétálgat körülötted.', () => mindre((s, i) => { helyez(s, i * 40, 2); const m = s.reszek[0].m; m.mod = 'kob'; m.kob.per = 5 + i % 4; })],
  ['Átrepül a fejed fölött', 'A szaxofon elölről hátra száll fölötted, aztán vissza.', () => mindre(s => { eredeti(s); if (s.id === 'szax' || s.sajat) { const m = s.reszek[0].m; m.mod = 'pont'; m.mag = .9; m.pont.p = [[-.25, .85], [.12, 0], [.3, -.85]]; m.pont.vissza = true; m.pont.per = 2.4; } })]
];
$('#otletek').onclick = () => { ablak('Ötletek', `<div class="racs">${OTLET.map(([n, l], i) => `<button data-o="${i}"><b>${n}</b><span>${l}</span></button>`).join('')}</div>`); };
AB.addEventListener('click', async e => {
  const b = e.target.closest('button'); if (!b) return; const d = b.dataset;
  if (d.o) { OTLET[d.o][2](); AB.close(); frissit(); uzen(`${OTLET[d.o][0]}. A Visszavonás gombbal bármikor visszalépsz.`); }
  if (d.v === 'terem') { VAL.terem(d.k); menu(); }
  if (d.kapcs === 'fej') { valt('', () => A.fej = !A.fej, []); M.asztalValt(); menu(); }
  if (d.kapcs === 'terhat') { valt('', () => A.terhat = !A.terhat); menu(); }
  if (d.m === 'mentes') { const n = $('#mentnev').value.trim() || 'Névtelen', l = LS.get('korhang-mentesek') || []; l.unshift({ nev: n, ido: new Date().toLocaleString('hu-HU', { dateStyle: 'medium', timeStyle: 'short' }), adat: irat() }); uzen(LS.set('korhang-mentesek', l.slice(0, 40)) ? `Elmentve: ${n}` : 'Nem fért el, mentsd fájlba.'); menu(); }
  if (d.m === 'nyit') { T.elo.push(pillanatkep()); await beolvas((LS.get('korhang-mentesek') || [])[d.i].adat); AB.close(); frissit(); mentKesobb(); }
  if (d.m === 'torol') { const l = LS.get('korhang-mentesek') || []; l.splice(d.i, 1); LS.set('korhang-mentesek', l); menu(); }
  if (d.m === 'fajlba') menteni(new Blob([JSON.stringify(irat())], { type: 'application/json' }), 'korhang.json');
  if (d.m === 'fajlbol') { const f = document.createElement('input'); f.type = 'file'; f.accept = '.json,application/json'; f.onchange = async () => { try { T.elo.push(pillanatkep()); await beolvas(JSON.parse(await f.files[0].text())); AB.close(); frissit(); } catch (h) { uzen(h.message || 'Nem sikerült beolvasni.'); } }; f.click(); }
  if (d.m === 'alaphelyzet') { T.elo.push(pillanatkep()); AB.close(); alapra(); frissit(); uzen('Minden az eredeti helyén van.'); }
  if (d.f) { $$('#ablak [data-f]').forEach(q => q.setAttribute('aria-pressed', q === b)); } if (d.l) { $$('#ablak [data-l]').forEach(q => q.setAttribute('aria-pressed', q === b)); } if (d.r) { $$('#ablak [data-r]').forEach(q => q.setAttribute('aria-pressed', q === b)); }
  if (d.m === 'keszit') keszit();
  if (d.m === 'letolt' && kesz) menteni(kesz.blob, kesz.nev);
});
const TERMEK = [['szabad', 'Nincs'], ['szoba', 'Kis szoba'], ['terem', 'Koncertterem'], ['templom', 'Templom'], ['barlang', 'Barlang']];
const menu = () => {
  const l = LS.get('korhang-mentesek') || [];
  ablak('Menü', kapcsolo('fej', 'Fejhallgatóval hallgatom', A.fej) + `<p class="magy">${A.fej ? 'Így hallani, mi szól előtted, mögötted és fölötted.' : 'Hangszóróhoz: csak a bal és a jobb oldal különül el.'}</p>` + kapcsolo('terhat', 'Térhatás', A.terhat) + `<p class="magy">Kikapcsolva a sima, eredeti keverést hallod, össze tudod hasonlítani.</p>` + valaszto('terem', 'Hol szóljon a zenekar', TERMEK, A.terem)
    + `<h3 style="margin:18px 0 6px">Mentéseid</h3><div class="sor" style="margin-bottom:8px"><input type="text" id="mentnev" maxlength="40" placeholder="Név, például: körbejárós" aria-label="A mentés neve"><button class="szoveges fo" data-m="mentes">Mentés</button></div><ul class="lista">${l.map((m, i) => `<li><span>${esc(m.nev)}<small>${esc(m.ido)}</small></span><button class="kis" data-m="nyit" data-i="${i}">Megnyitás</button><button class="kerek" data-m="torol" data-i="${i}" aria-label="Mentés törlése">${ikon('kuka', 19)}</button></li>`).join('') || '<li><span>Még nincs mentésed. Amin dolgozol, magától megmarad.</span></li>'}</ul><div class="sor" style="flex-wrap:wrap"><button class="szoveges" data-m="fajlba">Beállítás fájlba</button><button class="szoveges" data-m="fajlbol">Beállítás fájlból</button><button class="szoveges" data-m="alaphelyzet">Minden az elejéről</button></div>`
    + `<details><summary>A hangok forrása</summary><p>A bolt zenéje saját szerzemény. Szaxofonhangok: MTG, CC BY 4.0. A többi hangszer felvétele CC0: VSCO 2 Community Edition, Karoryfer War Tuba és Swirly Drums. Betű: Sofia Sans, OFL. MP3- és OGG-kódoló: wasm-media-encoders, LAME, libvorbis.</p></details>`);
};
$('#menu').onclick = menu;

// ---- A kész zene
let kesz = null;
$('#ment').onclick = () => {
  const g = (k, l, v) => l.map(([a, n]) => `<button data-${k}="${a}" aria-pressed="${a === v}">${n}</button>`).join('');
  ablak('Zene mentése', `<div class="valaszto"><h3>Fájl</h3><div>${g('f', [['mp3', 'MP3, telefonra'], ['ogg', 'OGG, a játékba'], ['wav', 'WAV, a legjobb']], 'mp3')}</div></div><div class="valaszto"><h3>Hangosság</h3><div>${g('l', [['-16', 'Mint a játékban (−16)'], ['-14', 'Mint YouTube-on (−14)'], ['0', 'Ahogy most szól']], '-16')}</div></div>${M.hurok ? `<div class="valaszto"><h3>Melyik része</h3><div>${g('r', [['egesz', 'Az egész zene'], ['resz', `Csak ${perc(M.hurok[0])}–${perc(M.hurok[1])}`]], 'egesz')}</div></div>` : ''}<div id="keszul"><button class="szoveges fo szeles" data-m="keszit">Elkészítem</button></div>`);
};
const keszit = async () => {
  const v = k => $(`#ablak [data-${k}][aria-pressed=true]`)?.dataset[k], fajta = v('f'), cel = +v('l'), [a, b] = v('r') === 'resz' ? M.hurok : [0, A.hossz], K = $('#keszul');
  M.all(); playGomb(); K.innerHTML = '<p id="kszov" style="margin-bottom:8px">Kiszámolom a hangot…</p><progress max="1" value="0" style="width:100%"></progress>';
  const j = (f, t) => { const p = K.querySelector('progress'); if (p) { p.value = f; if (t) $('#kszov').textContent = t; } };
  try {
    const buf = await M.kesziti(a, b, f => j(f * .8)), l = buf.getChannelData(0), r = buf.getChannelData(1);
    j(.82, 'Beállítom a hangosságot…'); await new Promise(e => setTimeout(e, 30));
    const volt = KH.lufs(l, r); KH.hangosit(l, r, cel ? dB(cel - volt) : .9); let lett = KH.lufs(l, r);
    if (cel && cel - lett > .3) { KH.hangosit(l, r, dB(cel - lett)); lett = KH.lufs(l, r); }
    const blob = fajta === 'wav' ? KH.wav(l, r) : await KH.tomorit(l, r, fajta, f => j(.85 + f * .15, 'Fájlba írom…'));
    kesz = { blob, nev: `korhang_${(A.dal.id || 'zene')}.${fajta}`, lufs: lett };
    if (!K.isConnected) return;
    K.innerHTML = `<audio controls></audio><p class="magy">${perc(b - a)} hosszú, ${szam(blob.size / 1048576)} MB, ${szam(lett).replace('-', '−')} LUFS.</p><button class="szoveges fo szeles" data-m="letolt">${ikon('ment')}Mentés a gépemre</button>`; K.querySelector('audio').src = URL.createObjectURL(blob);
  } catch (h) { console.error(h); if (K.isConnected) K.innerHTML = `<p class="magy">Nem sikerült elkészíteni: ${esc(h.message || h)}</p>`; }
};
// Mentés: Androidon a program saját mentője, máshol letöltés.
const menteni = async (blob, nev) => {
  if (window.KorhangAndroid) {
    try { KorhangAndroid.kezd(nev, blob.type || 'application/octet-stream'); const l = 393216; for (let i = 0; i < blob.size; i += l) { const u = new Uint8Array(await blob.slice(i, i + l).arrayBuffer()); let s = ''; for (let k = 0; k < u.length; k += 8192) s += String.fromCharCode(...u.subarray(k, k + 8192)); KorhangAndroid.darab(btoa(s)); } KorhangAndroid.vege(); } catch (h) { uzen('Nem sikerült menteni: ' + h.message); }
    return;
  }
  const le = await claudeTol('downloads'); if (le) { try { await le.save({ filename: nev, data: blob }); } catch { uzen('Nem mentettem el.'); } return; }
  const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = nev; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 60000); uzen('A Letöltések mappába kerül.');
};

// ---- Saját zene
const betolt = async fajlok => {
  const l = [...fajlok].filter(f => /^audio\//.test(f.type) || /\.(mp3|wav|ogg|flac|m4a|opus|aac)$/i.test(f.name)); if (!l.length) return uzen('Hangfájlt válassz: MP3, WAV, OGG, FLAC vagy M4A.');
  T.elo.push(pillanatkep()); kiv.clear();
  for (const f of l) {
    uzen(`Betöltöm: ${f.name}`);
    try {
      const id = 'sajat-' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6); await M.old(id, await f.arrayBuffer());
      const s = { ...ujSav(id, f.name.replace(/\.[^.]+$/, '').slice(0, 40), SAJATSZIN[A.savok.filter(q => q.sajat).length % 6], 'sajat'), sajat: true }; helyez(s, 0, 1.4); if (M.hangok.get(id).cs > 1) s.szel = .45;
      A.savok.push(s); kiv.add(id); await tar('put', id, new Blob([f]));
    } catch { uzen(`Ezt nem tudom lejátszani: ${f.name}`); }
  }
  hosszat(); if (M.halad) M.jatszik(most()); frissit(); mentKesobb();
  const sajat = A.savok.filter(s => s.sajat), gyari = A.savok.filter(s => !s.sajat && !s.nema);
  if (sajat.length && gyari.length) ablak('Betöltöttem', `<p style="margin-bottom:14px">A boltzene ${gyari.length} hangszere is szól még. Elnémítsam őket, hogy csak a saját zenéd szóljon?</p><div class="sor"><button class="szoveges fo" data-n="igen">Igen, némítsd el</button><button class="szoveges" data-zar>Nem, szóljanak együtt</button></div>`), AB.querySelector('[data-n]').onclick = () => { valt('', () => gyari.forEach(s => s.nema = true), []); AB.close(); frissit(); };
};
$('#hozzaad').onclick = () => $('#fajl').click(); $('#fajl').onchange = e => { betolt(e.target.files); e.target.value = ''; };
addEventListener('dragover', e => e.preventDefault()); addEventListener('drop', e => { e.preventDefault(); if (e.dataTransfer.files.length) betolt(e.dataTransfer.files); });

// ---- Telefon: fülek
const fulek = () => { $('#fulek').innerHTML = [['savok', 'Sávok'], ['panel', 'Beállítás'], ['ido', 'Idővonal']].map(([k, n]) => `<button data-f="${k}" aria-pressed="${document.body.dataset.lap === k}">${n}</button>`).join(''); };
$('#fulek').onclick = e => { const k = e.target.dataset.f; if (k) { document.body.dataset.lap = k; fulek(); requestAnimationFrame(meret); } };

const frissit = () => { lista(); panel(); eszkozok(); idogombok(); gombok(); playGomb(); R.kell = true; };
let utolso = '';
const kocka = () => {
  requestAnimationFrame(kocka); if (!M.halad && !R.kell && !huz) return; R.kell = false; const t = most();
  if (M.halad && N.ig - N.tol < A.hossz - .1 && !vh && (t < N.tol || t > N.ig - (N.ig - N.tol) * .1)) { const sz = N.ig - N.tol; N.tol = KH.fog(t - sz * .1, 0, A.hossz - sz); N.ig = N.tol + sz; }
  rajzol(); idovonal();
  const u = A.dal.utemek.length > 2 ? Math.max(1, Math.floor(A.kor.utem(t)) + 1 - (A.dal.elso || 0)) : 0, o = perc(t) + '|' + u; if (o !== utolso) { utolso = o; $('#ora b').textContent = perc(t); $('#ora span').textContent = `${u ? u + '. ütem, ' : ''}összesen ${perc(A.hossz)}`; }
  const m = $$('#lista .mero i'); A.savok.forEach((s, i) => { if (m[i]) m[i].style.transform = `scaleX(${M.halad && M.hallik(s) && KH.szol(s, t) ? Math.sqrt(M.szint(s, t)) : 0})`; });
  // Másik mozgásszakaszba ért: a beállítások is arról szólnak.
  const s = elso(); if (s && !huz && s.reszek.length > 1 && $('#panel').dataset.resz !== s.id + KH.resz(s, t) && !document.activeElement?.matches('#panel input')) { panel(); sugo(); }
};

const alapra = () => {
  A.savok.splice(0, A.savok.length, ...A.dal.savok.map(d => ({ ...ujSav(d.id, d.nev, SZIN[d.id], d.id), terem: d.terem })), ...A.savok.filter(s => s.sajat)); A.savok.forEach(s => { if (!s.sajat) eredeti(s); s.nema = s.szolo = false; }); szethuz(A.savok.filter(s => !s.sajat));
  Object.assign(A.zona, { zold: null, piros: null }); Object.assign(A, { terem: 'terem', fej: true, terhat: true }); M.asztalValt(); M.valtozott(); mentKesobb();
};
const kezd = async () => {
  document.body.dataset.lap = 'panel'; fulek(); const P = $('#toltes');
  await KH.elokeszit(await (await fetch('korhang.wasm')).arrayBuffer());
  const d = await (await fetch('zene/bolt.json')).json(); A.dal = { id: d.id, nev: d.nev, utemek: d.utemek, elso: d.elso, reszek: d.reszek, savok: d.savok }; A.kor.utem = KH.utemes(d.utemek, d.hossz);
  let k = 0; const l = d.savok.slice(), egy = async () => { for (let s; s = l.shift();) { await M.old(s.id, await (await fetch(s.fajl)).arrayBuffer(), s.szorzo); P.value = ++k / d.savok.length; $('#toltszoveg').textContent = `Betöltöm a hangszereket… ${k}/${d.savok.length}`; } };
  await Promise.all([egy(), egy(), egy()]);
  alapra(); hosszat(); const m = LS.get('korhang'); if (m) try { await beolvas(m); } catch {} T.elo = [];
  if (!kiv.size) kiv.add(A.savok.find(s => s.id === 'szax')?.id || A.savok[0].id);
  meret(); frissit(); $('#tolt').hidden = true; requestAnimationFrame(kocka); document.fonts?.ready.then(() => R.kell = true);
};
new ResizeObserver(() => meret()).observe($('#szinpad')); new ResizeObserver(() => { vonalMeret(); R.kell = true; }).observe($('#ido')); addEventListener('resize', meret);
// A windowsos program ebből tudja, hogy az ablak még nyitva van.
if (location.port === '47815') setInterval(() => fetch('el').catch(() => {}), 5000);
document.addEventListener('visibilitychange', () => { if (M.halad) M.lep(); }); document.addEventListener('contextmenu', e => { if (!e.target.matches('input')) e.preventDefault(); });
SEGITO.indul();
kezd().catch(h => { console.error(h); $('#toltszoveg').textContent = 'Nem sikerült betölteni: ' + h.message; });
