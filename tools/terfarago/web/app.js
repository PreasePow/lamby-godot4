// Térfaragó: a felület. Az állapot az "A" objektumban van, a hangot a Motor szólaltatja meg.
const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)];
const esc = t => String(t).replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);
const perc = t => `${t / 60 | 0}:${String(Math.floor(t % 60)).padStart(2, '0')}`;
const szam = (v, j = 1) => v.toFixed(j).replace('.', ',').replace(/,0$/, '');
const SZIN = { szax: '#f0895f', trombita: '#f2c464', klarinet: '#e3a673', harsona: '#d9b24c', tuba: '#d2963f', kfag: '#c58a5c', bogo: '#ab86d6', zongora: '#86a3e6', marimba: '#6fb7d6', hegedu: '#d48bb8', sepru: '#8bc98a', utos: '#6fae8d', cint: '#c4d37a', enek: '#dfe0a8', ora: '#c3b6a2' };
const SAJATSZIN = ['#7fd0c4', '#f29fa9', '#b9a6f2', '#f2d06b', '#8fd18f', '#f0a56b'];

const A = { savok: [], zona: { zold: null, piros: null }, terem: 'terem', fej: true, terhat: true, hossz: 60, csapatok: {}, dal: { nev: '', utemek: [], reszek: [] } };
const M = new Motor(); M.allas = A;
A.kor = { zona: A.zona, utem: t => t / 2 };
const kiv = new Set();
const N = { eszkoz: 'kez', lap: 'mozgas', kinek: 'kiv', ecset: .16, lagy: .5, vonal: 'lep', minden: false, tol: 0, ig: 60 };
const kivalok = () => A.savok.filter(s => kiv.has(s.id));
const elso = () => kivalok()[0];
// Csapat: akik egy helyről szólnak. A mozgásuk közös, ezért ami az egyik helyét állítja, az mindegyikét.
const mozgok = () => { const k = kivalok(); return A.savok.filter(s => k.includes(s) || s.csapat && k.some(q => q.csapat === s.csapat)); };
const egysegek = l => { const m = new Map(); for (const s of l) { const k = s.csapat || s.id; m.has(k) ? m.get(k).push(s) : m.set(k, [s]); } return [...m.values()]; };
const nevuk = t => t[0].csapat ? A.csapatok[t[0].csapat] || 'Csapat' : t[0].nev;
const helyetMasol = (a, b) => { b.reszek = savMas(a).reszek; b.alap = a.alap; b.zold = a.zold; b.piros = a.piros; };
const osszehangol = () => egysegek(A.savok).forEach(([a, ...t]) => t.forEach(b => helyetMasol(a, b)));
// Akinek már nincs társa, az nem csapat.
const csapatRend = () => { for (const t of egysegek(A.savok)) if (t[0].csapat && t.length < 2) kilep(t[0]); for (const id in A.csapatok) if (!A.savok.some(s => s.csapat === id)) delete A.csapatok[id]; };
const kilep = s => { s.csapat = null; s.alap = s.alap0 ?? s.alap; delete s.alap0; };
const csapatNev = () => { for (let i = 1; ; i++) if (!Object.values(A.csapatok).includes(`${i}. csapat`)) return `${i}. csapat`; };
const belep = (s, id, vezer) => { if (s.csapat !== id) { s.alap0 ??= s.alap; s.csapat = id; } if (s !== vezer) helyetMasol(vezer, s); };
const csapatba = () => {
  valt('', () => { const l = mozgok(), v = l.find(s => s.csapat) || l[0], id = v.csapat || 'cs' + Date.now().toString(36); A.csapatok[id] ??= csapatNev(); l.forEach(s => belep(s, id, v)); csapatRend(); });
  frissit(); uzen('Mostantól egy helyről szólnak, és együtt mozognak.');
};
// Szétszedéskor kicsit széthúzza őket, hogy külön-külön is meg lehessen fogni mindegyiket.
const szetszed = l => {
  valt('', () => { l.forEach((s, i) => { kilep(s); for (const { m } of s.reszek) { const [a, b] = KH.pol(360 * i / l.length + 60, .1 + .012 * l.length); if (m.mod === 'all') [m.x, m.y] = benn(m.x + a, m.y + b); else m.faz += .05 * (i + 1); } }); csapatRend(); });
  frissit();
};
const most = () => M.ido;
const resze = s => s.reszek[KH.resz(s, most())];

// ---- Állapot, visszavonás, mentés
const mozgMas = m => JSON.parse(JSON.stringify(m));
const savMas = s => ({ ...s, ki: s.ki.map(k => [...k]), reszek: s.reszek.map(r => ({ t: r.t, m: mozgMas(r.m) })) });
const pillanatkep = () => ({ savok: A.savok.map(savMas), zona: { ...A.zona }, csapatok: { ...A.csapatok }, terem: A.terem, fej: A.fej, terhat: A.terhat });
const visszaallit = p => {
  const uj = p.savok.map(savMas);
  for (const s of A.savok) if (!uj.some(e => e.id === s.id)) M.elt(s.id);
  A.savok.splice(0, A.savok.length, ...uj); Object.assign(A.zona, p.zona); Object.assign(A, { terem: p.terem, fej: p.fej, terhat: p.terhat, csapatok: { ...p.csapatok } });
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
// Hely és mozgás: a kijelölteké és a csapattársaiké. A sorszám csapatonként számol, hogy a tagok együtt maradjanak.
const alk = (kulcs, fn) => valt(kulcs + [...kiv], () => egysegek(mozgok()).forEach((t, i, l) => t.forEach(s => fn(resze(s).m, s, i, l.length))));
// Hangzás: csak a kijelölteké, a csapaton belül is lehet mindenki más.
const alkHang = (kulcs, fn) => valt(kulcs + [...kiv], () => kivalok().forEach(fn));

const csomagol = z => { if (!KH.festett(z)) return null; const o = []; for (let i = 0; i < z.length;) { let j = i; while (j < z.length && z[j] === z[i] && j - i < 255) j++; o.push(j - i, z[i]); i = j; } let s = ''; for (const b of o) s += String.fromCharCode(b); return btoa(s); };
const kibont = t => { if (!t) return null; const s = atob(t), z = KH.ures(); let k = 0; for (let i = 0; i < s.length; i += 2) { z.fill(s.charCodeAt(i + 1), k, k += s.charCodeAt(i)); } return z; };
const irat = () => ({ korhang: 1, dal: A.dal.id, terem: A.terem, fej: A.fej, terhat: A.terhat, csapatok: A.csapatok, zona: { zold: csomagol(A.zona.zold), piros: csomagol(A.zona.piros) }, savok: A.savok.map(s => ({ ...savMas(s), zold: csomagol(s.zold), piros: csomagol(s.piros) })).concat(A.hianyzo || []) });
const beolvas = async d => {
  if (!d || !d.korhang) throw Error('Ez nem Térfaragó-projekt.');
  const savok = []; A.hianyzo = [];
  for (const s of d.savok) {
    if (!M.hangok.has(s.id)) { const f = s.sajat && await tar('get', s.id); if (!f) { A.hianyzo.push(s); continue; } await M.old(s.id, await f.arrayBuffer()); }
    savok.push({ ...ujSav(s.id, s.nev, s.szin, s.ikon), ...s, reszek: s.reszek.map(q => ({ t: q.t, m: { ...KH.ujMozgas(), ...q.m } })), ikon: IKON[s.ikon] ? s.ikon : 'ismeretlen', szin: /^#[0-9a-f]{6}$/i.test(s.szin) ? s.szin : SAJATSZIN[0], kep: KEP.test(s.kep || '') ? s.kep : undefined, zold: kibont(s.zold), piros: kibont(s.piros) });
  }
  visszaallit({ savok, zona: { zold: kibont(d.zona.zold), piros: kibont(d.zona.piros) }, csapatok: d.csapatok || {}, terem: d.terem, fej: d.fej, terhat: d.terhat });
  hosszat();
  if (savok.length < d.savok.length) uzen(`${A.hianyzo.length} saját hang nincs meg ezen a gépen. A helyük megmarad, ha onnan importálod a projektet, ahol megvannak.`);
};
const LS = { get: k => { try { return JSON.parse(localStorage.getItem(k)); } catch { return null; } }, set: (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); return true; } catch { return false; } } };
const mentKesobb = () => PROJ.kesobb();
// A betöltött saját zenék a gépen maradnak.
let bazis; const nyitBazis = () => bazis ||= new Promise(ok => { try { const r = indexedDB.open('korhang', 2); r.onupgradeneeded = () => { for (const n of ['hang', 'projekt']) if (!r.result.objectStoreNames.contains(n)) r.result.createObjectStore(n); }; r.onsuccess = () => { r.result.onversionchange = () => r.result.close(); ok(r.result); }; r.onerror = r.onblocked = () => ok(null); } catch { ok(null); } });
const tar = async (mit, k, v, bolt = 'hang') => { const b = await nyitBazis(); if (!b) return null; return new Promise(ok => { try { const o = b.transaction(bolt, 'readwrite').objectStore(bolt), q = mit === 'get' ? o.get(k) : mit === 'getAll' ? o.getAll() : mit === 'put' ? o.put(v, k) : o.delete(k); q.onsuccess = () => ok(q.result); q.onerror = () => ok(null); } catch { ok(null); } }); };

const ujSav = (id, nev, szin, ik) => ({ id, nev, szin, ikon: ik, csapat: null, ero: 0, nema: false, szolo: false, vissz: .28, vekony: 0, tompa: 0, mely: 0, magas: 0, szel: 0, alap: 1, ki: [], reszek: [{ t: 0, m: KH.ujMozgas() }], zold: null, piros: null });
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
let uzenOra; const uzen = t => { const u = $('#uzenet'), h = KEPERNYO.doboz($('#szinpad')); u.textContent = t; u.style.setProperty('--alul', (KEPERNYO.mod === 'kicsi' ? 14 : KEPERNYO.h - h.bottom + (GOMB.be() ? 84 : 44)) + 'px'); try { u.hidePopover(); u.showPopover(); } catch {} u.classList.add('be'); clearTimeout(uzenOra); uzenOra = setTimeout(() => u.classList.remove('be'), 3200); };
const teli = i => i.style.setProperty('--t', (i.value - i.min) / (i.max - i.min) * 100 + '%');
const vez = {}; // csúszkák: azonosító → { ki(érték) szöveg, be(érték) }
const csuszka = (id, cimke, min, max, step, v, ki, be) => { vez[id] = { ki, be }; return `<label class="csuszka"><span>${cimke}</span><output for="${id}">${ki(v)}</output><input type="range" id="${id}" min="${min}" max="${max}" step="${step}" value="${v}" style="--t:${(v - min) / (max - min) * 100}%"></label>`; };
const valaszto = (id, cim, l, v) => `<div class="valaszto"><h3>${cim}</h3><div role="group" aria-label="${cim}">${l.map(([k, n]) => `<button data-v="${id}" data-k="${k}" aria-pressed="${String(k) === String(v)}">${n}</button>`).join('')}</div></div>`;
const kapcsolo = (id, n, v) => `<button class="kapcsolo" role="switch" data-kapcs="${id}" aria-checked="${v}"><span>${n}</span><i></i></button>`;

// Egy sáv képe: a választott ikon, vagy a saját fotója.
const KEP = /^data:image\/(webp|png|jpeg);base64,[A-Za-z0-9+\/=]+$/;
const kepe = (s, m = 22) => s.kep ? `<img src="${s.kep}" width="${m + 4}" height="${m + 4}" alt="">` : ikon(s.ikon, m);
const fotok = new Map();
const foto = u => { let k = fotok.get(u); if (!k) { fotok.set(u, k = new Image()); k.onload = () => R.kell = true; k.src = u; } return k.complete && k.naturalWidth ? k : null; };

// ---- Sávok
const PIPA = '<i><svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l5 5 9-10"/></svg></i>';
const savsor = (s, tag) => `<li class="sav${kiv.has(s.id) ? ' kiv' : ''}${tag ? ' tag' : ''}${M.hallik(s) ? '' : ' nema'}" data-id="${esc(s.id)}" style="--sz:${s.szin}"><button class="jelol" data-t="jelol" aria-label="${esc(s.nev)} hozzávétele" aria-pressed="${kiv.has(s.id)}">${PIPA}</button><button class="nev" data-t="nev">${kepe(s)}<span>${esc(s.nev)}</span></button><button class="gomb" data-t="nema" aria-pressed="${s.nema}" aria-label="Némítás">${ikon(s.nema ? 'nema' : 'hang', 19)}</button><button class="gomb szolo" data-t="szolo" aria-pressed="${s.szolo}" aria-label="Csak ez szóljon">${ikon('szolo', 19)}</button><span class="mero"><i></i></span></li>`;
const lista = () => {
  $('#lista').innerHTML = egysegek(A.savok).map(t => {
    if (!t[0].csapat) return savsor(t[0]);
    const mind = t.every(s => kiv.has(s.id)), n = t.every(s => s.nema), z = t.every(s => s.szolo);
    return `<li class="sav cs${mind ? ' kiv' : ''}${t.some(s => M.hallik(s)) ? '' : ' nema'}" data-cs="${esc(t[0].csapat)}" style="--sz:${t[0].szin}"><button class="jelol" data-t="jelol" aria-label="${esc(nevuk(t))} hozzávétele" aria-pressed="${mind}">${PIPA}</button><button class="nev" data-t="nev">${ikon('csapat')}<span>${esc(nevuk(t))}</span></button><button class="gomb" data-t="nema" aria-pressed="${n}" aria-label="A csapat némítása">${ikon(n ? 'nema' : 'hang', 19)}</button><button class="gomb szolo" data-t="szolo" aria-pressed="${z}" aria-label="Csak a csapat szóljon">${ikon('szolo', 19)}</button></li>` + t.map(s => savsor(s, true)).join('');
  }).join('') || '<li class="magy" style="padding:6px 4px">Még üres. Tölts be hangokat, vagy húzd ide a fájlokat.</li>';
  R.merok = new Map($$('#lista [data-id]').map(l => [l.dataset.id, l.querySelector('.mero i')]));
};
$('#lista').onclick = e => {
  const b = e.target.closest('button'), l = e.target.closest('li'); if (!b) return;
  const t = b.dataset.t, sor = l.dataset.cs ? A.savok.filter(q => q.csapat === l.dataset.cs) : A.savok.filter(q => q.id === l.dataset.id);
  if (t === 'nema' || t === 'szolo') { const v = !sor.every(s => s[t]); return valt('', () => sor.forEach(s => s[t] = v)), lista(); }
  const mind = sor.every(s => kiv.has(s.id));
  if (t === 'jelol') sor.forEach(s => mind ? kiv.delete(s.id) : kiv.add(s.id)); else { kiv.clear(); sor.forEach(s => kiv.add(s.id)); }
  frissit();
};
$('#mind').onclick = () => { A.savok.forEach(s => kiv.add(s.id)); frissit(); };
$('#egysem').onclick = () => { kiv.clear(); frissit(); };

// ---- Beállítások
const FAJTA = [['all', 'Egy helyen'], ['tobb', 'Több helyen'], ['kor', 'Körbejár'], ['leng', 'Ide-oda'], ['pont', 'Pontról pontra'], ['rajz', 'Rajzolt út'], ['kob', 'Kóborol']];
// A két lerakható pontos fajta: az egyik végigjárja a pontokat, a másik mindből egyszerre szól.
const pontos = m => m.mod === 'tobb' ? m.tobb : m.mod === 'pont' ? m.pont : null, HELYEK = 8;
const GYORS = { ket: [90, 270], harom: [0, 120, 240], negy: [45, 135, 225, 315], kor: [0, 45, 90, 135, 180, 225, 270, 315] };
const SUGO = {
  all: 'Húzd a hangszert oda, ahonnan szóljon, vagy koppints a helyére.', kor: 'A kör szélét húzva változik a távolság. A fehér jelölőnél indul.', leng: 'A két végét húzva állítod, meddig menjen.',
  tobb: 'Koppints mindenhová, ahonnan szóljon: egyszerre szól mindből. Egy pontra koppintva törlöd.', pont: 'Koppints sorban, merre menjen. Egy pontra koppintva törlöd.', rajz: 'Rajzolj egy utat a figura köré, azon fog menni.', kob: 'Magától jár. A zöld kijelölővel megadhatod, merre kóboroljon.',
  zold: 'Fesd be, hol szóljon. Ahol nincs zöld, ott elhallgat.', piros: 'Fesd be, hol tűnjön el a hang.', radir: 'Töröld le a zöldet vagy a pirosat.'
};
const BSUGO = {
  all: 'Húzd a hangszert a buborék falán. Az üres részt húzva a buborék forog.', kor: 'A hangszert húzva a kör is följebb vagy lejjebb csúszik.', leng: 'A hangszert húzva a lengés helye változik.', tobb: 'Koppints a buborékra mindenhol, ahonnan szóljon. Egy helyre koppintva törlöd.',
  pont: 'Koppints a buborékra sorban, merre menjen. Egy pontra koppintva törlöd.', rajz: 'Rajzolj utat a buborék falára.', kob: 'Magától jár. A beállításoknál megadod, hogy fölötted és alattad is járjon-e.'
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
  let h = `<div class="fajtak" role="group" aria-label="Hogyan mozogjon">${FAJTA.map(([k, n]) => `<button data-v="mod" data-k="${k}" aria-pressed="${m.mod === k}">${ikon(k, 24)}${n}</button>`).join('')}</div>`;
  const tav = (k, r) => csuszka('tav', 'Távolság a fejedtől', 0, 100, .5, 100 * (r - .2) / .8, v => tavSzoveg(KH.meter(.2 + .008 * v)), v => alk('tav', q => { const u = .2 + .008 * v; if (k === 'all') { const f = KH.szog(q.x, q.y); [q.x, q.y] = KH.pol(f, u); } else q[k].r = u; }));
  const dont = b => csuszka('dol', 'Dőljön meg', 0, 90, 5, b.dol || 0, v => +v ? (+v === 90 ? 'átmegy fölötted' : `${v}°`) : 'nem', v => alk('dol', q => q[m.mod].dol = +v)) + (b.dol ? valaszto('oldal', 'Merre dőljön', [[false, 'Előre, hátra'], [true, 'Oldalra']], !!b.oldal) : ''), falon = n => kapcsolo('gomb', n, !!m.gomb);
  // A buborékban irány, föl-le szög és valódi távolság van, így a hang mindig a falon marad.
  if (m.mod === 'all' && GOMB.be()) {
    const gomb = q => { const p = KH.terben(q.x, q.y, q.mag), D = Math.max(.3, Math.hypot(...p)); return [Math.hypot(p[0], p[1]) < .01 ? 0 : KH.szog(p[0], p[1]), Math.atan2(p[2], Math.hypot(p[0], p[1])) / FOK, D]; }, tesz = (q, a, e, D) => { [q.x, q.y, q.mag] = KH.terkepre([D * Math.cos(e * FOK) * Math.sin(a * FOK), D * Math.cos(e * FOK) * Math.cos(a * FOK), D * Math.sin(e * FOK)]); }, [a, e, D] = gomb(m);
    let az = a; return h + csuszka('girany', 'Irány', -180, 180, 1, Math.round((a + 540) % 360 - 180), v => iranyban(+v), v => { az = +v; alk('irany', q => { const [, e, D] = gomb(q); tesz(q, az, KH.fog(e, -89.5, 89.5), D); }); }) + csuszka('gfel', 'Föl vagy le', -90, 90, 1, Math.round(e), v => +v === 0 ? 'fülmagasságban' : Math.abs(v) >= 88 ? (v > 0 ? 'fölötted' : 'alattad') : `${Math.abs(v)}° ${v > 0 ? 'fent' : 'lent'}`, v => alk('gfel', q => { const [a, , D] = gomb(q); tesz(q, a, KH.fog(+v, -89.5, 89.5), D); })) + csuszka('gtav', 'Távolság a fejedtől', 30, 460, 5, Math.round(D * 100), v => v < 100 ? `${v} cm` : `${szam(v / 100)} m`, v => alk('gtav', q => { const [a, e] = gomb(q); tesz(q, a, e, v / 100); }));
  }
  if (m.mod === 'all') h += csuszka('irany', 'Irány', -180, 180, 1, Math.round((KH.szog(m.x, m.y) + 540) % 360 - 180), v => iranyban(+v), v => alk('irany', q => { [q.x, q.y] = KH.pol(+v, Math.hypot(q.x, q.y)); })) + tav('all', Math.hypot(m.x, m.y));
  if (m.mod === 'kor') h += sebesseg('kor', 'Gyorsaság, egy kör', m.kor, .7, 60) + valaszto('ir', 'Merre menjen', [[1, ikon('kor', 20) + ' Jobbra'], [-1, `<span style="transform:scaleX(-1);display:flex">${ikon('kor', 20)}</span> Balra`]], m.kor.ir) + valaszto('kezd', 'Honnan induljon', [[0, 'Elölről'], [90, 'Jobbról'], [180, 'Hátulról'], [270, 'Balról']], ((Math.round(m.kor.kezd) % 360) + 360) % 360) + tav('kor', m.kor.r)
    + csuszka('hull', 'Közben föl-le hullámzik', 0, 1.2, .05, m.kor.hull, v => +v ? `±${Math.round(v * 100)} cm` : 'nem', v => alk('hull', q => q.kor.hull = +v)) + csuszka('lapit', 'Kör vagy lapos ellipszis', 0, .85, .05, m.kor.lapit, v => +v ? `${Math.round(v * 100)}% lapos` : 'kör', v => alk('lapit', q => q.kor.lapit = +v)) + dont(m.kor);
  if (m.mod === 'leng') h += sebesseg('leng', 'Gyorsaság, oda-vissza', m.leng, .5, 40) + csuszka('iv', 'Milyen messzire menjen', 20, 350, 5, m.leng.iv, v => `${v}°`, v => alk('iv', q => q.leng.iv = +v)) + tav('leng', m.leng.r) + dont(m.leng);
  if (m.mod === 'pont') h += sebesseg('pont', 'Egy ponttól a másikig', m.pont, .1, 20) + valaszto('ugrik', 'Hogyan váltson', [[false, 'Átsiklik'], [true, 'Átugrik']], m.pont.ugrik) + valaszto('pvissza', 'Az utolsó pont után', [[false, 'Elölről kezdi'], [true, 'Visszafordul']], m.pont.vissza) + (m.pont.ugrik ? '' : falon('A buborék falán menjen')) + `<p class="magy">${m.pont.p.length ? m.pont.p.length + ' pont van lerakva.' : 'Még nincs pont. Koppints a korongra.'}</p>` + (m.pont.p.length ? '<button class="szoveges szeles" data-t="ptorol">Pontok törlése</button>' : '');
  if (m.mod === 'rajz') h += sebesseg('rajz', 'Végigér rajta', m.rajz, .7, 60) + valaszto('rir', 'Merre menjen', [[1, 'Előre'], [-1, 'Visszafelé']], m.rajz.ir) + valaszto('rvissza', 'Az út végén', [[false, 'Körbeér'], [true, 'Visszafordul']], m.rajz.vissza) + (m.rajz.p.length ? '' : '<p class="magy">Még nincs út. Rajzolj egyet a korongra.</p>');
  if (m.mod === 'tobb') h += `<p class="magy">Egyszerre ${m.tobb.p.length || 1} helyről szól. Legfeljebb ${HELYEK} lehet.</p>` + valaszto('gyors', 'Gyors elrendezés', [['ket', 'Két oldalt'], ['harom', 'Három'], ['negy', 'Négy sarok'], ['kor', 'Nyolc, körben']], '') + (m.tobb.p.length > 1 ? '<button class="szoveges szeles" data-t="ptorol" style="margin-bottom:14px">Csak az első maradjon</button>' : '');
  if (m.mod === 'kob') h += sebesseg('kob', 'Egy helyről a másikra', m.kob, .4, 20) + falon('Fölöttem és alattam is járjon');
  const db = egysegek(mozgok()).length;
  if (db > 1 && !['all', 'tobb'].includes(m.mod)) h += valaszto('faz', `Egymáshoz képest`, [['egyutt', 'Együtt megy'], ['oszt', 'Egymást követi']], kivalok().every(q => resze(q).m.faz === 0) ? 'egyutt' : 'oszt');
  h += `<div class="magas"><svg id="magas" viewBox="0 0 84 150" width="84" height="150" role="slider" tabindex="0" aria-label="Magasság" aria-valuemin="-1.5" aria-valuemax="1.2" aria-valuenow="${m.mag}">${ember()}<g id="magjel"></g></svg><div><h3>Magasság</h3><b id="magszov"></b><p id="maghol"></p></div></div>`;
  return h;
};
// Az emberi alak szemből: ezen látszik, milyen magasról szól a hang.
let emberkep = ''; const ember = () => { if (!emberkep) { const c = FIGURA.kep('szembol', 180, 0, 480, { lat: .62, tav: 30, kozep: -.31 }); emberkep = c ? `<image href="${c.toDataURL()}" x="-38" y="-9" width="160" height="160"/>` : '<circle cx="42" cy="30" r="12" fill="#93a4aa"/><path d="M27 58c2-9 8-12 15-12s13 3 15 12l-3 78H30z" fill="#5b6b73"/>'; } return emberkep; };
const magY = z => 31 - KH.fog(z, -1.5, 1.2) * (z > 0 ? 21 : 69), magZ = y => KH.fog((31 - y) / (y < 31 ? 21 : 69), -1.5, 1.2);
const magRajz = z => { const g = $('#magjel'); if (!g) return; const y = magY(z); g.innerHTML = `<path d="M0 ${y}H66" stroke="${elso()?.szin || '#ffcf33'}" stroke-width="1.5"/><circle cx="73" cy="${y}" r="7.500" fill="${elso()?.szin || '#ffcf33'}" stroke="#e6ebe9" stroke-width="2"/>`.replace('.500', '.5'); $('#magszov').textContent = `${z > 0 ? '+' : z < 0 ? '−' : ''}${Math.abs(Math.round(z * 100))} cm`; $('#maghol').textContent = z > .75 ? 'A fejed fölött' : z > .2 ? 'Kicsit fentről' : z > -.2 ? 'Fülmagasságban' : z > -.8 ? 'A mellkasodnál' : 'A lábadnál'; };
const HATAS = [['tiszta', 'Tiszta'], ['szomszed', 'Másik szobából'], ['telefon', 'Telefonból'], ['viz', 'Víz alól'], ['suttog', 'Közelről, halkan']];
const HATASOK = { tiszta: { vekony: 0, tompa: 0, mely: 0, magas: 0, vissz: .28 }, szomszed: { vekony: 0, tompa: .78, mely: 2, magas: 0, vissz: .55 }, telefon: { vekony: .82, tompa: .42, mely: 0, magas: 0, vissz: .05 }, viz: { vekony: 0, tompa: .92, mely: 5, magas: -4, vissz: .8 }, suttog: { vekony: .35, tompa: 0, mely: -3, magas: 5, vissz: .04 } };
const hangPanel = s => {
  const cs = (k, n, a, b, l, f) => csuszka(k, n, a, b, l, s[k], f, v => alkHang(k, q => q[k] = +v)), sz = v => `${Math.round(v * 100)}%`, d = v => `${v > 0 ? '+' : ''}${szam(+v)} dB`;
  return '<div style="height:12px"></div>' + cs('ero', 'Hangerő', -30, 12, .5, d) + cs('vissz', 'Visszhang', 0, 1, .01, sz) + valaszto('hatas', 'Milyen legyen', HATAS, Object.entries(HATASOK).find(([, e]) => Object.entries(e).every(([k, v]) => s[k] === v))?.[0]) + cs('mely', 'Mély hangok', -12, 12, .5, d) + cs('magas', 'Magas hangok', -12, 12, .5, d) + cs('tompa', 'Tompítás', 0, 1, .01, sz) + cs('vekony', 'Vékonyítás', 0, 1, .01, sz) + cs('szel', 'Milyen széles legyen', 0, 1, .01, v => +v < .03 ? 'egy pont' : sz(v)) + (s.sajat ? `<button class="szoveges szeles" data-t="szedd" style="margin-bottom:9px">${ikon('szed')}Szétszedem hangszerekre</button><button class="szoveges szeles" data-t="savtorol">Sáv törlése</button>` : '');
};
const panel = () => {
  const s = elso(), P = $('#panel');
  for (const k in vez) delete vez[k];
  if (!A.savok.length) { P.innerHTML = '<h2>Üres projekt</h2><p class="magy" style="margin-top:8px">Kezdd azzal, hogy betöltesz egy vagy több hangfájlt. Mindegyik külön sáv lesz, amit a figura köré tehetsz.</p><button class="szoveges fo szeles" data-t="betolt">Hang hozzáadása</button>'; return; }
  if (!s) { P.innerHTML = '<h2>Válassz sávot</h2><p class="magy" style="margin-top:8px">Koppints egy hangszerre a listában vagy a korongon. A négyzettel egyszerre többet is kijelölhetsz.</p>'; return; }
  const m = resze(s).m, i = KH.resz(s, most()), tobb = s.reszek.length > 1;
  const e = egysegek(kivalok()), tarsak = s.csapat ? A.savok.filter(q => q.csapat === s.csapat) : [], egesz = e.length === 1 && tarsak.length > 1 && tarsak.every(q => kiv.has(q.id));
  P.innerHTML = `<div class="kinek" style="--sz:${s.szin}">${egesz ? `<span class="pont">${ikon('csapat')}</span>` : kiv.size > 1 ? `<span class="pont">${kepe(s)}</span>` : `<button class="pont" data-t="kepnev" aria-label="Kép, név és szín">${kepe(s)}<i>${ikon('ceruza', 13)}</i></button>`}<div>${egesz ? `<input type="text" id="csnev" maxlength="24" value="${esc(nevuk(tarsak))}" aria-label="A csapat neve">` : `<h2>${kiv.size > 1 ? kiv.size + ' sáv egyszerre' : esc(s.nev)}</h2>`}${kiv.size > 1 ? `<p>${kivalok().slice(0, 3).map(q => esc(q.nev)).join(', ')}${kiv.size > 3 ? '…' : ''}</p>` : s.csapat ? `<p>A csapata: ${esc(nevuk(tarsak))}</p>` : ''}</div></div>`
    + (e.length > 1 ? `<button class="szoveges szeles cssor" data-t="csapatba">${ikon('csapat')}Csapatba rakom őket</button>` : egesz ? `<button class="szoveges szeles cssor" data-t="szetszed">${ikon('szet')}Szétszedem a csapatot</button>` : s.csapat ? `<button class="szoveges szeles cssor" data-t="kivesz">${ikon('szet')}Kiveszem a csapatból</button>` : '')
    + (tobb ? `<div class="szakasz"><span>Ez a mozgás: ${perc(s.reszek[i].t)} – ${perc(s.reszek[i + 1]?.t ?? A.hossz)}</span>${i ? '<button class="kis" data-t="szaktorol">Törlés</button>' : ''}</div>` : '')
    + `<div class="lapok"><button data-lap="mozgas" aria-pressed="${N.lap === 'mozgas'}">Honnan szóljon</button><button data-lap="hang" aria-pressed="${N.lap === 'hang'}">Hogyan szóljon</button></div>` + (N.lap === 'mozgas' && m.mod !== 'all' ? '<div class="ertekek"><div><span>Irány</span><b id="eirany"></b></div><div><span>Távolság</span><b id="etav"></b></div><div><span>Magasság</span><b id="emag"></b></div></div>' : '') + (N.lap === 'mozgas' ? (s.csapat && !egesz && e.length === 1 ? '<p class="magy" style="margin-top:10px">A helye és a mozgása közös a csapatával.</p>' : '') + mozgasPanel(s, m) : hangPanel(s));
  magRajz(m.mag); P.dataset.resz = s.id + i; ertekek();
};
$('#panel').addEventListener('input', e => { const v = vez[e.target.id]; if (!v || e.target.type !== 'range') return; teli(e.target); e.target.previousElementSibling.textContent = v.ki(e.target.value); v.be(e.target.value); });
// Hol van éppen a kiválasztott hang: fokban, méterben, centiben.
const iranyban = f => { const a = Math.round((f + 540) % 360 - 180); return a === 0 ? 'elöl' : Math.abs(a) === 180 ? 'hátul' : `${Math.abs(a)}° ${a < 0 ? 'balra' : 'jobbra'}`; };
const ertekek = () => {
  const s = elso(), I = $('#eirany'); if (!s || !I) return; const [x, y, z] = KH.hol(s, most(), A.kor), ir = (id, t) => { const e = $(id); if (e.textContent !== t) e.textContent = t; }, d = KH.meter(Math.hypot(x, y)), c = Math.round((z ?? resze(s).m.mag) * 100);
  ir('#eirany', Math.hypot(x, y) < .02 ? 'középen' : iranyban(KH.szog(x, y))); ir('#etav', d < 1 ? `${Math.round(d * 100)} cm` : `${szam(d)} m`); ir('#emag', `${c > 0 ? '+' : c < 0 ? '−' : ''}${Math.abs(c)} cm`);
};
const modra = k => alk('', (m, s) => {
  const [x, y, z] = KH.hol(s, most(), A.kor), r = KH.fog(Math.hypot(x, y), .24, 1), f = KH.szog(x, y);
  if (z !== undefined && Math.abs(z - m.mag) > .02 && (k === 'all' || k === 'tobb')) m.mag = z;
  m.mod = k; if (k === 'kob' && GOMB.be()) m.gomb = true;
  if (k === 'all') { m.x = x; m.y = y; } if (k === 'kor') { m.kor.r = r; m.kor.kezd = f; } if (k === 'leng') { m.leng.r = r; m.leng.kozep = f; } if (k === 'tobb' && !m.tobb.p.length) m.tobb.p = [GOMB.be() ? [x, y, m.mag] : [x, y]];
});
const VAL = {
  mod: modra, oldal: k => alk('', m => m[m.mod].oldal = k === 'true'), ir: k => alk('', m => m.kor.ir = +k), kezd: k => alk('', m => m.kor.kezd = +k), ugrik: k => alk('', m => m.pont.ugrik = k === 'true'), pvissza: k => alk('', m => m.pont.vissza = k === 'true'), rir: k => alk('', m => m.rajz.ir = +k), rvissza: k => alk('', m => m.rajz.vissza = k === 'true'),
  faz: k => alk('', (m, s, i, n) => m.faz = k === 'oszt' ? i / n : 0), hatas: k => alkHang('', s => Object.assign(s, HATASOK[k])), gyors: k => alk('', m => { const u = KH.fog(m.tobb.p.length ? Math.hypot(...m.tobb.p[0]) : .55, .35, .95); m.tobb.p = GYORS[k].map(f => KH.pol(f, u)); }),
  terem: k => { valt('', () => A.terem = k, []); M.asztalValt(); }
};
$('#panel').addEventListener('change', e => { if (e.target.id !== 'csnev') return; const id = elso()?.csapat, n = e.target.value.trim(); if (id && n) valt('', () => A.csapatok[id] = n); lista(); R.kell = true; });
$('#panel').addEventListener('keydown', e => { if (e.target.id === 'csnev' && e.key === 'Enter') e.target.blur(); });
$('#panel').onclick = e => {
  const b = e.target.closest('button'); if (!b) return; const d = b.dataset;
  if (d.v) { VAL[d.v](d.k); panel(); sugo(); }
  else if (d.lap) { N.lap = d.lap; panel(); }
  else if (d.kapcs?.startsWith('utem:')) { const k = d.kapcs.slice(5); alk('', m => { const q = m[k]; if (q.utem) { q.per = q.utem * 1.935; q.utem = 0; } else q.utem = UTEM.reduce((a, c) => Math.abs(c - q.per / 1.935) < Math.abs(a - q.per / 1.935) ? c : a); }); panel(); }
  else if (d.kapcs === 'gomb') { const v = b.getAttribute('aria-checked') !== 'true'; alk('', m => m.gomb = v); panel(); }
  else if (d.t === 'ptorol') { alk('', m => { if (m.mod === 'tobb') m.tobb.p = m.tobb.p.slice(0, 1); else m.pont.p = []; }); panel(); }
  else if (d.t === 'betolt') $('#fajl').click();
  else if (d.t === 'kepnev') kepAblak();
  else if (d.t === 'csapatba') csapatba();
  else if (d.t === 'szetszed') szetszed(mozgok());
  else if (d.t === 'kivesz') szetszed(kivalok());
  else if (d.t === 'szaktorol') { alk('', (m, s) => { const i = KH.resz(s, most()); if (i) s.reszek.splice(i, 1); }); panel(); }
  else if (d.t === 'szedd') SZEDO.nyit(elso());
  else if (d.t === 'savtorol') { const l = kivalok().filter(s => s.sajat).map(s => s.id); valt('', () => { for (const id of l) { M.elt(id); A.savok.splice(A.savok.findIndex(s => s.id === id), 1); kiv.delete(id); } csapatRend(); }); hosszat(); frissit(); }
};
$('#panel').addEventListener('pointerdown', e => {
  const g = e.target.closest('#magas'); if (!g) return; e.preventDefault(); g.setPointerCapture(e.pointerId);
  const all = q => { const z = Math.round(magZ((KEPERNYO.ujjhegy(q)[1] - KEPERNYO.doboz(g).top) / g.clientHeight * 150) * 20) / 20; alk('mag', m => m.mag = z); magRajz(z); };
  all(e); g.onpointermove = all; g.onpointerup = g.onpointercancel = () => g.onpointermove = null;
});

// ---- Eszközök a korong fölött
const eszkozok = () => {
  $('#eszkozok').innerHTML = [['kez', 'Mozgat', 'kez', ''], ['zold', 'Itt szóljon', 'kijelol', 'z'], ['piros', 'Itt tűnjön el', 'kijelol', 'p'], ['radir', 'Radír', 'radir', '']].map(([k, n, i, o]) => `<button data-e="${k}" class="${o}" aria-pressed="${N.eszkoz === k}" aria-label="${n}">${ikon(i, 20)}<span>${n}</span></button>`).join('') + `<button data-e="bubor" class="b" aria-pressed="${GOMB.be()}" aria-label="Buborék, térben">${ikon('buborek', 20)}<span>Buborék</span></button>`;
  const f = N.eszkoz !== 'kez', E = $('#ecset'); E.classList.toggle('be', f);
  if (f) E.innerHTML = `<label>Vastag <input type="range" id="evast" min="0.05" max="0.4" step="0.01" value="${N.ecset}"></label><label>Lágy szél <input type="range" id="elagy" min="0.05" max="1" step="0.05" value="${N.lagy}"></label><button class="kis" data-k="kinek">${N.kinek === 'kiv' ? 'Csak a kijelölteké' : 'Mindenkié'}</button><button class="kis" data-k="torol">Mind törlése</button>`;
  $$('#ecset input').forEach(teli); sugo();
};
const sugo = () => { const s = elso(); $('#sugo').textContent = GOMB.be() && s ? BSUGO[resze(s).m.mod] : !A.savok.length ? 'Tölts be hangokat, és rakd őket a figura köré.' : N.eszkoz !== 'kez' ? (N.kinek === 'kiv' && !s ? 'Előbb válassz egy sávot, vagy fesd mindenkinek.' : SUGO[N.eszkoz]) : s ? SUGO[resze(s).m.mod] : 'Koppints egy hangszerre.'; };
$('#eszkozok').onclick = e => { const b = e.target.closest('button'); if (!b) return; if (b.dataset.e === 'bubor') return GOMB.valt(!GOMB.be()); N.eszkoz = b.dataset.e; if (N.eszkoz !== 'kez' && GOMB.be()) { GOMB.valt(false); uzen('Befesteni felülről lehet.'); } eszkozok(); R.kell = true; };
$('#ecset').addEventListener('input', e => { teli(e.target); e.target.id === 'evast' ? N.ecset = +e.target.value : N.lagy = +e.target.value; });
$('#ecset').onclick = e => { const k = e.target.dataset.k; if (k === 'kinek') { N.kinek = N.kinek === 'kiv' ? 'mind' : 'kiv'; eszkozok(); R.kell = true; } if (k === 'torol') { valt('', () => { for (const c of N.kinek === 'mind' ? [A.zona] : mozgok()) c.zold = c.piros = null; }); R.kell = true; } };
const festoCel = () => N.kinek === 'mind' ? [A.zona] : egysegek(mozgok()).map(t => t[0]);

// ---- A korong
const R = { kell: true }, V = $('#ter'), G = V.getContext('2d');
const utvonal = {}, jel = n => utvonal[n] ||= new Path2D(IKON[n] || IKON.ismeretlen);
const meret = () => { const r = KEPERNYO.doboz(V), d = Math.min(2, devicePixelRatio || 1); if (!r.width) return; V.width = r.width * d; V.height = r.height * d; R.d = d; R.w = r.width; R.h = r.height; const k = R.szabad = KEPERNYO.hely(R.w, R.h); R.s = Math.max(50, k.r / 1.12); R.x = k.x; R.y = k.y; R.kell = true; vonalMeret(); };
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
  const [x, y] = kepre(0, 0), m = .56 * R.s, c = FIGURA.kep('felulrol', 0, 90, m * R.d, { lat: .3, tav: 40 });
  const g = G.createRadialGradient(x, y + m * .06, m * .12, x, y + m * .06, m * .5); g.addColorStop(0, 'rgba(0,0,0,.6)'); g.addColorStop(1, 'rgba(0,0,0,0)'); G.fillStyle = g; kor(x, y + m * .06, m * .5); G.fill();
  if (c) return G.drawImage(c, x - m / 2, y - m / 2, m, m);
  G.fillStyle = '#74868e'; G.beginPath(); G.ellipse(x, y, m * .36, m * .19, 0, 0, 7); G.fill(); G.fillStyle = '#aebcbf'; kor(x, y, m * .18); G.fill();
};
const nyil = (x, y, a, m) => { G.save(); G.translate(x, y); G.rotate(a); G.beginPath(); G.moveTo(-m, -m); G.lineTo(m * .7, 0); G.lineTo(-m, m); G.stroke(); G.restore(); };
const fogantyu = (x, y, t) => { kor(x, y, 10); G.fillStyle = '#e6ebe9'; G.fill(); G.lineWidth = 2.5; G.strokeStyle = '#121516'; G.stroke(); if (t) { G.fillStyle = '#d3dad6'; G.font = '600 13px SofiaC'; G.textAlign = 'center'; G.fillText(t, x, y + 25); } };
const utat = (s, t) => {
  const m = resze(s).m; G.strokeStyle = s.szin; G.lineWidth = 2.5; G.lineCap = G.lineJoin = 'round'; G.setLineDash([]);
  const sotet = s.szin;
  if ((m.mod === 'kor' || m.mod === 'leng') && m[m.mod].dol) {
    G.setLineDash([7, 7]); G.beginPath(); for (let i = 0; i <= 96; i++) { const [x, y] = KH.mozog({ ...m, faz: 0, [m.mod]: { ...m[m.mod], per: 1, utem: 0 } }, i / 96, 0, q => q, 1, null); G[i ? 'lineTo' : 'moveTo'](...kepre(x, y)); } G.stroke(); G.setLineDash([]);
  } else if (m.mod === 'kor') {
    const [x, y] = kepre(0, 0), r = m.kor.r * R.s; G.setLineDash([7, 7]); G.beginPath(); G.ellipse(x, y, r, r * (1 - m.kor.lapit), 0, 0, 7); G.strokeStyle = sotet; G.stroke(); G.setLineDash([]);
    for (const f of [30, 150, 270]) { const [a, b] = KH.pol(f + m.kor.kezd, m.kor.r), [p, q] = kepre(a, b * (1 - m.kor.lapit)), [c, d] = KH.pol(f + m.kor.kezd + m.kor.ir, m.kor.r), [u, v] = kepre(c, d * (1 - m.kor.lapit)); G.lineWidth = 2.5; nyil(p, q, Math.atan2(v - q, u - p), 6); }
    const [a, b] = KH.pol(m.kor.kezd, m.kor.r); fogantyu(...kepre(a, b * (1 - m.kor.lapit)), 'innen indul');
  } else if (m.mod === 'leng') {
    const [x, y] = kepre(0, 0), a = (m.leng.kozep - m.leng.iv / 2 - 90) * FOK, b = (m.leng.kozep + m.leng.iv / 2 - 90) * FOK; G.strokeStyle = sotet; G.setLineDash([7, 7]); G.beginPath(); G.arc(x, y, m.leng.r * R.s, a, b); G.stroke(); G.setLineDash([]);
    for (const e of [-.5, .5]) fogantyu(...kepre(...KH.pol(m.leng.kozep + e * m.leng.iv, m.leng.r)));
  } else if ((m.mod === 'pont' && m.pont.p.length) || (m.mod === 'rajz' && (R.rajz || m.rajz.p).length > 1)) {
    const p = m.mod === 'pont' ? m.pont.p : R.rajz || m.rajz.p, zart = m.mod === 'pont' ? !m.pont.vissza : !m.rajz.vissza && !R.rajz;
    G.strokeStyle = sotet; G.setLineDash([7, 7]); if (m.mod === 'rajz') { G.setLineDash([]); G.lineWidth = 3; G.globalAlpha = .75; }
    if (!(m.mod === 'pont' && m.pont.ugrik)) {
      G.beginPath();
      if (m.mod === 'rajz') p.forEach((q, i) => G[i ? 'lineTo' : 'moveTo'](...kepre(...q)));
      else { const n = p.length, l = zart ? n : n - 1, k = { ...m, faz: 0, pont: { ...m.pont, per: 1, utem: 0 } }; for (let i = 0; i <= l * 16; i++) { const [x, y] = KH.mozog(k, i / 16, 0, q => q, 1, null); G[i ? 'lineTo' : 'moveTo'](...kepre(x, y)); } }
      if (zart && m.mod === 'rajz') G.closePath(); G.stroke();
    }
    G.setLineDash([]); G.globalAlpha = 1;
    if (m.mod === 'pont') p.forEach((q, i) => { const [x, y] = kepre(...q); kor(x, y, 13); G.fillStyle = '#121516'; G.fill(); G.lineWidth = 2; G.strokeStyle = sotet; G.stroke(); G.fillStyle = '#e6ebe9'; G.font = '650 14px SofiaC'; G.textAlign = 'center'; G.textBaseline = 'middle'; G.fillText(i + 1, x, y + 1); G.textBaseline = 'alphabetic'; });
  }
};
// Egy hangszer kör alakú, egy csapat hosszúkás jelvény: minden tagnak jut benne egy színes szelet.
const jelveny = (p, q, r, fel, l, tobbi, k) => {
  const alak = (x, y, b = 0) => { G.beginPath(); G.roundRect(x - fel - b, y - r - b, 2 * (fel + b), 2 * (r + b), r + b); }, n = l.length + (tobbi ? 1 : 0), w = 2 * fel / n;
  G.fillStyle = 'rgba(0,0,0,.38)'; alak(p, q + 3, 1); G.fill();
  G.fillStyle = '#121516'; alak(p, q, 2); G.fill();
  G.save(); alak(p, q); G.clip(); l.forEach((s, i) => { G.fillStyle = s.szin; G.fillRect(p - fel + i * w - .5, q - r, w + 1, 2 * r); }); if (tobbi) { G.fillStyle = '#d5dcda'; G.fillRect(p + fel - w, q - r, w, 2 * r); }
  G.restore();
  if (k) { alak(p, q, 4); G.lineWidth = 2; G.strokeStyle = '#e6ebe9'; G.stroke(); }
  // A szélső szeletek kerekek, ezért az ikonjuk kicsit beljebb kerül.
  l.forEach((s, i) => { const x = p - fel + (i + .5) * w + (n > 1 ? r * (i === 0 ? .1 : i === n - 1 ? -.1 : 0) : 0), m = r / (n > 1 ? 21 : 18); G.save(); G.translate(x, q); G.scale(m, m); G.translate(-12, -12); G.strokeStyle = '#12181b'; G.lineWidth = 1.9; G.lineCap = G.lineJoin = 'round'; if (s.kep && foto(s.kep)) { const h = n > 1 ? 11 : 16.5; G.beginPath(); G.arc(12, 12, h, 0, 7); G.clip(); G.drawImage(foto(s.kep), 12 - h, 12 - h, 2 * h, 2 * h); } else G.stroke(jel(s.ikon)); G.restore(); });
  if (tobbi) { G.fillStyle = '#12181b'; G.font = `700 ${Math.round(r * .8)}px SofiaC`; G.textAlign = 'center'; G.fillText('+' + tobbi, p + fel - w / 2 - r * .08, q + r * .28); }
};
// A korong két rétege előre megrajzolva: alul a lap, fölötte a belevésett körök, fokok és feliratok. A zónák a kettő közé kerülnek.
let RETEG = null;
const retegek = () => {
  const kulcs = [R.s, R.d, document.fonts?.check('600 13px SofiaC')].join(); if (RETEG?.kulcs === kulcs) return RETEG;
  const s = R.s, f = Math.ceil(s * 1.13) + 2, uj = () => { const c = document.createElement('canvas'); c.width = c.height = 2 * f * R.d; const g = c.getContext('2d'); g.scale(R.d, R.d); g.translate(f, f); return [c, g]; }, k = (g, r) => { g.beginPath(); g.arc(0, 0, r, 0, 7); };
  const [lap, a] = uj(); let t = a.createLinearGradient(0, -s, 0, s); t.addColorStop(0, '#3d4446'); t.addColorStop(1, '#262b2d'); a.fillStyle = 'rgba(0,0,0,.3)'; a.beginPath(); a.arc(0, 5, s * 1.105, 0, 7); a.fill(); a.fillStyle = t; k(a, s * 1.105); a.fill();
  t = a.createRadialGradient(0, -s * .25, s * .05, 0, 0, s * 1.02); t.addColorStop(0, '#353c3e'); t.addColorStop(.7, '#292f31'); t.addColorStop(1, '#202527'); a.fillStyle = '#12181b'; k(a, s * 1.03); a.fill(); a.fillStyle = t; k(a, s * 1.015); a.fill();
  const [ves, g] = uj(), veset = (r, v) => { g.lineWidth = v; g.strokeStyle = 'rgba(255,255,255,.07)'; g.beginPath(); g.arc(0, 1.3, r, 0, 7); g.stroke(); g.strokeStyle = 'rgba(10,14,16,.72)'; k(g, r); g.stroke(); };
  for (const m of [.5, 1, 2, 4]) veset(KH.egyseg(m) * s, 1.5);
  g.lineWidth = 1; g.strokeStyle = 'rgba(10,14,16,.4)'; for (let i = 0; i < 180; i += 30) { const x = Math.sin(i * FOK), y = -Math.cos(i * FOK); for (const e of [-1, 1]) { g.beginPath(); g.moveTo(e * x * s * .24, e * y * s * .24); g.lineTo(e * x * s, e * y * s); g.stroke(); } }
  for (let i = 0; i < 360; i += 5) { const h = i % 30 ? i % 10 ? .018 : .028 : .042, x = Math.sin(i * FOK), y = -Math.cos(i * FOK); g.strokeStyle = i % 30 ? 'rgba(230,235,233,.3)' : 'rgba(230,235,233,.7)'; g.lineWidth = i % 30 ? 1 : 1.6; g.beginPath(); g.moveTo(x * s * 1.092, y * s * 1.092); g.lineTo(x * s * (1.092 - h), y * s * (1.092 - h)); g.stroke(); }
  g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = '600 12.5px SofiaC'; g.fillStyle = 'rgba(200,212,213,.75)';
  for (const m of [.5, 1, 2, 4]) { const [x, y] = KH.pol(45, KH.egyseg(m) * s), n = m === .5 ? 'fél m' : m + ' m', w = g.measureText(n).width + 8; g.save(); g.fillStyle = '#2b3133'; g.fillRect(x - w / 2, -y - 7, w, 14); g.restore(); g.fillText(n, x, -y + 1); }
  g.font = '650 14px SofiaC'; g.fillStyle = '#d3dad6'; for (const [n, x, y] of [['elöl', 0, -.955], ['hátul', 0, .955], ['bal', -.945, 0], ['jobb', .935, 0]]) { const w = g.measureText(n).width + 10; g.save(); g.fillStyle = '#262b2d'; g.beginPath(); g.roundRect(x * s - w / 2, y * s - 9, w, 18, 4); g.fill(); g.restore(); g.fillText(n, x * s, y * s + 1); }
  return RETEG = { kulcs, lap, ves, f };
};
// A kiválasztott hang iránya: vonal a fejtől, és egy mutató a korong peremén.
const irany = (s, p, q, a) => {
  const [x, y] = kepre(0, 0), h = Math.hypot(p - x, q - y); if (h < R.s * .16) return; const u = (p - x) / h, v = (q - y) / h, k = R.s * .13;
  G.globalAlpha = .7 * a; G.strokeStyle = G.fillStyle = s.szin; G.lineWidth = 1.5; G.beginPath(); G.moveTo(x + u * k, y + v * k); G.lineTo(p, q); G.stroke();
  G.globalAlpha = a; G.save(); G.translate(x + u * R.s * 1.05, y + v * R.s * 1.05); G.rotate(Math.atan2(v, u)); G.beginPath(); G.moveTo(-R.s * .034, 0); G.lineTo(R.s * .036, -R.s * .026); G.lineTo(R.s * .036, R.s * .026); G.closePath(); G.fill(); G.restore(); G.globalAlpha = 1;
};
const rajzol = () => {
  if (GOMB.be()) return GOMB.rajzol();
  const t = most(), d = R.d; G.setTransform(d, 0, 0, d, 0, 0); G.clearRect(0, 0, R.w, R.h);
  const [x, y] = kepre(0, 0), L = retegek();
  G.drawImage(L.lap, x - L.f, y - L.f, 2 * L.f, 2 * L.f);
  G.save(); kor(x, y, R.s * 1.015); G.clip(); G.imageSmoothingEnabled = true;
  const h = KH.SUGAR * R.s, foto = N.eszkoz !== 'kez' && N.kinek === 'mind' ? null : elso();
  for (const c of [A.zona, foto]) if (c) { G.globalAlpha = c === A.zona && foto && KH.festett(foto.zold) ? .35 : 1; if (KH.festett(c.zold)) G.drawImage(zonat(c.zold, 79, 179, 123), x - h, y - h, 2 * h, 2 * h); G.globalAlpha = 1; if (KH.festett(c.piros)) G.drawImage(zonat(c.piros, 224, 99, 79), x - h, y - h, 2 * h, 2 * h); }
  G.restore();
  G.drawImage(L.ves, x - L.f, y - L.f, 2 * L.f, 2 * L.f);
  figura();
  const minden = egysegek(A.savok), kivalt = t => t.some(s => kiv.has(s.id)), s1 = minden.filter(kivalt), epit = N.eszkoz === 'kez' && s1.length && ['pont', 'rajz', 'tobb'].includes(resze(s1[0][0]).m.mod);
  const m = Math.max(15, Math.min(22, R.s * .06)); R.m = m; R.hely = [];
  for (const tagok of [...minden.filter(t => !kivalt(t)), null, ...s1]) {
    if (!tagok) { if (N.eszkoz === 'kez') for (const q of s1.slice(0, 4).reverse()) utat(q[0], t); continue; }
    const k = kivalt(tagok), r = k ? m * 1.12 : m, l = tagok.length > 4 ? tagok.slice(0, 3) : tagok, fel = l.length > 1 ? r * (.35 + .78 * (l.length + (l.length < tagok.length))) : r;
    const szol = tagok.filter(s => M.hallik(s)), ido = szol.some(s => KH.szol(s, t)), ero = M.halad ? Math.max(0, ...szol.filter(s => KH.szol(s, t)).map(s => M.szint(s, t))) : 0, pontok = M.hely(tagok, t, A.kor).pontok;
    if (k && s1.length < 4) pontok.forEach(e => irany(tagok[0], ...kepre(e.x, e.y), Math.max(.3, e.a)));
    pontok.forEach((e, i, mind) => {
      const [p, q] = kepre(e.x, e.y), hang = ero * e.a;
      R.hely.push({ tagok, p, q, fel });
      if (hang > .02 && A.terhat) { G.strokeStyle = tagok[0].szin; G.lineWidth = 2; for (let j = 0; j < 3; j++) { const f = (t * 1.1 + j / 3) % 1, n = 4 + f * 34 * (.4 + hang); G.globalAlpha = (1 - f) * hang * .9; G.beginPath(); G.roundRect(p - fel - n, q - r - n, 2 * (fel + n), 2 * (r + n), r + n); G.stroke(); } }
      G.globalAlpha = !szol.length ? .25 : e.a < .15 || !ido || (epit && !k) ? .38 : 1;
      jelveny(p, q, r, fel, l, tagok.length - l.length, k);
      if (k && s1.length < 6 && (i === 0 || mind.length < 1)) { const n = nevuk(tagok); G.font = '650 14px SofiaC'; const w = G.measureText(n).width + 14, ly = q - r - 32; G.fillStyle = '#e6ebe9'; G.beginPath(); G.roundRect(p - w / 2, ly, w, 22, 5); G.fill(); G.fillStyle = '#12181b'; G.textAlign = 'center'; G.fillText(n, p, ly + 16); }
      G.globalAlpha = 1;
    });
  }
  if (R.ecset) { kor(R.ecset[0], R.ecset[1], N.ecset * R.s); G.strokeStyle = N.eszkoz === 'zold' ? '#7be0a6' : N.eszkoz === 'piros' ? '#ff9c8b' : '#e6ebe9'; G.lineWidth = 2; G.stroke(); }
};

// ---- Húzás, koppintás, festés a korongon
const ujj = e => { const r = KEPERNYO.doboz(V), [x, y] = KEPERNYO.ujjhegy(e); return [x - r.left, y - r.top]; };
const benn = (x, y, h = 1) => { const r = Math.hypot(x, y); return r > h ? [x / r * h, y / r * h] : [x, y]; };
let huz = null;
// A korongon kívül az ujj nem mozgat semmit, és nem is rak le semmit.
const kintvan = (x, y) => Math.hypot(x, y) > 1.03;
V.onpointerdown = e => {
  if (huz || GOMB.h) return; V.setPointerCapture(e.pointerId); const [p, q] = ujj(e), [x, y] = terbe(p, q), s = elso();
  if (GOMB.be()) return GOMB.le(e, p, q);
  if (N.eszkoz !== 'kez') {
    const c = festoCel(); if (!c.length) return uzen('Előbb válassz egy sávot.');
    valt('', () => { for (const o of c) for (const k of ['zold', 'piros']) if (o[k] || k === N.eszkoz) o[k] = o[k] ? o[k].slice() : KH.ures(); if (N.kinek !== 'mind') for (const [a, ...t] of egysegek(mozgok())) for (const b of t) { b.zold = a.zold; b.piros = a.piros; } });
    huz = { id: e.pointerId, fajta: 'fest', c, x, y }; return fest(x, y);
  }
  const kozel = (a, b, h) => { const [u, v] = kepre(a, b); return Math.hypot(u - p, v - q) < h; };
  const jeloles = [...(R.hely || [])].reverse().sort((a, b) => b.tagok.some(s => kiv.has(s.id)) - a.tagok.some(s => kiv.has(s.id))).find(h => Math.hypot(Math.max(0, Math.abs(h.p - p) - h.fel + R.m), h.q - q) < R.m + 8);
  if (s) {
    const m = resze(s).m;
    if (pontos(m)) { const i = pontos(m).p.findIndex(a => kozel(...a, 24)); if (i >= 0) return huz = { id: e.pointerId, fajta: 'pont', i, p, q }; }
    if (m.mod === 'leng') for (const v of [-1, 1]) if (kozel(...KH.pol(m.leng.kozep + v * m.leng.iv / 2, m.leng.r), 24)) return huz = { id: e.pointerId, fajta: 'veg', v };
    if (m.mod === 'kor') { const [a, b] = KH.pol(m.kor.kezd, m.kor.r); if (kozel(a, b * (1 - m.kor.lapit), 24)) return huz = { id: e.pointerId, fajta: 'indul' }; }
  }
  // Pontok és út rajzolásakor a korong csak a kijelölt sávé, a többi hangszer nem kapja el a koppintást.
  const utepit = s && ['pont', 'rajz', 'tobb'].includes(resze(s).m.mod);
  if (jeloles && !utepit) {
    if (!jeloles.tagok.some(o => kiv.has(o.id))) { kiv.clear(); jeloles.tagok.forEach(o => kiv.add(o.id)); frissit(); }
    return huz = { id: e.pointerId, fajta: 'hang', x, y, p, q };
  }
  if (!s || kintvan(x, y)) return;
  const m = resze(s).m;
  if (m.mod === 'rajz') { R.rajz = [benn(x, y)]; return huz = { id: e.pointerId, fajta: 'rajz' }; }
  if (pontos(m)) {
    if (m.mod === 'tobb' && m.tobb.p.length >= HELYEK) return uzen(`Legfeljebb ${HELYEK} helyről szólhat egyszerre.`);
    alk('', o => { const b = pontos(o); if (b) b.p = [...b.p, benn(x, y)]; }); panel(); return huz = { id: e.pointerId, fajta: 'pont', i: pontos(m).p.length - 1, uj: true, p, q };
  }
  if (m.mod === 'all') { const [a, b] = [x - m.x, y - m.y]; alk('', o => [o.x, o.y] = benn(o.x + a, o.y + b)); panel(); return huz = { id: e.pointerId, fajta: 'hang', x, y, p, q, mar: true }; }
  if (m.mod === 'kor' && Math.abs(Math.hypot(x, y / (1 - m.kor.lapit)) - m.kor.r) < .07) huz = { id: e.pointerId, fajta: 'sugar' };
};
const fest = (x, y) => {
  const l = Math.max(1, Math.ceil(Math.hypot(x - huz.x, y - huz.y) / (N.ecset * .35)));
  for (let i = 1; i <= l; i++) { const a = huz.x + (x - huz.x) * i / l, b = huz.y + (y - huz.y) * i / l; for (const o of huz.c) { if (N.eszkoz === 'radir') { for (const k of ['zold', 'piros']) if (o[k]) KH.fest(o[k], a, b, N.ecset, N.lagy, true); } else KH.fest(o[N.eszkoz], a, b, N.ecset, N.lagy, false); } }
  for (const o of huz.c) for (const k of ['zold', 'piros']) if (o[k] && zonakep.get(o[k])) zonakep.get(o[k]).valt = true;
  huz.x = x; huz.y = y; M.valtozott(); R.kell = true;
};
V.onpointermove = e => {
  const [p, q] = ujj(e), [x0, y0] = terbe(p, q), [x, y] = benn(x0, y0);
  if (GOMB.be()) return GOMB.mozdul(e, p, q);
  R.ecset = N.eszkoz !== 'kez' ? [p, q] : null; R.kell = true;
  if (!huz || huz.id !== e.pointerId) return;
  if (huz.fajta === 'fest') return fest(x0, y0);
  if (kintvan(x0, y0)) return;
  if (huz.fajta === 'rajz') { const u = R.rajz[R.rajz.length - 1]; if (Math.hypot(u[0] - x, u[1] - y) > .02) R.rajz.push([x, y]); return; }
  if (!huz.mar && huz.p !== undefined && Math.hypot(p - huz.p, q - huz.q) < 6) return; huz.mar = true;
  if (huz.fajta === 'pont') alk('phuz', m => { const b = pontos(m); if (b?.p[huz.i]) b.p = b.p.map((a, j) => j === huz.i ? [x, y, ...a.slice(2)] : a); });
  if (huz.fajta === 'veg') alk('veg', m => { const f = KH.szog(x, y); let k = ((f - m.leng.kozep) * huz.v % 360 + 360) % 360; if (k > 300) k = 10; m.leng.iv = KH.fog(2 * k, 20, 350); m.leng.r = KH.fog(Math.hypot(x, y), .2, 1); });
  if (huz.fajta === 'indul') alk('indul', m => { m.kor.kezd = KH.szog(x, y / (1 - m.kor.lapit)); m.kor.r = KH.fog(Math.hypot(x, y / (1 - m.kor.lapit)), .2, 1); });
  if (huz.fajta === 'sugar') alk('sugar', m => m.kor.r = KH.fog(Math.hypot(x, y / (1 - m.kor.lapit)), .2, 1));
  if (huz.fajta === 'hang') {
    const dx = x0 - huz.x, dy = y0 - huz.y, fa = KH.szog(huz.x, huz.y), fb = KH.szog(x0, y0), dr = Math.hypot(x0, y0) - Math.hypot(huz.x, huz.y); huz.x = x0; huz.y = y0;
    alk('huz', m => {
      if (m.mod === 'all') [m.x, m.y] = benn(m.x + dx, m.y + dy);
      if (m.mod === 'kor') { m.kor.kezd += fb - fa; m.kor.r = KH.fog(m.kor.r + dr, .2, 1); }
      if (m.mod === 'leng') { m.leng.kozep += fb - fa; m.leng.r = KH.fog(m.leng.r + dr, .2, 1); }
      if (m.mod === 'pont') m.pont.p = m.pont.p.map(a => [...benn(a[0] + dx, a[1] + dy), ...a.slice(2)]); if (m.mod === 'rajz') m.rajz.p = m.rajz.p.map(a => [...benn(a[0] + dx, a[1] + dy), ...a.slice(2)]);
    });
  }
};
V.onpointerup = V.onpointercancel = e => {
  if (GOMB.h) return GOMB.fel(e);
  if (!huz || huz.id !== e.pointerId) return; const h = huz; huz = null;
  if (h.fajta === 'rajz') {
    let p = R.rajz; R.rajz = null; if (p.length < 4) return R.kell = true;
    for (let k = 0; k < 2; k++) p = p.flatMap((a, i) => i ? [[p[i - 1][0] * .25 + a[0] * .75, p[i - 1][1] * .25 + a[1] * .75], [a[0] * .75 + (p[i + 1] || a)[0] * .25, a[1] * .75 + (p[i + 1] || a)[1] * .25]] : [a]).filter((a, i, l) => !i || Math.hypot(a[0] - l[i - 1][0], a[1] - l[i - 1][1]) > .008);
    p = p.map(a => a.map(v => Math.round(v * 1000) / 1000)); alk('', m => { m.rajz.p = p; const a = p[0], b = p[p.length - 1]; m.rajz.vissza = Math.hypot(a[0] - b[0], a[1] - b[1]) > .45; }); panel();
  }
  if (h.fajta === 'pont' && !h.mar && !h.uj) {
    if (resze(elso()).m.mod === 'tobb' && resze(elso()).m.tobb.p.length < 2) uzen('Egy helynek maradnia kell.');
    else { alk('', m => { const b = pontos(m); if (b) b.p = b.p.filter((_, i) => i !== h.i); }); panel(); }
  }
  if (h.fajta === 'fest') mentKesobb(); else if (h.mar) panel();
  T.kulcs = ''; R.kell = true;
};
V.onpointerleave = () => { R.ecset = null; R.kell = true; };

// ---- Idővonal: hullámforma, mozgásszakaszok, némítás ütemenként
const I = $('#vonal'), J = I.getContext('2d');
const vonalMeret = () => { const r = KEPERNYO.doboz(I), d = Math.min(2, devicePixelRatio || 1); if (!r.width) return; I.width = r.width * d; I.height = r.height * d; R.iw = r.width; R.ih = r.height; R.id = d; };
const idx = t => (t - N.tol) / (N.ig - N.tol) * R.iw, idt = x => N.tol + x / R.iw * (N.ig - N.tol);
const savjai = () => N.minden ? A.savok : (kivalok().length ? kivalok().slice(0, 2) : A.savok.slice(0, 1));
// Fent az idő, alatta a zene részei, aztán a sávok: a klipek ott vannak, ahol a hangszer tényleg szól.
let FEJ = 40;
const idovonal = () => {
  if (!R.iw || !I.offsetParent) return; const t = most(), l = savjai(), z = A.dal.reszek; FEJ = z.length ? 42 : 22; const sm = (R.ih - FEJ) / Math.max(1, l.length); J.setTransform(R.id, 0, 0, R.id, 0, 0);
  J.fillStyle = '#121516'; J.fillRect(0, 0, R.iw, R.ih); J.textBaseline = 'middle'; J.textAlign = 'left';
  // Idő: annyi felirat, amennyi kényelmesen elfér.
  J.fillStyle = '#1f2426'; J.fillRect(0, 0, R.iw, 20); const lep = [1, 2, 5, 10, 15, 30, 60, 120, 300, 600].find(q => idx(N.tol + q) > 64) || 1200; J.font = '550 12.5px SofiaC';
  for (let s = Math.floor(N.tol / lep) * lep; s <= N.ig; s += lep) for (let i = 0; i < 5; i++) { const p = idx(s + lep * i / 5); J.fillStyle = i ? '#4a5254' : '#8b9694'; J.fillRect(p, i ? 14 : 4, 1, i ? 6 : 16); if (!i) { J.fillStyle = '#a9b3af'; J.fillText(perc(s), p + 5, 10.5); } }
  z.forEach(([a, n], i) => { const p = idx(a), q = idx(z[i + 1]?.[0] ?? A.hossz); if (q < 0 || p > R.iw) return; const e = M.hurok && Math.abs(M.hurok[0] - a) < .01; J.fillStyle = e ? '#ffcf33' : i % 2 ? '#2b3133' : '#3a4144'; J.fillRect(p + .5, 21, q - p - 1, 19); J.save(); J.beginPath(); J.rect(p, 21, q - p - 4, 19); J.clip(); J.fillStyle = e ? '#15181a' : '#d3dad6'; J.fillText(n, Math.max(p, 0) + 6, 31.5); J.restore(); });
  l.forEach((s, k) => {
    const y = FEJ + k * sm, h = sm - 2, H = M.hangok.get(s.id), c = H?.csucs; if (!c) return; let max = .02; for (const v of c) if (v > max) max = v;
    J.fillStyle = '#1b1f21'; J.fillRect(0, y, R.iw, h);
    const u = A.dal.utemek; if (u.length > 2) { const ritka = idx(u[2]) - idx(u[1]) < 9 ? 4 : 1; u.forEach((b, i) => { if (i % ritka) return; J.fillStyle = i % 4 ? 'rgba(255,255,255,.025)' : 'rgba(255,255,255,.06)'; J.fillRect(idx(b), y, 1, h); }); }
    // A mozgás szalagja: melyik szakaszban mit csinál.
    const szal = !N.minden && h > 50 ? 19 : 0, ky = y + szal, kh = h - szal, el = kiv.has(s.id) || !N.minden, hal = M.hallik(s);
    if (szal) s.reszek.forEach((r, i) => { const p = Math.max(0, idx(r.t)), q = Math.min(R.iw, idx(s.reszek[i + 1]?.t ?? A.hossz)); if (q <= p) return; J.fillStyle = '#2b3133'; J.fillRect(p + (i ? 1 : 0), y, q - p - (i ? 1 : 0), szal - 2); J.save(); J.beginPath(); J.rect(p, y, q - p - 4, szal); J.clip(); J.fillStyle = '#d3dad6'; J.fillText(FAJTA.find(f => f[0] === r.m.mod)[1], p + 6, y + 9.5); J.restore(); });
    for (const [a, b] of H.klip) { const p = idx(a), q = idx(Math.min(b, A.hossz)); if (q < 0 || p > R.iw) continue; J.globalAlpha = hal ? el ? .3 : .2 : .08; J.fillStyle = s.szin; J.beginPath(); J.roundRect(p, ky, Math.max(2, q - p), kh, Math.min(4, kh / 4)); J.fill(); }
    J.fillStyle = s.szin;
    for (let x = 0; x < R.iw; x += 2) { const a = idt(x), b = idt(x + 2); let m = 0; for (let i = a * 40 | 0; i <= (b * 40 | 0); i++) if (c[i] > m) m = c[i]; if (m < 8e-4) continue; const e = Math.max(.6, m / max * kh * .44); J.globalAlpha = (hal ? 1 : .35) * (KH.szol(s, a) ? 1 : .2); J.fillRect(x, ky + kh / 2 - e, 1.4, e * 2); }
    J.globalAlpha = 1;
    for (const [a, b] of s.ki) { const p = Math.max(0, idx(a)), q = Math.min(R.iw, idx(b)); if (q <= p) continue; J.save(); J.beginPath(); J.rect(p, ky, q - p, kh); J.clip(); J.fillStyle = 'rgba(20,26,29,.6)'; J.fillRect(p, ky, q - p, kh); J.strokeStyle = 'rgba(224,99,79,.5)'; J.lineWidth = 1.5; for (let x = p - kh - (p % 9); x < q; x += 9) { J.beginPath(); J.moveTo(x, ky + kh); J.lineTo(x + kh, ky); J.stroke(); } if (q - p > 50 && kh > 20) { const w = J.measureText('néma').width; J.fillStyle = '#121516'; J.beginPath(); J.roundRect(p + 5, ky + kh / 2 - 9, w + 12, 18, 4); J.fill(); J.fillStyle = '#ffb3a5'; J.fillText('néma', p + 11, ky + kh / 2 + .5); } J.restore(); }
    s.reszek.forEach((r, i) => { if (i) { J.fillStyle = '#e6ebe9'; J.fillRect(idx(r.t) - .75, y, 1.5, h); } });
    if (N.minden && h > 13 || l.length > 1) { const w = J.measureText(s.nev).width + 12; J.fillStyle = 'rgba(20,26,29,.82)'; J.beginPath(); J.roundRect(4, ky + 3, w, Math.min(18, kh - 4), 4); J.fill(); J.fillStyle = hal ? s.szin : '#8b9694'; J.fillText(s.nev, 10, ky + 3 + Math.min(18, kh - 4) / 2 + .5); }
  });
  if (M.hurok) { const p = idx(M.hurok[0]), q = idx(M.hurok[1]); J.fillStyle = 'rgba(20,26,29,.5)'; J.fillRect(0, FEJ, p, R.ih); J.fillRect(q, FEJ, R.iw - q, R.ih); J.fillStyle = '#ffcf33'; J.fillRect(p, 17, q - p, 3); }
  const x = idx(t); J.fillStyle = '#e6ebe9'; J.fillRect(x - .75, 0, 1.5, R.ih); J.beginPath(); J.moveTo(x - 6, 0); J.lineTo(x + 6, 0); J.lineTo(x + 6, 7); J.lineTo(x, 13); J.lineTo(x - 6, 7); J.fill();
};
const utemre = t => { const u = A.dal.utemek; if (u.length < 3) return [Math.floor(t / 2) * 2, Math.floor(t / 2) * 2 + 2]; let i = 0; while (i < u.length - 1 && u[i + 1] <= t + 1e-3) i++; return i === 0 && t < u[0] ? [0, u[0]] : [u[i], u[i + 1] ?? A.hossz]; };
const mutatok = new Map(); let vh = null;
I.onpointerdown = e => {
  I.setPointerCapture(e.pointerId); const r = KEPERNYO.doboz(I), [ux, uy] = KEPERNYO.ujjhegy(e), x = ux - r.left, y = uy - r.top; mutatok.set(e.pointerId, x);
  if (mutatok.size === 2) { const [a, b] = [...mutatok.values()]; vh = { csip: Math.abs(a - b), kozep: idt((a + b) / 2), sz: N.ig - N.tol, o: (a + b) / 2 }; return; }
  const l = savjai(), s = l[Math.floor((y - FEJ) / ((R.ih - FEJ) / l.length))], t = KH.fog(idt(x), 0, A.hossz);
  if (y < FEJ && A.dal.reszek.length && M.hurok) { const z = A.dal.reszek, i = z.findLastIndex(([a]) => a <= t); M.hurok = [z[i][0], z[i + 1]?.[0] ?? A.hossz]; M.ugrik(M.hurok[0]); R.kell = true; return; }
  if (N.vonal === 'nema' && s && y > FEJ) { const [a, b] = utemre(t), nema = KH.szol(s, (a + b) / 2); vh = { nema, s, volt: -1 }; T.kulcs = ''; return nemit(t); }
  vh = { lep: true }; lepj(t);
};
const nemit = t => { const [a, b] = utemre(t); if (vh.volt === a) return; vh.volt = a; const cel = kiv.has(vh.s.id) && !N.minden ? kivalok() : [vh.s]; valt('nemit', () => { for (const s of cel) s.ki = KH.kiBe(s.ki, a, b, vh.nema); }, cel); };
let lepOra = 0; const lepj = t => { if (M.halad) { M.itt = t; const n = performance.now(); if (n - lepOra < 120) return; lepOra = n; } M.ugrik(t); R.kell = true; };
I.onpointermove = e => {
  if (!mutatok.has(e.pointerId)) return; const x = KEPERNYO.ujjhegy(e)[0] - KEPERNYO.doboz(I).left; mutatok.set(e.pointerId, x); if (!vh) return;
  if (vh.csip) { const [a, b] = [...mutatok.values()]; if (b === undefined) return; const sz = KH.fog(vh.sz * vh.csip / Math.max(20, Math.abs(a - b)), 6, A.hossz), k = (a + b) / 2 / R.iw; N.tol = KH.fog(vh.kozep - k * sz, 0, A.hossz - sz); N.ig = N.tol + sz; R.kell = true; return; }
  const t = KH.fog(idt(x), 0, A.hossz); if (vh.lep) lepj(t); else if (vh.s) nemit(t);
};
I.onpointerup = I.onpointercancel = e => { mutatok.delete(e.pointerId); if (!mutatok.size) { if (vh?.lep) panel(); vh = null; } };
const nagyit = (f, kozep = most()) => { const sz = KH.fog((N.ig - N.tol) * f, 6, A.hossz), k = (kozep - N.tol) / (N.ig - N.tol); N.tol = KH.fog(kozep - KH.fog(k, 0, 1) * sz, 0, A.hossz - sz); N.ig = N.tol + sz; R.kell = true; };
I.addEventListener('wheel', e => { e.preventDefault(); const r = KEPERNYO.doboz(I); if (e.shiftKey || Math.abs(e.deltaX) > Math.abs(e.deltaY)) { const d = (e.deltaX || e.deltaY) / R.iw * (N.ig - N.tol), sz = N.ig - N.tol; N.tol = KH.fog(N.tol + d, 0, A.hossz - sz); N.ig = N.tol + sz; } else nagyit(e.deltaY > 0 ? 1.18 : .85, idt(KEPERNYO.ujjhegy(e)[0] - r.left)); R.kell = true; }, { passive: false });
const idogombok = () => { $('#idogombok').innerHTML = `<button class="kis" data-i="lep" aria-pressed="${N.vonal === 'lep'}">${ikon('elore', 17)}Léptetés</button><button class="kis" data-i="nema" aria-pressed="${N.vonal === 'nema'}">${ikon('nema', 17)}Hol hallgasson</button><button class="kis" data-i="mas" ${kiv.size ? '' : 'disabled'}>${ikon('ollo', 17)}Innentől másképp mozogjon</button><span class="ter"></span><button class="kis" data-i="ki" aria-label="Kicsinyítés">−</button><button class="kis" data-i="be" aria-label="Nagyítás">+</button><button class="kis" data-i="minden" aria-pressed="${N.minden}">${ikon('sorok', 17)}Minden sáv</button>`; };
$('#idogombok').onclick = e => {
  const k = e.target.closest('button')?.dataset.i; if (!k) return;
  if (k === 'lep' || k === 'nema') { N.vonal = k; if (k === 'nema') uzen('Koppints vagy húzz végig a hullámon ott, ahol hallgasson.'); }
  if (k === 'be') nagyit(.6); if (k === 'ki') nagyit(1.7);
  if (k === 'minden') { N.minden = !N.minden; $('#ido').classList.toggle('minden', N.minden); requestAnimationFrame(meret); }
  if (k === 'mas') {
    const u = A.dal.utemek; let t = most(); if (u.length > 2) t = u.reduce((a, b) => Math.abs(b - t) < Math.abs(a - t) ? b : a); if (t < .3) return uzen('Előbb lépj oda a zenében, ahol váltani szeretnél.');
    valt('', () => mozgok().forEach(s => { const i = KH.resz(s, t); if (Math.abs(s.reszek[i].t - t) > .3) s.reszek.splice(i + 1, 0, { t, m: mozgMas(s.reszek[i].m) }); }), kivalok()); if (!M.halad) M.itt = t + .001; uzen(`${perc(t)}-tól új mozgást állíthatsz be.`); frissit();
  }
  idogombok(); R.kell = true;
};

// ---- Fejléc
const gombok = () => { $('#vissza').disabled = !T.elo.length; $('#ujra').disabled = !T.uto.length; };
const playGomb = () => { $('#play').innerHTML = ikon(M.halad ? 'szunet' : 'play', 26); $('#play').setAttribute('aria-pressed', M.halad); $('#play').setAttribute('aria-label', M.halad ? 'Megállítás' : 'Lejátszás'); };
const jatszik = () => { M.halad ? M.all() : M.jatszik(); playGomb(); R.kell = true; };
$('#eleje').innerHTML = ikon('elore'); $('#hurok').innerHTML = ikon('hurok'); $('#vissza').innerHTML = ikon('vissza'); $('#ujra').innerHTML = ikon('ujra');
$('#otletek').innerHTML = ikon('otlet') + '<span>Ötletek</span>'; $('#segit').innerHTML = ikon('claude') + '<span>Claude</span>'; $('#menu').innerHTML = ikon('menu') + '<span>Menü</span>'; $('#ment').innerHTML = ikon('ment') + '<span>Exportálás</span>'; $('#hozzaad').innerHTML = ikon('plusz') + 'Új hang'; $('#gyur').innerHTML = ikon('gyur') + 'Összegyúrás'; $('#szed').innerHTML = ikon('szed') + 'Szétszedés';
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

// Az ötletek csapatonként rendezik el a hangszereket; ha elo is van, az előbb átrendezi a csapatokat.
const mindre = (fn, elo, uto) => { T.kulcs = ''; valt('', () => { elo?.(); A.zona.zold = A.zona.piros = null; const l = egysegek(A.savok).map(t => t[0]); l.forEach((s, i) => { s.reszek = s.reszek.slice(0, 1); s.zold = s.piros = null; fn(s, i, l.length); }); uto?.(l); osszehangol(); }); };
const ULTETES = [['Fúvósok', ['szax', 'trombita', 'klarinet', 'harsona', 'tuba', 'kfag'], -48], ['Húrok és billentyűk', ['bogo', 'hegedu', 'zongora', 'marimba'], 48], ['Ütősök', ['sepru', 'utos', 'cint', 'enek', 'ora'], 180]];
const harmasban = () => { A.savok.forEach(s => { if (s.csapat) kilep(s); }); A.csapatok = {}; ULTETES.forEach(([n, l], i) => { const id = 'cs-otlet' + i, t = A.savok.filter(s => l.includes(s.id)); if (t.length < 2) return; A.csapatok[id] = n; t.forEach(s => belep(s, id, t[0])); }); };
const van = id => A.savok.find(s => s.id === id);
const OTLET = [
  ['Zenekar előtted', 'Mindenki ott ül, ahol a zene keverésekor.', () => mindre(eredeti, null, l => szethuz(l.filter(s => !s.sajat)))],
  ['Három csapat', 'A fúvósok elöl balra, a húrok és billentyűk jobbra, az ütősök mögötted. Mindhárom egy-egy helyről szól.', () => mindre(s => { const u = ULTETES.find(q => q[1].includes(s.id)); u ? helyez(s, u[2], 1.8) : helyez(s, 0, 1.4); }, harmasban)],
  ['A dobok négy sarokból', 'A dobok és a cintányérok egyszerre négy helyről szólnak körülötted, a többiek elöl maradnak.', () => mindre(s => { eredeti(s); if (['sepru', 'utos', 'cint', 'enek'].includes(s.id)) { const m = s.reszek[0].m; m.mod = 'tobb'; m.tobb.p = GYORS.negy.map(f => KH.pol(f, KH.egyseg(1.8))); } })],
  ['Buborékban', 'A hangszerek mindenhol ott vannak körülötted: elöl, hátul, fölötted és alattad is.', () => mindre((s, i, n) => { const z = n > 1 ? .92 - 1.84 * i / (n - 1) : 0, a = i * 137.5, q = Math.sqrt(1 - z * z); helyez(s, 0, 1.8); const m = s.reszek[0].m; [m.x, m.y, m.mag] = KH.terkepre([1.8 * q * Math.sin(a * FOK), 1.8 * q * Math.cos(a * FOK), 1.8 * z]); }), true],
  ['Óriáskerék', 'Minden hangszer egy nagy keréken ül, ami előtted, fölötted, mögötted és alattad forog.', () => mindre((s, i, n) => { helyez(s, 0, 1.8); const m = s.reszek[0].m; m.mod = 'kor'; m.kor.per = 20; m.kor.r = KH.egyseg(1.8); m.kor.dol = 90; m.kor.oldal = true; m.kor.kezd = 0; m.faz = i / n; }), true],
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
  if (d.o) { OTLET[d.o][2](); AB.close(); if (OTLET[d.o][3] && !GOMB.be()) GOMB.valt(true); frissit(); uzen(`${OTLET[d.o][0]}. A Visszavonás gombbal bármikor visszalépsz.`); }
  if (d.v === 'terem') { VAL.terem(d.k); menu(); }
  if (d.kapcs === 'fej') { valt('', () => A.fej = !A.fej, []); M.asztalValt(); menu(); }
  if (d.kapcs === 'terhat') { valt('', () => A.terhat = !A.terhat); menu(); }
  if (d.m === 'projektek') PROJ.rajz(); if (d.m === 'gyuras') GYURO.nyit(); if (d.m === 'szedes') SZEDO.nyit(kivalok().find(s => s.sajat)); if (d.m === 'kulcs') SEGITO.kulcsLap(); if (d.m === 'adat') ablak('Adatvédelem', `<p style="margin-bottom:10px">A Térfaragó nem gyűjt rólad semmit. Nincs benne reklám, mérés vagy fiók.</p><p style="margin-bottom:10px">A zenéid, a projektjeid és a beállításaid csak ezen a gépen vannak. A zene szétszedése is itt történik, a hang nem megy ki a netre.</p><p style="margin-bottom:10px">Egyetlen kivétel van: ha Claude-ot kérdezed, a kérdésed, a sávok neve és helye elmegy az Anthropicnak, hogy válaszolni tudjon. A zene maga ilyenkor sem.</p><p><a href="https://github.com/PreasePow/lamby-godot4/blob/main/tools/terfarago/ADATVEDELEM.md" target="_blank" rel="noopener">A teljes adatvédelmi tájékoztató</a></p>`);
  if (d.m === 'alaphelyzet') { T.elo.push(pillanatkep()); AB.close(); alapra(); frissit(); uzen('Minden az eredeti helyén van.'); }
  if (d.f) { $$('#ablak [data-f]').forEach(q => q.setAttribute('aria-pressed', q === b)); } if (d.l) { $$('#ablak [data-l]').forEach(q => q.setAttribute('aria-pressed', q === b)); } if (d.r) { $$('#ablak [data-r]').forEach(q => q.setAttribute('aria-pressed', q === b)); }
  if (d.m === 'keszit') keszit();
  if (d.m === 'projektki') { await PROJ.ment(); PROJ.visz(PROJ.most); } if (d.m === 'savonkent') savonkent();
});
// Egy sáv képe, neve és színe. Saját fotóból kis, négyzetes kép készül, az marad meg a mentésben is.
const SZINEK = ['#f0895f', '#f2c464', '#c4d37a', '#8bc98a', '#7fd0c4', '#86a3e6', '#ab86d6', '#d48bb8', '#f29fa9', '#c3b6a2'];
const kepAblak = () => {
  const s = elso(); if (!s) return;
  ablak('Kép, név és szín', `<div class="sor" style="margin-bottom:14px"><span class="kepnagy" style="--sz:${s.szin}">${kepe(s, 40)}</span><input type="text" id="savnev" maxlength="40" value="${esc(s.nev)}" aria-label="A sáv neve"></div><div class="valaszto"><h3>Milyen hangszer</h3><div class="kepek">${HANGSZEREK.map(([k, n]) => `<button data-kep="${k}" aria-pressed="${!s.kep && s.ikon === k}">${ikon(k, 28)}<span>${n}</span></button>`).join('')}</div></div><div class="sor" style="flex-wrap:wrap;margin-bottom:14px"><button class="szoveges" data-m="fotot">${ikon('plusz')}Saját kép</button>${s.kep ? '<button class="szoveges" data-m="fotonelkul">Saját kép törlése</button>' : ''}</div><div class="valaszto"><h3>Szín</h3><div class="szinek">${SZINEK.map(c => `<button data-szin="${c}" style="background:${c}" aria-label="Szín" aria-pressed="${s.szin === c}"></button>`).join('')}</div></div>`);
};
const kepet = fn => { const s = elso(), nev = $('#savnev')?.value.trim(); if (!s) return; valt('', () => { if (nev) s.nev = nev; fn(s); }); frissit(); kepAblak(); };
AB.addEventListener('change', e => { if (e.target.id === 'savnev') { const s = elso(), n = e.target.value.trim(); if (s && n && n !== s.nev) { valt('', () => s.nev = n); frissit(); } } });
AB.addEventListener('click', e => {
  const d = e.target.closest('button')?.dataset; if (!d) return;
  if (d.kep) kepet(s => { const alap = HANGSZEREK.find(h => h[0] === d.kep)[1], gyari = !s.nev || HANGSZEREK.some(h => h[1] === s.nev); s.ikon = d.kep; delete s.kep; if (gyari && d.kep !== 'ismeretlen') s.nev = alap; });
  if (d.szin) kepet(s => s.szin = d.szin);
  if (d.m === 'fotonelkul') kepet(s => { delete s.kep; });
  if (d.m === 'fotot') { const f = document.createElement('input'); f.type = 'file'; f.accept = 'image/*'; f.onchange = async () => { try { const u = await kicsinyit(f.files[0]); kepet(s => s.kep = u); } catch { uzen('Ezt a képet nem tudom megnyitni.'); } }; f.click(); }
});
const kicsinyit = async f => {
  const b = await createImageBitmap(f), m = Math.min(b.width, b.height), c = document.createElement('canvas'); c.width = c.height = 144;
  c.getContext('2d').drawImage(b, (b.width - m) / 2, (b.height - m) / 2, m, m, 0, 0, 144, 144);
  const u = c.toDataURL('image/webp', .82); if (!KEP.test(u)) throw Error('kép'); return u;
};
const TERMEK = [['szabad', 'Nincs'], ['szoba', 'Kis szoba'], ['terem', 'Koncertterem'], ['templom', 'Templom'], ['barlang', 'Barlang']];
const menu = () => {
  ablak('Menü', kapcsolo('fej', 'Fejhallgatóval hallgatom', A.fej) + `<p class="magy">${A.fej ? 'Így hallani, mi szól előtted, mögötted és fölötted.' : 'Hangszóróhoz: csak a bal és a jobb oldal különül el.'}</p>` + kapcsolo('terhat', 'Térhatás', A.terhat) + `<p class="magy">Kikapcsolva a sima, eredeti keverést hallod, össze tudod hasonlítani.</p>` + valaszto('terem', 'Hol szóljon a zenekar', TERMEK, A.terem)
    + `<div class="sor" style="flex-wrap:wrap;margin-top:6px"><button class="szoveges" data-m="projektek">${ikon('nyit')}Projektek</button><button class="szoveges" data-m="gyuras">${ikon('gyur')}Összegyúrás</button><button class="szoveges" data-m="szedes">${ikon('szed')}Szétszedés</button><button class="szoveges" data-m="alaphelyzet">Minden az elejéről</button><button class="szoveges" data-m="kulcs">${ikon('claude')}Claude és API-kulcs</button><button class="szoveges" data-m="adat">Adatvédelem</button></div>`
    + `<details><summary>A hangok forrása</summary><p>A bolt zenéje saját szerzemény. Szaxofonhangok: MTG, CC BY 4.0. A többi hangszer felvétele CC0: VSCO 2 Community Edition, Karoryfer War Tuba és Swirly Drums. Zeneszétszedő: Spleeter 2stems modell, Deezer, MIT. Betű: Sofia Sans és Sofia Sans Condensed, OFL. MP3- és OGG-kódoló: wasm-media-encoders, LAME, libvorbis.</p></details>`);
};
$('#menu').onclick = menu;

// ---- A kész zene
$('#ment').onclick = () => {
  const g = (k, l, v) => l.map(([a, n]) => `<button data-${k}="${a}" aria-pressed="${a === v}">${n}</button>`).join('');
  if (!A.savok.length) return uzen('Ebben a projektben még nincs hang.');
  ablak('Exportálás', `<div id="keszulo"><div class="valaszto"><h3>Fájl</h3><div>${g('f', [['mp3', 'MP3, telefonra'], ['ogg', 'OGG, a játékba'], ['wav', 'WAV, a legjobb']], 'mp3')}</div></div><div class="valaszto"><h3>Hangosság</h3><div>${g('l', [['-16', 'Mint a játékban (−16)'], ['-14', 'Mint YouTube-on (−14)'], ['0', 'Ahogy most szól']], '-16')}</div></div>${M.hurok ? `<div class="valaszto"><h3>Melyik része</h3><div>${g('r', [['egesz', 'Az egész zene'], ['resz', `Csak ${perc(M.hurok[0])}–${perc(M.hurok[1])}`]], 'egesz')}</div></div>` : ''}</div><div id="keszul"><button class="szoveges fo szeles" data-m="keszit">A kész zene, egy fájlban</button><div class="sor" style="flex-wrap:wrap;margin-top:8px"><button class="szoveges" style="flex:1" data-m="savonkent">Minden sáv külön</button><button class="szoveges" style="flex:1" data-m="projektki">Az egész projekt</button></div><p class="magy" style="margin-top:12px">A sávok egy zipben jönnek ki, mindegyik onnan szól, ahová tetted. A projektet másik gépen is folytathatod.</p></div>`);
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
    if (!K.isConnected) return;
    K.innerHTML = `<audio controls></audio><p class="magy">${perc(b - a)} hosszú, ${szam(blob.size / 1048576)} MB, ${szam(lett).replace('-', '−')} LUFS.</p>${keszGombok(blob, `${fajlnev(PROJ.most?.nev || 'zene')}.${fajta}`)}`; K.querySelector('audio').src = URL.createObjectURL(blob);
  } catch (h) { console.error(h); if (K.isConnected) K.innerHTML = `<p class="magy">Nem sikerült elkészíteni: ${esc(h.message || h)}</p>`; }
};
// Minden sáv külön fájlba, egy zipben. Ugyanaz a hangosságuk egymáshoz képest, mint együtt.
const savonkent = async () => {
  const v = k => $(`#ablak [data-${k}][aria-pressed=true]`)?.dataset[k], fajta = v('f'), [a, b] = v('r') === 'resz' ? M.hurok : [0, A.hossz], K = $('#keszul'), l = A.savok.filter(s => M.hallik(s)), ki = [];
  $('#keszulo')?.remove(); M.all(); playGomb(); K.innerHTML = '<p id="kszov" style="margin-bottom:8px"></p><progress max="1" value="0" style="width:100%"></progress>';
  try {
    for (let i = 0; i < l.length; i++) {
      if (!K.isConnected) return; const j = f => { const p = K.querySelector('progress'); if (p) p.value = (i + f) / l.length; }; $('#kszov').textContent = `${i + 1}/${l.length}: ${l[i].nev}`;
      const buf = await M.kesziti(a, b, f => j(f * .7), l[i]), x = buf.getChannelData(0), y = buf.getChannelData(1); KH.hangosit(x, y, .7, .95);
      ki.push({ nev: `${String(i + 1).padStart(2, '0')} ${fajlnev(l[i].nev)}.${fajta}`, adat: await KH.tomorit(x, y, fajta, f => j(.7 + f * .3)) });
    }
    const z = await ZIP.ir(ki); if (K.isConnected) K.innerHTML = `<p class="magy">${l.length} sáv, ${szam(z.size / 1048576)} MB.</p>${keszGombok(z, fajlnev(PROJ.most.nev) + ' sávok.zip')}`;
  } catch (h) { console.error(h); if (K.isConnected) K.innerHTML = `<p class="magy">Nem sikerült: ${esc(h.message || h)}</p>`; }
};
// Mentés: Androidon a program saját mentője, máshol letöltés.
const menteni = async (blob, nev) => {
  if (window.TerfaragoAndroid) return androidra(blob, nev, false);
  const le = await claudeTol('downloads'); if (le) { try { await le.save({ filename: nev, data: blob }); } catch { uzen('Nem mentettem el.'); } return; }
  const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = nev; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 60000); uzen('A Letöltések mappába kerül.');
};

// ---- Saját zene
// Az új hang oda kerül, ahol még nincs senki: elölről indulva felváltva jobbra és balra.
const oldalra = s => { const foglalt = A.savok.map(q => q.reszek[0].m); for (let i = 0; i < 24; i++) { helyez(s, Math.ceil(i / 2) * (i % 2 ? 24 : -24), 1.4); const m = s.reszek[0].m; if (!foglalt.some(q => Math.hypot(q.x - m.x, q.y - m.y) < .16)) return; } };
const betolt = async fajlok => {
  const l = [...fajlok].filter(f => /^audio\//.test(f.type) || /\.(mp3|wav|ogg|flac|m4a|opus|aac)$/i.test(f.name)); if (!l.length) return uzen('Hangfájlt válassz: MP3, WAV, OGG, FLAC vagy M4A.');
  T.elo.push(pillanatkep()); kiv.clear();
  for (const f of l) {
    uzen(`Betöltöm: ${f.name}`);
    try {
      const id = 'sajat-' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6); await M.old(id, await f.arrayBuffer());
      const s = { ...ujSav(id, f.name.replace(/\.[^.]+$/, '').slice(0, 40), SAJATSZIN[A.savok.filter(q => q.sajat).length % 6], felismer(f.name)), sajat: true }; helyez(s, 0, 1.4); if (M.hangok.get(id).cs > 1) s.szel = .45; oldalra(s);
      A.savok.push(s); kiv.add(id); await tar('put', id, new Blob([f]));
    } catch { uzen(`Ezt nem tudom lejátszani: ${f.name}`); }
  }
  hosszat(); if (M.halad) M.jatszik(most()); frissit(); mentKesobb(); $('#lista .kiv')?.scrollIntoView({ block: 'nearest' });
  const rejtely = kivalok().filter(s => s.ikon === 'ismeretlen'); if (rejtely.length) setTimeout(uzen, 600, rejtely.length > 1 ? `${rejtely.length} hangot nem ismertem fel. A képükre koppintva megadhatod, mik.` : `Nem ismertem fel, mi ez: ${rejtely[0].nev}. A képére koppintva megadhatod.`);
  const egesz = kivalok().find(SZEDO.egesz);
  if (egesz) { ablak('Betöltöttem', `<p style="margin-bottom:14px">Ez egész zenének tűnik: ${esc(egesz.nev)}. Szétszedjem külön sávokra, hogy az éneket, a dobot és a basszust máshova tehesd?</p><div class="sor" style="flex-wrap:wrap"><button class="szoveges fo" data-n="szed">Igen, szedd szét</button><button class="szoveges" data-n="nem">Nem, maradjon egyben</button></div>`); const v = await new Promise(ok => { AB.querySelector('[data-n=szed]').onclick = () => ok(true); AB.querySelector('[data-n=nem]').onclick = () => ok(false); AB.addEventListener('close', () => ok(null), { once: true }); }); if (v) return SZEDO.nyit(egesz); AB.close(); }
  const gyari = A.savok.filter(s => !s.sajat && !s.nema);
  if (gyari.length) ablak('Betöltöttem', `<p style="margin-bottom:14px">A boltzene ${gyari.length} hangszere is szól még. Elnémítsam őket, hogy csak a saját zenéd szóljon?</p><div class="sor"><button class="szoveges fo" data-n="igen">Igen, némítsd el</button><button class="szoveges" data-zar>Nem, szóljanak együtt</button></div>`), AB.querySelector('[data-n]').onclick = () => { valt('', () => gyari.forEach(s => s.nema = true), []); AB.close(); frissit(); };
};
// Androidon más alkalmazásból is lehet ide küldeni: a projekt megnyílik, a hang új sáv lesz.
let kesz = false; window.kapottak = async indul => {
  if (indul) kesz = true; if (!kesz || !window.TerfaragoAndroid?.kapott) return; const l = [];
  for (const k of JSON.parse(TerfaragoAndroid.kapott())) try { const v = await fetch(k.ut); if (!v.ok) throw 0; l.push(new File([await v.blob()], k.nev)); } catch { uzen(`Nem tudtam átvenni: ${k.nev}`); }
  const p = l.filter(f => /\.(terfarago|korhang|zip|json)$/i.test(f.name)), h = l.filter(f => !p.includes(f)); AB.close();
  for (const f of p) try { await PROJ.behoz(f); } catch (e) { uzen(e.message || 'Nem sikerült importálni.'); } if (h.length) await betolt(h);
};
$('#hozzaad').onclick = () => $('#fajl').click(); $('#fajl').onchange = e => { betolt(e.target.files); e.target.value = ''; };
addEventListener('dragover', e => e.preventDefault()); addEventListener('drop', e => { e.preventDefault(); if (!e.dataTransfer.files.length) return; if (SZEDO.nyitva()) SZEDO.hozza(e.dataTransfer.files); else if (GYURO.nyitva()) { GYURO.hozza(e.dataTransfer.files); GYURO.rajz(); } else betolt(e.dataTransfer.files); });

// ---- Fülek: a sávok, a beállítás és az idővonal kihúzható, így a középső rész mindig a lehető legnagyobb
const fulek = () => { for (const b of $$('#fulek button')) b.setAttribute('aria-pressed', !!KEPERNYO.nyitva[b.dataset.f]); requestAnimationFrame(meret); };

const frissit = () => { lista(); panel(); eszkozok(); idogombok(); gombok(); playGomb(); R.kell = true; };
let utolso = '';
const kocka = () => {
  requestAnimationFrame(kocka); if (!M.halad && !R.kell && !huz && !GOMB.h) return; R.kell = false; const t = most();
  if (M.halad && N.ig - N.tol < A.hossz - .1 && !vh && (t < N.tol || t > N.ig - (N.ig - N.tol) * .1)) { const sz = N.ig - N.tol; N.tol = KH.fog(t - sz * .1, 0, A.hossz - sz); N.ig = N.tol + sz; }
  rajzol(); idovonal();
  const u = A.dal.utemek.length > 2 ? Math.max(1, Math.floor(A.kor.utem(t)) + 1 - (A.dal.elso || 0)) : 0, o = `${perc(t)},${Math.floor(t * 10) % 10}|${A.savok.length ? (u ? `${u}. ütem\n` : '') + `/ ${perc(A.hossz)}` : 'üres'}`; if (o !== utolso) { utolso = o; const [p, q] = o.split('|'); $('#ora b').textContent = p; $('#ora span').textContent = q; }
  const ki = M.kimenet(); if (ki || kocka.szolt) $$('#kimenet i').forEach((e, i) => e.style.setProperty('--u', ki ? 1 - ki[i] : 1)); kocka.szolt = ki; if (M.halad && N.lap === 'mozgas') ertekek();
  A.savok.forEach(s => { const m = R.merok?.get(s.id); if (m) m.style.transform = `scaleX(${M.halad && M.hallik(s) && KH.szol(s, t) ? Math.sqrt(M.szint(s, t)) : 0})`; });
  // Másik mozgásszakaszba ért: a beállítások is arról szólnak.
  const s = elso(); if (s && !huz && !GOMB.h && s.reszek.length > 1 && $('#panel').dataset.resz !== s.id + KH.resz(s, t) && !document.activeElement?.matches('#panel input')) { panel(); sugo(); }
};

// A dal, amire a projekt épül: a boltzene a saját hangszereivel, vagy üres lap.
let BOLT = null; const URES = { id: 'ures', nev: '', utemek: [], elso: 0, reszek: [], savok: [] };
const dalt = async id => {
  A.dal = id === 'bolt' ? BOLT : URES; A.kor.utem = KH.utemes(A.dal.utemek); const l = A.dal.savok.filter(s => !M.hangok.has(s.id)), n = l.length; let k = 0;
  const egy = async () => { for (let s; s = l.shift();) { await M.old(s.id, await (await fetch(s.fajl)).arrayBuffer(), s.szorzo); $('#toltes').value = ++k / n; $('#toltszoveg').textContent = `Betöltöm a hangszereket… ${k}/${n}`; } };
  await Promise.all([egy(), egy(), egy()]);
};
const alapra = ujra => {
  A.csapatok = {}; A.hianyzo = []; A.savok.forEach(s => { if (s.csapat) kilep(s); });
  A.savok.splice(0, A.savok.length, ...A.dal.savok.map(d => ({ ...ujSav(d.id, d.nev, SZIN[d.id], d.id), terem: d.terem })), ...ujra ? [] : A.savok.filter(s => s.sajat)); A.savok.forEach(s => { if (!s.sajat) eredeti(s); s.nema = s.szolo = false; }); szethuz(A.savok.filter(s => !s.sajat));
  Object.assign(A.zona, { zold: null, piros: null }); Object.assign(A, { terem: 'terem', fej: true, terhat: true }); M.asztalValt(); M.valtozott(); if (!ujra) mentKesobb();
};
const kezd = async () => {
  KEPERNYO.indul(fulek);
  await KH.elokeszit(await (await fetch('terfarago.wasm')).arrayBuffer()); BOLT = await (await fetch('zene/bolt.json')).json();
  if (LS.get('korhang-nezet') === 'bubor') GOMB.valt(true);
  await PROJ.kezd(); requestAnimationFrame(kocka); kapottak(true); document.fonts?.ready.then(() => R.kell = true);
};
new ResizeObserver(() => meret()).observe($('#szinpad')); new ResizeObserver(() => { vonalMeret(); R.kell = true; }).observe($('#ido'));
// A windowsos program ebből tudja, hogy az ablak még nyitva van.
if (location.port === '47815') setInterval(() => fetch('el').catch(() => {}), 5000);
document.addEventListener('visibilitychange', () => { if (M.halad) M.lep(); }); document.addEventListener('contextmenu', e => { if (!e.target.matches('input')) e.preventDefault(); });
GOMB.indul(); SEGITO.indul(); GYURO.indul(); SZEDO.indul(); PROJ.indul();
kezd().catch(h => { console.error(h); $('#toltszoveg').textContent = 'Nem sikerült betölteni: ' + h.message; });
