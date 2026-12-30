// A bolt belsejének bejárható terve és a modellnézegető. 1 egység = Lamby magassága (a játékban 64 képpont).
import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
const $ = i => document.getElementById(i), V = (x, y, z) => new THREE.Vector3(x, y, z);
const NYUGI = matchMedia('(prefers-reduced-motion:reduce)').matches;

// ---- modellek betöltése
const NEV = {'d:shelves':'dupla polc','d:shelf_large':'hosszú polc','d:table_long':'hosszú asztal','d:table_medium':'asztal','d:stool':'hokedli','d:chair':'szék','f:cabinet_medium':'szekrény','f:cabinet_small_decorated':'kis szekrény','f:shelf_B_large_decorated':'könyves polc','f:shelf_B_small_decorated':'kis díszpolc','f:armchair':'fotel','h:bench':'pad','f:rug_oval_A':'ovális szőnyeg','f:rug_rectangle_stripes_A':'csíkos szőnyeg','r:door_A':'ajtó','d:stairs_wood':'falépcső','d:barrel_large':'nagy hordó','d:barrel_small':'kis hordó','d:barrel_small_stack':'hordórakás','d:keg':'csapos hordó','d:keg_decorated':'hordó kínálással','d:box_large':'nagy láda','d:box_small':'kis láda','d:box_stacked':'ládarakás','d:crates_stacked':'rekeszrakás','d:chest_gold':'kincsesláda','r:crate':'üres rekesz','r:crate_carrots':'répa','r:crate_onions':'hagyma','r:crate_potatoes':'krumpli','r:crate_tomatoes':'paradicsom','r:crate_lettuce':'saláta','r:crate_cheese':'sajt','r:crate_ham':'sonka','h:pumpkin_orange':'tök','h:pumpkin_yellow_small':'kis tök','d:bottle_A_green':'zöld üveg','d:bottle_A_labeled_brown':'címkés üveg','d:bottle_B_brown':'hasas üveg','d:bottle_C_green':'zöld butélia','r:jar_A_large':'nagy befőttes','r:jar_B_medium':'befőttes','r:jar_C_small':'kis bödön','r:jar_D_large':'magas befőttes','d:candle_lit':'gyertya','d:candle_triple':'három gyertya','d:shelf_small_candles':'gyertyás polc','h:lantern_hanging':'függő lámpás','h:lantern_standing':'álló lámpás','f:lamp_table':'asztali lámpa','d:coin_stack_large':'nagy pénzkupac','d:coin_stack_small':'kis pénzkupac','d:keyring_hanging':'kulcscsomó','r:menu':'ártábla','f:book_set':'könyvek','f:pictureframe_medium':'képkeret','f:cactus_small_A':'cserepes növény','r:pot_large':'nagy fazék','r:pan_A':'serpenyő','d:banner_red':'piros zászló','d:sword_shield':'kard és pajzs','d:plate_stack':'tányérok'};
const adat = await (await fetch('modellek.json')).json(), tl = new THREE.TextureLoader(), anyagok = {}, formak = {};
for (const p of 'dfhr') { const t = await tl.loadAsync(`tex_${p}.png`); t.flipY = false; t.colorSpace = THREE.SRGBColorSpace; anyagok[p] = new THREE.MeshStandardMaterial({ map: t, roughness: .78 }); }
const nyers = (s, T) => { const b = Uint8Array.from(atob(s), c => c.charCodeAt(0)); return new T(b.buffer); };
function forma(n) {
  if (formak[n]) return formak[n];
  const a = adat[n], g = new THREE.BufferGeometry(), q = nyers(a.p, Int16Array), p = new Float32Array(q.length); for (let i = 0; i < q.length; i++) p[i] = q[i] * a.q;
  g.setAttribute('position', new THREE.BufferAttribute(p, 3)); g.setAttribute('normal', new THREE.BufferAttribute(nyers(a.n, Int8Array), 3, true)); g.setAttribute('uv', new THREE.BufferAttribute(nyers(a.u, Uint16Array), 2, true)); g.setIndex(new THREE.BufferAttribute(nyers(a.i, Uint16Array), 1));
  return formak[n] = g;
}
const arny = m => (m.castShadow = m.receiveShadow = true, m);
const uj = n => arny(new THREE.Mesh(forma(n), anyagok[n[0]]));

// ---- saját formák
const sz = {}, szin = (c, r = .85, m = 0) => sz[c + '|' + r + '|' + m] ??= new THREE.MeshStandardMaterial({ color: c, roughness: r, metalness: m });
const FA = '#8a6148', SOTETFA = '#5f4030', KO = '#8d8788', VAS = '#4a4a52', VAKOLAT = '#e9d3bd', BOR = '#6b4531', IZZIK = new THREE.MeshStandardMaterial({ color: '#ff6a1e', emissive: '#ff4a0c', emissiveIntensity: 1.1 });
function tesz(g, geo, mat, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) { const m = arny(new THREE.Mesh(geo, typeof mat === 'string' ? szin(mat) : mat)); m.position.set(x, y, z); m.rotation.set(rx, ry, rz); g.add(m); return m; }
const doboz = (g, w, h, d, c, x, y, z, ry = 0) => tesz(g, new THREE.BoxGeometry(w, h, d), c, x, y + h / 2, z, 0, ry);
const henger = (g, r1, r2, h, c, x, y, z, n = 20) => tesz(g, new THREE.CylinderGeometry(r1, r2, h, n), c, x, y + h / 2, z);
const forg = (g, pts, c, x = 0, y = 0, z = 0, n = 28) => tesz(g, new THREE.LatheGeometry(pts.map(p => new THREE.Vector2(...p)), n), c, x, y, z);
const golyo = (g, r, c, x, y, z, sx = 1, sy = 1, sz_ = 1) => { const m = tesz(g, new THREE.SphereGeometry(r, 24, 16), c, x, y, z); m.scale.set(sx, sy, sz_); return m; };
const rud = (g, a, b, r, c) => { const m = tesz(g, new THREE.CylinderGeometry(r, r, a.distanceTo(b), 10), c); m.position.copy(a).lerp(b, .5); m.quaternion.setFromUnitVectors(V(0, 1, 0), b.clone().sub(a).normalize()); return m; };

function lamby(g, x, z, y = 0) { const n = new THREE.Group(); n.position.set(x, y, z); g.add(n); henger(n, .07, .08, .2, '#3a3440', -.09, 0, 0); henger(n, .07, .08, .2, '#3a3440', .09, 0, 0); golyo(n, .2, '#3a3440', 0, .36, 0, 1, 1.05, .85); tesz(n, new THREE.TorusGeometry(.14, .045, 10, 24), '#b8352f', 0, .53, 0, Math.PI / 2); golyo(n, .21, '#fbf4ea', 0, .74, 0); golyo(n, .15, '#fffaf2', 0, .9, -.03, 1.25, .7, 1.1); for (const s of [-1, 1]) { const f = golyo(n, .09, '#f0dcc8', s * .23, .7, 0, .5, 1.35, .7); f.rotation.z = s * .45; } n.rotation.y = .3; return n; }
function eladono(g, x, z, y = 0) {
  const n = new THREE.Group(); n.position.set(x, y, z); g.add(n); forg(n, [[0, 0], [.33, 0], [.34, .05], [.25, .45], [.17, .72], [0, .74]], '#5f7f73'); forg(n, [[0, .7], [.17, .7], [.2, .86], [.19, 1], [.08, 1.08], [0, 1.1]], '#f2e6d3'); tesz(n, new THREE.BoxGeometry(.3, .55, .02), '#fbf3e6', 0, .46, .285, -.2);
  const f = new THREE.Group(); f.position.y = 1.24; n.add(f); golyo(f, .17, '#eabf9f', 0, 0, 0); golyo(f, .18, '#7a4630', 0, .045, -.035, 1.03, 1, 1); golyo(f, .09, '#7a4630', 0, .2, -.07); for (const s of [-1, 1]) { golyo(f, .018, '#2c2028', s * .06, 0, .163); golyo(f, .03, '#e39a86', s * .1, -.05, .13, 1, .7, .4); }
  for (const s of [-1, 1]) { rud(n, V(s * .19, .96, 0), V(s * .27, .76, .14), .05, '#f2e6d3'); rud(n, V(s * .27, .76, .14), V(s * .13, .74, .32), .04, '#eabf9f'); golyo(n, .05, '#eabf9f', s * .12, .74, .33); }
  MOZOG.push(t => { f.rotation.y = Math.sin(t * .7) * .25; f.rotation.x = Math.sin(t * 1.9) * .04; }); n.userData = { f }; return n;
}
function kovacs(g, x, z, y = 0, ry = 0) {
  const n = new THREE.Group(); n.position.set(x, y, z); n.rotation.y = ry; g.add(n); for (const s of [-1, 1]) { henger(n, .13, .14, .3, '#4b4350', s * .19, 0, 0); golyo(n, .13, '#352b2b', s * .19, .06, .06, 1, .55, 1.35); }
  forg(n, [[0, .22], [.3, .24], [.47, .42], [.54, .62], [.5, .84], [.34, 1.04], [.14, 1.12], [0, 1.13]], '#c9b29a'); for (const [h, r] of [[.44, .485], [.84, .505]]) tesz(n, new THREE.TorusGeometry(r, .022, 8, 40), VAS, 0, h, 0, Math.PI / 2);
  const k = tesz(n, new THREE.SphereGeometry(.555, 26, 18, Math.PI * .22, Math.PI * .56, Math.PI * .2, Math.PI * .56), szin(BOR, .7), 0, .62, .01); k.scale.set(1, 1.02, 1); k.material.side = THREE.DoubleSide;
  const f = new THREE.Group(); f.position.set(0, 1.26, .04); n.add(f); golyo(f, .19, '#d99a78', 0, 0, 0); tesz(f, new THREE.TorusGeometry(.17, .035, 8, 26, Math.PI), '#5a3424', 0, -.01, -.03, -Math.PI / 2 + .1, 0, 0); for (const s of [-1, 1]) { golyo(f, .02, '#2c2028', s * .07, .03, .18); const b = golyo(f, .075, '#5a3424', s * .065, -.06, .175, 1.25, .55, .6); b.rotation.z = s * -.35; } golyo(f, .045, '#cc8566', 0, -.005, .2);
  rud(n, V(.4, .92, .12), V(.42, .72, .4), .085, '#d99a78'); rud(n, V(.42, .72, .4), V(.16, .72, .62), .07, '#d99a78'); rud(n, V(.2, .72, .55), V(-.02, .68, .95), .02, VAS);
  const kar = new THREE.Group(); kar.position.set(-.42, .95, .05); n.add(kar); golyo(kar, .12, '#c9b29a', 0, 0, 0); rud(kar, V(0, 0, 0), V(0, -.02, .34), .095, '#d99a78'); const al = new THREE.Group(); al.position.set(0, -.02, .34); kar.add(al); rud(al, V(0, 0, 0), V(.1, 0, .3), .075, '#d99a78'); golyo(al, .08, '#d99a78', .1, 0, .32); rud(al, V(.1, -.1, .32), V(.1, .34, .36), .024, FA); tesz(al, new THREE.BoxGeometry(.12, .13, .3), szin(VAS, .4, .7), .1, .36, .38);
  const szikrak = new THREE.Points(new THREE.BufferGeometry().setAttribute('position', new THREE.BufferAttribute(new Float32Array(42), 3)), new THREE.PointsMaterial({ color: '#ffc060', size: .05, transparent: true })); n.add(szikrak);
  // 124-es tempó, minden második ütésre csap le: ugyanaz, mint a bolt zenéjében
  const kalapal = t => { const u = (t % .9677) / .9677, e = u < .62 ? Math.sin(u / .62 * Math.PI / 2) : Math.cos((u - .62) / .38 * Math.PI / 2) ** .7; kar.rotation.x = .42 - e * 1.5; al.rotation.x = .75 - e * .55; f.rotation.x = .12 - e * .1; const q = szikrak.geometry.attributes.position, s = u * .9677; for (let i = 0; i < 14; i++) { const a = i * 2.4, v = .5 + (i % 5) * .22; q.setXYZ(i, -.05 + Math.cos(a) * v * s, .74 + (1.1 + (i % 3) * .5) * s - 3.2 * s * s, .92 + Math.sin(a) * v * s); } q.needsUpdate = true; szikrak.material.opacity = Math.max(0, 1 - s / .5); }; MOZOG.push(t => { if (!n.userData.kezi) kalapal(t); });
  n.userData = { f, kalapal, szikrak }; return n;
}
function ullo(g, x, z, y = 0, ry = 0) { const n = new THREE.Group(); n.position.set(x, y, z); n.rotation.y = ry; g.add(n); henger(n, .24, .27, .38, SOTETFA, 0, 0, 0, 14); const v = szin('#5a5a64', .35, .75); doboz(n, .34, .07, .2, v, 0, .38, 0); doboz(n, .2, .09, .13, v, 0, .45, 0); doboz(n, .46, .13, .2, v, .02, .54, 0); const s = tesz(n, new THREE.ConeGeometry(.085, .3, 18), v, -.34, .615, 0, 0, 0, Math.PI / 2); s.scale.z = 1.1; tesz(n, new THREE.BoxGeometry(.34, .03, .05), IZZIK, .06, .69, 0); return n; }
function koho(g, x, z, y, mag, ry = 0) {
  const n = new THREE.Group(); n.position.set(x, y, z); n.rotation.y = ry; g.add(n); for (let s = 0; s < 4; s++) for (let i = 0; i < 5; i++) doboz(n, .335, .185, 1.1 + .03 * ((i + s) % 2), ['#8d8788', '#9b9391', '#7f7a7d'][(i * 2 + s) % 3], -.68 + i * .34, s * .19, 0);
  doboz(n, 1.76, .08, 1.18, '#a39b98', 0, .76, 0); for (let i = 0; i < 26; i++) golyo(n, .07 + (i % 3) * .02, i % 3 ? IZZIK : '#2b2326', Math.cos(i * 2.4) * .034 * i * .55, .87 + (i % 4) * .015, Math.sin(i * 2.4) * .03 * i * .5, 1, .7, 1);
  const kup = tesz(n, new THREE.CylinderGeometry(.36, 1.18, .95, 4, 1, true), szin('#75706f'), 0, 2.32, -.05, 0, Math.PI / 4); kup.material.side = THREE.DoubleSide; doboz(n, 1.74, .1, 1.74, '#6d5a50', 0, 1.8, -.05); n.children.at(-1).visible = false; doboz(n, .56, Math.max(.2, mag - 2.7), .56, '#9a5a4b', 0, 2.75, -.05); for (const s of [-1, 1]) doboz(n, .14, 1.1, .14, KO, s * .74, .8, -.5);
  // fújtató
  const f = new THREE.Group(); f.position.set(1.35, .75, -.1); n.add(f); const b = golyo(f, .36, szin(BOR, .7), .2, .1, 0, 1.25, .55, .85); doboz(f, .95, .05, .62, FA, .2, .28, 0); doboz(f, .95, .05, .62, FA, .2, -.14, 0); const cs = tesz(f, new THREE.ConeGeometry(.09, .45, 12), VAS, -.42, .08, 0, 0, 0, Math.PI / 2); doboz(f, .1, .75, .1, SOTETFA, .1, -.8, .2); doboz(f, .1, .75, .1, SOTETFA, .1, -.8, -.2);
  const l = new THREE.PointLight('#ff7a30', 9, 7, 1.6); l.position.set(0, 1.35, .35); n.add(l); MOZOG.push(t => { l.intensity = 9 + Math.sin(t * 11) * 1.1 + Math.sin(t * 17.3) * .9; b.scale.y = .5 + Math.sin(t * 2.1) * .09; }); return n;
}
function szerszamfal(g, x, y, z, w) { doboz(g, w, .07, .06, SOTETFA, x, y, z); const v = szin(VAS, .4, .7); for (let i = 0; i < Math.floor(w / .24); i++) { const q = x - w / 2 + .16 + i * .24, h = .34 + (i * 7 % 5) * .05; rud(g, V(q, y, z + .06), V(q, y - h, z + .06), .016, i % 2 ? FA : VAS); if (i % 3 === 0) tesz(g, new THREE.BoxGeometry(.17, .08, .08), v, q, y - h, z + .06); else if (i % 3 === 1) tesz(g, new THREE.TorusGeometry(.06, .016, 8, 18, 4.6), v, q, y - h - .05, z + .06); else { const k = tesz(g, new THREE.ConeGeometry(.05, .16, 8), v, q, y - h - .05, z + .06, Math.PI); } } }
function fiokos(g, x, y, z, osz, sor, m = .3) { const w = osz * m, h = sor * m; doboz(g, w + .1, h + .1, .4, SOTETFA, x, y, z); for (let i = 0; i < osz; i++) for (let j = 0; j < sor; j++) { const a = x - w / 2 + m * (i + .5), b = y + .05 + m * j; doboz(g, m - .035, m - .035, .05, (i * 3 + j) % 4 ? '#a87a59' : '#b88a66', a, b + .017, z + .2); golyo(g, .024, '#d8b25a', a, b + m * .42, z + .245); } doboz(g, w + .22, .06, .5, FA, x, y + h + .1, z); return y + h + .16; }
function pult(g, x, z, w, y = 0, ry = 0) { const n = new THREE.Group(); n.position.set(x, y, z); n.rotation.y = ry; g.add(n); doboz(n, w, .66, .5, '#9c6f52', 0, 0, 0); const k = Math.round(w / .62); for (let i = 0; i < k; i++) doboz(n, w / k - .1, .46, .03, i % 2 ? '#b38462' : '#a97a5a', -w / 2 + w / k * (i + .5), .1, .255); doboz(n, w + .16, .07, .66, '#6d4a37', 0, .66, 0); return n; }
const F = { d: .5, f: .52, h: .6, r: .5 }; let SZIN;
const L = (n, x, y, z, ry = 0, s) => { const m = uj(n); m.scale.setScalar(s ?? F[n[0]]); m.position.set(x, y, z); m.rotation.y = ry; SZIN.add(m); return m; };
function polc(g, x, y, z, w, elemek) { doboz(g, w, .06, .34, FA, x, y - .06, z); for (const s of [-1, 1]) doboz(g, .06, .2, .24, SOTETFA, x + s * (w / 2 - .2), y - .25, z - .03); elemek.forEach((e, i) => { if (e) L(e, x - w / 2 + w / elemek.length * (i + .5), y, z, i * 1.3, { d: .36, r: .42, f: .42, h: .4 }[e[0]]); }); }
function lampas(g, x, y, z, ero = 3) { rud(g, V(x, y, z), V(x, y + .5, z), .012, VAS); L('h:lantern_hanging', x, y + .03, z, .4, .42); const l = new THREE.PointLight('#ffc27a', ero, 6, 1.5); l.position.set(x, y - .3, z + .1); g.add(l); golyo(g, .055, new THREE.MeshBasicMaterial({ color: '#ffdf9a' }), x, y - .33, z).castShadow = false; }
function fal(g, x0, x1, y0, y1, z, nyilasok = [], c = VAKOLAT, v = .2) { const s = new THREE.Shape([[x0, y0], [x1, y0], [x1, y1], [x0, y1]].map(p => new THREE.Vector2(...p))); for (const [a, b, h, iv, al = y0] of nyilasok) { const p = new THREE.Path(); p.moveTo(a, al + .001); p.lineTo(a, h); if (iv) p.absellipse((a + b) / 2, h, (b - a) / 2, iv, Math.PI, 0, true); p.lineTo(b, al + .001); p.closePath(); s.holes.push(p); } const m = tesz(g, new THREE.ExtrudeGeometry(s, { depth: v, bevelEnabled: false }), c, 0, 0, z - v); return m; }
function padlo(g, x0, x1, z0, z1, y = 0, c = ['#a3765a', '#96694f', '#ad8063']) { const n = Math.round((z1 - z0) / .34); for (let i = 0; i < n; i++) { const o = (i * 1.7) % 2.6; let x = x0; let k = 0; while (x < x1 - .01) { const e = Math.min(x1, x + (k ? 2.6 : 2.6 - o)); doboz(g, e - x - .02, .1, (z1 - z0) / n - .02, c[(i * 2 + k) % 3], (x + e) / 2, y - .1, z0 + (z1 - z0) / n * (i + .5)); x = e; k++; } } }
function gerendak(g, x0, x1, z0, z1, y, db) { for (let i = 0; i < db; i++) doboz(g, .2, .22, z1 - z0, SOTETFA, x0 + (x1 - x0) * (i + .5) / db, y, (z0 + z1) / 2); }
function oszlop(g, x, z, y0, y1) { doboz(g, .2, y1 - y0, .2, SOTETFA, x, y0, z); }
// Szőtt szőnyeg: bordó alap, krémszínű szegély, középen rombuszsor, a két végén rojt.
function szonyeg(g, x, z, w, d) {
  const c = document.createElement('canvas'), K = 300; c.width = w * K; c.height = d * K; const r = c.getContext('2d'), W = c.width, H = c.height, keret = (b, v, a) => { r.strokeStyle = a; r.lineWidth = v; r.strokeRect(b, b, W - 2 * b, H - 2 * b); };
  r.fillStyle = '#8f322e'; r.fillRect(0, 0, W, H); keret(30, 26, '#f0dfc6'); keret(62, 10, '#e0a94a'); keret(92, 22, '#4a5570');
  const n = 5, l = (W - 260) / n, romb = (u, v, a, b, sz) => { r.fillStyle = sz; r.beginPath(); r.moveTo(u, v - b); r.lineTo(u + a, v); r.lineTo(u, v + b); r.lineTo(u - a, v); r.fill(); };
  for (let i = 0; i < n; i++) { const u = 130 + l * (i + .5); romb(u, H / 2, l * .47, 128, '#f0dfc6'); romb(u, H / 2, l * .37, 100, '#4a5570'); romb(u, H / 2, l * .24, 65, '#e0a94a'); romb(u, H / 2, l * .11, 30, '#8f322e'); if (i) for (const s of [-1, 1]) romb(130 + l * i, H / 2 + s * 100, 26, 26, '#e0a94a'); }
  r.globalAlpha = .1; for (let y = 0; y < H; y += 6) { r.fillStyle = y % 12 ? '#000' : '#fff'; r.fillRect(0, y, W, 3); }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; const old = szin('#7d2c29', .95), lap = new THREE.MeshStandardMaterial({ map: t, roughness: .95 });
  const m = tesz(g, new THREE.BoxGeometry(w, .035, d), '#7d2c29', x, .0175, z); m.material = [old, old, lap, old, old, old]; for (const s of [-1, 1]) for (let i = 0; i < 26; i++) doboz(g, .11, .015, .025, '#f0dfc6', x + s * (w / 2 + .05), 0, z - d / 2 + d * (i + .5) / 26);
}
function labtorlo(g, x, z, y = 0) { L('f:rug_rectangle_stripes_A', x, y, z, 0, .42); const a = [V(x - .44, y, z + .5), V(x - .44, y + 1.56, z + .5), V(x + .44, y + 1.56, z + .5), V(x + .44, y, z + .5)]; const v = new THREE.Line(new THREE.BufferGeometry().setFromPoints(a), new THREE.LineDashedMaterial({ color: '#fff3df', dashSize: .1, gapSize: .07 })); v.computeLineDistances(); g.add(v); }
function lepcsofok(g, x, z) { doboz(g, .7, .18, .4, FA, x, 0, z); doboz(g, .62, .05, .34, '#b38462', x, .18, z); }
const UVEG = ['d:bottle_A_green', 'r:jar_A_large', 'd:bottle_B_brown', 'r:jar_B_medium', 'd:bottle_C_green', 'r:jar_D_large', 'r:jar_C_small', 'd:bottle_A_labeled_brown'];
let MOZOG = [], TETO, ARNYEK; const EMBER = {}, FALAK = {};

// ---- a választott terv: egy szoba, a pult mögött boltíven át a műhely
const TERV = {
  a: { nev: 'A – Műhely a pult mögött', kozep: [0, 2.2, 0], fer: [13.4, 6.2], cimke: [['kohó', -4.6, 3.2, -2.6], ['kovács', -3.2, 1.75, -1.9], ['eladónő', 1.6, 1.75, .75], ['pult', 3.2, 1.25, 1.75], ['ajtó', -.9, .1, 4.4], ['pad a várakozóknak', -6.1, .75, 2.45]],
    epit(g) { padlo(g, -6.5, 6.5, 0, 4); padlo(g, -6.3, -1, -3.8, -.2, 0, ['#8b8486', '#7d777a', '#978f8f']); FALAK.iv = fal(g, -6.5, -1.2, 0, 4.6, 0, [[-5.9, -1.5, 1.9, 1.35]]); fal(g, -1.2, 6.5, 0, 4.6, 0); fal(g, -6.3, -1, 0, 4.6, -3.8, [], '#9a7f72'); FALAK.bal = doboz(g, .2, 4.6, 4.2, '#d8bfa9', -6.6, 0, 1.9); doboz(g, .2, 4.6, 4.2, '#d8bfa9', 6.6, 0, 1.9); FALAK.balhat = doboz(g, .2, 4.6, 3.6, '#8d7468', -6.4, 0, -2); doboz(g, .2, 4.6, 3.6, '#8d7468', -.9, 0, -2); for (const x of [-6.4, -1.2, 2.7, 6.4]) oszlop(g, x, .1, 0, 4.6); doboz(g, 13.2, .2, .22, SOTETFA, 0, 4.45, .1); SZIN = TETO = new THREE.Group(); g.add(TETO); gerendak(TETO, -6.5, 6.5, 0, 4, 4.45, 5); for (const [n, x, s] of [['r:pan_A', 1.4, .5], ['d:keyring_hanging', 2.2, .42], ['r:pot_large', 3.1, .35]]) { const m = L(n, x, 3.95, 1.8, .4, s); if (n[0] === 'r') { m.rotation.x = Math.PI / 2; m.position.y = 3.6; } rud(TETO, V(x, 3.75, 1.8), V(x, 4.45, 1.8), .01, VAS); } SZIN = g;
      doboz(g, 5.25, .2, .16, '#c9ad98', -3.97, 0, 4.1); doboz(g, 7.05, .2, .16, '#c9ad98', 3.07, 0, 4.1);
      koho(g, -4.9, -2.9, 0, 4.6); ullo(g, -3.2, -1.15, 0, .15); EMBER.kovacs = kovacs(g, -3.25, -2.05, 0); szerszamfal(g, -2.1, 2.5, -3.72, 1.7); L('d:barrel_small', -1.7, 0, -1.2, 0, .6); L('d:sword_shield', -1.05, 1.7, -2.6, -Math.PI / 2, .5);
      const t = fiokos(g, 2.6, 0, .24, 13, 5, .33); polc(g, 2.6, 2.25, .22, 5.2, [...UVEG, 'd:bottle_B_brown', 'r:jar_A_large']); polc(g, 2.6, 3.05, .22, 5.2, ['f:book_set', 'r:jar_D_large', 'd:candle_triple', 'r:pot_large', 'r:jar_B_medium', 'd:plate_stack', 'd:bottle_A_green', 'f:cactus_small_A']);
      pult(g, 2.6, 1.75, 5); EMBER.eladono = eladono(g, 1.6, 1.05); L('d:coin_stack_small', 2.3, .73, 1.75, 0, .3); L('r:menu', 3.1, .73, 1.8, .2, .55); L('r:jar_A_large', 4.1, .73, 1.7, 0, .5); L('d:bottle_A_labeled_brown', 4.45, .73, 1.8, 0, .4); L('r:crate_cheese', .6, .73, 1.72, .1, .24); lepcsofok(g, 1.4, 2.35);
      L('r:crate_tomatoes', 5.6, .45, 1.2, 0, .42); L('d:box_small', 5.6, 0, 1.2, 0, .45); L('r:crate_potatoes', 5.6, 0, 2.2, 0, .45); L('r:crate_carrots', 5.55, 0, 3.2, .1, .45); L('h:pumpkin_orange', 4.6, 0, 3.4, .5, .6); L('h:pumpkin_yellow_small', 4.1, 0, 3.55, .2, .6); L('d:barrel_large', -5.9, 0, .75, 0, .5); L('h:bench', -6.2, 0, 2.45, Math.PI / 2, .75); szonyeg(g, -3.7, 1.55, 3.4, 1.75); L('d:crates_stacked', -.75, 0, .7, .3, .42);
      labtorlo(g, -.9, 3.6); lampas(g, -.5, 3.9, 1.8, 5); lampas(g, 4.2, 3.9, 1.8, 5); ARNYEK = lamby(g, -.9, 3);  } },
};

// ---- megjelenítés
function nezo(c, hatter) {
  const r = new THREE.WebGLRenderer({ canvas: c, antialias: true, preserveDrawingBuffer: true }); r.setPixelRatio(Math.min(devicePixelRatio, 2)); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap; r.toneMapping = THREE.ACESFilmicToneMapping; r.toneMappingExposure = 1.05;
  const s = new THREE.Scene(); s.background = new THREE.Color(hatter); const k = new THREE.PerspectiveCamera(26, 1, .1, 120), o = new OrbitControls(k, c); o.enableDamping = true; o.maxPolarAngle = 1.62; return { r, s, k, o };
}
const N1 = nezo($('v1'), '#17131b'), N2 = nezo($('v2'), '#efd9c6'); let SZOBA, nezet = 'seta', felirat = false;
N1.s.add(new THREE.HemisphereLight('#ffe9d2', '#57424a', .95)); const nap = new THREE.DirectionalLight('#ffe3bd', 1.7); nap.position.set(5, 11, 13); nap.castShadow = true; nap.shadow.mapSize.set(2048, 2048); Object.assign(nap.shadow.camera, { left: -11, right: 11, top: 9, bottom: -5, near: 1, far: 34 }); nap.shadow.bias = -.0006; nap.shadow.normalBias = .03; N1.s.add(nap);
N2.s.add(new THREE.HemisphereLight('#fff4e4', '#a98f86', 1.5)); const l2 = new THREE.DirectionalLight('#fff', 2.3); l2.position.set(3, 5, 4); N2.s.add(l2);
let MOZOG1 = [], MOZOG2 = []; const T = TERV.a;
function kamera1() {
  const c = V(...T.kozep), a = N1.k.aspect, f = Math.tan(13 * Math.PI / 180), d = Math.max(T.fer[0] / 2 / (f * a), T.fer[1] / 2 / f) * 1.04; N1.o.target.copy(c).add(V(0, 0, 1));
  const ir = nezet === 'szembol' ? V(0, .1, 1) : V(0, 1, .28); N1.k.position.copy(N1.o.target).addScaledVector(ir.normalize(), d + (nezet === 'szembol' ? 3 : 2)); N1.o.maxDistance = d * 2.2; N1.o.minDistance = 2.5; N1.o.update();
}
MOZOG = []; SZOBA = SZIN = new THREE.Group(); T.epit(SZOBA); MOZOG1 = MOZOG; N1.s.add(SZOBA); EMBER.kovacs.userData.kezi = true;
$('cimkek').append(...T.cimke.map(c => Object.assign(document.createElement('span'), { textContent: c[0] })));

// ---- séta: Lamby a játék igazi figurája, nyolc irányból lefényképezve
const IRANY = -16 * Math.PI / 180, MAGAS = 42 * Math.PI / 180, KEP = { szel: 1.366, mag: 1.3457, talp: .8554 }, FAZIS = 10, SEBESSEG = 2.35;
const HATRA = V(Math.sin(IRANY) * Math.cos(MAGAS), Math.sin(MAGAS), Math.cos(IRANY) * Math.cos(MAGAS)), JOBBRA = V(Math.cos(IRANY), 0, -Math.sin(IRANY)), FELFELE = V(-Math.sin(IRANY), 0, -Math.cos(IRANY));
const TAVOK = [3.6, 4.4, 5.3, 6.4, 7.8]; let tav = 3; try { tav = Math.min(5, Math.max(1, +localStorage.getItem('bolt-kamera') || 3)); } catch {}
const LAPKA = await tl.loadAsync('lamby.webp'); LAPKA.colorSpace = THREE.SRGBColorSpace; LAPKA.repeat.set(1 / 11, 1 / 8); LAPKA.anisotropy = 4;
// Álló lap, ami csak vízszintesen fordul a kamera felé: így a pult és az üllő jól takarja. A magassága a ferde nézet rövidülését pótolja.
const alak = new THREE.Mesh(new THREE.PlaneGeometry(KEP.szel, KEP.mag / Math.cos(MAGAS)).translate(0, (KEP.talp - .5) * KEP.mag / Math.cos(MAGAS), 0), new THREE.MeshBasicMaterial({ map: LAPKA, transparent: true, alphaTest: .35, toneMapped: false })); alak.rotation.y = IRANY; N1.s.add(alak);
const lathatatlan = new THREE.MeshBasicMaterial({ colorWrite: false, depthWrite: false }); ARNYEK.traverse(o => { if (o.isMesh) { o.material = lathatatlan; o.receiveShadow = false; } });
for (const k in FALAK) { FALAK[k].material = FALAK[k].material.clone(); FALAK[k].material.transparent = true; }
const L1 = { x: -.9, y: 0, z: 3, ir: .3, fazis: 0, megy: false }, bot = { x: 0, y: 0 }, bill = {}; let utvonal = [], utido = 0, terve = null, beszel = null, mondat = 0;
// Ahol járhat: bolt, műhely, és a boltív köztük. Ami útban van: téglalapok (x0, x1, z0, z1).
const SZABAD = [[-6.2, 6.15, .32, 3.8], [-5.95, -1.35, -3.35, -.45], [-5.5, -1.9, -.5, .4]];
const UTBAN = [[-.05, 6.2, 0, 2.1], [5.05, 6.2, .8, 3.7], [3.75, 4.95, 3.1, 3.8], [-6.2, -5.4, .3, 1.2], [-6.5, -5.92, 1.6, 3.3], [-1.25, -.3, .3, 1.05], [-5.95, -2.95, -3.4, -2.3], [-3.6, -2.85, -2.6, -.85], [-2.05, -1.35, -1.55, -.85]], R1 = .2;
const jarhat = (x, z) => SZABAD.some(q => x > q[0] && x < q[1] && z > q[2] && z < q[3]) && !UTBAN.some(q => x > q[0] - R1 && x < q[1] + R1 && z > q[2] - R1 && z < q[3] + R1);
const talaj = (x, z) => x > 1.02 && x < 1.78 && z > 2.02 && z < 2.6 ? .23 : 0;
const EMBEREK = {
  kovacs: { n: EMBER.kovacs, fej: [-3.25, 1.55, -2.05], hely: [-4.12, -1.45], kozel: 2.1, w: 0, szoveg: ['Hm? Várj, leteszem a kalapácsot.', 'Na, most már rád nézek. Mondjad!', 'Ha végeztünk, ütöm tovább, mert kihűl.'] },
  eladono: { n: EMBER.eladono, fej: [1.6, 1.55, 1.05], hely: [1.4, 2.34], kozel: 1.9, w: 0, szoveg: ['Szia! Állj csak fel a lépcsőre, úgy jobban látlak.', 'Nézz körül nyugodtan.', 'A férjem hátul van, a boltív mögött. Menj be hozzá bátran!'] },
};
// Útkeresés egy sűrű rácson: kikerüli az üllőt, a hordókat és a pultot, a boltíven át is odatalál. Utána kiegyenesíti az utat.
const LE = .15, NX = 84, NZ = 49, rx = i => -6.25 + (i % NX) * LE, rz = i => -3.4 + Math.floor(i / NX) * LE, NYITVA = Array.from({ length: NX * NZ }, (_, i) => jarhat(rx(i), rz(i)));
const racsra = (x, z) => { let jo = -1, l = 9; for (let i = 0; i < NYITVA.length; i++) if (NYITVA[i]) { const h = Math.hypot(rx(i) - x, rz(i) - z); if (h < l) { l = h; jo = i; } } return jo; };
const latja = (a, b) => { const h = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.ceil(h / .06); for (let k = 0; k <= n; k++) if (!jarhat(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n)) return false; return true; };
function menj(x, z, utana = null) {
  const a = racsra(L1.x, L1.z), b = racsra(x, z), honnan = new Int32Array(NX * NZ).fill(-1), sor = [a]; honnan[a] = a; terve = null; utvonal = []; utido = 0;
  for (let q = 0; q < sor.length && honnan[b] < 0; q++) { const i = sor[q], ox = i % NX; for (const [k, ok] of [[-1, ox > 0], [1, ox < NX - 1], [-NX, true], [NX, true]]) if (ok && NYITVA[i + k] && honnan[i + k] < 0) { honnan[i + k] = i; sor.push(i + k); } }
  if (honnan[b] < 0) return; const ut = []; for (let i = b; i !== a; i = honnan[i]) ut.unshift([rx(i), rz(i)]); ut.unshift([rx(a), rz(a)]);
  for (let k = 0; k < ut.length - 1;) { let m = ut.length - 1; while (m > k + 1 && !latja(ut[k], ut[m])) m--; utvonal.push(ut[m]); k = m; }
  utvonal.push([x, z]); terve = utana;
}
function szolit(k) { const e = EMBEREK[k]; menj(...e.hely, () => { beszel = k; mondat = 0; L1.ir = Math.atan2(e.n.position.x - L1.x, e.n.position.z - L1.z); kiirja(); }); }
function kiirja() { zeneSzint(); const b = $('buborek'); if (!beszel) { b.hidden = true; return; } b.hidden = false; $('b-szoveg').textContent = EMBEREK[beszel].szoveg[mondat]; $('b-tovabb').textContent = mondat < EMBEREK[beszel].szoveg.length - 1 ? 'Tovább' : 'Viszlát'; }
function tovabb() { if (!beszel) return; if (++mondat >= EMBEREK[beszel].szoveg.length) beszel = null; kiirja(); }
const szelid = (a, b, dt, q) => a + (b - a) * (1 - Math.exp(-q * dt)), szogben = a => Math.atan2(Math.sin(a), Math.cos(a));
const nezo1 = V(L1.x, .6, L1.z); let kovacsIdo = 0, tavMost = TAVOK[tav - 1];
function leptet(dt) {
  let vx = bot.x + (bill.ArrowRight || bill.KeyD ? 1 : 0) - (bill.ArrowLeft || bill.KeyA ? 1 : 0), vy = bot.y + (bill.ArrowUp || bill.KeyW ? 1 : 0) - (bill.ArrowDown || bill.KeyS ? 1 : 0), dx = 0, dz = 0, er = Math.min(1, Math.hypot(vx, vy));
  if (er > .15 && !beszel) { utvonal = []; terve = null; const h = Math.hypot(vx, vy); dx = (JOBBRA.x * vx + FELFELE.x * vy) / h * er; dz = (JOBBRA.z * vx + FELFELE.z * vy) / h * er; }
  else if (utvonal.length) { const [cx, cz] = utvonal[0], h = Math.hypot(cx - L1.x, cz - L1.z); utido += dt; if (h < .07 || utido > 5) { if (h < .4) { if (utvonal.length === 1) { L1.x = cx; L1.z = cz; } utvonal.shift(); utido = 0; if (!utvonal.length && terve) { const f = terve; terve = null; f(); } } else { utvonal = []; terve = null; } } else { const m = Math.min(1, h * 6); dx = (cx - L1.x) / h * m; dz = (cz - L1.z) / h * m; } }
  const ex = L1.x, ez = L1.z, celba = utvonal.length === 1 && terve; dx *= SEBESSEG * dt; dz *= SEBESSEG * dt;
  // A beszélgetés helyére a lépcsőre és az üllő mellé is odaléphet.
  const szabad = (x, z) => jarhat(x, z) || (celba && Math.hypot(x - utvonal[0][0], z - utvonal[0][1]) < .5) || !jarhat(ex, ez);
  if (szabad(L1.x + dx, L1.z)) L1.x += dx; if (szabad(L1.x, L1.z + dz)) L1.z += dz;
  const ut_ = Math.hypot(L1.x - ex, L1.z - ez); L1.megy = ut_ > .25 * dt; if (Math.hypot(dx, dz) > .2 * dt) L1.ir = L1.ir + szogben(Math.atan2(dx, dz) - L1.ir) * (1 - Math.exp(-16 * dt)); L1.fazis = (L1.fazis + ut_ * 3.33) % (Math.PI * 2); L1.y = szelid(L1.y, talaj(L1.x, L1.z), dt, 14);
}
function emberek(t, dt) {
  for (const k in EMBEREK) { const e = EMBEREK[k]; e.w = szelid(e.w, beszel === k ? 1 : 0, dt, 5); }
  // A kovács befejezi az ütést, a vason hagyja a kalapácsot, és csak a beszélgetés után folytatja.
  const ko = EMBEREK.kovacs, u = kovacsIdo % .9677, lep = NYUGI ? 0 : dt; kovacsIdo = beszel === 'kovacs' ? (u < .02 || u + lep >= .9677 ? Math.round(kovacsIdo / .9677) * .9677 : kovacsIdo + lep) : kovacsIdo + lep;
  MOZOG1.forEach(f => f(t)); ko.n.userData.kalapal(kovacsIdo); ko.n.userData.szikrak.visible = beszel !== 'kovacs';
  for (const k in EMBEREK) { const e = EMBEREK[k], f = e.n.userData.f, a = Math.max(-1.35, Math.min(1.35, szogben(Math.atan2(L1.x - e.n.position.x, L1.z - e.n.position.z)))); f.rotation.order = 'YXZ'; const test = a * (k === 'kovacs' ? .12 : .3) * e.w; e.n.rotation.y = test; f.rotation.y = f.rotation.y * (1 - e.w) + (a - test) * e.w; f.rotation.x = f.rotation.x * (1 - e.w) + .3 * e.w; }
}
function rajzolLambyt(dt) {
  const seta = nezet === 'seta', d = N1.k.position.distanceTo(alak.position) || 10, hat = L1.z < -.1 ? 1 : 0, az = seta ? IRANY : Math.atan2(N1.k.position.x - L1.x, N1.k.position.z - L1.z);
  const o = ((Math.round((L1.ir - az) / (Math.PI / 4)) % 8) + 8) % 8, q = L1.megy ? 1 + Math.floor(L1.fazis / (Math.PI * 2) * FAZIS) % FAZIS : 0; LAPKA.offset.set(q / 11, 1 - (o + 1) / 8);
  // Kicsit közelebb kerül a kamerához, arányosan kisebben: ugyanott látszik, de a talpa nem vág bele a padlóba.
  const elo = .34, m = seta ? (d - elo) / d : 1; alak.position.set(L1.x, L1.y, L1.z); if (seta) alak.position.addScaledVector(HATRA, elo); alak.scale.setScalar(m); alak.rotation.y = az; if (!L1.megy && !NYUGI) alak.scale.y *= 1 + Math.sin(performance.now() / 520) * .006;
  alak.material.color.lerp(szinCel.set(hat ? '#ffd9b8' : '#fff6ea'), 1 - Math.exp(-5 * dt)); ARNYEK.position.set(L1.x, L1.y, L1.z); ARNYEK.rotation.y = L1.ir;
  const el = (f, a) => { const g = f.material; g.opacity = szelid(g.opacity, a, dt, 7); f.visible = g.opacity > .03; g.depthWrite = g.opacity > .97; f.castShadow = true; };
  el(FALAK.iv, seta && (hat || beszel === 'kovacs') ? .22 : 1); el(FALAK.bal, seta && nezo1.x < -2.6 ? 0 : 1); el(FALAK.balhat, seta && nezo1.x < -2.6 ? 0 : 1); TETO.visible = nezet === 'szembol';
}
const szinCel = new THREE.Color();
function kovet(dt) {
  const e = beszel && EMBEREK[beszel], f = Math.tan(13 * Math.PI / 180), lassu = NYUGI ? 60 : 4.5; let cx = L1.x, cz = L1.z; if (e) { cx = (L1.x + e.n.position.x) / 2; cz = (L1.z + e.n.position.z) / 2; }
  // Csak annyira áll meg a széleknél, hogy ne a ház melletti sötétet mutassa.
  cx = Math.max(-4.6, Math.min(4.4, cx)); cz = Math.max(-2, Math.min(2, cz)); nezo1.x = szelid(nezo1.x, cx, dt, lassu); nezo1.z = szelid(nezo1.z, cz, dt, lassu); nezo1.y = szelid(nezo1.y, e ? .85 : .6, dt, lassu); tavMost = szelid(tavMost, TAVOK[tav - 1] * (e ? .82 : 1), dt, lassu);
  // Álló telefonon a szélesség a szűkebb, ott a szélességhez igazodik.
  const d = Math.max(tavMost / 2 / f, tavMost * .92 / 2 / (f * N1.k.aspect)); N1.k.position.copy(nezo1).addScaledVector(HATRA, d); N1.k.lookAt(nezo1);
}
// ---- ujj, billentyűk, gombok
const v1 = $('v1'), sugar = new THREE.Raycaster(), sikk = new THREE.Plane(V(0, 1, 0), 0); let ujj = null;
v1.addEventListener('pointerdown', e => { if (nezet !== 'seta' || ujj) return; ujj = { id: e.pointerId, x: e.offsetX, y: e.offsetY, t: performance.now(), huz: false }; v1.setPointerCapture(e.pointerId); });
v1.addEventListener('pointermove', e => { if (!ujj || e.pointerId !== ujj.id) return; const x = e.offsetX - ujj.x, y = e.offsetY - ujj.y, h = Math.hypot(x, y); if (h > 9 && !ujj.huz) { ujj.huz = true; $('bot').hidden = false; $('bot').style.left = ujj.x + 'px'; $('bot').style.top = ujj.y + 'px'; } if (ujj.huz) { const m = Math.min(1, h / 46) / (h || 1); bot.x = x * m; bot.y = -y * m; $('bot').firstElementChild.style.transform = `translate(${bot.x * 34}px,${-bot.y * 34}px)`; } });
const enged = e => { if (!ujj || e.pointerId !== ujj.id) return; const u = ujj; ujj = null; bot.x = bot.y = 0; $('bot').hidden = true; if (u.huz || e.type === 'pointercancel' || performance.now() - u.t > 450) return; if (beszel) return tovabb();
  sugar.setFromCamera(new THREE.Vector2(u.x / v1.clientWidth * 2 - 1, 1 - u.y / v1.clientHeight * 2), N1.k); for (const k in EMBEREK) if (sugar.intersectObject(EMBEREK[k].n, true).length) return szolit(k);
  const h = sugar.ray.intersectPlane(sikk, V()); if (h && Math.abs(h.x) < 7 && h.z > -4 && h.z < 4.6) { h.x = Math.max(-6.1, Math.min(6.1, h.x)); h.z = Math.max(-3.3, Math.min(3.7, h.z)); if (jarhat(h.x, h.z)) menj(h.x, h.z); } };
v1.addEventListener('pointerup', enged); v1.addEventListener('pointercancel', enged);
const lat1 = () => lat.get(N1) && nezet === 'seta' && !/INPUT|TEXTAREA/.test(document.activeElement?.tagName);
addEventListener('keydown', e => { if (!lat1() || e.metaKey || e.ctrlKey) return; if (/^Arrow|^Key[WASD]$/.test(e.code)) { bill[e.code] = true; e.preventDefault(); } if (e.code === 'KeyE') beszel ? tovabb() : kozel && szolit(kozel); }); addEventListener('keyup', e => { bill[e.code] = false; }); addEventListener('blur', () => { for (const k in bill) bill[k] = false; });
let kozel = null; $('szolit').onclick = () => kozel && szolit(kozel); $('b-tovabb').onclick = tovabb;
function allit() { $('tav').textContent = `${tav}. fokozat`; $('kozelebb').disabled = tav === 1; $('tavolabb').disabled = tav === 5; try { localStorage.setItem('bolt-kamera', tav); } catch {} }
$('kozelebb').onclick = () => { tav = Math.max(1, tav - 1); allit(); }; $('tavolabb').onclick = () => { tav = Math.min(5, tav + 1); allit(); }; allit();
const teljes = $('teljes'); if (!document.fullscreenEnabled) teljes.hidden = true; teljes.onclick = () => document.fullscreenElement ? document.exitFullscreen() : $('ter').requestFullscreen().catch(() => { teljes.hidden = true; });
// ---- zene: a fájl -12,2 LUFS, ehhez képest halkítunk; beszélgetés alatt még 6 dB-lel lejjebb megy
const HALKIT = { halk: -12, kozepes: -9, hangos: -5 }; let hangero = 'kozepes', AC = null, SZOL = null, zeneBe = false;
const zeneSzint = () => { if (SZOL) SZOL.gain.setTargetAtTime(zeneBe ? 10 ** ((HALKIT[hangero] - (beszel ? 6 : 0)) / 20) : 0, AC.currentTime, beszel ? .12 : .35); };
$('zene').onclick = async e => {
  const b = e.currentTarget; if (!AC) { AC = new (window.AudioContext || webkitAudioContext)(); b.disabled = true; b.textContent = 'Töltöm…'; try { const h = await AC.decodeAudioData(await (await fetch('bolt.mp3')).arrayBuffer()), f = AC.createBufferSource(); f.buffer = h; f.loop = true; SZOL = AC.createGain(); SZOL.gain.value = 0; f.connect(SZOL).connect(AC.destination); f.start(); } catch { b.textContent = 'A zene nem töltődött be'; return; } b.disabled = false; }
  zeneBe = !zeneBe; AC.resume(); b.textContent = zeneBe ? 'Zene ki' : 'Zene be'; b.setAttribute('aria-pressed', zeneBe); zeneSzint();
};
for (const b of document.querySelectorAll('[data-h]')) b.onclick = () => { hangero = b.dataset.h; document.querySelectorAll('[data-h]').forEach(x => x.setAttribute('aria-pressed', x === b)); zeneSzint(); };
document.addEventListener('visibilitychange', () => { if (AC) document.hidden ? AC.suspend() : zeneBe && AC.resume(); });
const jelol = () => { document.querySelectorAll('[data-n]').forEach(b => b.setAttribute('aria-pressed', b.dataset.n === nezet)); N1.o.enabled = nezet !== 'seta'; N1.k.fov = 26; if (nezet !== 'seta') { beszel = null; kiirja(); kamera1(); } $('kamerasor').hidden = nezet !== 'seta'; };
for (const b of document.querySelectorAll('[data-n]')) b.onclick = () => { nezet = b.dataset.n; jelol(); };
$('n-cimke').onclick = e => { felirat = !felirat; e.currentTarget.setAttribute('aria-pressed', felirat); $('cimkek').style.display = felirat ? '' : 'none'; };
function hova(e, x, y, z, w, h, szel) { p3.set(x, y, z).project(N1.k); e.style.left = Math.min(w - szel, Math.max(szel, (p3.x + 1) / 2 * w)) + 'px'; e.style.top = Math.max(e.offsetHeight + 8, (1 - p3.y) / 2 * h) + 'px'; }

// ---- modellnézegető
const SAJAT = { 's:kohó': g => koho(g, 0, 0, 0, 3.6), 's:üllő': g => ullo(g, 0, 0), 's:kovács (vázlat)': g => { ullo(g, .05, .9, 0, .15); kovacs(g, 0, 0); }, 's:eladónő (vázlat)': g => eladono(g, 0, 0), 's:fiókos fal': g => fiokos(g, 0, 0, 0, 8, 5, .33), 's:pult': g => pult(g, 0, 0, 3) };
const KAT = [['muhely', 'Műhely és emberek'], ['butor', 'Bútor'], ['tarolo', 'Hordó, láda'], ['etel', 'Élelem'], ['uveg', 'Üvegek'], ['feny', 'Fény'], ['apro', 'Apróság']]; let EGY, kat = 'muhely';
function tartalom(n) { const g = new THREE.Group(); MOZOG = []; if (n[0] === 's') SAJAT[n](g); else { const m = uj(n); g.add(m); } return g; }
function keret(n, g, ir = V(.75, .5, 1)) { const b = new THREE.Box3().setFromObject(g), c = b.getCenter(V()), r = b.getSize(V()).length() / 2; n.o.target.copy(c); n.k.position.copy(c).addScaledVector(ir.clone().normalize(), r / Math.sin(13 * Math.PI / 180) * 1.02 / Math.min(1, n.k.aspect)); n.o.minDistance = r; n.o.maxDistance = r * 12; n.o.update(); }
function mutat(n) { if (EGY) N2.s.remove(EGY); EGY = tartalom(n); MOZOG2 = MOZOG; N2.s.add(EGY); keret(N2, EGY); $('egynev').textContent = n[0] === 's' ? n.slice(2) : NEV[n]; }
const belyeg = {}; function belyegkep(n) { if (belyeg[n]) return belyeg[n]; const r = belyegkep.r ??= (() => { const x = nezo(document.createElement('canvas'), '#efd9c6'); x.r.setPixelRatio(1); x.r.setSize(144, 144, false); x.k.aspect = 1; x.k.updateProjectionMatrix(); x.s.add(new THREE.HemisphereLight('#fff4e4', '#a98f86', 1.5)); const l = new THREE.DirectionalLight('#fff', 2.3); l.position.set(3, 5, 4); x.s.add(l); return x; })(), g = tartalom(n); r.s.add(g); keret(r, g); r.r.render(r.s, r.k); r.s.remove(g); return belyeg[n] = r.r.domElement.toDataURL('image/jpeg', .85); }
function racs(k) { kat = k; for (const b of $('katok').children) b.setAttribute('aria-pressed', b.dataset.k === k); const l = k === 'muhely' ? Object.keys(SAJAT) : Object.keys(adat).filter(n => adat[n].k === k); $('racs').replaceChildren(...l.map(n => { const b = document.createElement('button'), i = document.createElement('img'), s = document.createElement('span'); i.alt = ''; i.src = belyegkep(n); s.textContent = n[0] === 's' ? n.slice(2) : NEV[n]; b.append(i, s); b.onclick = () => mutat(n); return b; })); mutat(l[k === 'muhely' ? 2 : 0]); }
$('katok').append(...KAT.map(([k, t]) => { const b = Object.assign(document.createElement('button'), { id: 'kat-' + k, textContent: t, onclick: () => racs(k) }); b.dataset.k = k; return b; }));

// ---- képkockák: csak azt rajzolja, ami épp látszik
const lat = new Map([[N1, true], [N2, false]]); const figyel = new IntersectionObserver(e => e.forEach(x => lat.set(x.target.id === 'v1' ? N1 : N2, x.isIntersecting))); figyel.observe($('v1')); figyel.observe($('v2'));
const meret = new ResizeObserver(() => { for (const n of [N1, N2]) { const c = n.r.domElement, w = c.parentElement.clientWidth, h = c.parentElement.clientHeight; if (!w || !h) continue; n.r.setSize(w, h, false); n.k.aspect = w / h; n.k.updateProjectionMatrix(); } if (nezet !== 'seta') kamera1(); if (EGY) keret(N2, EGY); }); meret.observe($('ter')); meret.observe($('egy'));
const p3 = V(); let ut = 0;
function kocka(ms) {
  requestAnimationFrame(kocka); if (ms - ut < (nezet === 'seta' ? 7 : 30)) return; const dt = Math.min(.05, (ms - ut) / 1000); ut = ms; const t = NYUGI ? .3 : ms / 1000;
  if (lat.get(N1)) {
    const seta = nezet === 'seta', w = $('ter').clientWidth, h = $('ter').clientHeight; if (seta) { leptet(dt); kovet(dt); } else N1.o.update(); emberek(t, dt); rajzolLambyt(dt); N1.r.render(N1.s, N1.k);
    kozel = null; if (seta && !beszel) for (const k in EMBEREK) { const e = EMBEREK[k]; if (Math.hypot(e.hely[0] - L1.x, e.hely[1] - L1.z) < e.kozel) kozel = k; }
    $('szolit').hidden = !kozel || !!terve; if (kozel) hova($('szolit'), ...EMBEREK[kozel].fej, w, h, 70); if (beszel) hova($('buborek'), ...EMBEREK[beszel].fej, w, h, Math.min(150, w * .4));
    if (felirat) T.cimke.forEach((c, i) => hova($('cimkek').children[i], c[1], c[2], c[3], w, h, 40));
  }
  if (lat.get(N2)) { MOZOG2.forEach(f => f(t)); N2.o.update(); N2.r.render(N2.s, N2.k); }
}
jelol(); $('cimkek').style.display = 'none'; racs('muhely'); $('tolt').remove(); requestAnimationFrame(kocka);
window.__kesz = true; window.__bolt = { szint: () => SZOL && SZOL.gain.value, L1, menj, szolit, EMBEREK, allj: (x, z, ir) => { L1.x = x; L1.z = z; L1.ir = ir; utvonal = []; nezo1.set(x, .6, z); }, nez: n => { nezet = n; jelol(); }, tav: n => { tav = n; allit(); } };
