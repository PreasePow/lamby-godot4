// Lefolyó esővíz: hártya és erecskék a tetőn, sugár a cső végén, patakocska a földön.
// UV = a víz útja képpontban (y lefelé), UV2.x = fajta (0 tető, 1 sugár, 2 föld), UV2.y = mennyire fogyott el.
shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never, cull_disabled;
#include "land_mist.gdshaderinc"
#include "lights_on.gdshaderinc"
// x = eső, y = nedvesség.
global uniform vec4 weather;

varying float run;

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float wave(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	// Időbe telik, mire a víz összegyűlik, és az eső után is csordogál még egy darabig.
	run = smoothstep(0.12, 0.8, weather.y) * mix(0.35, 1.0, weather.x);
	if (UV2.x > 0.5 && UV2.x < 1.5) {
		// A gyengébb sugár vékonyabb.
		VERTEX -= NORMAL * (1.0 - sqrt(run)) * 2.2;
	}
}

// Egy erecskesor: külön ereszkedő, csillanó fejű vízcsíkok, amik a cserepek közt kanyarognak.
float streams(vec2 at, float wide, float quick, float seed) {
	float lane = at.x / wide;
	float cell = floor(lane);
	float luck = rnd(vec2(cell, seed));
	float mid = 0.5 + 0.25 * (luck - 0.5) + 0.09 * sin(at.y * 0.07 + luck * 40.0) + 0.05 * sin(at.y * 0.17 + luck * 17.0);
	float thin = max(0.045 + 0.035 * luck, fwidth(lane) * 0.7);
	float line = 1.0 - smoothstep(thin * 0.4, thin, abs(fract(lane) - mid));
	float beat = fract(luck * 9.0 - at.y / (70.0 + 60.0 * luck) + TIME * quick * (0.8 + 0.5 * luck));
	float head = pow(1.0 - beat, 2.2);
	return line * (0.18 + 0.82 * head) * step(rnd(vec2(cell, seed + 7.0)), 0.25 + 0.65 * run);
}

void fragment() {
	if (run < 0.01) {
		discard;
	}
	float shape;
	float shine;
	if (UV2.x < 0.5) {
		float film = wave(vec2(UV.x * 0.09, UV.y * 0.035 - TIME * 3.0)) * 0.6 + wave(vec2(UV.x * 0.2, UV.y * 0.08 - TIME * 5.0)) * 0.4;
		float lines = max(streams(UV, 21.0, 1.25, 1.0), 0.8 * streams(UV + vec2(9.0, 40.0), 14.0, 0.95, 2.0));
		shape = 0.05 + 0.24 * smoothstep(0.48, 0.85, film) + 0.6 * lines;
		shine = lines;
	} else if (UV2.x < 1.5) {
		float strand = wave(vec2(UV.x * 0.6, UV.y * 0.09 - TIME * 9.0));
		shape = 0.5 + 0.45 * strand;
		shine = smoothstep(0.45, 0.8, strand);
	} else {
		float edge = 1.0 - smoothstep(0.35, 1.0, abs(UV.x) + 0.35 * (wave(vec2(UV.x * 1.5 + 3.0, UV.y * 0.09)) - 0.4));
		float ripple = wave(vec2(UV.x * 3.4, UV.y * 0.12 - TIME * 3.4)) * 0.6 + wave(vec2(UV.x * 6.0 + 5.0, UV.y * 0.25 - TIME * 5.2)) * 0.4;
		// Ha kevés a víz, nem jut messzire.
		float reach = 1.0 - smoothstep(0.45 * run, 0.25 + 0.75 * run, UV2.y);
		shape = edge * reach * (0.34 + 0.5 * smoothstep(0.42, 0.75, ripple));
		shine = smoothstep(0.55, 0.8, ripple);
	}
	// Az ég színét tükrözi; a csillanása világosabb.
	vec3 tone = mix(mist_tone.rgb * vec3(0.86, 0.94, 1.02), vec3(1.0), 0.18 + 0.4 * shine * (1.0 - 0.6 * night_now()));
	tone = mix(tone, mist_tone.rgb, 0.4 * night_now());
	ALBEDO = to_screen(tone, OUTPUT_IS_SRGB);
	ALPHA = clamp(shape * run, 0.0, 0.95) * (1.0 - mist_at(-VERTEX.z)) * mix(1.0, 0.7, night_now());
}
