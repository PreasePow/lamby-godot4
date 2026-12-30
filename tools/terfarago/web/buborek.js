// Térfaragó: a buborék. Térben mutatja ugyanazt, amit a korong felülről: a figura középen áll, a hangok a buborék falán ülnek.
// A buborék sugara 1, a figura feje a közepe. x = jobbra, y = előre, z = fölfelé. Alaphelyzetben a figura mögül nézünk előre.
const GOMB = (() => {
  const K = { fordul: -24, billen: 16 }, C = 4.2, PADLO = -.8;
  const cf = () => { const f = K.fordul * FOK, b = K.billen * FOK; return [Math.cos(f), Math.sin(f), Math.cos(b), Math.sin(b)]; };
  let F = cf(), ox = 0, oy = 0, RB = 100;
  // Térből képre: [x, y, mélység (minél nagyobb, annál hátrébb), nagyítás]
  const kep = ([X, Y, Z]) => { const [c, s, cb, sb] = F, x = X * c + Y * s, y = -X * s + Y * c, f = y * sb + Z * cb, d = y * cb - Z * sb, k = C / (C + d); return [ox + x * k * RB, oy - f * k * RB, d, k]; };
  // Képről a buborék falára: elöl vagy hátul. Ha az ujj a buborékon kívül van, a szélére simul.
  const falra = (px, py, hatul) => {
    let a = (px - ox) / RB, b = (oy - py) / RB, kint = false; const h = Math.hypot(a, b), szel = C / Math.sqrt(C * C - 1) * .9995; if (h > szel) { a *= szel / h; b *= szel / h; kint = true; }
    const q = a * a + b * b + C * C, D = Math.sqrt(Math.max(0, C ** 4 - q * (C * C - 1))), t = (C * C + (hatul ? D : -D)) / q, x = t * a, f = t * b, d = t * C - C, [c, s, cb, sb] = F, y = f * sb + d * cb, Z = f * cb - d * sb;
    return { n: [x * c - y * s, x * s + y * c, Z], kint };
  };
  const hossz = v => Math.hypot(...v), egys = v => { const h = hossz(v) || 1; return v.map(q => q / h); };
  // Egy térképi hely iránya a buborék falán. A fejben szóló hang beljebb látszik.
  const iranya = (x, y, z) => { const p = KH.terben(x, y, z), h = hossz(p); return h < .01 ? [0, 0, 0] : p.map(v => v / Math.max(h, .3)); };
  const ures = () => { const w = R.w, h = R.h; ox = w / 2; const fent = innerHeight < 560 ? 8 : 22, lent = innerHeight < 560 ? 6 : 40; oy = fent + (h - fent - lent) / 2; RB = Math.max(56, Math.min(w / 2 - 34, (h - fent - lent) / 2 - 12) / 1.05); F = cf(); };

  // Forgatás közben kisebb felbontású a figura, megállva éles.
  let gyors = false, gyorsOra; const forogva = () => { gyors = true; clearTimeout(gyorsOra); gyorsOra = setTimeout(() => { gyors = false; R.kell = true; }, 140); };

  // ---- Tartalék figura arra az esetre, ha a videokártya nem elérhető: gömbök és hengerek, hátulról előre rajzolva
  const TEST = '#74868e', NADRAG = '#53626a', BOR = '#aebcbf', RESZ = [];
  const resz = (a, b, ra, rb, szin) => RESZ.push([a, b, ra, rb, szin]);
  resz([0, 0, 0], [0, .004, -.035], .094, .078, BOR); resz([0, .092, -.012], [0, .1, -.018], .016, .018, BOR); resz([0, 0, -.09], [0, 0, -.15], .034, .04, BOR);
  resz([0, 0, -.235], [0, 0, -.42], .1, .078, TEST); resz([-.1, 0, -.2], [.1, 0, -.2], .046, .046, TEST); resz([-.04, 0, -.45], [.04, 0, -.45], .076, .076, NADRAG);
  for (const o of [-1, 1]) {
    resz([o * .135, 0, -.205], [o * .17, .005, -.345], .038, .03, TEST); resz([o * .17, .005, -.345], [o * .165, .045, -.47], .03, .024, TEST); resz([o * .164, .055, -.5], [o * .162, .065, -.52], .026, .02, BOR);
    resz([o * .05, 0, -.47], [o * .062, .004, -.62], .056, .042, NADRAG); resz([o * .062, .004, -.62], [o * .066, -.008, -.755], .04, .028, NADRAG); resz([o * .066, -.012, -.778], [o * .072, .058, -.784], .024, .02, '#e2b877');
    resz([o * .086, 0, 0], [o * .118, 0, 0], .044, .04, '#e2b877');
  }
  const vilagos = (h, m) => { const n = parseInt(h.slice(1), 16), c = i => Math.round(KH.fog((n >> i & 255) * m, 0, 255)); return `rgb(${c(16)},${c(8)},${c(0)})`; };
  const henger = ([a, b, ra, rb, szin]) => {
    const [x, y, , k] = kep(a), [u, v, , l] = kep(b), p = ra * k * RB, q = rb * l * RB, h = Math.hypot(u - x, v - y), sz = Math.atan2(v - y, u - x);
    G.beginPath(); if (h < Math.abs(p - q) + .5) { const n = p > q ? [x, y, p] : [u, v, q]; G.arc(n[0], n[1], n[2], 0, 7); } else { const e = Math.acos(KH.fog((p - q) / h, -1, 1)); G.arc(x, y, p, sz + e, sz - e + 2 * Math.PI); G.arc(u, v, q, sz - e, sz + e); } G.closePath();
    // A fény balról fentről jön.
    const mx = (x + u) / 2, my = (y + v) / 2, m = Math.max(p, q), hosszu = h > m * .9;
    let g; if (hosszu) { let nx = -Math.sin(sz), ny = Math.cos(sz); if (nx * -.55 + ny * -.83 < 0) { nx = -nx; ny = -ny; } g = G.createLinearGradient(mx + nx * m, my + ny * m, mx - nx * m, my - ny * m); } else g = G.createRadialGradient(mx - m * .35, my - m * .5, m * .1, mx, my, m * 1.25);
    g.addColorStop(0, vilagos(szin, 1.22)); g.addColorStop(.45, szin); g.addColorStop(1, vilagos(szin, .58)); G.fillStyle = g; G.fill();
  };
  const figura = () => {
    const l = RESZ.map(r => [r, kep(r[0].map((v, i) => (v + r[1][i]) / 2))[2]]).sort((a, b) => b[1] - a[1]), pant = Array.from({ length: 19 }, (_, i) => { const f = (i * 10 - 90) * FOK; return kep([Math.sin(f) * .112, 0, Math.cos(f) * .112]); }), sav = () => { G.beginPath(); pant.forEach(([x, y], i) => G[i ? 'lineTo' : 'moveTo'](x, y)); G.lineCap = 'round'; G.strokeStyle = '#e6ebe9'; G.lineWidth = .024 * RB; G.stroke(); };
    const [ax, ay, , ak] = kep([0, 0, PADLO]); G.save(); G.translate(ax, ay); G.scale(1, Math.max(.06, Math.abs(F[3]))); const g = G.createRadialGradient(0, 0, 0, 0, 0, .2 * RB * ak); g.addColorStop(0, 'rgba(0,0,0,.5)'); g.addColorStop(1, 'rgba(0,0,0,0)'); G.fillStyle = g; G.beginPath(); G.arc(0, 0, .2 * RB * ak, 0, 7); G.fill(); G.restore();
    const m = 1.8 * RB, c = FIGURA.kep('buborek', K.fordul, K.billen, m * R.d * (gyors ? .5 : 1), { lat: .9, gyors }); if (c) return G.drawImage(c, ox - m / 2, oy - m / 2, m, m);
    if (F[3] < 0) sav();
    for (const [r] of l) { henger(r); if (r === RESZ[0] && F[2] * F[0] < .25) for (const o of [-1, 1]) { const [x, y, d, k] = kep([o * .034, .087, .008]); if (d < kep([0, 0, 0])[2] - .02) { G.fillStyle = '#12181b'; G.beginPath(); G.ellipse(x, y, .009 * RB * k, .015 * RB * k, 0, 0, 7); G.fill(); } } }
    if (F[3] >= 0) sav();
  };

  // ---- Az üveg: szélességi és hosszúsági körök, elöl erősebben, hátul halványan
  const vonalak = [];
  for (let i = 0; i < 180; i += 30) vonalak.push([.5, Array.from({ length: 73 }, (_, j) => { const e = j * 5 * FOK, a = i * FOK; return [Math.sin(a) * Math.cos(e), Math.cos(a) * Math.cos(e), Math.sin(e)]; })]);
  for (const e of [-60, -30, 0, 30, 60]) vonalak.push([e ? .5 : 1.5, Array.from({ length: 73 }, (_, j) => { const a = j * 5 * FOK, c = Math.cos(e * FOK); return [Math.sin(a) * c, Math.cos(a) * c, Math.sin(e * FOK)]; })]);
  const huzal = (pontok, elol, hatul, v, h = v) => { // két menetben: ami hátul van, és ami elöl
    const p = pontok.map(kep); for (const [szin, vast, jo] of [[hatul, h, d => d >= 0], [elol, v, d => d < 0]]) { if (!szin) continue; G.strokeStyle = szin; G.lineWidth = vast; G.beginPath(); let toll = false; for (let i = 0; i < p.length; i++) { if (jo(p[i][2])) { toll ? G.lineTo(p[i][0], p[i][1]) : (i && G.moveTo(p[i - 1][0], p[i - 1][1]), G[i ? 'lineTo' : 'moveTo'](p[i][0], p[i][1])); toll = true; } else { if (toll) G.lineTo(p[i][0], p[i][1]); toll = false; } } G.stroke(); }
  };
  // A hártya színei: a szélén szivárványosan játszik. Külön képre kerül, mert lassú volna minden képkockán újraszámolni.
  let hart = null; const hartya = r => {
    const m = Math.round(r * 2.08 * R.d); if (hart?.m === m) return hart.c; const c = document.createElement('canvas'); c.width = c.height = m; const g = c.getContext('2d'), kep = g.createImageData(m, m), d = kep.data, o = m / 2, rr = r * R.d;
    for (let y = 0, i = 0; y < m; y++) for (let x = 0; x < m; x++, i += 4) {
      const dx = (x - o) / rr, dy = (y - o) / rr, h = Math.hypot(dx, dy); if (h >= 1) continue; const v = 1 / Math.max(.09, Math.sqrt(1 - h * h)), a = Math.atan2(dy, dx), f = v * 1.5 + Math.sin(a * 2 + 1) * .9 + Math.sin(a * 3 - .6 + h * 3) * .55; // vastagság: lefelé vastagabb, kicsit hullámzik
      d[i] = 150 + 105 * Math.cos(f); d[i + 1] = 165 + 90 * Math.cos(f + 2.2); d[i + 2] = 185 + 70 * Math.cos(f + 4.1); d[i + 3] = 150 * h ** 7 * Math.min(1, (1 - h) * rr / 1.5);
    }
    g.putImageData(kep, 0, 0); hart = { m, c }; return c;
  };
  const uveg = hatso => {
    const r = RB * C / Math.sqrt(C * C - 1);
    if (hatso) {
      let g = G.createRadialGradient(ox, oy, r * .3, ox, oy, r); g.addColorStop(0, 'rgba(120,140,150,.03)'); g.addColorStop(.8, 'rgba(130,160,175,.09)'); g.addColorStop(1, 'rgba(190,215,230,.24)'); G.fillStyle = g; G.beginPath(); G.arc(ox, oy, r, 0, 7); G.fill();
      G.drawImage(hartya(r), ox - r * 1.04, oy - r * 1.04, r * 2.08, r * 2.08);
      const padlo = Array.from({ length: 49 }, (_, i) => { const a = i * 7.5 * FOK; return kep([Math.sin(a) * .6, Math.cos(a) * .6, PADLO]); }); G.beginPath(); padlo.forEach(([x, y], i) => G[i ? 'lineTo' : 'moveTo'](x, y)); G.closePath(); G.fillStyle = 'rgba(150,178,188,.13)'; G.fill(); G.strokeStyle = 'rgba(190,212,218,.35)'; G.lineWidth = 1; G.stroke();
      for (const [e, p] of vonalak) huzal(p, null, `rgba(170,196,204,${e > 1 ? .24 : .07})`, 1, 1);
      return;
    }
    for (const [e, p] of vonalak) huzal(p, `rgba(200,222,228,${e > 1 ? .42 : .1})`, null, e > 1 ? 1.4 : 1);
    G.strokeStyle = 'rgba(214,232,238,.5)'; G.lineWidth = 1.2; G.beginPath(); G.arc(ox, oy, r, 0, 7); G.stroke();
    // Egy négyosztatú ablak tükröződik benne, lent halványan fejjel lefelé is.
    const ablakot = (a0, a1, r0, r1, ero) => { G.fillStyle = `rgba(255,255,255,${ero})`; for (const [i, j] of [[0, 0], [1, 0], [0, 1], [1, 1]]) { const p = a0 + (a1 - a0) * (i * .53), q = p + (a1 - a0) * .47, b = r0 + (r1 - r0) * (j * .54), k = b + (r1 - r0) * .46; G.beginPath(); G.arc(ox, oy, r * k, p, q); G.arc(ox, oy, r * b, q, p, true); G.closePath(); G.fill(); } };
    ablakot(3.72, 4.2, .74, .92, .3); ablakot(.72, .98, .82, .92, .13);
  };
  const feliratok = elol => { G.font = '600 13.5px SofiaC'; G.textAlign = 'center'; G.textBaseline = 'middle'; for (const [n, v] of [['elöl', [0, 1.1, 0]], ['hátul', [0, -1.1, 0]], ['jobb', [1.1, 0, 0]], ['bal', [-1.1, 0, 0]], ['fent', [0, 0, 1.08]], ['lent', [0, 0, -1.08]]]) { const [x, y, d] = kep(v); if (d < 0 !== elol) continue; const w = G.measureText(n).width + 10; G.globalAlpha = elol ? 1 : .5; G.fillStyle = 'rgba(27,31,33,.72)'; G.beginPath(); G.roundRect(x - w / 2, y - 9, w, 18, 4); G.fill(); G.fillStyle = '#d3dad6'; G.fillText(n, x, y + .5); } G.globalAlpha = 1; G.textBaseline = 'alphabetic'; };

  // ---- A kijelölt hang útja és a rajta lévő pontok
  const palya = (s, t) => {
    const m = resze(s).m, b = m[m.mod]; let l = null;
    if (m.mod === 'kor' || m.mod === 'leng') l = Array.from({ length: 97 }, (_, i) => KH.mozog({ ...m, faz: 0, [m.mod]: { ...b, per: 1, utem: 0 } }, i / 96, 0, q => q, 1, null));
    if (m.mod === 'pont' && b.p.length > 1 && !b.ugrik) { const n = b.vissza ? b.p.length - 1 : b.p.length; l = Array.from({ length: n * 20 + 1 }, (_, i) => KH.mozog({ ...m, faz: 0, pont: { ...b, per: 1, utem: 0 } }, i / 20, 0, q => q, 1, null)); }
    if (m.mod === 'rajz') { l = (R.rajz || b.p).map(q => [q[0], q[1], q[2] ?? m.mag]); if (!R.rajz && !b.vissza && l.length > 2) l.push(l[0]); }
    if (l?.length > 1) { G.lineCap = G.lineJoin = 'round'; if (m.mod !== 'rajz') G.setLineDash([8, 6]); G.globalAlpha = .35; huzal(l.map(q => iranya(...q)), null, s.szin, 2); G.globalAlpha = 1; huzal(l.map(q => iranya(...q)), s.szin, null, 2.5); G.setLineDash([]); }
    if (m.mod === 'pont') b.p.forEach((q, i) => { const [x, y, d] = kep(iranya(q[0], q[1], q[2] ?? m.mag)); G.globalAlpha = d > 0 ? .55 : 1; kor(x, y, 12); G.fillStyle = '#121516'; G.fill(); G.lineWidth = 2; G.strokeStyle = s.szin; G.stroke(); G.fillStyle = '#e6ebe9'; G.font = '650 13.5px SofiaC'; G.textAlign = 'center'; G.fillText(i + 1, x, y + 5); G.globalAlpha = 1; });
  };

  const rajzol = () => {
    const t = most(), d = R.d; ures(); G.setTransform(d, 0, 0, d, 0, 0); G.clearRect(0, 0, R.w, R.h); R.hely = [];
    const minden = egysegek(A.savok), kivalt = q => q.some(s => kiv.has(s.id)), s1 = minden.filter(kivalt), epit = s1.length && ['pont', 'rajz', 'tobb'].includes(resze(s1[0][0]).m.mod), m0 = KH.fog(RB * .066, 14, 21), l = [];
    for (const tagok of minden) {
      const k = kivalt(tagok), szol = tagok.filter(s => M.hallik(s)), ido = szol.some(s => KH.szol(s, t)), ero = M.halad ? Math.max(0, ...szol.filter(s => KH.szol(s, t)).map(s => M.szint(s, t))) : 0;
      M.hely(tagok, t, A.kor).pontok.forEach((e, i) => { const n = iranya(e.x, e.y, e.z), tav = Math.hypot(...KH.terben(e.x, e.y, e.z)); l.push({ tagok, k, i, n, tav, p: kep(n), hang: ero * e.a, halvany: !szol.length ? .25 : e.a < .15 || !ido || (epit && !k) ? .4 : 1 }); });
    }
    l.sort((a, b) => b.p[2] - a.p[2] || a.k - b.k);
    const rak = e => {
      const [p, q, dm, kk] = e.p, r = m0 * kk * (1.14 - .06 * Math.min(4.6, e.tav)) * (e.k ? 1.12 : 1), sok = e.tagok.length > 4 ? e.tagok.slice(0, 3) : e.tagok, fel = sok.length > 1 ? r * (.35 + .78 * (sok.length + (sok.length < e.tagok.length))) : r;
      R.hely.push({ tagok: e.tagok, i: e.i, p, q, fel, r, d: dm, n: e.n });
      if (e.k && s1.length < 4) { // vonal a fejtől, és ív a fülmagasságtól a hangig
        const s = e.tagok[0], [hx, hy] = kep([0, 0, 0]); G.globalAlpha = .55 * e.halvany; G.strokeStyle = s.szin; G.lineWidth = 1.5; G.beginPath(); G.moveTo(hx, hy); G.lineTo(p, q); G.stroke();
        const vz = Math.hypot(e.n[0], e.n[1]), el = Math.atan2(e.n[2], vz); if (vz > .03 && Math.abs(el) > .05) { G.globalAlpha = .8 * e.halvany; G.setLineDash([3, 4]); huzal(Array.from({ length: 15 }, (_, j) => { const f = el * j / 14; return [e.n[0] / vz * Math.cos(f), e.n[1] / vz * Math.cos(f), Math.sin(f)]; }), s.szin, s.szin, 1.8); G.setLineDash([]); }
      }
      if (e.hang > .02 && A.terhat) { G.strokeStyle = e.tagok[0].szin; G.lineWidth = 2; for (let j = 0; j < 3; j++) { const f = (t * 1.1 + j / 3) % 1, n = 4 + f * 30 * (.4 + e.hang); G.globalAlpha = (1 - f) * e.hang * (dm > 0 ? .5 : .9); G.beginPath(); G.roundRect(p - fel - n, q - r - n, 2 * (fel + n), 2 * (r + n), r + n); G.stroke(); } }
      G.globalAlpha = e.halvany * (dm > 0 ? e.k ? .85 : .62 : 1); jelveny(p, q, r, fel, sok, e.tagok.length - sok.length, e.k);
      if (e.k && s1.length < 6 && e.i === 0) { const n = nevuk(e.tagok); G.font = '650 14px SofiaC'; const w = G.measureText(n).width + 14, ly = q - r - 31 < 4 ? q + r + 9 : q - r - 31; G.globalAlpha = 1; G.fillStyle = '#e6ebe9'; G.beginPath(); G.roundRect(p - w / 2, ly, w, 22, 5); G.fill(); G.fillStyle = '#12181b'; G.textAlign = 'center'; G.fillText(n, p, ly + 16); }
      G.globalAlpha = 1;
    };
    uveg(true); feliratok(false); for (const e of l) if (e.p[2] > .02) rak(e);
    figura(); uveg(false); for (const q of s1.slice(0, 4).reverse()) palya(q[0], t);
    feliratok(true); for (const e of l) if (e.p[2] <= .02) rak(e);
    // Amelyik legelöl van, azt fogja meg az ujj először.
    R.hely.reverse();
  };

  // ---- Húzás a buborék falán
  // Elforgatja a v irányt úgy, ahogy az a irányból b lett.
  const forgat = (v, a, b) => { const k = [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], s = hossz(k), c = a[0] * b[0] + a[1] * b[1] + a[2] * b[2]; if (s < 1e-6) return v; const u = k.map(q => q / s), kv = u[0] * v[0] + u[1] * v[1] + u[2] * v[2], x = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]; return v.map((q, i) => q * c + x[i] * s + u[i] * kv * (1 - c)); };
  const kerek3 = l => l.map(v => Math.round(v * 1e5) / 1e5);
  const pontja = (x, y, z, a, b) => { const p = KH.terben(x, y, z), h = Math.max(.3, hossz(p)); return kerek3(KH.terkepre(forgat(hossz(p) < .01 ? a : p.map(v => v / hossz(p)), a, b).map(v => v * h))); };
  const falon = (n, tav) => kerek3(KH.terkepre(n.map(v => v * tav)));
  const tavja = m => { const p = m.mod === 'all' || !m[m.mod]?.r ? KH.terben(m.x, m.y, m.mag) : [KH.meter(m[m.mod].r), 0, m.mag]; return KH.fog(hossz(p), .3, KH.SZEL); };
  let h = null;
  const le = (e, p, q) => {
    const s = elso(), m = s && resze(s).m, rajta = falra(p, q, false), alap = { id: e.pointerId, p, q, p0: p, q0: q };
    if (m && m.mod === 'pont') { const i = m.pont.p.findIndex(a => { const [x, y] = kep(iranya(a[0], a[1], a[2] ?? m.mag)); return Math.hypot(x - p, y - q) < 22; }); if (i >= 0) { const a = m.pont.p[i]; return h = { ...alap, fajta: 'pont', i, hatul: kep(iranya(a[0], a[1], a[2] ?? m.mag))[2] > 0 }; } }
    const jel = R.hely.filter(v => Math.hypot(Math.max(0, Math.abs(v.p - p) - v.fel + v.r), v.q - q) < v.r + 7).sort((a, b) => b.tagok.some(o => kiv.has(o.id)) - a.tagok.some(o => kiv.has(o.id)) || a.d - b.d)[0], sajat = jel?.tagok.some(o => kiv.has(o.id));
    if (jel && sajat && m.mod === 'tobb' && m.tobb.p.length) return h = { ...alap, fajta: 'pont', i: jel.i, hatul: jel.d > 0 };
    if (jel && (sajat || !m || !['pont', 'rajz', 'tobb'].includes(m.mod))) { if (!sajat) { kiv.clear(); jel.tagok.forEach(o => kiv.add(o.id)); frissit(); } return h = { ...alap, fajta: 'hang', hatul: jel.d > 0, n: falra(jel.p, jel.q, jel.d > 0).n }; }
    if (m?.mod === 'rajz' && !rajta.kint) { R.rajz = [falon(rajta.n, tavja(m))]; return h = { ...alap, fajta: 'rajz', hatul: false }; }
    h = { ...alap, fajta: 'forog', kint: rajta.kint };
  };
  // Aki a buborék szélén túlra húz, és visszajön, az átcsúszott a másik oldalra.
  const falon2 = (p, q) => { const f = falra(p, q, h.hatul); if (h.kint && !f.kint) { h.hatul = !h.hatul; h.kint = false; return falra(p, q, h.hatul).n; } h.kint = f.kint; return f.n; };
  const mozdul = (e, p, q) => {
    if (!h || h.id !== e.pointerId) return; if (!h.mar && Math.hypot(p - h.p0, q - h.q0) < 6) return; h.mar = true; R.kell = true;
    if (h.fajta === 'forog') { K.fordul = (K.fordul + (p - h.p) / RB * 57 + 540) % 360 - 180; K.billen = KH.fog(K.billen + (q - h.q) / RB * 57, -80, 80); h.p = p; h.q = q; return forgatok(); }
    const n = falon2(p, q);
    if (h.fajta === 'rajz') { const f = falon(n, tavja(resze(elso()).m)), u = R.rajz.at(-1); if (hossz(KH.terben(...f).map((v, i) => v - KH.terben(...u)[i])) > .05) R.rajz.push(f); return; }
    if (h.fajta === 'pont') return alk('phuz', m => { const b = pontos(m); if (b?.p[h.i]) b.p = b.p.map((a, j) => { if (j !== h.i) return a; const D = KH.fog(hossz(KH.terben(a[0], a[1], a[2] ?? m.mag)), .3, KH.SZEL); return falon(n, D); }); });
    const a = h.n; h.n = n;
    alk('huz', m => {
      if (m.mod === 'all') [m.x, m.y, m.mag] = pontja(m.x, m.y, m.mag, a, n);
      const b = m[m.mod]; if (b?.p) b.p = b.p.map(v => pontja(v[0], v[1], v[2] ?? m.mag, a, n));
      if (m.mod === 'kor' || m.mod === 'leng') { // a kör együtt fordul, és följebb vagy lejjebb csúszik a falon
        const k = m.mod === 'kor' ? 'kezd' : 'kozep'; if (Math.hypot(a[0], a[1]) > .08 && Math.hypot(n[0], n[1]) > .08) b[k] += KH.szog(n[0], n[1]) - KH.szog(a[0], a[1]);
        const D = tavja(m), el = KH.fog(Math.atan2(m.mag, KH.meter(b.r)) + (b.dol > 20 ? 0 : Math.asin(KH.fog(n[2], -1, 1)) - Math.asin(KH.fog(a[2], -1, 1))), -1.4, 1.4); b.r = KH.fog(KH.egyseg(D * Math.cos(el)), .05, 1); m.mag = D * Math.sin(el);
      }
    });
  };
  const fel = e => {
    if (!h || h.id !== e.pointerId) return; const g = h; h = null; const s = elso(), m = s && resze(s).m;
    if (g.fajta === 'rajz') {
      let p = R.rajz; R.rajz = null; R.kell = true; if (p.length < 4) return; for (let k = 0; k < 2; k++) p = p.map((a, i) => { const x = p[i - 1] || a, y = p[i + 1] || a; return a.map((v, j) => (x[j] + 2 * v + y[j]) / 4); });
      p = p.map(kerek3); const a = KH.terben(...p[0]), b = KH.terben(...p.at(-1)), D = tavja(m); alk('', o => { o.rajz.p = p; o.rajz.vissza = hossz(a.map((v, i) => v - b[i])) > D * .7; }); panel();
    } else if (g.fajta === 'pont' && !g.mar) {
      if (m.mod === 'tobb' && m.tobb.p.length < 2) uzen('Egy helynek maradnia kell.'); else { alk('', o => { const b = pontos(o); if (b) b.p = b.p.filter((_, i) => i !== g.i); }); panel(); }
    } else if (g.fajta === 'forog' && !g.mar && !g.kint && s) { // koppintás a buborékra: ide kerül
      const n = falra(g.p0, g.q0, false).n;
      if (m.mod === 'all') alk('', o => { [o.x, o.y, o.mag] = falon(n, tavja(o)); });
      if (pontos(m)) { if (m.mod === 'tobb' && m.tobb.p.length >= HELYEK) uzen(`Legfeljebb ${HELYEK} helyről szólhat egyszerre.`); else alk('', o => { const b = pontos(o); if (!b) return; if (o.mod === 'pont' && !b.p.length) o.gomb = true; b.p = [...b.p, falon(n, tavja({ ...o, mod: 'all' }))]; }); }
      panel();
    } else if (g.mar && g.fajta !== 'forog') panel();
    T.kulcs = ''; R.kell = true;
  };

  // ---- A buborék két csúszkája
  const forgatok = () => { forogva(); for (const [id, v] of [['gfordul', K.fordul], ['gbillen', K.billen]]) { const i = $('#' + id); if (!i) return; i.value = v; teli(i); i.previousElementSibling.textContent = `${Math.round(v)}°`; } };
  const valt2 = be => { N.nezet = be ? 'bubor' : 'felul'; LS.set('korhang-nezet', N.nezet); if (be) N.eszkoz = 'kez'; document.body.classList.toggle('bubor', be); eszkozok(); if (elso()) panel(); requestAnimationFrame(meret); };
  const indul = () => {
    $('#forgat').innerHTML = `<label class="csuszka"><span>Forgatás</span><output></output><input type="range" id="gfordul" min="-180" max="180" step="1" aria-label="A buborék forgatása"></label><label class="csuszka"><span>Fentről, lentről</span><output></output><input type="range" id="gbillen" min="-80" max="80" step="1" aria-label="Fentről vagy lentről nézed"></label><button class="kerek" id="galap" aria-label="Alaphelyzet">${ikon('vissza', 20)}</button>`;
    $('#forgat').addEventListener('input', e => { K[e.target.id === 'gfordul' ? 'fordul' : 'billen'] = +e.target.value; forgatok(); R.kell = true; }); $('#galap').onclick = () => { K.fordul = -24; K.billen = 16; forgatok(); R.kell = true; };
    forgatok();
  };
  return { K, rajzol, le, mozdul, fel, forgatok, indul, valt: valt2, be: () => N.nezet === 'bubor', tavja, get h() { return h; }, kep, iranya, falra };
})();
