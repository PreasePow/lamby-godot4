// Lebegő szemek a kamera körül: lent pollen, fent a hegyen hóesés. Mindig a kamera körüli dobozban vannak.
shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never, cull_disabled;
#include "land_mist.gdshaderinc"
#include "lights_on.gdshaderinc"

// A kamera közepe a játék síkjában (méter), és mennyire havazik (0 = pollen, 1 = hó).
uniform vec3 middle;
uniform float snow;
// Mennyi pollen száll (0..1).
uniform float dust = 1.0;
const vec3 BOX = vec3(19.0, 9.0, 9.0);

varying float shine;

float rnd(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

void vertex() {
	float n = float(INSTANCE_ID);
	vec3 seed = vec3(rnd(n), rnd(n + 31.7), rnd(n + 67.1));
	// A pollen lassan, egyenletesen sodródik, nem ugrál.
	vec3 fall = mix(vec3(0.1 + 0.05 * seed.y, 0.02 * (seed.z - 0.6), 0.0), vec3(0.75, -1.05 - 0.5 * seed.z, 0.0), snow);
	vec3 at = seed * BOX + fall * TIME + vec3(sin(TIME * 0.23 + n) * 0.22, cos(TIME * 0.19 + n * 1.3) * 0.12, 0.0) * mix(1.0, 1.6, snow);
	// Körbeér: ami az egyik oldalon kimegy, a másikon visszajön.
	vec3 low = middle - BOX * vec3(0.5, 0.5, 0.78);
	at = low + mod(at - low, BOX);
	float size = mix(0.014, 0.05, snow) * (0.6 + 0.8 * seed.x);
	VERTEX = VERTEX * size + at;
	vec3 edge = abs(at - low - BOX * 0.5) / (BOX * 0.5);
	shine = (1.0 - smoothstep(0.8, 1.0, max(edge.x, max(edge.y, edge.z)))) * mix((0.3 + 0.15 * sin(TIME * 0.5 + n * 2.0)) * dust, 0.95, snow);
}

void fragment() {
	float round = 1.0 - smoothstep(0.3, 0.5, length(UV - 0.5));
	ALBEDO = to_screen(mix(vec3(1.0, 0.95, 0.74), vec3(0.98, 0.99, 1.0), snow), OUTPUT_IS_SRGB);
	ALPHA = round * shine;
}
