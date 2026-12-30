// Térfaragó: a hangmotor. Ugyanaz a felépítés szól élőben és a kész zene mentésekor.
const SR = 48000;
const dB = v => 10 ** (v / 20);

class Motor {
  constructor() {
    this.hangok = new Map(); this.halad = false; this.itt = 0; this.menetek = []; this.elo = new Map(); this.helyezok = new Map();
    this.hurok = null; this.vege = () => {};
  }
  indit() {
    if (!this.ctx) {
      this.ctx = new AudioContext({ sampleRate: SR, latencyHint: 'playback' });
      this.asztal = this.asztalt(this.ctx, this.allas.terem);
      // Élőben csúcsvédő van a végén; a kész zenénél ezt a Blood-mag intézi.
      const v = this.vegfok = new DynamicsCompressorNode(this.ctx, { threshold: -4, knee: 4, ratio: 20, attack: .002, release: .14 });
      this.asztal.ered.gain.value = .9; this.asztal.ered.connect(v).connect(this.ctx.destination);
      const o = new ChannelSplitterNode(this.ctx, { numberOfOutputs: 2 }); v.connect(o); this.fulek = [0, 1].map(i => { const a = new AnalyserNode(this.ctx, { fftSize: 1024 }); o.connect(a, i); return a; }); this.csucs = [0, 0];
    }
    if (this.ctx.state !== 'running') this.ctx.resume();
    return this.ctx;
  }

  // Mennyi jut a bal és a jobb fülbe: 0 = csend (−48 dB), 1 = tele.
  kimenet() {
    if (!this.halad || !this.fulek) return null; const t = this.minta ||= new Float32Array(1024);
    return this.fulek.map((a, i) => { a.getFloatTimeDomainData(t); let m = 1e-5; for (const v of t) { const x = v < 0 ? -v : v; if (x > m) m = x; } return this.csucs[i] = Math.max(KH.fog(1 + 20 * Math.log10(m) / 48, 0, 1), this.csucs[i] - .025); });
  }

  // ---- Betöltés: a hosszú csendeket kihagyja, így negyedannyi memória is elég.
  async old(id, adat, szorzo = 1) {
    const b = await new OfflineAudioContext(1, 1, SR).decodeAudioData(adat);
    const cs = Math.min(2, b.numberOfChannels), n = b.length, L = b.getChannelData(0), R = cs > 1 ? b.getChannelData(1) : null;
    const h = SR / 40, k = Math.ceil(n / h), csucs = new Float32Array(k);
    for (const c of R ? [L, R] : [L]) KH.csucsok(c, h, csucs);
    const darabok = [], kuszob = 6e-4;
    for (let i = 0; i < k; i++) {
      if (csucs[i] < kuszob) continue;
      let j = i, csend = 0;
      while (j < k && csend < 32) csend = csucs[j++] < kuszob ? csend + 1 : 0;
      const a = Math.max(0, (i - 2) * h), v = Math.min(n, (j - csend + 3) * h), buf = new AudioBuffer({ length: v - a, numberOfChannels: cs, sampleRate: SR });
      for (let c = 0; c < cs; c++) buf.copyToChannel(b.getChannelData(c).subarray(a, v), c);
      darabok.push({ t: a / SR, buf }); i = j;
    }
    // Az idővonal klipjei: ahol a szünet rövid, ott egyben marad.
    const klip = []; for (const { t, buf } of darabok) { const u = klip.at(-1); if (u && t - u[1] < .7) u[1] = t + buf.duration; else klip.push([t, t + buf.duration]); }
    this.hangok.set(id, { cs, darabok, csucs, klip, szorzo, hossz: n / SR });
    return n / SR;
  }

  // ---- A keverőasztal vége: visszhang, összefogás, csúcsvédelem
  asztalt(ctx, terem) {
    const be = ctx.createGain(), hiv = ctx.createGain(), conv = ctx.createConvolver(), ered = ctx.createGain();
    hiv.channelCount = 1; hiv.channelCountMode = 'explicit';
    conv.normalize = false; hiv.connect(conv).connect(be);
    const ir = Motor.visszhang(ctx, terem); if (ir) conv.buffer = ir;
    be.connect(ered);
    return { be, hiv, conv, ered };
  }
  static visszhang(ctx, fajta) {
    const T = { szoba: [.5, 9, .008], terem: [1.7, 4.6, .024], templom: [5, 1.35, .045], barlang: [3.6, 1.9, .09] }[fajta];
    if (!T) return null;
    const [mp, fogy, keses] = T, n = mp * SR | 0, ir = ctx.createBuffer(2, n + keses * SR | 0, SR);
    for (let c = 0; c < 2; c++) KH.tombbel('kh_visszhang', [ir.getChannelData(c)], c, fogy, keses * SR | 0);
    return ir;
  }

  // ---- Egy sáv útja: hangszín, visszhang, aztán a helyező, ami a térbe teszi.
  // Egy helyezőn egy sáv vagy egy egész csapat osztozik, és annyi pontból szól, ahány kell.
  savot(ctx, asztal, s) {
    const be = ctx.createGain(), hp = ctx.createBiquadFilter(), lp = ctx.createBiquadFilter(), mely = ctx.createBiquadFilter(), mag = ctx.createBiquadFilter();
    hp.type = 'highpass'; lp.type = 'lowpass'; mely.type = 'lowshelf'; mag.type = 'highshelf'; mely.frequency.value = 220; mag.frequency.value = 3200; hp.Q.value = lp.Q.value = .5;
    const szol = ctx.createGain(), vissz = ctx.createGain(), sik = ctx.createGain();
    be.connect(hp).connect(lp).connect(mely).connect(mag);
    mag.connect(szol); mag.connect(vissz).connect(asztal.hiv); mag.connect(sik).connect(asztal.be);
    const n = { be, hp, lp, mely, mag, szol, vissz, sik, forras: [], hova: null };
    szol.gain.value = vissz.gain.value = sik.gain.value = 0;
    this.szinez(n, s, 0, ctx.currentTime);
    return n;
  }
  // Kik szólnak egy helyről: a csapatok és az egyedül lévő sávok. Az első tag mozgása érvényes mindre.
  egysegek() {
    const e = new Map();
    for (const s of this.allas.savok) { if (!this.hangok.has(s.id)) continue; const k = s.csapat || s.id; e.has(k) ? e.get(k).push(s) : e.set(k, [s]); }
    return e;
  }
  // Hány pont kell: egy, kettő (széles vagy sztereó hang), vagy amennyi helyen egyszerre szól.
  fajta(tagok) {
    const tobb = Math.max(1, ...tagok[0].reszek.map(r => r.m.mod === 'tobb' ? r.m.tobb.p.length : 1)), sztereo = tagok.some(s => this.hangok.get(s.id).cs > 1), szel = Math.max(...tagok.map(s => s.szel));
    const tipus = tobb > 1 ? 'tobb' : sztereo ? 'sztereo' : szel > .02 ? 'szeles' : 'egy';
    return { tipus, szel, db: tipus === 'tobb' ? Math.max(tobb, szel > .02 ? 2 : 1) : tipus === 'egy' ? 1 : 2 };
  }
  helyezot(ctx, asztal, f, fej) {
    const be = ctx.createGain(), pg = [], pk = [], extra = [];
    for (let i = 0; i < f.db; i++) {
      const g = ctx.createGain(), p = new PannerNode(ctx, { panningModel: fej ? 'HRTF' : 'equalpower', distanceModel: 'linear', rolloffFactor: 0 });
      g.gain.value = 0; g.connect(p).connect(asztal.be); pg.push(g); pk.push(p);
    }
    if (f.tipus === 'sztereo') { const v = ctx.createChannelSplitter(2); be.channelCount = 2; be.channelCountMode = 'explicit'; be.connect(v); v.connect(pg[0], 0); v.connect(pg[1], 1); extra.push(v); }
    else {
      be.channelCount = 1; be.channelCountMode = 'explicit'; be.connect(pg[0]);
      // Mono hang kiszélesítése: a másik oldalon egy hajszállal később szólal meg.
      if (f.tipus === 'szeles') { const k = ctx.createDelay(.05); k.delayTime.value = .013; be.connect(k).connect(pg[1]); extra.push(k); }
      else for (const g of pg.slice(1)) be.connect(g);
    }
    return { be, pg, pk, extra, tipus: f.tipus, db: f.db };
  }
  // A lassan változó beállítások: hangerő, hangszín.
  szinez(n, s, ido, most) {
    const h = this.hangok.get(s.id), t = (p, v) => ido ? p.setTargetAtTime(v, most, ido) : p.setValueAtTime(v, most);
    t(n.be.gain, this.hallik(s) ? h.szorzo * dB(s.ero) : 0);
    t(n.hp.frequency, 20 * (1200 / 20) ** s.vekony); t(n.lp.frequency, 20000 * (260 / 20000) ** s.tompa);
    t(n.mely.gain, s.mely); t(n.mag.gain, s.magas);
  }
  hallik(s) { const l = this.allas.savok; return !s.nema && (!l.some(e => e.szolo) || s.szolo); }

  // Hol szól egy egység egy pillanatban: pontok a térképen (a rajzhoz), és a pontok a térben a hangerejükkel.
  hely(tagok, t, kor, f) {
    const s = tagok[0], pontok = [], ter = [], par = f && f.tipus !== 'egy' && f.szel > .02 || f?.tipus === 'sztereo';
    let a = 0, g = 0, w = 0;
    for (const [x, y, z, suly] of KH.helyek(s, t, kor)) {
      const at = KH.atjut(s, kor.zona, x, y), [X, Y, Z] = KH.terben(x, y, z), e = KH.tavol(X, Y, Z) * (s.alap || 1);
      pontok.push({ x, y, z, a: at * Math.min(1, suly * 9) }); a += at * suly; g += e * suly; w += suly;
      ter.push({ X, Y, Z, g: at * e * suly });
    }
    let l = ter.map(p => ({ p: Math.hypot(p.X, p.Y, p.Z) < .12 ? [0, .12, -.05] : [p.X, p.Z, -p.Y], g: p.g }));
    if (par && ter.length === 1) {
      const { X, Y, Z, g } = ter[0], v = f.szel * 70 * FOK, r = q => [X * Math.cos(q) + Y * Math.sin(q), Z, -(Y * Math.cos(q) - X * Math.sin(q))], k = f.tipus === 'sztereo' ? 1 : .72;
      l = [{ p: r(-v), g: g * k }, { p: r(v), g: g * k }];
    }
    return { pontok, l, a: a / w, g: g / w };
  }
  // Egy sáv saját pillanata: szól-e, mennyi visszhangot kap, és a sima (nem térhatású) hangereje.
  sajat(s, t, h, terhat) {
    const szol = KH.szol(s, t) ? 1 : 0;
    return terhat ? [szol, szol * h.a * s.vissz * Math.min(1.4, h.g ** .4), 0] : [0, szol * s.vissz * .45, szol * .85];
  }

  // ---- Lejátszás
  get ido() {
    if (!this.halad) return this.itt;
    const most = this.ctx.currentTime - (this.ctx.outputLatency || 0);
    let m = this.menetek[0]; for (const e of this.menetek) if (e.c <= most) m = e;
    return Math.max(0, m.t + Math.max(0, most - m.c));
  }
  dalIdo(c) { let m = this.menetek[0]; for (const e of this.menetek) if (e.c <= c + 1e-6) m = e; return m.t + c - m.c; }
  jatszik(t = this.itt) {
    this.indit(); this.all(true);
    if (t >= this.allas.hossz - .05) t = this.hurok ? this.hurok[0] : 0;
    this.halad = true; const c = this.ctx.currentTime + .08;
    this.menetek = []; this.menet(c, t);
    this.ujraRajzol();
    clearInterval(this.ora); this.ora = setInterval(() => this.lep(), 40); this.lep();
  }
  // Egy menet: innen indul minden hang. Ismétlésnél a menetek pontosan egymásba érnek.
  menet(c, t) {
    const veg = this.hurok && t < this.hurok[1] - .05 ? this.hurok[1] : this.allas.hossz;
    this.menetek.push({ c, t, veg, cv: c + veg - t }); if (this.menetek.length > 3) this.menetek.shift();
    this.kotes(); for (const s of this.allas.savok) this.forrasok(s, this.menetek[this.menetek.length - 1], c);
  }
  forrasok(s, m, tol) {
    const n = this.csomo(s), h = this.hangok.get(s.id); if (!n) return;
    for (const d of h.darabok) {
      const a = Math.max(d.t, m.t + tol - m.c), v = Math.min(d.t + d.buf.duration, m.veg); if (v - a < .005) continue;
      const f = this.ctx.createBufferSource(); f.buffer = d.buf; f.connect(n.be);
      f.start(m.c + a - m.t, a - d.t, v - a); f.onended = () => { f.disconnect(); n.forras = n.forras.filter(e => e !== f); }; n.forras.push(f);
    }
  }
  csomo(s) {
    if (!this.hangok.has(s.id)) return null;
    let n = this.elo.get(s.id);
    if (!n) this.elo.set(s.id, n = this.savot(this.ctx, this.asztal, s));
    return n;
  }
  // Minden sávot a saját vagy a csapata helyezőjéhez köt. Ha más fajta kell (több pont, szélesebb hang), újat épít;
  // a hang közben megszakítás nélkül megy tovább.
  kotes() {
    const e = this.egysegek(), regi = [];
    for (const [k, tagok] of e) {
      const f = this.fajta(tagok); let h = this.helyezok.get(k);
      if (!h || h.tipus !== f.tipus || h.db !== f.db) { if (h) regi.push(h); this.helyezok.set(k, h = this.helyezot(this.ctx, this.asztal, f, this.allas.fej)); }
      h.f = f; h.tagok = tagok;
      for (const s of tagok) { const n = this.csomo(s); if (n.hova !== h) { n.szol.connect(h.be); const v = n.hova; n.hova = h; if (v) setTimeout(() => { try { n.szol.disconnect(v.be); } catch {} }, 60); } }
    }
    for (const [k, h] of this.helyezok) if (!e.has(k)) { regi.push(h); this.helyezok.delete(k); }
    const c = this.ctx.currentTime;
    for (const h of regi) {
      for (const g of h.pg) { const v = g.gain.value; g.gain.cancelScheduledValues(0); g.gain.setValueAtTime(v, c); g.gain.linearRampToValueAtTime(0, c + .04); }
      setTimeout(() => { for (const q of [h.be, ...h.pg, ...h.pk, ...h.extra]) q.disconnect(); }, 80);
    }
  }
  lep() {
    const c = this.ctx.currentTime, u = this.menetek[this.menetek.length - 1];
    if (c > u.cv - .3) {
      if (this.hurok && this.hurok[1] === u.veg) this.menet(u.cv, this.hurok[0]);
      else if (c >= u.cv + .05) { this.all(); this.itt = 0; this.vege(); return; }
    }
    // Rejtett ablakban ritkábban jut szóhoz, ezért olyankor jóval előre dolgozik.
    const eddig = c + (document.hidden ? 2.6 : .3), l = .02;
    if (this.kesz < c - .05) { this.kesz = c; this.ujra = true; }
    for (let k = this.kesz + l; k < eddig; k += l) { this.pont(k); this.kesz = k; }
  }
  // A helyek és hangerők beírása egy időpontra. Ami nem változik, azt nem írja újra.
  pont(c) {
    const t = this.dalIdo(c), { kor, terhat } = this.allas;
    const ir = (v, p, x) => {
      const r = v.get(p);
      if (!r || this.ujra) { p.setValueAtTime(r ? r.x : x, Math.max(c - .02, this.ctx.currentTime)); p.linearRampToValueAtTime(x, c); }
      else if (Math.abs(r.x - x) > 1e-5) { if (r.c < c - .025) p.setValueAtTime(r.x, c - .02); p.linearRampToValueAtTime(x, c); } else return;
      v.set(p, { x, c });
    };
    for (const h of this.helyezok.values()) {
      const e = this.hely(h.tagok, t, kor, h.f), v = h.irt ||= new Map();
      h.pk.forEach((p, i) => { const q = e.l[i]; if (q) { ir(v, p.positionX, q.p[0]); ir(v, p.positionY, q.p[1]); ir(v, p.positionZ, q.p[2]); } ir(v, h.pg[i].gain, q ? q.g : 0); });
      for (const s of h.tagok) { const n = this.elo.get(s.id); if (!n) continue; const w = n.irt ||= new Map(), [a, b, d] = this.sajat(s, t, e, terhat); ir(w, n.szol.gain, a); ir(w, n.vissz.gain, b); ir(w, n.sik.gain, d); }
    }
    this.ujra = false;
  }
  // Változtatás után a már beírt jövőt eldobja, és onnan újraszámolja.
  ujraRajzol() {
    if (!this.ctx) return;
    const c = this.ctx.currentTime, tisztit = (n, l) => { for (const p of l) { const x = p.value; p.cancelScheduledValues(0); p.setValueAtTime(x, c); n.irt?.set(p, { x, c }); } };
    for (const n of this.elo.values()) tisztit(n, [n.szol.gain, n.vissz.gain, n.sik.gain]);
    for (const h of this.helyezok.values()) tisztit(h, [...h.pg.map(g => g.gain), ...h.pk.flatMap(q => [q.positionX, q.positionY, q.positionZ])]);
    this.kesz = c;
  }
  valtozott() {
    if (!this.ctx) return;
    if (this.elo.size) this.kotes();
    for (const s of this.allas.savok) { const n = this.elo.get(s.id); if (n) this.szinez(n, s, .03, this.ctx.currentTime); }
    if (this.halad) { this.ujraRajzol(); this.lep(); }
  }
  elt(id) {
    const n = this.elo.get(id); if (!n) return;
    for (const f of n.forras) { f.onended = null; try { f.stop(); } catch {} f.disconnect(); }
    for (const e of [n.be, n.hp, n.lp, n.mely, n.mag, n.szol, n.vissz, n.sik]) e.disconnect();
    this.elo.delete(id);
  }
  // Más terem vagy fülhallgató–hangszóró váltás.
  asztalValt() {
    if (!this.ctx) return;
    this.asztal.conv.buffer = Motor.visszhang(this.ctx, this.allas.terem);
    for (const h of this.helyezok.values()) for (const p of h.pk) p.panningModel = this.allas.fej ? 'HRTF' : 'equalpower';
  }
  all(marad) {
    if (this.halad) this.itt = Math.min(this.ido, this.allas.hossz);
    this.halad = false; clearInterval(this.ora);
    for (const n of this.elo.values()) { for (const f of n.forras) { f.onended = null; try { f.stop(); } catch {} f.disconnect(); } n.forras = []; }
    if (!marad) this.menetek = [];
  }
  ugrik(t) { t = KH.fog(t, 0, this.allas.hossz); if (this.halad) this.jatszik(t); else this.itt = t; }
  szint(s, t) { const h = this.hangok.get(s.id); return h ? Math.min(1, (h.csucs[t * 40 | 0] || 0) * 1.15) : 0; }

  // ---- A kész zene kiszámolása
  // csak: ha egyetlen sáv kell belőle, a többi hallgat, de a helye ugyanaz marad.
  async kesziti(tol, ig, jelez, csak) {
    const hossz = Math.ceil((ig - tol + (this.allas.terem === 'szabad' ? .1 : 1.5)) * SR), ctx = new OfflineAudioContext(2, hossz, SR);
    const asztal = this.asztalt(ctx, this.allas.terem); asztal.ered.connect(ctx.destination);
    const db = Math.ceil((ig - tol) * 50) + 1, kor = this.allas.kor;
    const mp = (db - 1) / 50, sor = () => new Float32Array(db), terhat = this.allas.terhat;
    const ir = (q, v) => { q.cancelScheduledValues(0); if (v.every(e => e === v[0])) q.setValueAtTime(v[0], 0); else q.setValueCurveAtTime(v, 0, mp); };
    for (const osszes of this.egysegek().values()) {
      // Ha a csapat első tagja néma, a helye akkor is érvényes a többiekre.
      const tagok = osszes.filter(s => csak ? s === csak : this.hallik(s)); if (!tagok.length) continue;
      const f = this.fajta(osszes), h = this.helyezot(ctx, asztal, f, this.allas.fej), hol = h.pk.map(() => [sor(), sor(), sor(), sor()]), sav = tagok.map(s => ({ s, n: this.savot(ctx, asztal, s), g: [sor(), sor(), sor()] }));
      for (let i = 0; i < db; i++) {
        const t = tol + i / 50, e = this.hely(osszes, t, kor, f);
        hol.forEach((v, j) => { const q = e.l[j]; if (q) { v[0][i] = q.p[0]; v[1][i] = q.p[1]; v[2][i] = q.p[2]; v[3][i] = q.g; } else if (i) for (let k = 0; k < 3; k++) v[k][i] = v[k][i - 1]; });
        for (const q of sav) this.sajat(q.s, t, e, terhat).forEach((v, k) => q.g[k][i] = v);
      }
      h.pk.forEach((p, j) => { ir(p.positionX, hol[j][0]); ir(p.positionY, hol[j][1]); ir(p.positionZ, hol[j][2]); ir(h.pg[j].gain, hol[j][3]); });
      for (const { s, n, g } of sav) {
        ir(n.szol.gain, g[0]); ir(n.vissz.gain, g[1]); ir(n.sik.gain, g[2]); n.szol.connect(h.be);
        for (const d of this.hangok.get(s.id).darabok) {
          const a = Math.max(d.t, tol), v = Math.min(d.t + d.buf.duration, ig); if (v - a < .005) continue;
          const q = ctx.createBufferSource(); q.buffer = d.buf; q.connect(n.be); q.start(a - tol, a - d.t, v - a);
        }
      }
    }
    for (let t = 2; t < hossz / SR - .1; t += 2) ctx.suspend(t).then(() => { jelez(t * SR / hossz); return ctx.resume(); });
    return ctx.startRendering();
  }
}

// ---- Hangosság (LUFS), csúcsvédelem és WAV: a Blood-mag számolja
KH.lufs = (l, r) => KH.tombbel('kh_hangossag', [l, r, new Float64Array(l.length / 4800 | 0)]);
KH.hangosit = (l, r, szoroz, plafon = .89) => { KH.tombbel('kh_hangosit', [l, r, new Float32Array(l.length)], szoroz, plafon); };
KH.wav = (l, r) => { const ki = new Uint8Array(44 + l.length * 6); KH.tombbel('kh_wav', [l, r, ki]); return new Blob([ki], { type: 'audio/wav' }); };
// Darabonként ír fájlba, így a nagyon hosszú zene sem foglalja el a memóriát. fajta: mp3, ogg vagy wav.
KH.fajliro = async (fajta, mv = SR) => {
  const ki = []; let db = 0;
  if (fajta === 'wav') return {
    async ir(l, r) { ki.push(new Blob([await KH.wav(l, r).slice(44).arrayBuffer()])); db += l.length; },
    async vege() { const f = new DataView(await KH.wav(new Float32Array(1), new Float32Array(1)).slice(0, 44).arrayBuffer()); f.setUint32(4, 36 + db * 6, true); f.setUint32(40, db * 6, true); return new Blob([f, ...ki], { type: 'audio/wav' }); }
  };
  const k = await WasmMediaEncoder.createEncoder(fajta === 'mp3' ? 'audio/mpeg' : 'audio/ogg', await (await fetch(`kodolo/${fajta}.wasm`)).arrayBuffer());
  k.configure(fajta === 'mp3' ? { sampleRate: mv, channels: 2, bitrate: 320 } : { sampleRate: mv, channels: 2, vbrQuality: mv === SR ? 7 : 9 });
  return {
    async ir(l, r, jelez) { for (let i = 0; i < l.length; i += SR) { ki.push(k.encode([l.subarray(i, i + SR), r.subarray(i, i + SR)]).slice()); if (i % (SR * 8) === 0) { jelez?.(i / l.length); await new Promise(e => setTimeout(e)); } } },
    async vege() { ki.push(k.finalize().slice()); return new Blob(ki, { type: fajta === 'mp3' ? 'audio/mpeg' : 'audio/ogg' }); }
  };
};
KH.tomorit = async (l, r, fajta, jelez) => { const f = await KH.fajliro(fajta); await f.ir(l, r, jelez); return f.vege(); };
