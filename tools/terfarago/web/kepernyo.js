// Térfaragó: mekkora a képernyő, és mi van kinyitva rajta.
// A program mindig fekve fut. Ha a telefon állva tartja, a felületet elforgatjuk, ezért a helyeket mindenhol innen kell kérdezni:
// a doboz() és az ujjhegy() a program saját, fekvő rendszerében ad számokat, akárhogy áll a készülék.
const KEPERNYO = (() => {
  const O = { w: innerWidth, h: innerHeight, forditva: false, mod: 'nagy', nyitva: { savok: true, panel: true, ido: true } }, q = s => document.querySelector(s);
  const ALAP = { nagy: { savok: true, panel: true, ido: true }, kozep: { savok: true, panel: true, ido: false }, szuk: { savok: false, panel: true, ido: false }, kicsi: { savok: false, panel: false, ido: false } };
  let tart = {}; try { tart = JSON.parse(localStorage.getItem('korhang-fulek')) || {}; } catch {}
  let kulcs = '', utan = () => {};
  const osztaly = () => { const l = document.body.classList; for (const m of ['nagy', 'kozep', 'kicsi']) l.toggle(m, O.mod === m || m === 'kozep' && O.mod === 'szuk'); l.toggle('szuk', O.mod === 'szuk'); l.toggle('forditva', O.forditva); l.toggle('alacsony', O.h < 390); for (const k in O.nyitva) l.toggle('ny-' + k, O.nyitva[k]); document.body.style.setProperty('--aw', O.w + 'px'); document.body.style.setProperty('--ah', O.h + 'px'); };
  const ir = () => document.activeElement?.matches?.('input[type=text],input[type=password],input[type=number]');
  O.igazit = () => {
    // Gépeléskor a billentyűzet összenyomja az ablakot. Attól ne rendeződjön át minden, csak látszódjon, amit írsz.
    if (ir()) return document.activeElement.scrollIntoView({ block: 'center' });
    const vw = innerWidth, vh = innerHeight, all = (screen.orientation?.type || (screen.width < screen.height ? 'portrait' : 'landscape')).startsWith('portrait');
    O.forditva = vh > vw && all && matchMedia('(pointer:coarse)').matches; [O.w, O.h] = O.forditva ? [vh, vw] : [vw, vh];
    O.mod = O.h < 560 || O.w < 820 ? 'kicsi' : O.w < 1060 ? 'szuk' : O.w < 1240 ? 'kozep' : 'nagy';
    if (kulcs !== O.mod) { kulcs = O.mod; O.nyitva = { ...ALAP[O.mod], ...tart[O.mod] }; } osztaly(); utan();
  };
  O.nyit = (k, be = !O.nyitva[k]) => {
    if (O.mod === 'kicsi') O.nyitva = { savok: false, panel: false, ido: false }; // kis képernyőn egyszerre egy lehet nyitva
    O.nyitva[k] = be; if (O.mod !== 'kicsi') { tart[O.mod] = { ...O.nyitva }; try { localStorage.setItem('korhang-fulek', JSON.stringify(tart)); } catch {} } osztaly(); utan();
  };
  O.doboz = e => { const r = e.getBoundingClientRect(); if (!O.forditva) return r; return { left: r.top, top: O.h - r.right, right: r.bottom, bottom: O.h - r.left, width: r.height, height: r.width }; };
  O.ujjhegy = e => O.forditva ? [e.clientY, O.h - e.clientX] : [e.clientX, e.clientY];
  // Mennyi hely marad a korongnak vagy a buboréknak: a közepe és a sugara. Kis képernyőn a sarkokban gombok vannak, azokat kikerüli.
  O.hely = (w, h) => {
    if (O.mod !== 'kicsi') return { x: w / 2, y: (h - 24) / 2, r: Math.min(w / 2 - 6, (h - 36) / 2) };
    const fiok = O.nyitva.savok || O.nyitva.panel, bal = fiok || O.nyitva.ido ? 58 : 0, jobb = fiok ? O.doboz(q(O.nyitva.savok ? '#savok' : '#panel')).width + 34 : 0, lent = O.nyitva.ido ? O.doboz(q('#ido')).height + 4 : 5;
    const kor = fent => { const r = Math.min((w - bal - jobb) / 2 - 4, (h - fent - lent) / 2); return { x: (bal + w - jobb) / 2, y: (fent + h - lent) / 2, r }; }, k = kor(5), l = Math.sqrt(Math.max(0, k.r ** 2 - Math.max(0, k.y - 48) ** 2));
    return k.x - l < O.doboz(q('.jatek')).right + 6 || k.x + l > O.doboz(q('.gombok')).left - 6 ? kor(50) : k;
  };
  // Elforgatva a böngésző nem engedi húzni a csúszkákat, mert neki az ujj függőlegesen megy. Ilyenkor mi állítjuk őket.
  let csuszik = null; const csusztat = e => {
    const i = csuszik, r = O.doboz(i), a = +i.min || 0, b = +i.max || 100, l = +i.step || 1, v = Math.min(1, Math.max(0, (O.ujjhegy(e)[0] - r.left - 9) / (r.width - 18))), u = String(Math.round((v * (b - a)) / l) * l + a);
    if (i.value === u) return; i.value = u; i.dispatchEvent(new Event('input', { bubbles: true }));
  };
  addEventListener('touchstart', e => { if (O.forditva && e.target.matches?.('input[type=range]')) e.preventDefault(); }, { capture: true, passive: false });
  addEventListener('pointerdown', e => { if (!O.forditva || !e.target.matches?.('input[type=range]')) return; csuszik = e.target; csuszik.setPointerCapture(e.pointerId); csusztat(e); }, true);
  addEventListener('pointermove', e => { if (csuszik) csusztat(e); }, true);
  for (const n of ['pointerup', 'pointercancel']) addEventListener(n, () => { const i = csuszik; csuszik = null; i?.dispatchEvent(new Event('change', { bubbles: true })); }, true);
  O.indul = fn => { utan = fn; q('#fulek').onclick = e => { const k = e.target.closest('button')?.dataset.f; if (k) O.nyit(k); }; addEventListener('resize', O.igazit); screen.orientation?.addEventListener?.('change', () => setTimeout(O.igazit, 60)); document.addEventListener('focusout', () => setTimeout(O.igazit, 250)); O.igazit(); };
  return O;
})();
