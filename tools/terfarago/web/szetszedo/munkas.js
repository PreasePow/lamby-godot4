// Térfaragó: a zeneszétszedő munkása. Külön szálon futtatja a Bloodban írt hálózatot (szetszedo.wasm), hogy közben a felület ne akadjon meg.
// Ha a böngésző nem enged külön szálat, ugyanez a kód a lapon belül fut.
const SZMAG = () => {
  let B, pSuly, nSuly, pHang, pKi = 0, kiHossz = 0; const N = 512 * 1024 + 3072, lat = (p, n) => new Float32Array(B.memory.buffer, p, n), foglal = n => { const p = B.blood_alloc(n * 4, 16) >>> 0; if (!p) throw Error('Nincs elég memória.'); return p; };
  return {
    N,
    async indit(wasm, sulyok) {
      B = (await WebAssembly.instantiate(wasm, {})).instance.exports; B.__wasm_call_ctors?.(); const h = sulyok.map(s => new Uint16Array(s)); nSuly = h.reduce((a, s) => a + s.length, 0); pSuly = foglal(nSuly); pHang = foglal(2 * N);
      // A súlyok 16 bites törtek, 32 bitesre bontja ki őket.
      const ki = new Uint32Array(B.memory.buffer, pSuly, nSuly), f = new Float32Array(1), u = new Uint32Array(f.buffer); let k = 0;
      for (const s of h) for (let i = 0; i < s.length; i++) { const v = s[i], e = v >> 10 & 31, m = v & 1023, j = (v & 32768) << 16; if (e) ki[k++] = j | (e + 112) << 23 | m << 13; else { f[0] = m * 2 ** -24; ki[k++] = u[0] | j; } }
    },
    darab(hang, reszek) { const n = reszek * 2 * N; if (kiHossz !== n) { if (pKi) B.blood_free(pKi, kiHossz * 4); pKi = foglal(kiHossz = n); } lat(pHang, 2 * N).set(hang); B.sz_darab(pHang, 2 * N, pSuly, nSuly, reszek, pKi, n); return lat(pKi, n).slice(); }
  };
};
if (typeof document === 'undefined') {
  const mag = SZMAG();
  onmessage = async ({ data: d }) => { try { if (d.wasm) { await mag.indit(d.wasm, d.sulyok); postMessage({ kesz: true }); } else { const ki = mag.darab(d.hang, d.reszek); postMessage({ i: d.i, ki }, [ki.buffer]); } } catch (h) { postMessage({ hiba: String(h?.message || h) }); } };
}
