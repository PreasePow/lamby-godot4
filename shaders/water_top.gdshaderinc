// A tó felszíne fölülről nézve: apró hullámok, csillogás, a túlpart felé az ég színe.
// TRACED esetén a tükörképet sugárkövetés adja: minden képpontból egy sugár indul a hullámról visszaverődve,
// és lépésenként megkeresi, mit talál el a képernyőn látható térben. Bármelyik videókártyán fut.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
#include "lights_on.gdshaderinc"
#include "water_light.gdshaderinc"

uniform vec4 near_color : source_color = vec4(0.20, 0.52, 0.58, 0.76);
uniform vec4 far_color : source_color = vec4(0.80, 0.86, 0.87, 0.96);
uniform vec4 spark : source_color = vec4(1.0, 0.97, 0.9, 1.0);

// x = mennyire esik.
global uniform vec4 weather;

varying vec2 place;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Esőcseppek karikái a vízen: minden négyzetben újra és újra máshol egy szétfutó kör.
float rings(vec2 p) {
	float sum = 0.0;
	for (int k = 0; k < 3; k++) {
		vec2 q = p / 58.0 + float(k) * vec2(0.37, 0.61);
		vec2 cell = floor(q);
		float beat = TIME * 1.5 + dice(cell + float(k) * 7.0) * 9.0;
		float age = fract(beat);
		vec2 seat = 0.3 + 0.4 * vec2(dice(cell + floor(beat)), dice(cell + floor(beat) + 4.7));
		float r = length(fract(q) - seat);
		sum += smoothstep(0.035, 0.0, abs(r - age * 0.3)) * (1.0 - age) * (1.0 - age);
	}
	return sum;
}

float wave(vec2 p) {
	return sin(p.x * 0.021 + TIME * 1.1) * 2.6 + sin(p.x * 0.047 - TIME * 1.7 + p.y * 0.02) * 1.7 + sin(p.x * 0.11 + TIME * 2.6 + p.y * 0.05) * 0.9;
}

void vertex() {
	place = VERTEX.xz;
	VERTEX.y += wave(place) * smoothstep(-900.0, -100.0, place.y);
}

#ifdef TRACED
uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
const int STEPS = 40;

// A képernyő egy pontján látszó tárgy távolsága a kamerától (negatív z).
float seen_z(vec2 at, mat4 back) {
	float depth = textureLod(depths, at, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 point = back * vec4(vec3(at, depth) * 2.0 - 1.0, 1.0);
#else
	vec4 point = back * vec4(at * 2.0 - 1.0, depth, 1.0);
#endif
	return point.z / point.w;
}

vec2 on_screen(vec3 point, mat4 lens) {
	vec4 clip = lens * vec4(point, 1.0);
	return clip.xy / clip.w * 0.5 + 0.5;
}

// xy = hol látszik, amit a sugár eltalált; z = mennyire biztos.
vec3 trace(vec3 from, vec3 way, mat4 lens, mat4 back, float jitter) {
	float far = 0.25 + 0.2 * jitter;
	float before = 0.0;
	vec2 at = vec2(0.0);
	for (int i = 0; i < STEPS; i++) {
		vec3 point = from + way * far;
		at = on_screen(point, lens);
		if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0) {
			return vec3(clamp(at, 0.0, 1.0), 0.0);
		}
		float gap = seen_z(at, back) - point.z;
		if (gap > 0.0 && gap < 1.2 + far * 0.28) {
			// Eltalált valamit: pontosítás felezéssel.
			float low = before;
			float high = far;
			for (int k = 0; k < 5; k++) {
				float middle = (low + high) * 0.5;
				point = from + way * middle;
				at = on_screen(point, lens);
				if (seen_z(at, back) > point.z) {
					high = middle;
				} else {
					low = middle;
				}
			}
			return vec3(at, 1.0);
		}
		before = far;
		far += 0.22 + far * 0.115;
	}
	// Semmit nem ért el: az ég látszik benne.
	return vec3(at, 1.0);
}
#endif

void fragment() {
	float away = smoothstep(60.0, -1450.0, place.y);
	vec4 color = mix(near_color, far_color, pow(away, 0.8));
	// Festett hullámok: a dombjuk az eget, a völgyük a mélyet mutatja; a távolban egyre laposabbak és sűrűbbek.
	float stretch = place.y * mix(0.09, 0.035, away);
	float bend = sin(place.x * 0.011 + TIME * 0.5) * 1.6;
	float swell = sin(stretch * 2.0 + bend + TIME * 0.7) * sin(place.x * 0.017 + stretch * 0.6 - TIME * 0.35);
	float chop = sin(stretch * 5.3 - bend * 1.7 + place.x * 0.023 - TIME * 1.1) * sin(place.x * 0.041 - stretch * 1.9 + TIME * 0.8);
	float ripple = swell + 0.55 * chop;
	float quiet = 1.0 - away * 0.55;
	color.rgb = mix(color.rgb, vec3(0.72, 0.91, 0.92), smoothstep(0.30, 1.15, ripple) * 0.46 * quiet);
	color.rgb = mix(color.rgb, vec3(0.07, 0.33, 0.43), smoothstep(0.25, 1.15, -ripple) * 0.40 * quiet);
	// A túlpart zöldje visszatükröződik, remegve; középen az ég halvány rózsaszínje.
	float bank = smoothstep(0.80 + 0.05 * swell, 0.99, away);
	color.rgb = mix(color.rgb, vec3(0.50, 0.62, 0.50), bank * 0.55);
	color.rgb = mix(color.rgb, vec3(0.96, 0.88, 0.90), smoothstep(0.35, 0.62, away + 0.05 * ripple) * (1.0 - smoothstep(0.66, 0.9, away)) * 0.30);
	// Közel a partunkhoz a fény hálója táncol a víz színén.
	if (away < 0.42) {
		float lace = net(vec2(place.x * 0.026, place.y * 0.052)) * (1.0 - smoothstep(0.02, 0.42, away));
		color.rgb = mix(color.rgb, vec3(0.86, 1.0, 0.97), lace * 0.34);
	}
	float glint = smoothstep(0.86, 0.97, sin(place.x * 0.05 + stretch * 3.0 + TIME * 0.9) * sin(place.x * 0.021 - stretch * 1.7 + TIME * 0.6));
	// Borús időben a víz is szürkébb és sötétebb.
	color.rgb = mix(color.rgb, vec3(dot(color.rgb, vec3(0.3, 0.55, 0.15))) * vec3(0.78, 0.86, 0.92), weather.x * 0.6);
	vec3 water = dimmed(color.rgb, OUTPUT_IS_SRGB) * (1.0 - 0.45 * night_now());
#ifdef TRACED
	// A hullámok dőlése: ettől remeg és nyúlik el a tükörkép.
	float calm = mix(1.0, 0.45, away);
	vec3 tilt = vec3(
		0.03 * sin(place.x * 0.047 - TIME * 1.7 + place.y * 0.02) + 0.018 * sin(place.x * 0.11 + TIME * 2.6 + place.y * 0.05),
		1.0,
		0.035 * sin(stretch * 5.0 + TIME * 1.2 + sin(place.x * 0.013) * 2.0) + 0.02 * sin(stretch * 13.0 - TIME * 1.9 + place.x * 0.021)) * vec3(calm, 1.0, calm);
	vec3 up = normalize((VIEW_MATRIX * vec4(normalize(tilt), 0.0)).xyz);
	vec3 eye = normalize(VERTEX);
	vec3 way = reflect(eye, up);
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec3 hit = trace(VERTEX, way, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, jitter);
	vec3 mirror = textureLod(picture, hit.xy, 0.0).rgb;
	// Laposan nézve erősebben tükröz; a kép széle felé finoman elfogy.
	float grazing = pow(1.0 - clamp(dot(-eye, up), 0.0, 1.0), 2.0);
	float edge = smoothstep(0.0, 0.06, hit.x) * smoothstep(1.0, 0.94, hit.x) * smoothstep(0.0, 0.05, hit.y) * smoothstep(1.0, 0.95, hit.y);
	float power = hit.z * edge * mix(0.35, 0.86, grazing);
	water = mix(water, mirror * mix(0.92, 1.0, away), power);
	color.a = mix(color.a, 0.97, power);
#endif
	water = mix(water, dimmed(spark.rgb, OUTPUT_IS_SRGB) * (1.0 - 0.45 * night_now()), glint * 0.45);
	if (weather.x > 0.0) {
		water = mix(water, dimmed(vec3(0.86, 0.91, 0.94), OUTPUT_IS_SRGB) * (1.0 - 0.45 * night_now()), clamp(rings(place), 0.0, 1.0) * 0.55 * weather.x * (1.0 - away * 0.8));
	}
	ALBEDO = water;
	ALPHA = color.a;
}
