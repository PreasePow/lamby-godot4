// Ez csak rajzol, zenél és figyeli az ujjadat. Hogy mi számít találatnak, mennyi pont jár érte és merre
// repül a szikra, azt a Blood nyelven írt, WebAssemblyre fordított kód dönti el (adat.js, BLOOD_WASM).
{
const $ = i => document.getElementById(i), v = $('v'), c = v.getContext('2d'), nyugi = matchMedia('(prefers-reduced-motion:reduce)').matches;
const KOZEL = 1.15, SZIKRA = 220, TARGYAK = ['patkó', 'kard', 'fejsze', 'kulcs', 'pajzs'], KELL = 12;
const kep = s => { const i = new Image(); i.src = s; return i; }, hatter = kep('hatter.jpg'), kovacs = kep('kovacs.webp'), targyak = kep('targyak.webp');
let B, ctx, zene, forras, hangero, alap = 0, vege = 0, idok, pIdo, pKesz, pSz, db = 0;
let megy = false, all = false, pont = 0, sor = 0, legsor = 0, teli = 0, jo = 0, el = 0, kesz = [], halad = 0, ho = .55, utolso = -9, felirat = '', feliratT = -9, repulo = null, elteresek = [], igazitas = 0, elozo = 0, hosszu = false;
try { igazitas = +localStorage.getItem('ullo-igazitas') || 0; } catch {}
let rekord = {}; try { rekord = JSON.parse(localStorage.getItem('ullo-rekord')) || {}; } catch {}

// ---- a Blood kód memóriája: minden hívás előtt friss nézet kell, mert a memória nőhet
const f32 = (p, n) => new Float32Array(B.memory.buffer, p, n), u8 = (p, n) => new Uint8Array(B.memory.buffer, p, n);
async function blood() {
  const b = Uint8Array.from(atob(BLOOD_WASM), x => x.charCodeAt(0));
  B = (await WebAssembly.instantiate(b, {})).instance.exports; B.__wasm_call_ctors?.();
  pIdo = B.blood_alloc(HANGOK.length * 4, 16) >>> 0; pKesz = B.blood_alloc(HANGOK.length, 16) >>> 0; pSz = B.blood_alloc(SZIKRA * 20, 16) >>> 0; f32(pSz, SZIKRA * 5).fill(0);
}
const most = () => ctx.currentTime - alap - (ctx.outputLatency || ctx.baseLatency || 0) - igazitas;

// ---- hang
function kopp(ero) {
  const t = ctx.currentTime, g = ctx.createGain(); g.gain.value = ero === 0 ? .1 : ero === 1 ? .2 : .3; g.connect(ctx.destination);
  for (const [f, a, h] of ero ? [[1174, .5, .5], [2637, .34, .32], [4310, .2, .2], [6120, .12, .1]] : [[190, .9, .09], [320, .4, .06]]) {
    const o = ctx.createOscillator(), k = ctx.createGain(); o.frequency.value = f; k.gain.setValueAtTime(a, t); k.gain.exponentialRampToValueAtTime(.0008, t + h); o.connect(k).connect(g); o.start(t); o.stop(t + h);
  }
}
async function indul(h) {
  hosszu = h; ctx.resume(); idok = h ? HANGOK : HANGOK.filter(t => t < ROVID_VEGE); db = idok.length; vege = h ? 159.6 : ROVID_VEGE + 1.6;
  f32(pIdo, db).set(idok); u8(pKesz, db).fill(0); f32(pSz, SZIKRA * 5).fill(0);
  pont = sor = legsor = teli = jo = el = halad = 0; kesz = []; elteresek = []; ho = .55; utolso = feliratT = -9; repulo = null;
  forras?.stop(); forras = ctx.createBufferSource(); forras.buffer = zene; hangero = ctx.createGain(); forras.connect(hangero).connect(ctx.destination);
  alap = ctx.currentTime + .25; forras.start(alap); if (!h) { hangero.gain.setValueAtTime(1, alap + ROVID_VEGE - .4); hangero.gain.linearRampToValueAtTime(0, alap + vege); }
  megy = true; all = false; $('lap').hidden = true; $('fej').hidden = false; $('allj').textContent = 'Szünet'; kiir();
}
function szunet(be) { if (!megy || be === all) return; all = be; be ? ctx.suspend() : ctx.resume(); $('allj').textContent = be ? 'Folytatom' : 'Szünet'; }
function kiir() { $('pont').textContent = pont.toLocaleString('hu'); $('sor').textContent = sor >= 5 ? `${sor} egymás után${sor >= 10 ? `, ${Math.min(4, 1 + Math.floor(sor / 10))}× pont` : ''}` : ''; }
function vegeVan() {
  megy = false; forras.stop(); $('fej').hidden = true; $('lap').hidden = false;
  const k = hosszu ? 'h' : 'r', uj = pont > (rekord[k] || 0); if (uj) rekord[k] = pont; try { localStorage.setItem('ullo-rekord', JSON.stringify(rekord)); } catch {}
  const a = elteresek.sort((x, y) => x - y)[elteresek.length >> 1] || 0, ms = Math.round(Math.abs(a) * 1000);
  if (elteresek.length > 15 && ms >= 25) { igazitas = Math.max(-.3, Math.min(.3, igazitas + a)); try { localStorage.setItem('ullo-igazitas', igazitas); } catch {} }
  $('cim').textContent = teli + jo > db * .9 ? 'Mestermunka' : teli + jo > db * .6 ? 'Szép munka' : 'Kihűlt a vas';
  const n = {}; kesz.forEach(q => n[TARGYAK[q]] = (n[TARGYAK[q]] || 0) + 1);
  $('szoveg').textContent = (kesz.length ? 'Elkészült: ' + Object.entries(n).map(([q, w]) => w > 1 ? `${w} ${q}` : q).join(', ') + '.' : 'Most nem készült el semmi.') + (uj ? ' Új rekord!' : ` A rekordod ${rekord[k].toLocaleString('hu')} pont.`)
    + (elteresek.length > 15 && ms >= 25 ? ` Átlagban ${ms} ezredmásodperccel ${a > 0 ? 'késtél' : 'siettél'}, a következő kört ehhez igazítottam.` : '');
  $('er').hidden = false; $('er').replaceChildren(...[['Pont', pont.toLocaleString('hu')], ['Telitalálat', `${teli}/${db}`], ['Sorozat', legsor]].map(([x, y]) => { const d = document.createElement('div'), t = document.createElement('dt'), e = document.createElement('dd'); t.textContent = x; e.textContent = y; d.append(t, e); return d; }));
  $('rovid').textContent = 'Újra, 1 perc';
}
function ut() {
  if (!megy || all) return; const t = most(); utolso = performance.now() / 1000;
  const e = B.ullo_elteres(pIdo, db, t), q = B.ullo_utes(pIdo, db, pKesz, db, t); kopp(q);
  if (!q) { if (t > idok[0] - 1) { sor = 0; ho = Math.max(0, ho - .08); felirat = 'Mellé'; feliratT = utolso; } kiir(); return; }
  sor++; legsor = Math.max(legsor, sor); pont += B.ullo_pont(q, sor); elteresek.push(e); q === 2 ? teli++ : jo++; ho = Math.min(1, ho + (q === 2 ? .09 : .04));
  felirat = q === 2 ? 'Teli!' : e > 0 ? 'Jó, kicsit késő' : 'Jó, kicsit korai'; feliratT = utolso;
  B.ullo_szikraz(pSz, SZIKRA * 5, nyugi ? 6 : q === 2 ? 46 : 18, (performance.now() * 7) >>> 0, q === 2 ? 1 : .7);
  if (++halad === KELL) { halad = 0; const m = kesz.length % 5; kesz.push(m); repulo = { m, t: utolso }; }
  navigator.vibrate?.(q === 2 ? 14 : 7); kiir();
}

// ---- rajz
let W = 0, H = 0, D = 1;
const meret = () => { D = Math.min(2, devicePixelRatio || 1); W = v.clientWidth; H = v.clientHeight; v.width = W * D; v.height = H * D; };
new ResizeObserver(meret).observe(v); meret();
function rajz(T) {
  requestAnimationFrame(rajz); T /= 1000; const dt = Math.min(.05, T - elozo); elozo = T; if (!W || !hatter.naturalWidth || !kovacs.naturalWidth) return;
  const t = megy ? most() : -9; c.setTransform(D, 0, 0, D, 0, 0);
  if (megy && !all) { const m = B.ullo_elszallt(pIdo, db, pKesz, db, t); if (m) { el += m; sor = 0; ho = Math.max(0, ho - .1 * m); felirat = 'Elúszott'; feliratT = T; kiir(); } if (t > vege) vegeVan(); }
  const ota = T - utolso, r = nyugi ? 0 : Math.max(0, 1 - ota / .12) * 4; c.save(); c.translate(Math.sin(T * 90) * r * .5, r);
  const s = Math.max(W / 1080, H / 1440) * 1.02, bw = 1080 * s, bh = 1440 * s; c.drawImage(hatter, (W - bw) / 2, H - bh, bw, bh);
  // a tűz lüktet, és a jó munkától nagyobb
  c.globalCompositeOperation = 'lighter'; const tx = W / 2 + (-.375) * bw, ty = H - bh * .27, tr = bw * (.34 + ho * .16 + Math.sin(T * 9) * .012), tg = c.createRadialGradient(tx, ty, 0, tx, ty, tr); tg.addColorStop(0, `rgba(255,120,30,${.2 + ho * .32})`); tg.addColorStop(1, 'rgba(255,90,20,0)'); c.fillStyle = tg; c.fillRect(0, 0, W, H); c.globalCompositeOperation = 'source-over';
  // a kovács: koppintásra lecsap, aztán visszaemeli a kalapácsot
  const kw = Math.min(W * .84, H * .82 * KOVACS.cw / KOVACS.ch), kh = kw * KOVACS.ch / KOVACS.cw, kx = (W - kw) / 2, ky = H - kh - H * .015;
  let k; if (!megy) { const u = (T % 1.94) / 1.94; k = u < .06 ? 0 : u < .1 ? 1 : u < .16 ? 2 : u < .24 ? 3 : u < .36 ? 4 : u < .9 ? 6 : u < .95 ? 7 : 8; } else k = ota < .07 ? 0 : ota < .1 ? 1 : ota < .14 ? 2 : ota < .19 ? 3 : ota < .25 ? 4 : ota < .33 ? 5 : 6;
  c.fillStyle = '#0006'; c.beginPath(); c.ellipse(W / 2, ky + kh * .97, kw * .46, kw * .07, 0, 0, 7); c.fill();
  c.drawImage(kovacs, k % 3 * KOVACS.cw, Math.floor(k / 3) * KOVACS.ch, KOVACS.cw, KOVACS.ch, kx, ky, kw, kh);
  const x = kx + kw * KOVACS.vasx, y = ky + kh * KOVACS.vasy, R = kw * .15;
  const vil = Math.max(0, 1 - ota / .25) * (felirat === 'Mellé' ? 0 : 1); c.globalCompositeOperation = 'lighter'; const g = c.createRadialGradient(x, y, 0, x, y, R * (1.5 + vil * 1.6)); g.addColorStop(0, `rgba(255,190,90,${.18 + ho * .4 + vil * .4})`); g.addColorStop(1, 'rgba(255,110,20,0)'); c.fillStyle = g; c.fillRect(0, 0, W, H); c.globalCompositeOperation = 'source-over';
  if (megy) {
    const kor = (q, w, szin, a) => { c.globalAlpha = a; c.lineWidth = w + 4; c.strokeStyle = '#2a100a'; c.beginPath(); c.arc(x, y, q, 0, 7); c.stroke(); c.lineWidth = w; c.strokeStyle = szin; c.stroke(); c.globalAlpha = 1; };
    kor(R, 5, '#fff3dc', .95); const kk = u8(pKesz, db); let elso = true;
    for (let i = 0; i < db; i++) { const m = idok[i] - t; if (m > KOZEL) break; if (kk[i] || m < -.17) continue; const f = m / KOZEL; kor(R * (1 + Math.max(-.12, f) * 2.6), elso ? 7 : 4, elso ? '#ffb52e' : '#ffd99a', Math.min(1, (1 - f) * 3) * (elso ? 1 : .6)); elso = false; }
    if (t < idok[0] - .2) { c.fillStyle = '#ffeeda'; c.textAlign = 'center'; c.font = '400 30px Milonga,Georgia,serif'; c.lineWidth = 6; c.strokeStyle = '#1d1418'; const u = t < idok[0] - 2 ? 'Figyeld a zenét…' : 'Mindjárt!'; c.lineJoin = 'round'; c.strokeText(u, x, y - R * 1.6); c.fillText(u, x, y - R * 1.6); }
  }
  if (B) { if (!all) B.ullo_repul(pSz, SZIKRA * 5, dt, (ky + kh * .97 - y) / kw); const z = f32(pSz, SZIKRA * 5); c.lineCap = 'round'; for (let i = 0; i < z.length; i += 5) if (z[i + 4] > 0) { const q = x + z[i] * kw, w = y + z[i + 1] * kw, e = Math.min(1, z[i + 4] * 3); c.strokeStyle = e > .75 ? '#fff0b8' : e > .4 ? '#ffb52e' : '#e2561c'; c.globalAlpha = e; c.lineWidth = 1.2 + e * 2.2; c.beginPath(); c.moveTo(q, w); c.lineTo(q - z[i + 2] * kw * .022, w - z[i + 3] * kw * .022); c.stroke(); } c.globalAlpha = 1; }
  c.restore();
  if (megy) {
    const f = T - feliratT; if (f < .5) { c.globalAlpha = 1 - f * 2; c.textAlign = 'center'; c.font = `400 ${felirat === 'Teli!' ? 40 : 26}px Milonga,Georgia,serif`; c.lineWidth = 7; c.lineJoin = 'round'; c.strokeStyle = '#1d1418'; const u = y - R * 1.35 - f * 34; c.strokeText(felirat, x, u); c.fillStyle = felirat === 'Teli!' ? '#ffcf5e' : felirat[0] === 'J' ? '#ffeeda' : '#e9a08c'; c.fillText(felirat, x, u); c.globalAlpha = 1; }
    // ami épp készül, és ami már kész
    const m = kesz.length % 5, q = Math.min(64, W * .16), fx = 14, fy = 78; c.fillStyle = '#1d1418b0'; c.beginPath(); c.roundRect(fx, fy, q, q, 14); c.fill();
    c.globalAlpha = .28; c.drawImage(targyak, m * 200, 0, 200, 200, fx + 4, fy + 4, q - 8, q - 8); c.globalAlpha = 1; const a = halad / KELL; if (a) c.drawImage(targyak, m * 200, 200 * (1 - a), 200, 200 * a, fx + 4, fy + 4 + (q - 8) * (1 - a), q - 8, (q - 8) * a);
    const kis = q * .56; kesz.slice(-8).forEach((o, i) => c.drawImage(targyak, o * 200, 0, 200, 200, fx + q + 8 + i * kis * .86, fy + q - kis, kis, kis));
    if (repulo) { const u = (T - repulo.t) / .9; if (u > 1) repulo = null; else { const e = u * u * (3 - 2 * u), n = q * (2.6 - e * 2), X = x + (fx + q + 20 - x) * e, Y = y - R * 1.6 + (fy + q / 2 - y + R * 1.6) * e; c.drawImage(targyak, repulo.m * 200, 0, 200, 200, X - n / 2, Y - n / 2, n, n); } }
    c.fillStyle = '#1d1418b0'; c.fillRect(0, 0, W, 5); c.fillStyle = '#ffb52e'; c.fillRect(0, 0, W * Math.max(0, Math.min(1, t / vege)), 5);
    if (all) { c.fillStyle = '#1d1418a0'; c.fillRect(0, 0, W, H); }
  }
}
requestAnimationFrame(rajz);

// ---- gombok
v.addEventListener('pointerdown', e => { e.preventDefault(); ut(); });
addEventListener('keydown', e => { if (e.repeat || !megy) return; if (e.code === 'Space' || e.code === 'Enter') { if (e.target.id === 'allj') return; e.preventDefault(); ut(); } if (e.code === 'Escape') szunet(!all); });
$('allj').onclick = e => { szunet(!all); e.currentTarget.blur(); }; $('rovid').onclick = () => indul(false); $('hosszu').onclick = () => indul(true);
document.addEventListener('visibilitychange', () => { if (document.hidden) szunet(true); });
(async () => {
  try {
    await blood(); ctx = new (window.AudioContext || webkitAudioContext)();
    const r = await fetch('zene.mp3'); if (!r.ok) throw Error('zene'); zene = await ctx.decodeAudioData(await r.arrayBuffer());
    $('rovid').textContent = 'Kalapálok, 1 perc'; $('rovid').disabled = $('hosszu').disabled = false;
  } catch (h) { console.error(h); $('rovid').textContent = 'Nem indul'; $('szoveg').textContent = (B ? 'A zenét nem sikerült betölteni.' : 'Ez a böngésző nem engedi futtatni a játék magját.') + ' Frissítsd az oldalt, vagy nyisd meg egy másik böngészőben.'; }
})();
}
