// Éles nagyítás: a kisebben kirajzolt térbeli képet úgy nagyítja a kijelzőre, hogy az éleket a saját irányuk mentén húzza ki, és
// közben óvatosan élesít. Sima helyen olcsó (öt minta), csak az éleknél néz körül alaposabban.
// Az AMD FidelityFX Super Resolution 1.0 (MIT, (c) 2021 Advanced Micro Devices, Inc.) és a mobilra egyszerűsített változata
// (MIT, (c) 2021 atyuwen) alapján; a licencek: docs/licencek/FSR.txt.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

// A kisebb kép mérete képpontban, és az élesítés ereje (0..1).
uniform vec2 small = vec2(1280.0, 720.0);
uniform float sharp = 0.55;

vec3 pick(sampler2D image, vec2 at) {
	return textureLod(image, at, 0.0).rgb;
}

// Egy minta súlya a megnyújtott, elforgatott Lánczos-magban.
void tap(inout vec4 sum, vec2 off, vec2 dir, vec2 stretch, float lob, float clip, vec3 color) {
	vec2 v = vec2(dot(off, dir), dot(off, vec2(-dir.y, dir.x))) * stretch;
	float d = min(dot(v, v), clip);
	float b = 0.4 * d - 1.0;
	float a = lob * d - 1.0;
	float w = (1.5625 * b * b - 0.5625) * a * a;
	sum += vec4(color * w, w);
}

void fragment() {
	vec2 px = 1.0 / small;
	vec2 at = UV * small - 0.5;
	vec3 c = pick(TEXTURE, UV);
	vec3 n = pick(TEXTURE, UV - vec2(0.0, px.y));
	vec3 w = pick(TEXTURE, UV - vec2(px.x, 0.0));
	vec3 e = pick(TEXTURE, UV + vec2(px.x, 0.0));
	vec3 s = pick(TEXTURE, UV + vec2(0.0, px.y));
	// Élesítés: annyit von le a szomszédokból, hogy egyik szín se lépjen ki a környezetéből.
	vec3 low = min(min(n, w), min(e, s));
	vec3 high = max(max(n, w), max(e, s));
	vec3 room_low = low / max(4.0 * high, vec3(1e-4));
	vec3 room_high = (max(vec3(1.0), high) - high) / min(4.0 * low - 4.0, vec3(-1e-4));
	vec3 most = max(-room_low, room_high);
	float lobe = clamp(max(most.r, max(most.g, most.b)), -0.1875, 0.0) * sharp;
	float whole = 1.0 / (4.0 * lobe + 1.0);
	vec3 contrast = lobe * (n + w + e + s) * whole;
	const vec3 LUMA = vec3(0.5, 1.0, 0.25);
	float lc = dot(c, LUMA);
	float ln = dot(n, LUMA);
	float lw = dot(w, LUMA);
	float le = dot(e, LUMA);
	float ls = dot(s, LUMA);
	vec2 dir = vec2(le - lw, ls - ln);
	float steep = dot(dir, dir);
	vec3 middle = c;
	// Sötét képen is vegye észre az éleket: a küszöb a környék fényességéhez igazodik.
	float bright = 0.06 + lc;
	if (steep > 0.004 * bright * bright) {
		vec2 one = abs(dir) / max(vec2(max(abs(le - lc), abs(lc - lw)), max(abs(ls - lc), abs(lc - ln))), vec2(1e-5));
		one = min(one, vec2(1.0));
		float len = dot(one, one) * 0.5;
		len *= len;
		dir *= inversesqrt(steep);
		float longer = 1.0 / max(abs(dir.x), abs(dir.y));
		vec2 stretch = vec2(1.0 + (longer - 1.0) * len, 1.0 - 0.5 * len);
		float lob = 0.5 - 0.29 * len;
		float clip = 1.0 / lob;
		vec2 base = floor(at);
		vec2 p = at - base;
		vec2 o = (base + 0.5) * px;
		//   b c
		// e f g h
		// i j k l
		//   n o
		vec3 f = pick(TEXTURE, o);
		vec3 g = pick(TEXTURE, o + vec2(px.x, 0.0));
		vec3 j = pick(TEXTURE, o + vec2(0.0, px.y));
		vec3 k = pick(TEXTURE, o + px);
		vec4 sum = vec4(0.0);
		tap(sum, -p, dir, stretch, lob, clip, f);
		tap(sum, vec2(1.0, 0.0) - p, dir, stretch, lob, clip, g);
		tap(sum, vec2(0.0, 1.0) - p, dir, stretch, lob, clip, j);
		tap(sum, vec2(1.0, 1.0) - p, dir, stretch, lob, clip, k);
		tap(sum, vec2(0.0, -1.0) - p, dir, stretch, lob, clip, pick(TEXTURE, o + vec2(0.0, -px.y)));
		tap(sum, vec2(1.0, -1.0) - p, dir, stretch, lob, clip, pick(TEXTURE, o + vec2(px.x, -px.y)));
		tap(sum, vec2(-1.0, 0.0) - p, dir, stretch, lob, clip, pick(TEXTURE, o + vec2(-px.x, 0.0)));
		tap(sum, vec2(2.0, 0.0) - p, dir, stretch, lob, clip, pick(TEXTURE, o + vec2(2.0 * px.x, 0.0)));
		tap(sum, vec2(-1.0, 1.0) - p, dir, stretch, lob, clip, pick(TEXTURE, o + vec2(-px.x, px.y)));
		tap(sum, vec2(2.0, 1.0) - p, dir, stretch, lob, clip, pick(TEXTURE, o + vec2(2.0 * px.x, px.y)));
		tap(sum, vec2(0.0, 2.0) - p, dir, stretch, lob, clip, pick(TEXTURE, o + vec2(0.0, 2.0 * px.y)));
		tap(sum, vec2(1.0, 2.0) - p, dir, stretch, lob, clip, pick(TEXTURE, o + vec2(px.x, 2.0 * px.y)));
		// A négy legközelebbi minta közt marad, így nincs fényudvar az élek mellett.
		middle = clamp(sum.rgb / sum.w, min(min(f, g), min(j, k)), max(max(f, g), max(j, k)));
	}
	COLOR = vec4(max(contrast + middle * whole, vec3(0.0)), 1.0);
}
