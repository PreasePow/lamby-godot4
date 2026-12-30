// Körhang: híd a Bloodban írt maghoz (korhang.wasm, forrása: blood/). A mozgást, a zónákat, a hangosságot,
// a visszhangot és a WAV-fájlt az számolja. Itt csak az adatok átadása van, és az, melyik szakasz érvényes.
// A figura az origóban ül, x = jobbra, y = előre a térképen (1 = a korong széle), z = fölfelé (méter).
// A szög 0 = elöl, 90 = jobbra. A térkép közepe nagyított: a távolság a sugár négyzetével nő, a széle 4,6 méter.
const KH = { SUGAR: 1.06, RACS: 160, SZEL: 4.6 };
const FOK = Math.PI / 180;
KH.meter = u => KH.SZEL * u * u;
KH.egyseg = d => Math.sqrt(d / KH.SZEL);
KH.pol = (fok, r) => [r * Math.sin(fok * FOK), r * Math.cos(fok * FOK)];
KH.szog = (x, y) => Math.atan2(x, y) / FOK;
KH.fog = (v, a, b) => Math.min(b, Math.max(a, v));
KH.magva = s => { let h = 7; for (const c of s) h = Math.imul(h, 31) + c.charCodeAt(0) | 0; return h >>> 0; };

// ---- A Blood-mag memóriája. Minden hívásnál friss nézet kell, mert a memória nőhet.
let B, pSzam, pPont, pHely, pontHely = 0, utolsoPont = null;
const RR = KH.RACS * KH.RACS;
const lat = (T, p, n) => new T(B.memory.buffer, p, n);
const foglal = n => { const p = B.blood_alloc(n, 16) >>> 0; if (!p) throw Error('Elfogyott a memória.'); return p; };
KH.elokeszit = async bajtok => {
  B = (await WebAssembly.instantiate(bajtok, {})).instance.exports; B.__wasm_call_ctors?.();
  pSzam = foglal(13 * 4); pHely = foglal(16);
};
// Tömbökkel dolgozó hívás: beteszi őket a magba, és visszaadja, amit a mag beléjük írt.
KH.tombbel = (nev, tombok, ...tobbi) => {
  const p = tombok.map(t => { const q = foglal(Math.max(16, t.byteLength)); lat(t.constructor, q, t.length).set(t); return q; });
  const e = B[nev](...tombok.flatMap((t, i) => [p[i], t.length]), ...tobbi);
  tombok.forEach((t, i) => { t.set(lat(t.constructor, p[i], t.length)); B.blood_free(p[i], Math.max(16, t.byteLength)); });
  return e;
};

// Hullámforma: a legnagyobb kitérés szeletenként.
KH.csucsok = (hang, szelet, ki) => {
  const p = foglal(hang.byteLength + 16), q = foglal(ki.byteLength + 16);
  lat(Float32Array, p, hang.length).set(hang); lat(Float32Array, q, ki.length).set(ki);
  B.kh_csucsok(p, hang.length, szelet, q, ki.length); ki.set(lat(Float32Array, q, ki.length));
  B.blood_free(p, hang.byteLength + 16); B.blood_free(q, ki.byteLength + 16);
};

// Minden mozgásfajta beállítása megmarad, így oda-vissza lehet váltani közöttük.
KH.ujMozgas = (x = 0, y = .66) => ({
  mod: 'all', x, y, mag: 0, faz: 0,
  kor: { r: Math.hypot(x, y), per: 8, utem: 0, ir: 1, kezd: KH.szog(x, y), hull: 0, lapit: 0 },
  leng: { kozep: KH.szog(x, y), iv: 150, r: Math.hypot(x, y), per: 4, utem: 0 },
  pont: { p: [], per: 2, utem: 0, ugrik: false, vissza: false },
  rajz: { p: [], per: 8, utem: 0, ir: 1, vissza: false },
  kob: { per: 3, utem: 0 }
});
const FAJTAK = { all: 0, kor: 1, leng: 2, pont: 3, rajz: 4, kob: 5 };
// Egy mozgás helye: t = a dal ideje, t0 = mikor kezdődött ez a mozgás, utem(t) = hányadik ütemnél tart.
KH.mozog = (m, t, t0, utem, mag, zold) => {
  if (m.mod === 'all') return [m.x, m.y, m.mag];
  const b = m[m.mod], p = m.mod === 'pont' || m.mod === 'rajz' ? b.p : null, z = m.mod === 'kob' && zold ? rekesz(zold) : null;
  if (p && p !== utolsoPont) {
    if (p.length > pontHely) { if (pPont) B.blood_free(pPont, pontHely * 8); pontHely = p.length + 256; pPont = foglal(pontHely * 8); }
    const h = lat(Float32Array, pPont || pHely, p.length * 2); p.forEach((q, i) => { h[2 * i] = q[0]; h[2 * i + 1] = q[1]; }); utolsoPont = p;
  }
  if (z && z.n < 0) { const l = []; zold.forEach((v, k) => { if (v > 170) l.push(k); }); lat(Uint32Array, z.l, l.length).set(l); z.n = l.length; }
  lat(Float32Array, pSzam, 13).set([FAJTAK[m.mod], m.x, m.y, m.mag, m.faz, b.kezd ?? b.kozep ?? 0, b.r ?? 0, b.ir ?? 1, b.hull ?? 0, b.lapit ?? 0, b.iv ?? 0, b.ugrik ? 1 : 0, b.vissza ? 1 : 0]);
  B.kh_mozog(pSzam, 13, pPont || pHely, p ? p.length * 2 : 0, z ? z.l : pHely, z ? z.n : 0, b.utem ? (utem(t) - utem(t0)) / b.utem : (t - t0) / b.per, mag, pHely, 3);
  return [...lat(Float32Array, pHely, 3)];
};

// Melyik mozgás érvényes: egy sávnak a dal különböző részein más és más lehet.
KH.resz = (sav, t) => { let i = sav.reszek.length - 1; while (i > 0 && sav.reszek[i].t > t + 1e-6) i--; return i; };
KH.hol = (sav, t, kor) => {
  const i = KH.resz(sav, t), r = sav.reszek[i], zold = KH.zoldje(sav, kor.zona), mag = sav.mag ??= KH.magva(sav.id);
  const itt = KH.mozog(r.m, t, r.t, kor.utem, mag, zold), u = KH.fog((t - r.t) / .5, 0, 1);
  if (i === 0 || u >= 1) return itt;
  // Átmenet: nem ugrik, hanem fél másodperc alatt átér az új mozgásba.
  const e = sav.reszek[i - 1], a = KH.mozog(e.m, t, e.t, kor.utem, mag, zold), s = u * u * (3 - 2 * u);
  return itt.map((v, k) => a[k] + (v - a[k]) * s);
};

// ---- Zónák: két kijelölő, zöld (itt szóljon) és piros (itt tűnjön el). A legutóbbi nyolc a mag memóriájában marad.
const rekeszek = [];
const rekesz = z => {
  let i = rekeszek.findIndex(e => e.z === z), r;
  if (i >= 0) [r] = rekeszek.splice(i, 1);
  else { r = rekeszek.length < 8 ? { m: foglal(RR), l: foglal(RR * 4) } : rekeszek.pop(); lat(Uint8Array, r.m, RR).set(z); r.z = z; r.n = -1; }
  rekeszek.unshift(r); return r;
};
KH.ures = () => new Uint8Array(RR);
const vanBenne = new WeakMap();
KH.festett = z => { if (!z) return false; let v = vanBenne.get(z); if (v === undefined) vanBenne.set(z, v = z.some(e => e > 20)); return v; };
KH.zoldje = (sav, zona) => KH.festett(sav.zold) ? sav.zold : KH.festett(zona.zold) ? zona.zold : null;
KH.minta = (z, x, y) => B.kh_minta(rekesz(z).m, RR, x, y);
KH.atjut = (sav, zona, x, y) => {
  const zold = KH.zoldje(sav, zona);
  let g = zold ? KH.minta(zold, x, y) : 1;
  for (const p of [zona.piros, sav.piros]) if (KH.festett(p)) g *= 1 - KH.minta(p, x, y);
  return g;
};
KH.fest = (z, x, y, r, lagy, torol) => {
  const k = rekesz(z); B.kh_fest(k.m, RR, x, y, r, lagy, torol ? 1 : 0); z.set(lat(Uint8Array, k.m, RR)); k.n = -1; vanBenne.delete(z);
};

// ---- Mennyire hangos
KH.terben = (x, y, z) => { const k = KH.SZEL * Math.hypot(x, y); return [x * k, y * k, z]; };
KH.tavol = (x, y, z) => B.kh_tavol(Math.hypot(x, y, z));
KH.szol = (sav, t) => !sav.ki.some(([a, b]) => t >= a && t < b);
// A némított részek listája: hozzávesz vagy elvesz egy darabot.
KH.kiBe = (ki, a, b, nema) => {
  const l = nema ? [...ki, [a, b]] : ki.flatMap(([p, q]) => q <= a || p >= b ? [[p, q]] : [[p, a], [b, q]].filter(([u, v]) => v - u > .02));
  l.sort((p, q) => p[0] - q[0]);
  return l.reduce((o, [p, q]) => { const u = o[o.length - 1]; u && p <= u[1] + .02 ? u[1] = Math.max(u[1], q) : o.push([p, q]); return o; }, []);
};
// Hányadik ütemnél tart a dal (tört szám is lehet); a dal ütemei nem teljesen egyformák.
KH.utemes = u => !u || u.length < 2 ? t => t / 2 : t => {
  if (t <= u[0]) return (t - u[0]) / (u[1] - u[0]);
  let a = 0, b = u.length - 1;
  if (t >= u[b]) return b + (t - u[b]) / (u[b] - u[b - 1]);
  while (b - a > 1) { const m = a + b >> 1; u[m] <= t ? a = m : b = m; }
  return a + (t - u[a]) / (u[b] - u[a]);
};
