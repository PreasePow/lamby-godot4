// Kristály a barlangban: a szem sugara megtörik a lapján, és végigfut a belsejében a túlsó lapokig.
// Így bent látszanak a hátsó élek, elmozdulnak, ahogy elúszol mellette, a lapok pedig fel-felvillannak.
// UV: hol jár a lapon (oldalt, a lap távolsága a tengelytől); UV2: magasság és teljes hossz, mind sugárban mérve.
// TANGENT: a kristály hossztengelye. COLOR: színe, az a a kristály száma.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "land_mist.gdshaderinc"

uniform sampler2D earth : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec4 figure_spot;

varying vec3 tone;
varying flat float seed;
varying flat vec3 out_;
varying flat vec3 axis;
varying vec3 spot;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	tone = COLOR.rgb;
	seed = floor(COLOR.a * 255.0 + 0.5);
	out_ = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	axis = normalize(mat3(MODEL_MATRIX) * TANGENT);
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// A legközelebbi túlsó lap a sugár útján: melyik, milyen messze, és mennyire közel az élhez.
vec3 leave(vec2 at, vec2 way, float wide, float from) {
	float best = 1e5;
	float next = 1e5;
	float which = 0.0;
	for (int k = 0; k < 6; k++) {
		vec2 side = vec2(cos(float(k) * 1.0471976), sin(float(k) * 1.0471976));
		float c = dot(way, side);
		if (c > 0.02 && float(k) != from) {
			float t = max(0.0, (wide - dot(at, side)) / c);
			if (t < best) {
				next = best;
				best = t;
				which = float(k);
			} else {
				next = min(next, t);
			}
		}
	}
	return vec3(which, best, next - best);
}

void fragment() {
	vec3 eye = normalize(spot - CAMERA_POSITION_WORLD);
	vec3 n = normalize(out_);
	vec3 up = normalize(axis - n * dot(axis, n));
	vec3 side = cross(up, n);
	float wide = max(UV.y, 0.02);
	float high = UV2.x;
	float full = UV2.y;
	float share = clamp(high / full, 0.0, 1.0);
	// A lap száma: minden lapnak más a fénye.
	float own = dice(floor(n.xy * 9.0 + 0.5) + seed);

	vec3 bent = refract(eye, n, 0.66);
	vec2 way = vec2(dot(bent, n), dot(bent, side));
	float climb = dot(bent, up);
	vec2 at = vec2(wide, UV.x);
	vec3 one = leave(at, way, wide, 0.0);
	vec2 there = at + way * one.y;
	float tall = high + climb * one.y;
	vec2 wall = vec2(cos(one.x * 1.0471976), sin(one.x * 1.0471976));
	vec3 two = leave(there, reflect(way, wall), wide, one.x);
	float tall2 = tall + climb * two.y;

	// Bent: a hátsó lapok foltjai, vékony fényes élekkel; lejjebb tejesebb, fölfelé tisztább.
	float inner = 0.42 + 0.85 * pow(dice(vec2(one.x + own * 7.0, seed)), 1.6);
	inner *= 0.55 + 0.75 * dice(vec2(two.x * 3.0 + one.x, seed + 4.0));
	inner *= 0.7 + 0.45 * sin(tall2 * 0.9 + one.x * 2.1 + seed);
	float line = smoothstep(0.1, 0.0, one.z) * 0.5 + smoothstep(0.09, 0.0, two.z) * 0.22;
	// Repedések és felhők a belsejében, a sugár útjának felénél.
	vec2 cloud = vec2(at.y + way.y * one.y * 0.5, high + climb * one.y * 0.5) * 0.11 + seed * 0.37;
	float veil = texture(earth, cloud).b;
	float crack = smoothstep(0.035, 0.0, abs(fract(cloud.y * 1.7 + cloud.x * 2.3 + (veil - 0.5) * 0.5) - 0.5)) * smoothstep(0.35, 0.6, veil);
	float depth = mix(0.42, 1.0, smoothstep(0.0, 0.7, share));
	vec3 color = tone * (inner * depth + line * depth + crack * 0.4 + 0.12 * veil * (1.0 - share));
	color += mix(tone, vec3(1.0), 0.6) * line * line * 0.5 * depth;
	// A hegye felé összegyűlik a fény.
	color += mix(tone, vec3(1.0), 0.35) * smoothstep(0.72, 1.0, share) * (0.12 + 0.3 * own);

	// Kívül: finom növekedési csíkok, világos élek, peremfény.
	float ridge = sin(high * 23.0 + sin(high * 7.0 + seed) * 2.0) * smoothstep(0.2, 0.9, dice(vec2(floor(high * 3.0), seed + own)));
	float edge = smoothstep(0.11, 0.02, wide * 0.57735 - abs(UV.x));
	float rim = pow(1.0 - clamp(-dot(eye, n), 0.0, 1.0), 4.0);
	color *= 1.0 + 0.09 * ridge;
	color += mix(tone, vec3(1.0), 0.45) * (edge * 0.34 * depth + rim * 0.3 * depth);

	// Tükröződés: két állandó derengés és a Lamby körüli fény; a lap egyszerre villan fel.
	vec3 ray = reflect(eye, normalize(n + up * 0.03 * ridge));
	vec3 lamp = normalize(vec3(figure_spot.xy, 0.0) + vec3(0.0, 0.2, 0.7) - spot);
	float glint = pow(max(dot(ray, normalize(vec3(-0.45, 0.55, 0.7))), 0.0), 26.0) * 0.55 + pow(max(dot(ray, normalize(vec3(0.7, 0.1, 0.7))), 0.0), 40.0) * 0.4;
	glint += pow(max(dot(ray, lamp), 0.0), 20.0) * 0.6 * exp(-distance(spot.xy, figure_spot.xy) * 0.35);
	color += mix(vec3(1.0), tone, 0.25) * glint * depth;
	// Apró szikrák, amik a szem mozdulására gyúlnak és hunynak ki.
	vec2 grid = vec2(UV.x, high) * 4.0;
	vec2 cell = floor(grid) + seed;
	float when = sin(dice(cell) * 60.0 + dot(eye.xy, vec2(90.0, 70.0)) + TIME * 0.5);
	color += vec3(1.0) * smoothstep(0.16, 0.0, length(fract(grid) - 0.3 - 0.4 * vec2(dice(cell + 2.0), dice(cell + 6.0)))) * smoothstep(0.93, 1.0, when) * 0.8;
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
}
