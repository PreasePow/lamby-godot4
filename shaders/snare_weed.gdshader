// A ragadozó hínár: a háló egy egyenes szár, ezt hajlítja a gerincpontok mentén. UV.x = hol tart a szár mentén (0 a tő, 1 a hegy).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "land_mist.gdshaderinc"
#include "nearer.gdshaderinc"

const int POINTS = 36;
// x, y: hely (képpont, fölfelé pozitív); z: ennyivel közelebb a nézőhöz; w: mennyire nyitottak itt a levelek.
uniform vec4 spine[POINTS];
uniform vec3 light = vec3(0.3, 0.38, 0.5);
// Támadáskor lüktető erek; a vágás fölvillanása; eddig van meg a szár.
uniform float rage = 0.0;
uniform float flash = 0.0;
uniform float whole = 1.0;
global uniform vec4 figure_spot;

varying vec4 paint;
varying vec3 spot;
varying vec2 place;
varying float turned;

vec4 along(float t) {
	float s = clamp(t, 0.0, 0.9999) * float(POINTS - 1);
	int i = int(s);
	float f = s - float(i);
	vec4 a = spine[max(i - 1, 0)];
	vec4 b = spine[i];
	vec4 c = spine[i + 1];
	vec4 d = spine[min(i + 2, POINTS - 1)];
	return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
}

void vertex() {
	float t = UV.x * whole;
	vec4 at = along(t);
	vec4 ahead = along(min(t + 0.012, 1.0));
	vec4 behind = along(max(t - 0.012, 0.0));
	vec2 way = normalize(ahead.xy - behind.xy + vec2(0.0001, 0.0001));
	// A szár körüli csavarodás: a levelek a tekeredésben is kifelé állnak.
	float turn = UV.x * 9.0 + sin(TIME * 0.9 + UV.x * 5.0) * 0.35;
	vec2 cross_ = vec2(VERTEX.x * cos(turn) - VERTEX.z * sin(turn), VERTEX.x * sin(turn) + VERTEX.z * cos(turn));
	float leaf = UV.y;
	cross_ *= mix(1.0, at.w, leaf);
	float ends = smoothstep(0.0, 0.03, UV.x) * smoothstep(1.02, 0.86, UV.x);
	vec2 side = vec2(way.y, -way.x);
	vec2 p = at.xy + side * cross_.x * mix(1.0, ends, leaf) + way * VERTEX.y * leaf * at.w;
	p += side * leaf * sin(TIME * 2.3 + UV.x * 17.0) * 1.6 * at.w;
	vec3 world = vec3(p * 0.01, 0.0);
	paint = COLOR;
	spot = vec3(p, at.z + cross_.y);
	place = vec2(UV.x, leaf);
	turned = cross_.y / max(length(cross_), 0.5);
	POSITION = nearer(world, at.z + cross_.y, VIEW_MATRIX, PROJECTION_MATRIX, INV_VIEW_MATRIX[3].xyz);
}

void fragment() {
	if (place.x > whole * 1.001 && whole < 0.999) {
		discard;
	}
	vec3 color = paint.rgb;
	// A néző felé eső oldala világosabb.
	color *= light * (1.15 + 0.55 * turned);
	vec3 to = figure_spot.xyz * vec3(100.0, 100.0, 0.0) + vec3(0.0, 20.0, 70.0) - vec3(spot.xy, 0.0);
	float near = exp(-dot(to, to) / 62000.0);
	color += paint.rgb * vec3(0.30, 0.41, 0.45) * near * (0.8 + 0.3 * turned);
	// Az erei: nyugalomban alig sejthetők, támadáskor végigfut rajtuk a vöröses fény.
	float wave = 0.5 + 0.5 * sin(place.x * 42.0 - TIME * (5.0 + 9.0 * rage));
	float vein = (1.0 - paint.a) * (0.05 + rage * (0.35 + 0.65 * wave));
	color += vec3(0.95, 0.16, 0.30) * vein * (1.0 + rage * (hdr - 1.0));
	color += vec3(0.8, 0.9, 0.6) * flash * 0.5;
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
}
