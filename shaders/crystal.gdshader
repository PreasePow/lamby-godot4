// Sugárkövetett kristályok. Minden képpontból valódi sugár indul: a lapon egy része visszaverődik, a többi megtörik,
// a kristályban lapról lapra pattan (ahol a szög engedi, teljesen visszaverődve), és ahol kilép, ott megnézi, mit talál:
// a csokor többi kristályát, Lambyt, a sziklát. A három alapszín kicsit másképp törik, ettől szivárványos a széle.
// A table soronként egy kristály pontos alakja; a háló (UV.x: hányadik kristály) csak kijelöli a képpontokat.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "land_mist.gdshaderinc"

uniform sampler2D earth : filter_linear_mipmap_anisotropic, repeat_enable;
uniform highp sampler2D table : filter_nearest, repeat_disable;
global uniform vec4 figure_spot;

const int BOUNCES = 5;

varying flat float which;
varying highp vec3 spot;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	which = UV.x;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
}

vec4 fact(int row, int column) {
	return texelFetch(table, ivec2(column, row), 0);
}

// A hegy k-adik lapja a kristály saját terében: a síkja (xyz irány, w távolság).
vec4 cap(int k, float shoulder, float tall, float lean) {
	float a = float(k) * 1.0471976;
	vec3 p = vec3(cos(a), sin(a), shoulder);
	vec3 q = vec3(cos(a + 1.0471976), sin(a + 1.0471976), shoulder);
	vec3 n = normalize(cross(q - p, vec3(lean, 0.0, tall) - p));
	return vec4(n, dot(n, p));
}

vec3 wall_of(int k) {
	float a = (float(k) + 0.5) * 1.0471976;
	return vec3(cos(a), sin(a), 0.0);
}

// Kívülről eltalálja-e a sugár ezt a kristályt? Visszaadja a távolságot (különben -1) és a lap irányát.
float strikes(vec3 o, vec3 d, float shoulder, float tall, float lean, out vec3 n) {
	float enter = 0.0;
	float leave = 1e5;
	n = vec3(0.0);
	for (int k = 0; k < 12; k++) {
		vec4 plane = k < 6 ? vec4(wall_of(k), 0.8660254) : cap(k - 6, shoulder, tall, lean);
		float c = dot(d, plane.xyz);
		float gap = plane.w - dot(o, plane.xyz);
		if (abs(c) < 1e-4) {
			if (gap < 0.0) return -1.0;
		} else if (c < 0.0) {
			if (gap / c > enter) {
				enter = gap / c;
				n = plane.xyz;
			}
		} else {
			leave = min(leave, gap / c);
		}
	}
	return enter > 0.02 && enter < leave ? enter : -1.0;
}

// Egy téglalap alakú fényforrás képe a sugár irányában (across: a hosszabbik oldala).
float pane(vec3 d, vec3 to, vec3 across, vec2 size) {
	float c = dot(d, to);
	if (c < 0.05) return 0.0;
	vec2 at = abs(vec2(dot(d, across), dot(d, cross(to, across)))) / c;
	vec2 rim = smoothstep(size * 1.15, size * 0.45, at);
	return rim.x * rim.y;
}

// A fények, amiket a lapok tükröznek és megtörnek: kettő elölről, kettő hátulról, és fölülről a víz derengése.
vec3 lamps(vec3 d) {
	return vec3(0.85, 0.95, 1.0) * (6.0 * pane(d, vec3(-0.4488, 0.5486, 0.7055), vec3(0.7738, 0.6334, 0.0), vec2(0.5, 0.17))
			+ 4.0 * pane(d, vec3(0.6917, 0.2965, 0.6588), vec3(-0.394, 0.919, 0.0), vec2(0.7, 0.1))
			+ 3.0 * pane(d, vec3(0.35, 0.45, -0.8216), vec3(0.7894, -0.614, 0.0), vec2(0.5, 0.13))
			+ 2.2 * pane(d, vec3(-0.6, 0.25, -0.76), vec3(0.3846, 0.9231, 0.0), vec2(0.6, 0.11))
			+ 0.35 * pow(max(d.y, 0.0), 3.0));
}

// A csokor köré képzelt szikla: a talaj, amiből kinőttek, és mögöttük a barlang fala; a csokor fénye süti meg.
vec3 rock(vec3 o, vec3 d, vec3 root, vec3 up, vec3 tone, float reach) {
	float t = 1e5;
	float c = dot(d, up);
	if (c < -0.01) t = dot(root - o, up) / c;
	if (d.z < -0.01) t = min(t, (root.z - 130.0 - o.z) / d.z);
	vec3 color = vec3(0.012, 0.018, 0.028);
	// A tövénél a pont már a talaj síkja alatt van: ott maga a szikla látszik, nem a sötét.
	t = max(t, 0.0);
	if (t < 4000.0) {
		vec3 at = o + d * t;
		float far = length(at - root - up * reach * 0.4) / (reach * 1.9);
		float grain = 0.45 + 0.9 * texture(earth, (at.xy + at.z * vec2(0.6, 0.35)) / 430.0).b;
		color = (tone * (0.5 * exp(-far * far * 2.6) + 0.1 * exp(-far * far)) * (d.z < -0.6 ? 0.75 : 1.15) + vec3(0.02, 0.03, 0.045)) * grain;
	}
	return color;
}

// Lamby a sugár útjában: bundás feje, piros sála és sötét ruhája gömbökből.
vec4 lamby(vec3 o, vec3 d) {
	vec4 best = vec4(0.0, 0.0, 0.0, 1e5);
	vec3 foot = vec3(figure_spot.xy * 100.0, 0.0);
	for (int k = 0; k < 3; k++) {
		vec4 ball = k == 0 ? vec4(0.0, 44.0, 0.0, 17.0) : (k == 1 ? vec4(0.0, 27.0, 0.0, 9.5) : vec4(0.0, 13.0, 0.0, 12.0));
		vec3 from = o - foot - ball.xyz;
		float b = dot(from, d);
		float h = b * b - dot(from, from) + ball.w * ball.w;
		if (h > 0.0) {
			float t = -b - sqrt(h);
			if (t > 0.5 && t < best.w) {
				vec3 n = (from + d * t) / ball.w;
				vec3 tone = k == 0 ? vec3(0.78, 0.7, 0.56) : (k == 1 ? vec3(0.62, 0.05, 0.05) : vec3(0.06, 0.07, 0.1));
				best = vec4(tone * (0.35 + 0.5 * max(n.y * 0.5 + 0.5, 0.0)), t);
			}
		}
	}
	return best;
}

// shine: mennyire látszanak a fények. A lapokon átnézve csak derengenek, különben egy egész lap fehérre égne.
// Mit talál a sugár a kristályon kívül? near: nézze-e meg a csokor többi kristályát is.
vec3 outside(vec3 from, vec3 go, int me, int first, int many, bool near, vec3 heart, vec3 out_, vec3 tone, float reach, float shine) {
	vec3 seen = vec3(0.0);
	float hit = 1e5;
	if (near) {
		for (int i = 0; i < many; i++) {
			int row = first + i;
			if (row == me) continue;
			vec4 r = fact(row, 0);
			vec4 a = fact(row, 1);
			vec3 to = r.xyz + a.xyz * a.w * r.w * 0.5 - from;
			float half_ = a.w * r.w * 0.5 + r.w;
			float b = dot(to, go);
			if (dot(to, to) - b * b > half_ * half_) continue;
			vec4 s = fact(row, 2);
			vec4 p = fact(row, 3);
			mat3 frame = mat3(s.xyz, cross(a.xyz, s.xyz), a.xyz);
			vec3 o = (from - r.xyz) * frame / r.w;
			vec3 n;
			float t = strikes(o, go * frame, s.w, a.w, p.a, n);
			if (t > 0.0 && t * r.w < hit) {
				hit = t * r.w;
				float high = clamp((o.z + (go * frame).z * t) / a.w, 0.0, 1.0);
				vec3 m = frame * n;
				seen = p.rgb * (0.30 + 0.36 * high * high) * (0.76 + 0.24 * dot(m, vec3(-0.45, 0.55, 0.7))) + lamps(reflect(go, m)) * 0.16;
			}
		}
	}
	vec4 figure = lamby(from, go);
	if (figure.w < hit) return figure.rgb;
	if (hit < 9e4) return seen;
	return rock(from, go, heart, out_, tone, reach) + lamps(go) * shine;
}

void fragment() {
	int me = int(which + 0.5);
	vec4 root = fact(me, 0);
	vec4 axis = fact(me, 1);
	vec4 side = fact(me, 2);
	vec4 paint = fact(me, 3);
	vec4 bunch = fact(me, 4);
	vec3 out_ = fact(me, 5).xyz;
	vec3 tone = paint.rgb;
	float fat = root.w;
	float tall = axis.w;
	mat3 frame = mat3(side.xyz, cross(axis.xyz, side.xyz), axis.xyz);
	int first = int(bunch.x + 0.5);
	int many = min(int(bunch.y + 0.5), 7);
	vec3 heart = fact(first, 0).xyz;
	float seed = float(me);

	vec3 eye = normalize(spot - CAMERA_POSITION_WORLD * 100.0);
	// A kristály saját tere: a tengelye a z, a sugara az egység.
	vec3 o = (spot - root.xyz) * frame / fat;
	vec3 d = eye * frame;
	vec4 planes[12];
	for (int k = 0; k < 12; k++) planes[k] = k < 6 ? vec4(wall_of(k), 0.8660254) : cap(k - 6, side.w, tall, paint.a);

	// Melyik lapon lép be? Amelyikhez a pont a legközelebb van; a második legközelebbi adja az él távolságát.
	vec3 n = vec3(0.0, 0.0, 1.0);
	float near = 1e5;
	float edge = 1e5;
	int face = 0;
	for (int k = 0; k < 12; k++) {
		float gap = abs(planes[k].w - dot(o, planes[k].xyz));
		if (dot(d, planes[k].xyz) < 0.05 && gap < near) {
			edge = near;
			near = gap;
			n = planes[k].xyz;
			face = k;
		} else {
			edge = min(edge, gap);
		}
	}
	// Finom növekedési lépcsők a lapon: kicsit megbillentik a tükröt.
	vec3 rough = normalize(n + vec3(0.0, 0.0, 0.012 * sin(o.z * 23.0 + sin(o.z * 7.0 + seed) * 2.0) * step(0.55, dice(vec2(floor(o.z * 2.0), seed + float(face))))));
	float grazing = 1.0 - clamp(-dot(d, rough), 0.0, 1.0);
	float mirror = 0.09 + 0.91 * pow(grazing, 5.0);
	vec3 sum = mirror * outside(spot, frame * reflect(d, rough), me, first, many, true, heart, out_, tone, bunch.z, 0.8);

	// Belül a három alapszín külön sugáron megy, mindegyik egy hajszálnyit másképp törik: ettől halvány színes szélük van a fényeknek.
	vec3 thirst = (1.0 - tone) * 0.3;
	for (int c = 0; c < 3; c++) {
		float dense = 1.53 + 0.011 * float(c);
		vec3 at = o;
		vec3 way = refract(d, rough, 1.0 / dense);
		float left = 1.0 - mirror;
		float got = 0.0;
		for (int hop = 0; hop < BOUNCES; hop++) {
			float t = 1e5;
			vec3 m = vec3(0.0);
			for (int k = 0; k < 12; k++) {
				float slant = dot(way, planes[k].xyz);
				if (slant > 1e-4) {
					float far = max(0.0, (planes[k].w - dot(at, planes[k].xyz)) / slant);
					if (far < t) {
						t = far;
						m = planes[k].xyz;
					}
				}
			}
			// A töve a sziklában van.
			bool sunk = way.z < 0.0 && at.z + way.z * t < 0.0;
			if (sunk) t = at.z / -way.z;
			vec3 mid = at + way * t * 0.5;
			float veil = texture(earth, vec2(mid.x + mid.y * 0.7, mid.z) * 0.1 + seed * 0.37).b;
			float crack = smoothstep(0.022, 0.0, abs(fract(mid.z * 0.21 + mid.x * 0.33 + (veil - 0.5) * 0.4) - 0.5)) * smoothstep(0.4, 0.65, veil);
			// Az anyaga maga is dereng egy kicsit, a hegye felé jobban.
			got += left * tone[c] * ((0.035 + 0.13 * smoothstep(0.35, 1.0, mid.z / tall)) * min(t, 4.0) + crack * 0.22);
			left *= exp(-thirst[c] * t);
			at += way * t;
			if (sunk) {
				// Ugyanazt a megvilágított sziklát látja ott, mint az oldallapokon át: különben fekete, éles sáv lenne a tövében.
				vec3 floor_ = root.xyz + frame * at * fat + out_ * bunch.z;
				got += left * (rock(floor_, -out_, heart, out_, tone, bunch.z)[c] + tone[c] * 0.04);
				left = 0.0;
				break;
			}
			vec3 go = refract(way, -m, dense);
			float pass = 0.0;
			if (dot(go, go) > 0.5) {
				float slant = 1.0 - dot(go, m);
				pass = 1.0 - (0.047 + 0.953 * slant * slant * slant * slant * slant);
				if (left * pass > 0.02) got += left * pass * outside(root.xyz + frame * at * fat, frame * go, me, first, many, hop < 2, heart, out_, tone, bunch.z, 0.11)[c];
			}
			left *= 1.0 - pass;
			if (left < 0.04) break;
			way = reflect(way, m);
			at += way * 0.0005;
		}
		sum[c] += got + left * tone[c] * 0.1;
	}
	// A színbontás csak a fények szélén látszik: egyik alapszín sem szaladhat el a kristály saját színétől.
	float bright = max(sum.r, max(sum.g, sum.b));
	sum = max(sum, mix(tone / max(tone.r, max(tone.g, tone.b)), vec3(1.0), 0.75 * smoothstep(0.4, 2.2, bright)) * bright * 0.9);
	// A halvány részek mindig a kristály saját színében derengenek: sárga vagy rózsaszín folt nem maradhat rajta.
	sum = mix(tone / max(tone.r, max(tone.g, tone.b)) * bright, sum, 0.2 + 0.8 * smoothstep(0.5, 1.6, bright));
	// A csiszolt élek hajszálvékonyan elkapják a fényt.
	sum += mix(tone, vec3(1.0), 0.6) * smoothstep(0.035, 0.0, edge) * 0.3 * dice(vec2(seed, float(face)));
	// A nagyon erős csillanás nem vág le, hanem fehérbe fut.
	sum = min(sum, 0.55) + max(vec3(0.0), sum - 0.55) / (1.0 + max(vec3(0.0), sum - 0.55) * 2.6);
	sum *= 1.0 + 0.9 * (hdr - 1.0) * smoothstep(0.25, 0.9, bright);
	ALBEDO = to_screen(sum, OUTPUT_IS_SRGB);
}
