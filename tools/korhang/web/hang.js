// Körhang: a hangmotor. Ugyanaz a felépítés szól élőben és a kész zene mentésekor.
const SR = 48000;
const dB = v => 10 ** (v / 20);

class Motor {
  constructor() {
    this.hangok = new Map(); this.halad = false; this.itt = 0; this.menetek = []; this.elo = new Map();
    this.hurok = null; this.vege = () => {};
  }
  indit() {
    if (!this.ctx) {
      this.ctx = new AudioContext({ sampleRate: SR, latencyHint: 'playback' });
      this.asztal = this.asztalt(this.ctx, this.allas.terem);
      // Élőben csúcsvédő van a végén; a kész zenénél ezt a Blood-mag intézi.
      const v = this.vegfok = new DynamicsCompressorNode(this.ctx, { threshold: -4, knee: 4, ratio: 20, attack: .002, release: .14 });
      this.asztal.ered.gain.value = .9; this.asztal.ered.connect(v).connect(this.ctx.destination);
    }
    if (this.ctx.state !== 'running') this.ctx.resume();
    return this.ctx;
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
    this.hangok.set(id, { cs, darabok, csucs, szorzo, hossz: n / SR });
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

  // ---- Egy sáv útja: hangszín, hangerő a helye szerint, térbeli hely, visszhang
  savot(ctx, asztal, s, terhat, fej) {
    const h = this.hangok.get(s.id), ket = h.cs > 1 || s.szel > .02;
    const be = ctx.createGain(), hp = ctx.createBiquadFilter(), lp = ctx.createBiquadFilter(), mely = ctx.createBiquadFilter(), mag = ctx.createBiquadFilter();
    hp.type = 'highpass'; lp.type = 'lowpass'; mely.type = 'lowshelf'; mag.type = 'highshelf'; mely.frequency.value = 220; mag.frequency.value = 3200; hp.Q.value = lp.Q.value = .5;
    const ter = ctx.createGain(), vissz = ctx.createGain(), sik = ctx.createGain();
    be.connect(hp).connect(lp).connect(mely).connect(mag);
    mag.connect(ter); mag.connect(vissz).connect(asztal.hiv); mag.connect(sik).connect(asztal.be);
    const pan = () => new PannerNode(ctx, { panningModel: fej ? 'HRTF' : 'equalpower', distanceModel: 'linear', rolloffFactor: 0 });
    const pk = [pan()]; pk[0].connect(asztal.be);
    let extra = [];
    if (ket) {
      const b = pan(); pk.push(b); b.connect(asztal.be);
      if (h.cs > 1) { const v = ctx.createChannelSplitter(2); ter.connect(v); v.connect(pk[0], 0); v.connect(b, 1); extra = [v]; }
      // Mono hang kiszélesítése: a másik oldalon egy hajszállal később szólal meg.
      else { const k = ctx.createDelay(.05), g = ctx.createGain(); k.delayTime.value = .013; g.gain.value = .8; ter.connect(pk[0]); ter.connect(k).connect(g).connect(b); extra = [k, g]; }
    } else ter.connect(pk[0]);
    const n = { be, hp, lp, mely, mag, ter, vissz, sik, pk, extra, ket, forras: [] };
    ter.gain.value = vissz.gain.value = sik.gain.value = 0;
    this.szinez(n, s, terhat, 0, ctx.currentTime);
    return n;
  }
  // A lassan változó beállítások: hangerő, hangszín.
  szinez(n, s, terhat, ido, most) {
    const h = this.hangok.get(s.id), t = (p, v) => ido ? p.setTargetAtTime(v, most, ido) : p.setValueAtTime(v, most);
    t(n.be.gain, this.hallik(s) ? h.szorzo * dB(s.ero) * (n.ket && h.cs < 2 ? .78 : 1) : 0);
    t(n.hp.frequency, 20 * (1200 / 20) ** s.vekony); t(n.lp.frequency, 20000 * (260 / 20000) ** s.tompa);
    t(n.mely.gain, s.mely); t(n.mag.gain, s.magas);
  }
  hallik(s) { const l = this.allas.savok; return !s.nema && (!l.some(e => e.szolo) || s.szolo); }

  // Egy pillanat minden értéke egy sávhoz: hely (egy vagy két pont) és hangerők.
  pillanat(s, t, kor, terhat, ket) {
    const szol = KH.szol(s, t) ? 1 : 0;
    if (!terhat) return { p: [[0, 0, -1], [0, 0, -1]], ter: 0, vissz: szol * s.vissz * .45, sik: szol * .85 };
    const h = KH.hol(s, t, kor), a = KH.atjut(s, kor.zona, h[0], h[1]) * szol, [x, y, z] = KH.terben(...h), g = KH.tavol(x, y, z) * (s.alap || 1);
    let v = Math.hypot(x, y, z) < .12 ? [[0, .12, -.05]] : [[x, z, -y]];
    if (ket) {
      const w = s.szel * 70 * FOK, r = f => [x * Math.cos(f) + y * Math.sin(f), z, -(y * Math.cos(f) - x * Math.sin(f))];
      v = [r(-w), r(w)];
    }
    return { p: v, ter: a * g, vissz: a * s.vissz * Math.min(1.4, g ** .4), sik: 0, x: h[0], y: h[1], a };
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
    this.kesz = this.ctx.currentTime; this.ujraRajzol(c);
    clearInterval(this.ora); this.ora = setInterval(() => this.lep(), 40); this.lep();
  }
  // Egy menet: innen indul minden hang. Ismétlésnél a menetek pontosan egymásba érnek.
  menet(c, t) {
    const veg = this.hurok && t < this.hurok[1] - .05 ? this.hurok[1] : this.allas.hossz;
    this.menetek.push({ c, t, veg, cv: c + veg - t }); if (this.menetek.length > 3) this.menetek.shift();
    for (const s of this.allas.savok) this.forrasok(s, this.menetek[this.menetek.length - 1], c);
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
    if (!n) this.elo.set(s.id, n = this.savot(this.ctx, this.asztal, s, this.allas.terhat, this.allas.fej));
    return n;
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
    const t = this.dalIdo(c), kor = this.allas.kor;
    for (const s of this.allas.savok) {
      const n = this.elo.get(s.id); if (!n) continue;
      const e = this.pillanat(s, t, kor, this.allas.terhat, n.ket), v = n.irt ||= new Map();
      const ir = (p, x) => {
        const r = v.get(p);
        if (!r || this.ujra) { p.setValueAtTime(r ? r.x : x, Math.max(c - .02, this.ctx.currentTime)); p.linearRampToValueAtTime(x, c); }
        else if (Math.abs(r.x - x) > 1e-5) { if (r.c < c - .025) p.setValueAtTime(r.x, c - .02); p.linearRampToValueAtTime(x, c); } else return;
        v.set(p, { x, c });
      };
      e.p.forEach((q, i) => { const p = n.pk[i]; if (!p) return; ir(p.positionX, q[0]); ir(p.positionY, q[1]); ir(p.positionZ, q[2]); });
      ir(n.ter.gain, e.ter); ir(n.vissz.gain, e.vissz); ir(n.sik.gain, e.sik);
    }
    this.ujra = false;
  }
  // Változtatás után a már beírt jövőt eldobja, és onnan újraszámolja.
  ujraRajzol(c = this.ctx.currentTime + .01) {
    if (!this.ctx) return;
    for (const n of this.elo.values()) for (const p of [n.ter.gain, n.vissz.gain, n.sik.gain, ...n.pk.flatMap(q => [q.positionX, q.positionY, q.positionZ])]) {
      const x = p.value; p.cancelScheduledValues(0); p.setValueAtTime(x, this.ctx.currentTime); n.irt?.set(p, { x, c: this.ctx.currentTime });
    }
    this.kesz = this.ctx.currentTime;
  }
  valtozott(savok = this.allas.savok) {
    if (!this.ctx) return;
    const c = this.ctx.currentTime;
    for (const s of savok) {
      let n = this.elo.get(s.id); if (!n) continue;
      const ket = this.hangok.get(s.id).cs > 1 || s.szel > .02;
      if (ket !== n.ket) {
        this.elt(s.id); n = this.csomo(s);
        if (this.halad) for (const m of this.menetek) if (m.cv > c) this.forrasok(s, m, Math.max(m.c, c + .02));
      }
    }
    for (const s of this.allas.savok) { const n = this.elo.get(s.id); if (n) this.szinez(n, s, this.allas.terhat, .03, c); }
    if (this.halad) { this.ujraRajzol(); this.lep(); }
  }
  elt(id) {
    const n = this.elo.get(id); if (!n) return;
    for (const f of n.forras) { f.onended = null; try { f.stop(); } catch {} f.disconnect(); }
    for (const e of [n.be, n.hp, n.lp, n.mely, n.mag, n.ter, n.vissz, n.sik, ...n.pk, ...n.extra]) e.disconnect();
    this.elo.delete(id);
  }
  // Más terem vagy fülhallgató–hangszóró váltás.
  asztalValt() {
    if (!this.ctx) return;
    this.asztal.conv.buffer = Motor.visszhang(this.ctx, this.allas.terem);
    for (const n of this.elo.values()) for (const p of n.pk) p.panningModel = this.allas.fej ? 'HRTF' : 'equalpower';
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
  async kesziti(tol, ig, jelez) {
    const hossz = Math.ceil((ig - tol + (this.allas.terem === 'szabad' ? .1 : 1.5)) * SR), ctx = new OfflineAudioContext(2, hossz, SR);
    const asztal = this.asztalt(ctx, this.allas.terem); asztal.ered.connect(ctx.destination);
    const db = Math.ceil((ig - tol) * 50) + 1, kor = this.allas.kor;
    for (const s of this.allas.savok) {
      if (!this.hangok.has(s.id) || !this.hallik(s)) continue;
      const n = this.savot(ctx, asztal, s, this.allas.terhat, this.allas.fej), sor = () => new Float32Array(db);
      const g = [sor(), sor(), sor()], p = n.pk.map(() => [sor(), sor(), sor()]);
      for (let i = 0; i < db; i++) {
        const e = this.pillanat(s, tol + i / 50, kor, this.allas.terhat, n.ket);
        g[0][i] = e.ter; g[1][i] = e.vissz; g[2][i] = e.sik; n.pk.forEach((_, j) => e.p[j].forEach((v, k) => p[j][k][i] = v));
      }
      const mp = (db - 1) / 50, ir = (q, v) => { if (v.every(e => e === v[0])) { q.cancelScheduledValues(0); q.setValueAtTime(v[0], 0); } else { q.cancelScheduledValues(0); q.setValueCurveAtTime(v, 0, mp); } };
      ir(n.ter.gain, g[0]); ir(n.vissz.gain, g[1]); ir(n.sik.gain, g[2]);
      n.pk.forEach((q, j) => { ir(q.positionX, p[j][0]); ir(q.positionY, p[j][1]); ir(q.positionZ, p[j][2]); });
      for (const d of this.hangok.get(s.id).darabok) {
        const a = Math.max(d.t, tol), v = Math.min(d.t + d.buf.duration, ig); if (v - a < .005) continue;
        const f = ctx.createBufferSource(); f.buffer = d.buf; f.connect(n.be); f.start(a - tol, a - d.t, v - a);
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
KH.tomorit = async (l, r, fajta, jelez) => {
  const k = await WasmMediaEncoder.createEncoder(fajta === 'mp3' ? 'audio/mpeg' : 'audio/ogg', await (await fetch(`kodolo/${fajta}.wasm`)).arrayBuffer());
  k.configure(fajta === 'mp3' ? { sampleRate: SR, channels: 2, bitrate: 320 } : { sampleRate: SR, channels: 2, vbrQuality: 7 });
  const ki = [], h = SR; for (let i = 0; i < l.length; i += h) { ki.push(k.encode([l.subarray(i, i + h), r.subarray(i, i + h)]).slice()); if (i % (h * 8) === 0) { jelez(i / l.length); await new Promise(e => setTimeout(e)); } }
  ki.push(k.finalize().slice()); return new Blob(ki, { type: fajta === 'mp3' ? 'audio/mpeg' : 'audio/ogg' });
};
