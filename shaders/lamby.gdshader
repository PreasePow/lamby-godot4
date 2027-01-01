shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// Lamby festése. Az arc, a tapasz és a ruha mintái egyetlen felületre vannak
// festve, nem külön tárgyak, ezért sehol nincs köztük lépcső vagy rés.
#include "lamby_ears.gdshaderinc"
#include "lamby_limb.gdshaderinc"
#include "lamby_cloth.gdshaderinc"
#include "lamby_space.gdshaderinc"
#include "lamby_wet.gdshaderinc"
#include "lamby_mask.gdshaderinc"
#include "lamby_gills.gdshaderinc"

// 0 = fej, 1 = felsőtest, 2 = láb, 3 = kéz, 4 = egyszínű, 5 = nadrágszár, 6 = ruhaujj, 7 = sál, 8 = búvármaszk, 9 = a maszk kopoltyúja
uniform int part = 4;
uniform float side = 1.0;
uniform float blink = 0.0;
uniform vec3 plain : source_color = vec3(0.8, 0.78, 0.76);
uniform vec3 skin : source_color = vec3(0.82, 0.745, 0.665);
uniform vec3 fleece : source_color = vec3(0.885, 0.84, 0.74);
uniform vec3 ear_inner : source_color = vec3(0.79, 0.62, 0.41);
uniform vec3 blush : source_color = vec3(0.93, 0.55, 0.52);
uniform vec3 patch_color : source_color = vec3(0.6, 0.61, 0.69);
uniform vec3 ink : source_color = vec3(0.1, 0.075, 0.1);
// A kötése alól már nem szivárog semmi.
uniform bool healed = false;
// Könny: mennyire telt meg a szeme, és meddig gördült le a csepp az arcán (0..1).
uniform float tears = 0.0;
uniform float tear_run = 0.0;
// A szemében tükröződő alacsony nap (0..1).
uniform float low_sun = 0.0;
uniform vec3 blood : source_color = vec3(0.52, 0.035, 0.035);
uniform vec3 cloth : source_color = vec3(0.15, 0.15, 0.17);
uniform vec3 trim : source_color = vec3(0.47, 0.48, 0.52);
uniform vec3 hoof : source_color = vec3(0.34, 0.245, 0.21);

// Mekkora egy képpont abban a térben, ahol áll: a saját nézetében 1, a szobában 0,01.
uniform float unit = 1.0;
// Bent maga a modell áll a szobában, ezért a szoba fényét kapja: honnan jön, milyen színű, és mennyi az árnyékos oldalon.
uniform bool indoors = false;
uniform vec3 key_way = vec3(0.3, 0.7, 0.6);
uniform vec3 key_tone = vec3(0.9);
uniform vec3 fill_tone = vec3(0.45);

varying vec3 at;
varying vec4 mask;

void vertex() {
	at = VERTEX;
	mask = COLOR;
	bend_ears(VERTEX, NORMAL, part == 0 ? COLOR.g : 0.0);
	if (part == 9) {
		flutter_gills(VERTEX, COLOR, vec3(UV, UV2.x));
	} else if (part == 8) {
		open_gills(VERTEX, COLOR.r);
	} else if (cloth_wrap) {
		loosen_wrap(VERTEX, UV2);
		// A hossza negatív: ide nem kerül szegélycsík.
		at = vec3(-UV.x - 0.01, UV.y, 1.0);
	} else if (part == 7) {
		float deep = bend_cloth(VERTEX, NORMAL, UV, UV2);
		at = vec3(UV, UV2.x);
		mask = vec4(0.0, 0.0, 0.0, 1.0 - 0.75 * deep);
	} else if (part == 2) {
		point_foot(VERTEX, NORMAL);
	} else if (part >= 5) {
		bend_limb(VERTEX, NORMAL, UV);
		at = vec3(at.x * limb_radius.x, UV.x, at.z * limb_radius.x);
		mask = vec4(0.0, 0.0, 0.0, 1.0);
	}
	float hair = part == 0 ? hair_weight(at, mask.r) : 0.0;
	if (part == 0) {
		flatten_wool(VERTEX, NORMAL, at, mask.r, hair);
	}
	vec3 view = fit_space((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz / unit, hair, 1.2) * unit;
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
}

// Élsimított kitöltés a távolságból.
float fill(float d) {
	float w = max(fwidth(d), 0.0005) * 0.75;
	return 1.0 - smoothstep(-w, w, d);
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 axis = b - a;
	return length(p - a - axis * clamp(dot(p - a, axis) / dot(axis, axis), 0.0, 1.0));
}

float rounded(vec2 p, vec2 size, float radius) {
	vec2 q = abs(p) - size;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

// Négyágú csillag, homorú oldalakkal.
float star(vec2 p, float size) {
	p = abs(p) / size;
	return (pow(p.x + 0.0001, 0.55) + pow(p.y + 0.0001, 0.55) - 1.0) * size * 0.4;
}

// A könny útjának íve az arcon.
float bow_at(float along) {
	return 0.49 + 0.045 * along + 0.008 * sin(along * 11.0);
}

// Visszaadja a színt, az "a" pedig azt, mennyire ne érje árnyék (szem, csillogás).
vec4 paint_head() {
	vec2 face = vec2(atan(at.x, at.z), atan(at.y, length(at.xz)));
	vec3 color = skin;
	float flat_light = 0.0;

	// Lágyan elmosódó pír, él nélkül.
	vec2 left = (face - vec2(-0.76, -0.47)) / vec2(0.24, 0.15);
	vec2 right = (face - vec2(0.72, -0.5)) / vec2(0.24, 0.15);
	color = mix(color, blush, 0.75 * exp(-dot(left, left)));
	color = mix(color, blush, 0.75 * exp(-dot(right, right)));

	// Pántok a tapasztól a fej köré; a bunda takarja a végüket.
	vec3 band = patch_color * 0.93;
	vec3 seam = mix(patch_color, ink, 0.72);
	float straps = min(segment(face, vec2(-0.7, 0.27), vec2(-2.7, 0.42)), segment(face, vec2(-0.7, -0.11), vec2(-1.0, -0.21)));
	// Az alsó pánt a füle alatt fut hátra.
	straps = min(straps, segment(face, vec2(-1.0, -0.21), vec2(-1.3, -0.43)));
	straps = min(straps, segment(face, vec2(-1.3, -0.43), vec2(-1.8, -0.64)));
	straps = min(straps, segment(face, vec2(-1.8, -0.64), vec2(-2.8, -0.68)));
	straps = min(straps, segment(face, vec2(-0.16, -0.12), vec2(1.45, -0.86)));
	straps = min(straps, segment(face, vec2(1.45, -0.86), vec2(2.1, -1.0)));
	straps = min(straps, segment(face, vec2(-0.2, 0.3), vec2(0.85, 1.05)));
	// A fülre nem fut rá a pánt.
	straps += smoothstep(0.1, 0.35, mask.g) * 0.2;
	color = mix(color, seam, fill(straps - 0.046));
	// Kötöző géz: apró szövésminta, ami távolról magától elsimul.
	vec2 threads = vec2(face.x * 0.8 + face.y * 0.6, face.y * 0.8 - face.x * 0.6) * 260.0;
	float weave = 1.0 + 0.2 * sin(threads.x) * sin(threads.y) * (1.0 - smoothstep(0.8, 2.2, fwidth(threads.x) + fwidth(threads.y)));
	color = mix(color, band * weave, fill(straps - 0.03));

	// Vércsíkok a tapasz alól.
	float wave = 0.018 * sin(face.y * 22.0);
	vec2 run = face + vec2(wave, 0.0);
	float drip = segment(run, vec2(-0.62, -0.1), vec2(-0.625, -0.3)) - 0.024;
	drip = min(drip, length(run - vec2(-0.625, -0.31)) - 0.036);
	drip = min(drip, segment(run, vec2(-0.45, -0.1), vec2(-0.5, -0.5)) - 0.028);
	drip = min(drip, length(run - vec2(-0.505, -0.52)) - 0.046);
	drip = min(drip, segment(run, vec2(-0.29, -0.1), vec2(-0.3, -0.34)) - 0.022);
	drip = min(drip, length(run - vec2(-0.3, -0.35)) - 0.034);
	drip = healed ? 1.0 : drip;
	color = mix(color, blood, fill(drip));
	color = mix(color, blood * 1.7 + 0.06, 0.6 * (1.0 - smoothstep(-0.03, -0.014, drip)));

	// Tapasz: puha varrott párna.
	vec2 q = face - vec2(-0.45, 0.08);
	float pad = rounded(q, vec2(0.27, 0.2), 0.07);
	color = mix(color, seam, fill(pad));
	vec3 fabric = patch_color * mix(0.86, 1.05, smoothstep(-0.27, 0.27, q.y));
	color = mix(color, fabric * weave, fill(pad + 0.022));
	float stitch = abs(rounded(q, vec2(0.215, 0.145), 0.05)) - 0.008;
	float dash = sin((abs(q.x) > abs(q.y) * 1.3 ? q.y : q.x) * 62.0);
	// Fekete cérna: ezzel varrták össze a rétegeket.
	color = mix(color, ink * 0.7, fill(stitch) * smoothstep(-0.15, 0.25, dash));

	// Nagy szem: sötét alapból lágyan világosodó lila, fölötte pillasor.
	vec2 e = face - vec2(0.44, -0.02);
	float lid = mix(0.25, -0.12, blink) + e.x * -0.1 - e.x * e.x * mix(0.55, -0.6, blink);
	float eye = max((length(e / vec2(0.3, 0.37)) - 1.0) * 0.3, e.y - lid);
	float open = 1.0 - smoothstep(0.75, 0.95, blink);
	vec3 iris = mix(vec3(0.012, 0.008, 0.025), vec3(0.2, 0.09, 0.36), (1.0 - smoothstep(-0.36, 0.02, e.y)));
	iris += vec3(0.16, 0.08, 0.24) * exp(-dot((e - vec2(0.02, -0.26)) / vec2(0.15, 0.08), (e - vec2(0.02, -0.26)) / vec2(0.15, 0.08)));
	float shine = fill(star(e - vec2(-0.09, 0.07), 0.15));
	shine = max(shine, fill(star(e - vec2(0.12, -0.09), 0.1)));
	shine = max(shine, 0.9 * fill(length(e - vec2(0.13, 0.11)) - 0.028));
	iris = mix(iris, vec3(1.0), shine);
	float seen = fill(eye) * open;
	if (low_sun > 0.0) {
		vec2 q = e - vec2(-0.02, -0.03);
		// A fény útja lefelé szélesedő, szakadozott csíkokból áll.
		float row = floor(-q.y / 0.034);
		float odd = fract(sin(row * 12.9898) * 43758.5);
		float half_wide = (0.05 + 0.02 * row * 0.55) * (0.5 + 0.7 * odd);
		float thick = abs(fract(-q.y / 0.034) - 0.5) + 0.42 * pow(abs(q.x - (odd - 0.5) * 0.05) / half_wide, 2.0);
		float path = step(q.y, 0.0) * smoothstep(0.38, 0.3, thick);
		vec3 dusk = mix(vec3(0.85, 0.3, 0.16), vec3(0.3, 0.08, 0.2), smoothstep(0.0, 0.16, q.y));
		iris = mix(iris, dusk, low_sun * 0.8 * smoothstep(-0.01, 0.01, q.y) * smoothstep(0.2, 0.05, q.y));
		iris = mix(iris, vec3(1.0, 0.66, 0.25), low_sun * path);
		iris = mix(iris, vec3(1.0, 0.9, 0.6), low_sun * step(length(q), 0.085) * step(0.0, q.y));
	}
	// A megtelt szem alján vízréteg ül: átlátszik, a pereme vékonyan csillan.
	float brim = length((e - vec2(0.0, -0.02)) / vec2(0.3, 0.37));
	float level = smoothstep(-0.1, -0.16, e.y + 0.02 * cos(e.x * 9.0));
	iris = mix(iris, iris * 1.25 + vec3(0.10, 0.12, 0.16), tears * level);
	iris += vec3(0.9, 0.85, 0.75) * tears * smoothstep(0.012, 0.0, abs(e.y + 0.13 + 0.02 * cos(e.x * 9.0))) * smoothstep(0.2, 0.08, abs(e.x));
	iris += vec3(0.8, 0.75, 0.7) * tears * smoothstep(0.045, 0.0, abs(brim - 0.9)) * smoothstep(-0.18, -0.3, e.y);
	color = mix(color, iris, seen);
	flat_light = max(flat_light, seen);
	if (tear_run > 0.0) {
		// A csepp a szeme aljából indul, és az arca ívén, kicsit kanyarogva gördül le.
		float fall = mix(-0.37, -0.92, tear_run);
		float along = clamp((face.y + 0.37) / -0.55, 0.0, 1.0);
		float bow = bow_at(along);
		// A nedves csík kicsit sötétebb bőr, az egyik szélén vékony fénnyel.
		float wide = 0.017 + 0.005 * sin(along * 23.0);
		float wet = smoothstep(wide, wide - 0.006, abs(face.x - bow)) * step(fall, face.y) * step(face.y, -0.33);
		color = mix(color, color * vec3(0.86, 0.82, 0.84), wet * 0.8);
		color += vec3(0.5, 0.42, 0.34) * wet * smoothstep(0.006, 0.0, abs(face.x - bow - wide * 0.45)) * (0.55 + 0.45 * sin(along * 31.0));
		// A csepp maga domború lencse: n a felszínének lejtése.
		vec2 b = face - vec2(bow_at(tear_run), fall);
		float drop = b.y > 0.0 ? 0.046 * sqrt(max(0.0, 1.0 - b.y / 0.15)) : 0.046;
		vec2 n = vec2(b.x / max(drop, 0.001), b.y > 0.0 ? b.y / 0.15 : b.y / 0.052);
		float r = b.y > 0.0 ? max(abs(n.x), n.y) : length(n);
		float soft = fwidth(b.x) / 0.046;
		// Az árnyéka a bőrön, a fénytől távolabbi oldalán.
		color *= 1.0 - 0.38 * smoothstep(0.065, 0.03, length((b - vec2(-0.018, -0.018)) * vec2(1.0, 0.8)));
		float inside = 1.0 - smoothstep(1.0 - soft, 1.0 + soft, r);
		vec3 under = color;
		// Fordítva töri meg a fényt: felül sötétebb, alul összegyűlik benne.
		vec3 water = under * mix(1.25, 0.72, smoothstep(-0.9, 0.9, n.y));
		water += vec3(0.55, 0.42, 0.28) * smoothstep(0.55, 0.0, length(n - vec2(-0.25, -0.5)));
		water *= 1.0 - 0.45 * smoothstep(0.72, 1.0, r);
		water += vec3(0.35, 0.36, 0.42) * smoothstep(0.1, 0.0, abs(r - 0.86)) * smoothstep(0.0, -0.8, n.y);
		water += vec3(1.3) * smoothstep(0.24, 0.12, length((n - vec2(0.34, 0.05)) * vec2(1.0, 0.7)));
		water += vec3(0.7) * smoothstep(0.12, 0.05, length(n - vec2(-0.45, -0.62)));
		color = mix(color, water, inside);
	}

	float along = clamp((e.x + 0.33) / 0.7, 0.0, 1.0);
	float lash = max(abs(e.y - lid) - mix(0.012, 0.045, along), abs(e.x - 0.01) - 0.33);
	lash = min(lash, segment(e, vec2(0.3, lid), vec2(0.45, lid + 0.13)) - 0.016);
	lash = min(lash, segment(e, vec2(0.2, lid), vec2(0.3, lid + 0.15)) - 0.015);
	lash = min(lash, segment(e, vec2(0.32, lid), vec2(0.5, lid + 0.03)) - 0.016);
	color = mix(color, ink * 0.5, fill(lash));

	float brow = segment(face, vec2(0.24, 0.5), vec2(0.58, 0.47));
	color = mix(color, ink * 0.6, fill(brow - mix(0.026, 0.01, smoothstep(0.24, 0.58, face.x))));

	// Lekerekített, háromszög orr és sima csík száj.
	vec2 n = face - vec2(0.0, -0.27);
	n.x = sqrt(n.x * n.x + 0.0009);
	float nose = max((n.x - 0.1 * (n.y + 0.075) / 0.1) * 0.72, n.y - 0.025 + n.x * n.x * 0.8) - 0.045;
	color = mix(color, ink * vec3(0.8, 0.7, 1.2), fill(nose));
	vec2 gleam = (n - vec2(-0.04, 0.035)) / vec2(0.05, 0.02);
	color += 0.22 * exp(-dot(gleam, gleam));
	color = mix(color, ink * 0.7, fill(segment(face, vec2(-0.12, -0.55), vec2(0.12, -0.55)) - 0.02));

	// Fül belseje és a bunda: lágy átmenettel.
	color = mix(color, ear_inner, smoothstep(0.1, 0.85, mask.b));
	float wool = smoothstep(0.3, 0.75, mask.r);
	color = mix(color, fleece, wool);
	return vec4(color, flat_light * (1.0 - wool));
}

vec3 paint_torso() {
	vec3 color = cloth;
	float stripe = abs(at.z + 0.5) - 1.3;
	// A vállán nem fut föl, mert ott a ruhaujj mellől kilátszana.
	color = mix(color, trim, fill(stripe) * step(4.0, abs(at.x)) * fill(at.y + 4.2));
	float front = step(0.0, at.z);
	color = mix(color, trim * 0.55, fill(abs(at.x) - 0.75) * front);
	color = mix(color, trim * 1.25, fill(abs(at.x) - 0.32) * front);
	// Bordás derékpasszé.
	float ribs = 0.88 + 0.12 * smoothstep(-0.4, 0.4, sin(atan(at.x, at.z) * 44.0));
	color = mix(color, trim * ribs, fill(abs(at.y + 13.4) - 1.3));
	return mix(color, cloth, fill(at.y + 14.7));
}

float ribbing() {
	return 0.88 + 0.12 * smoothstep(-0.4, 0.4, sin(atan(at.x, at.z) * 18.0));
}

// Oldalt csík fut végig rajta, alul keskeny, bordás szegély.
vec3 paint_trousers(float outer) {
	vec3 color = mix(cloth, trim, fill(abs(at.z) - 0.8) * step(0.0, outer));
	return mix(color, trim * 0.5 * ribbing(), fill(0.972 - at.y));
}

// Kötött gyapjú: hosszanti bordák, a vége előtt két sötétebb csík; a rojtja a csíkok színét kapja.
vec3 paint_scarf() {
	// Kötött bordák, bennük V alakú szemek; messziről kisimulnak, hogy ne vibráljanak.
	float rows = at.y * 26.0;
	float stitch = at.x * 190.0 + 2.2 * abs(sin(rows * 0.5));
	float knit = 1.0 + 0.1 * sin(rows) * (1.0 - smoothstep(0.7, 2.0, fwidth(rows)))
		+ 0.07 * sin(stitch) * (1.0 - smoothstep(0.7, 2.0, fwidth(stitch)));
	vec3 color = plain * knit;
	vec3 dark = plain * vec3(0.55, 0.5, 0.55);
	color = mix(color, dark, fill(abs(at.x - 0.83) - 0.018));
	color = mix(color, dark, fill(abs(at.x - 0.905) - 0.018));
	// A visszája egy árnyalattal sötétebb.
	return color * (at.z < 0.0 ? 0.84 : 1.0);
}

// Szürkésfekete, egy darabból álló búvármaszk: szövött oldal, fekete szegély, lencsekeret, két kerek szelep és kopoltyúrések.
// A visszaadott w: mennyire fényes ott az anyaga.
vec4 paint_mask() {
	vec2 p = mask_angles(at);
	vec2 weave = vec2(p.x * 7.0, p.y * 7.0);
	float near_ = 1.0 - smoothstep(0.25, 0.6, fwidth(weave.x) + fwidth(weave.y));
	vec3 color = mix(vec3(0.2, 0.205, 0.22), mix(vec3(0.095, 0.098, 0.108), vec3(0.32, 0.328, 0.35), mask_tooth(weave)), near_);
	float shine = 0.1;
	// A kopoltyúk a sima, sötét betétben ülnek.
	float gills = mask_gills(p);
	color = mix(color, vec3(0.11, 0.113, 0.122), fill(gills - 0.085));
	color = mix(color, vec3(0.38, 0.388, 0.41), fill(abs(gills - 0.048) - 0.012));
	color = mix(color, vec3(0.004), fill(gills - 0.034));
	float edge = mask_edge(p);
	float rim = fill(-0.105 - edge);
	color = mix(color, vec3(0.035, 0.036, 0.04), rim);
	shine = mix(shine, 0.45, rim);
	float glass = mask_lens(p);
	float frame = fill(glass - 0.1);
	color = mix(color, vec3(0.075, 0.077, 0.085), frame);
	color = mix(color, vec3(0.2, 0.205, 0.22), fill(abs(glass - 0.088) - 0.009));
	shine = mix(shine, 1.0, frame);
	float valve = mask_valve(p);
	vec2 hub = (vec2(abs(p.x), p.y) - vec2(0.5, -0.68)) * vec2(0.8, 1.0);
	float r = length(hub);
	float spoke = abs(fract(atan(hub.y, hub.x) * 10.0 / TAU) - 0.5) * r * TAU / 10.0;
	vec3 plastic = vec3(0.06, 0.062, 0.068);
	plastic = mix(plastic, vec3(0.19, 0.195, 0.21), fill(abs(r - 0.172) - 0.01));
	plastic = mix(plastic, vec3(0.003), fill(max(spoke - 0.02, abs(r - 0.108) - 0.036)));
	color = mix(color, plastic, fill(valve));
	shine = mix(shine, 0.9, fill(valve));
	return vec4(color, shine);
}

vec3 paint_foot() {
	// A boka és a gyapjúgallér világos, alatta sötét, fényes pata: a teteje felé világosodó perem, elöl hasíték.
	float curl = sin(at.x * 5.0 + sin(at.y * 4.0) * 1.4) * sin(at.z * 5.0 - at.y * 2.0);
	vec3 color = skin * (0.90 + 0.10 * curl);
	float line = at.y + 1.15 - 0.16 * at.z + 0.10 * sin(atan(at.x, at.z) * 7.0);
	vec3 horn = hoof * mix(0.62, 1.15, smoothstep(-3.6, -1.2, at.y)) * (0.94 + 0.06 * sin(at.y * 9.0));
	color = mix(color, horn, fill(line));
	return mix(color, hoof * 0.25, fill(max(abs(at.x) - 0.22, 1.6 - at.z)) * step(at.y, -1.2));
}

void fragment() {
	vec4 color = vec4(plain, 0.0);
	float polish = 1.0;
	if (part == 0) {
		color = paint_head();
	} else if (part == 1) {
		color.rgb = paint_torso();
	} else if (part == 2) {
		color.rgb = paint_foot();
	} else if (part == 3) {
		color.rgb = mix(skin, trim * ribbing(), fill(1.5 - at.y));
	} else if (part == 5) {
		color.rgb = paint_trousers(at.x * side);
	} else if (part == 6) {
		color.rgb = cloth;
	} else if (part == 7) {
		color.rgb = paint_scarf();
	} else if (part == 8) {
		vec4 mask_paint = paint_mask();
		color.rgb = mask_paint.rgb;
		polish = mask_paint.w;
	} else if (part == 9) {
		// A lemezkék a tövüknél sötétek, a hegyük felé élő kopoltyúvörösek, belégzéskor fölizzanak.
		float ember = smoothstep(0.1, 0.9, mask.r);
		vec3 flesh = mix(vec3(0.05, 0.014, 0.02), vec3(0.48, 0.02, 0.03), ember);
		float glow = ember * ember * (0.1 + 0.6 * gill_breath);
		color = vec4(mix(flesh, vec3(1.0, 0.16, 0.08), glow), glow * 0.8);
	}
	// A mélyedések lágyan, melegen sötétednek.
	vec3 deep = part == 0 ? mix(vec3(0.8, 0.69, 0.66), vec3(0.84, 0.77, 0.7), mask.r) : vec3(0.72);
	vec3 shade = mix(deep, vec3(1.0), smoothstep(0.0, 0.85, mask.a));
	color.rgb *= mix(shade, vec3(1.0), color.a);
	float gleam = 0.0;
	if (soaked > 0.0) {
		float wool = part == 0 ? smoothstep(0.3, 0.75, mask.r) : 0.0;
		float locks = part == 0 ? wet_locks(at) : 1.0;
		vec3 dark = color.rgb * mix(vec3(0.76, 0.77, 0.8), vec3(0.74, 0.68, 0.62) * mix(0.74, 1.06, locks), wool);
		color.rgb = mix(color.rgb, dark, soaked * (1.0 - color.a));
		// A fény iránya ugyanaz, mint a figurát megvilágító napé (PlayerRig3D).
		float toward = max(dot(NORMAL, normalize(vec3(-0.244, 0.356, 0.903))), 0.0);
		gleam = 0.5 * pow(toward, 34.0) + 0.1 * pow(toward, 7.0);
		gleam *= mix(1.0, 0.25 + 0.9 * locks * locks, wool);
		if (part != 4 && part < 7 && wool < 0.5) {
			vec2 skin_at = part >= 5 ? vec2(atan(at.x, at.z) * 4.0, -at.y * 18.0) : vec2(atan(at.x, at.z) * (part == 0 ? 11.0 : 8.0), at.y);
			vec2 bead = wet_beads(skin_at);
			color.rgb = mix(color.rgb, color.rgb * 0.8 + 0.1, bead.x * (1.0 - color.a));
			// A sötét ruhán visszafogottabban csillan, különben csillagos égnek látszana.
			gleam = max(gleam, (part == 0 || part == 3 ? 0.6 : 0.22) * bead.y);
		}
		// A vizes szövet matt marad, a maszk anyagonként másképp csillan.
		gleam *= soaked * (1.0 - color.a) * (part == 7 ? 0.1 : part == 8 ? 0.8 * polish : 1.0);
	}
	ALBEDO = color.rgb * (1.0 - color.a);
	EMISSION = color.rgb * color.a + vec3(0.92, 0.97, 1.0) * gleam;
	ROUGHNESS = 1.0;
	if (indoors) {
		// Ugyanaz a lágy, rajzos árnyékolás, mint a saját nézetében, de a szoba színeivel.
		vec3 way = normalize((VIEW_MATRIX * vec4(key_way, 0.0)).xyz);
		EMISSION += ALBEDO * (fill_tone + key_tone * smoothstep(-1.0, 1.0, dot(NORMAL, way)));
		ALBEDO = vec3(0.0);
	}
}
