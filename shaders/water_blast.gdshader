// A varázslat robbanása a vízben: egy üreg, amiből a víz egy pillanatra kiszorul. A pereme habos vízfal, ami megtöri
// a mögötte lévő képet, előtte pedig lökéshullám fut kifelé.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
// Az üreg sugara és a lökéshullámé a lap feléhez képest (0..1).
uniform float hole = 0.4;
uniform float wave = 0.5;
uniform float force = 1.0;
uniform float seed = 0.0;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	vec2 way = p / max(far, 0.001);
	float turn = atan(p.y, p.x);
	// A vízfal széle bugyborékol.
	float rough = (soft(vec2(turn * 3.0 + seed, TIME * 3.0)) + 0.5 * soft(vec2(turn * 9.0 - seed, TIME * 5.0)) - 0.75) * 0.13;
	float edge = hole * (1.0 + rough);
	float gap = far - edge;
	float inside = smoothstep(0.012, -0.012, gap);
	float ring = exp(-pow((far - wave) / 0.045, 2.0)) * force;
	// Fénytörés: a perem mentén és a lökéshullámban eltolódik a kép.
	float bend = exp(-pow(gap / 0.06, 2.0)) * 0.03 * smoothstep(0.0, 0.1, hole) + ring * 0.022;
	vec3 view = textureLod(screen, SCREEN_UV - way * bend * vec2(1.0, SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x), 0.0).rgb;
	// Bent levegő van: tisztább és világosabb.
	view = mix(view, view * 1.45 + vec3(0.05, 0.06, 0.08), inside * smoothstep(0.0, 0.08, hole));
	float foam = smoothstep(0.075, 0.0, abs(gap + 0.012)) * (0.35 + 0.65 * smoothstep(0.35, 0.7, soft(vec2(turn * 16.0 + seed, far * 26.0 - TIME * 4.0))));
	foam *= smoothstep(0.02, 0.1, hole);
	view = mix(view, vec3(0.84, 0.95, 1.0), foam * 0.66);
	// A vízfal belső oldalán kék derengés.
	view += vec3(0.1, 0.24, 0.34) * smoothstep(0.17, 0.0, -gap) * inside * smoothstep(0.0, 0.1, hole);
	view += ring * vec3(0.14, 0.2, 0.24);
	COLOR = vec4(view, max(max(inside, foam), max(ring, exp(-pow(gap / 0.09, 2.0)))) * smoothstep(1.0, 0.94, far));
}
