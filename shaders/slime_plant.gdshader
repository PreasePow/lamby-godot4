// A slime-ok növénye. A levél közepe sötét és telt, a széle világosabb, az erek közt domborodik;
// a hátulról jövő fény átszűrődik rajta, a széleit peremfény és vékony tusvonal rajzolja ki.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "land_mist.gdshaderinc"

global uniform vec4 figure_spot;

varying vec3 way;
varying vec3 spot;
varying flat float part;
varying flat float seed;

void vertex() {
	part = floor(UV2.x + 0.5);
	seed = UV2.y;
	// Lassú hajladozás az áramlásban.
	float far = COLOR.a * COLOR.a;
	float t = TIME * 0.8 + seed * 11.0;
	VERTEX.x += far * (2.4 * sin(t + VERTEX.y * 0.016) + 0.7 * sin(t * 2.3 + VERTEX.x * 0.05));
	VERTEX.y += far * 0.7 * sin(t * 1.4 + VERTEX.x * 0.04);
	way = NORMAL;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 n = normalize(way);
	if (n.z < 0.0) {
		n = -n;
	}
	float t = fract(UV.y * 0.5) * 2.0;
	vec3 to = figure_spot.xyz * vec3(100.0, 100.0, 0.0) + vec3(0.0, 20.0, 90.0) - vec3(spot.xy, 0.0);
	float near = exp(-dot(to, to) / 70000.0);
	vec3 sun = normalize(vec3(-0.45, 0.75, 0.55));
	float lit = 0.5 + 0.5 * dot(n, sun);
	float fig = near * (0.45 + 0.55 * max(dot(n, normalize(to)), 0.0));
	// Mint a hínárokon: két árnyalat, a fény a környezeté, és Lamby halvány derengése.
	vec3 light = COLOR.rgb * (0.62 + 0.62 * smoothstep(0.42, 0.66, lit)) + vec3(0.26, 0.36, 0.40) * fig * 0.9;
	vec3 color;
	float line = 0.0;
	float glow = 0.0;
	float speck = noise(UV * vec2(9.0, 24.0) + seed * 7.0);
	if (part < 0.5 || (part > 1.5 && part < 2.5)) {
		bool big = part < 0.5;
		float v = abs(UV.x);
		float count = big ? 7.0 : 4.0;
		// Az oldalerek előre ívelnek a hegy felé.
		float s = (t - 0.20 * pow(v, 1.35) * (1.0 - 0.5 * t)) * count + (UV.x < 0.0 ? 0.0 : 0.45);
		float cell = abs(fract(s) - 0.5) * 2.0;
		float wide = fwidth(s) * 2.0;
		float thin = mix(0.13, 0.04, v);
		float rib = smoothstep(1.0 - thin - wide, 1.0 - thin * 0.4, cell) * smoothstep(1.0, 0.80, v) * smoothstep(0.04, 0.10, t) * smoothstep(1.0, 0.90, t);
		float mid = smoothstep(0.085 * (1.15 - t) + fwidth(v), 0.045 * (1.15 - t), v);
		float vein = max(rib * 0.85, mid);
		// Az erek közti rész párnásan domborodik, az ér mellett árnyék van.
		float puff = (1.0 - cell * cell) * smoothstep(0.0, 0.35, v) * smoothstep(1.0, 0.75, v);
		float groove = smoothstep(0.62, 0.95, cell) * smoothstep(1.0, 0.7, v) + smoothstep(0.24, 0.06, v) * 0.8;
		vec3 deep = vec3(0.15, 0.22, 0.13);
		vec3 body = vec3(0.27, 0.35, 0.16);
		vec3 edge = vec3(0.50, 0.55, 0.25);
		float out_ = smoothstep(0.25, 1.0, v) * 0.75 + 0.45 * smoothstep(0.45, 1.0, t);
		color = mix(deep, body, smoothstep(0.0, 0.5, v + 0.35 * t));
		color = mix(color, edge, clamp(out_, 0.0, 1.0) * (big ? 0.62 : 0.55));
		if (big) {
			// A nagy levél egyik fele árnyékosabb: a hajtás gerince elválasztja.
			color *= UV.x < 0.0 ? 1.10 : 0.86;
		} else {
			// A gallér hegye rózsás, a töve sötétzöld.
			color = mix(color, vec3(0.50, 0.27, 0.30), smoothstep(0.48, 1.0, t) * 0.75);
		}
		color *= 0.90 + 0.22 * puff - 0.24 * groove + 0.14 * (speck - 0.5);
		// Apró, világos pöttyök a szélek felé.
		vec2 g = vec2(UV.x * 6.0, t * 17.0);
		float dot_ = smoothstep(0.30, 0.16, length(fract(g) - 0.5 - 0.25 * (hash(floor(g) + seed) - 0.5))) * step(0.66, hash(floor(g) * 1.7 + seed)) * smoothstep(0.35, 0.6, v) * smoothstep(0.96, 0.82, v);
		color = mix(color, vec3(0.56, 0.60, 0.32), dot_ * 0.22 * (big ? 1.0 : 0.0));
		color = mix(color, vec3(0.52, 0.55, 0.30), vein * 0.55);
		// Átszűrődő fény: ahol a levél vékony, ott zöldesen dereng, az ér ott sötétebb.
		float thin_ = smoothstep(0.15, 0.95, v) * (1.0 - 0.5 * rib);
		glow = thin_ * 0.05;
		// Peremfény a szélén belül, azon kívül a tus.
		float e = fwidth(v);
		float end = max(v, smoothstep(0.90, 1.0, t) * 0.98);
		float ink = big ? 0.945 : 0.86;
		line = smoothstep(ink - e, ink + e * 0.5, end);
		glow += 0.05 * smoothstep(ink - 0.14, ink - 0.03, v) * smoothstep(0.1, 0.5, t);
	} else if (part < 1.5) {
		// Szár: bordás, a töve lilás, fölfelé zöldül; a pereme kap fényt.
		float ridge = 0.5 + 0.5 * sin(UV.x * 6.2832 * 6.0);
		color = mix(vec3(0.28, 0.23, 0.17), vec3(0.28, 0.35, 0.17), smoothstep(0.0, 0.42, t));
		color = mix(color, vec3(0.44, 0.50, 0.23), smoothstep(0.45, 1.0, t) * 0.7);
		color *= 0.84 + 0.20 * ridge + 0.16 * (speck - 0.5);
		float ring = abs(fract(t * 5.0 + 0.15) - 0.5) * 2.0;
		color *= 1.0 - 0.20 * smoothstep(0.84, 1.0, ring);
		float side = 1.0 - abs(n.z);
		glow = 0.05 * smoothstep(0.45, 0.72, side) * step(0.0, n.y + 0.4);
		line = smoothstep(0.80, 0.90, side);
	} else {
		// Bibék: lüktetve derengő gyöngyök.
		float beat = 0.72 + 0.28 * sin(TIME * 1.6 + floor(UV.y) * 1.7 + seed * 9.0);
		color = mix(vec3(0.62, 0.50, 0.26), vec3(0.86, 0.80, 0.50), smoothstep(-0.2, 0.8, n.y + n.z * 0.4));
		glow = 0.22 * beat;
		line = smoothstep(0.84, 0.95, 1.0 - abs(n.z));
	}
	vec3 shown = color * light + color * glow * vec3(0.85, 1.05, 0.95);
	shown = mix(shown, vec3(0.018, 0.035, 0.050), line * 0.88);
	ALBEDO = to_screen(shown, OUTPUT_IS_SRGB);
}
