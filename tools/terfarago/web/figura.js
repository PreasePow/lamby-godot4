// Térfaragó: a figura. Képletekből szobrászott 3D-s srác (jelzett távolságmező), a videokártya rajzolja ki abból az irányból, ahonnan épp nézzük.
// Csak akkor számolódik újra, ha elfordul a nézet, különben a kész kép marad. A feje közepe az origó, x = jobbra, y = előre, z = fölfelé.
const FIGURA = (() => {
  const KOD = `precision highp float;
uniform vec2 meret; uniform float lat, tav, minta; uniform vec4 forg; uniform vec3 kozep;
float ell(vec3 p, vec3 r) { float a = length(p / r), b = length(p / (r * r)); return a * (a - 1.) / b; }
float rud(vec3 p, vec3 a, vec3 b, float r, float s) { vec3 q = p - a, d = b - a; float h = clamp(dot(q, d) / dot(d, d), 0., 1.); return length(q - d * h) - mix(r, s, h); }
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }
float smax(float a, float b, float k) { return -smin(-a, -b, k); }
vec2 unio(vec2 a, vec2 b) { return a.x < b.x ? a : b; }
vec2 alak(vec3 p) {
  vec3 q = vec3(abs(p.x), p.yz);
  // arc és nyak
  float bor = smin(ell(p, vec3(.112, .118, .128)), ell(p - vec3(0., .024, -.056), vec3(.089, .089, .08)), .05);
  bor = smin(bor, ell(p - vec3(0., .121, -.024), vec3(.016, .021, .015)), .014);
  bor = smin(bor, rud(p, vec3(0., -.005, -.1), vec3(0., -.005, -.2), .042, .046), .03);
  vec2 r = vec2(bor, 1.);
  r = unio(r, vec2(ell(q - vec3(.043, .1075, .002), vec3(.0125, .010, .0205)), 2.));
  r = unio(r, vec2(rud(q, vec3(.026, .1165, .043), vec3(.064, .099, .046), .0062, .0045), 3.));
  // haj: sapkányi tömeg, elöl kivágva, fölötte tincsek
  float haj = ell(p - vec3(0., -.012, .026), vec3(.127, .135, .126));
  haj = smax(haj, -ell(p - vec3(0., .155, -.06), vec3(.118, .122, .125)), .02);
  haj = smax(haj, -(p.z + .085), .035);
  haj = smin(haj, rud(p, vec3(-.082, .07, .1), vec3(-.012, .129, .062), .037, .013), .018);
  haj = smin(haj, rud(p, vec3(-.03, .088, .118), vec3(.05, .125, .07), .037, .012), .016);
  haj = smin(haj, rud(p, vec3(.04, .076, .113), vec3(.099, .088, .052), .034, .011), .016);
  haj = smin(haj, rud(p, vec3(-.07, .06, .1), vec3(-.108, .075, .03), .03, .01), .018);
  haj = smin(haj, rud(p, vec3(-.01, -.045, .138), vec3(.045, -.07, .186), .03, .004), .02);
  haj = smin(haj, rud(p, vec3(-.03, -.075, .12), vec3(-.052, -.125, .152), .028, .004), .02);
  haj = smin(haj, rud(p, vec3(.03, -.1, .06), vec3(.05, -.158, .048), .034, .005), .025);
  haj += sin(atan(p.x, p.y + .03) * 22. + p.z * 40.) * .0017 * smoothstep(.0, .07, length(p.xy + vec2(0., .03)));
  r = unio(r, vec2(haj, 3.));
  // fejhallgató
  float pant = length(vec2(max(abs(length(p.xz) - .153) - .004, 0.), max(abs(p.y) - .016, 0.))) - .008; pant = max(pant, -p.z - .01);
  r = unio(r, vec2(pant, 4.));
  vec3 k = q - vec3(.137, 0., -.004); float kagylo = length(vec2(max(length(k.yz) - .044, 0.), max(abs(k.x) - .012, 0.))) - .01;
  r = unio(r, vec2(kagylo, 4.));
  r = unio(r, vec2(length(vec2(max(length(k.yz) - .022, 0.), max(abs(k.x - .0235) - .002, 0.))) - .004, 5.));
  k = q - vec3(.113, 0., -.004); r = unio(r, vec2(length(vec2(length(k.yz) - .036, k.x)) - .0165, 5.));
  // kapucnis pulcsi, a keze a zsebben
  vec3 t = p * vec3(1., 1.16, 1.); float pulcsi = rud(t, vec3(0., 0., -.262), vec3(0., .004, -.44), .098, .112);
  float kar = smin(rud(q, vec3(.092, -.006, -.244), vec3(.178, -.012, -.372), .05, .045), rud(q, vec3(.178, -.012, -.372), vec3(.07, .098, -.432), .045, .037), .02);
  pulcsi = smin(pulcsi, kar, .022);
  vec3 c = p - vec3(0., -.028, -.19); c.z += c.y * .42; pulcsi = smin(pulcsi, length(vec2(length(c.xy * vec2(1., 1.06)) - .074, c.z)) - .034, .014);
  pulcsi = smin(pulcsi, ell(p - vec3(0., -.098, -.235), vec3(.075, .04, .062)), .02);
  vec3 z = abs(p - vec3(0., .1, -.435)) - vec3(.066, .012, .034); pulcsi = smin(pulcsi, length(max(z, 0.)) + min(max(z.x, max(z.y, z.z)), 0.) - .016, .006);
  pulcsi += sin(p.z * 60. + p.x * 25.) * sin(p.x * 34. + p.y * 30.) * .0011;
  r = unio(r, vec2(pulcsi, 6.));
  vec3 s = p - vec3(0., .003, -.505); r = unio(r, vec2(length(vec2(length(s.xy * vec2(1., 1.16)) - .099, s.z * .8)) - .0165 + sin(atan(p.x, p.y) * 60.) * .0008, 7.));
  r = unio(r, vec2(rud(q, vec3(.03, .1, -.225), vec3(.036, .1, -.325), .0055, .0055), 8.)); r = unio(r, vec2(rud(q, vec3(.036, .1, -.325), vec3(.0365, .1005, -.34), .0085, .0075), 8.));
  // farmer
  float n = smin(ell(p - vec3(0., .002, -.53), vec3(.104, .089, .055)), rud(q, vec3(.053, .002, -.545), vec3(.067, .004, -.72), .058, .049), .02); n += sin(p.z * 90.) * smoothstep(-.6, -.72, p.z) * .0014;
  r = unio(r, vec2(n, 9.)); vec3 h = q - vec3(.067, .004, -.728); r = unio(r, vec2(length(vec2(length(h.xy) - .042, h.z * .75)) - .0145, 10.));
  // tornacipő
  r = unio(r, vec2(smin(ell(q - vec3(.071, .03, -.772), vec3(.043, .08, .034)), rud(q, vec3(.068, -.01, -.75), vec3(.067, -.008, -.735), .036, .035), .02), 11.));
  h = abs(q - vec3(.071, .03, -.793)) - vec3(.026, .061, .004); r = unio(r, vec2(length(max(h, 0.)) - .0135, 8.));
  return r;
}
vec3 szine(float m, vec3 p) {
  if (m < 1.5) { vec3 c = vec3(.93, .69, .52); float o = smoothstep(.034, .0, length(vec2(abs(p.x) - .067, p.z + .036))); c = mix(c, vec3(.93, .44, .36), o * .5 * step(0., p.y)); float sz = abs(length(vec2(p.x, p.z + .034)) - .031); return mix(vec3(.45, .14, .12), c, p.y > 0. && p.z < -.049 ? smoothstep(.0022, .0042, sz) : 1.); }
  if (m < 2.5) return vec3(.045, .035, .04);
  if (m < 3.5) return vec3(.23, .125, .075);
  if (m < 4.5) return vec3(1., .72, .05);
  if (m < 5.5) return vec3(.07, .075, .085);
  if (m < 6.5) { vec3 c = vec3(.09, .24, .74); return c * (p.y > .06 && abs(length(max(abs(vec2(p.x, p.z + .435)) - vec2(.062, .03), 0.)) - .014) < .0022 ? .62 : 1.); }
  if (m < 7.5) return vec3(.06, .165, .55);
  if (m < 8.5) return vec3(.94, .94, .9);
  if (m < 9.5) return vec3(.105, .125, .2);
  if (m < 10.5) return vec3(.23, .29, .43);
  return p.y > .078 ? vec3(.94, .94, .9) : vec3(.84, .13, .09);
}
vec3 vilagba(vec3 v) { float y = v.y * forg.w + v.z * forg.z, z = v.y * forg.z - v.z * forg.w; return vec3(v.x * forg.x - y * forg.y, v.x * forg.y + y * forg.x, z); }
vec4 pixel(vec2 u) {
  vec3 o = vilagba(vec3(0., 0., -tav)), d = normalize(vilagba(vec3(u, 0.)) - o);
  // Csak a figura hengerén belül keres.
  vec3 kz = vec3(0., 0., -.31); float b = dot(o - kz, d), cc = dot(o - kz, o - kz) - .56 * .56, D = b * b - cc; if (D < 0.) return vec4(0.);
  float t = -b - sqrt(D), veg = -b + sqrt(D); vec2 r = vec2(1.); bool van = false;
  for (int i = 0; i < 96; i++) { r = alak(o + d * t); if (r.x < .0006) { van = true; break; } t += r.x * .85; if (t > veg) break; }
  if (!van) return vec4(0.);
  vec3 p = o + d * t; vec2 e = vec2(.0012, -.0012);
  vec3 n = normalize(e.xyy * alak(p + e.xyy).x + e.yyx * alak(p + e.yyx).x + e.yxy * alak(p + e.yxy).x + e.xxx * alak(p + e.xxx).x);
  vec3 c = szine(r.y, p), f = normalize(vilagba(vec3(-.62, .78, -.62))), f2 = normalize(vilagba(vec3(.9, .1, .35)));
  float ao = 1.; for (int i = 1; i < 5; i++) { float h = .018 * float(i); ao -= (h - alak(p + n * h).x) * (1.9 / float(i)) * 1.6; } ao = clamp(ao, .25, 1.);
  float arny = 1., s = .02; for (int i = 0; i < 18; i++) { float h = alak(p + n * .004 + f * s).x; arny = min(arny, 10. * h / s); s += clamp(h, .012, .06); if (arny < .02) break; } arny = clamp(arny, 0., 1.);
  float fo = max(dot(n, f), 0.) * mix(.35, 1., arny), korul = .5 + .5 * n.z, perem = pow(1. - max(dot(n, -d), 0.), 3.), hatso = max(dot(n, f2), 0.);
  vec3 l = c * (vec3(1.42, 1.34, 1.2) * fo + vec3(.36, .42, .52) * korul * ao + vec3(.2, .17, .15) * (1. - korul) * ao);
  l += c * vec3(.4, .6, .8) * hatso * .55 * ao + vec3(.5, .66, .8) * perem * .24 * ao;
  if (r.y < 1.5) l += c * vec3(.16, .04, .02) * ao;
  vec3 fel = normalize(f - d); float feny = r.y > 3.5 && r.y < 4.5 ? .55 : r.y > 1.5 && r.y < 2.5 ? 1.3 : r.y > 2.5 && r.y < 3.5 ? .22 : r.y > 7.5 && r.y < 8.5 || r.y > 10.5 ? .2 : .04;
  l += feny * pow(max(dot(n, fel), 0.), r.y > 1.5 && r.y < 2.5 ? 60. : 36.) * mix(.3, 1., arny);
  l = l / (1. + l * .2); l = mix(vec3(dot(l, vec3(.3, .55, .15))), l, 1.12); return vec4(pow(clamp(l, 0., 1.), vec3(1. / 1.86)), 1.);
}
void main() {
  vec4 k = vec4(0.); int n = minta > 1.5 ? 2 : 1;
  for (int i = 0; i < 2; i++) for (int j = 0; j < 2; j++) { if (i >= n || j >= n) continue; vec2 e = n == 2 ? vec2(float(i), float(j)) * .5 + .25 : vec2(.5); k += pixel(((gl_FragCoord.xy - .5 + e) / meret * 2. - 1.) * lat + kozep.xy); }
  gl_FragColor = k / float(n * n);
}`;
  let gl = null, cv, prog, rossz = false; const hely = {};
  const indit = () => {
    cv = document.createElement('canvas'); gl = cv.getContext('webgl', { alpha: true, premultipliedAlpha: true, antialias: false, preserveDrawingBuffer: true }); if (!gl) throw Error('nincs WebGL');
    const arny = (t, k) => { const s = gl.createShader(t); gl.shaderSource(s, k); gl.compileShader(s); if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(s)); return s; };
    prog = gl.createProgram(); gl.attachShader(prog, arny(gl.VERTEX_SHADER, 'attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}')); gl.attachShader(prog, arny(gl.FRAGMENT_SHADER, KOD)); gl.linkProgram(prog); if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(prog)); gl.useProgram(prog);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW); const a = gl.getAttribLocation(prog, 'a'); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
    for (const n of ['meret', 'lat', 'tav', 'minta', 'forg', 'kozep']) hely[n] = gl.getUniformLocation(prog, n);
    cv.addEventListener('webglcontextlost', e => { e.preventDefault(); gl = null; kesz.clear(); });
  };
  const kesz = new Map();
  // Egy kép: név (hogy a régi helyére kerüljön), fordulás és billenés fokban, a kép szélessége képpontban, mekkora részt lát, honnan néz.
  const kep = (nev, fordul, billen, px, { lat = .9, tav = 4.2, kozep = 0, gyors = false } = {}) => {
    if (rossz) return null; px = Math.round(KH.fog(px, 48, 900) / 4) * 4; const kulcs = [fordul.toFixed(1), billen.toFixed(1), px, lat, gyors].join(), volt = kesz.get(nev); if (volt?.kulcs === kulcs) return volt.c;
    try {
      if (!gl) indit(); if (cv.width !== px) cv.width = cv.height = px; gl.viewport(0, 0, px, px); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT); const f = fordul * FOK, b = billen * FOK;
      gl.uniform2f(hely.meret, px, px); gl.uniform1f(hely.lat, lat); gl.uniform1f(hely.tav, tav); gl.uniform1f(hely.minta, gyors ? 1 : 2); gl.uniform4f(hely.forg, Math.cos(f), Math.sin(f), Math.cos(b), Math.sin(b)); gl.uniform3f(hely.kozep, 0, kozep, 0); gl.drawArrays(gl.TRIANGLES, 0, 3);
      const c = volt?.c || document.createElement('canvas'); c.width = c.height = px; c.getContext('2d').drawImage(cv, 0, 0); kesz.set(nev, { kulcs, c }); return c;
    } catch (h) { console.warn('A figurát egyszerűbben rajzolom:', h.message); rossz = true; return null; }
  };
  return { kep, get rossz() { return rossz; } };
})();
