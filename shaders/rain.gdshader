// Esőcseppek: a kamera körüli dobozban hulló, a szélben megdőlő vékony csíkok. A hosszuk a sebességükből jön.
shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never, cull_disabled;
#include "land_mist.gdshaderinc"
#include "lights_on.gdshaderinc"

// A kamera közepe a játék síkjában (méter).
uniform vec3 middle;
// Mekkora utat tett meg eddig az eső (méter); ettől folyamatos a mozgás akkor is, ha közben változik a szél.
uniform vec3 travel;
// A mostani sebessége (m/s) és az erőssége (0..1).
uniform vec3 speed;
uniform float amount;
// A tó (méter): x–y között a felszíne alatt (z) már nem látszik csepp.
uniform vec3 pond = vec3(0.0, 0.0, 0.0);
const vec3 BOX = vec3(22.0, 12.0, 11.0);

varying float shine;

float rnd(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

void vertex() {
	float n = float(INSTANCE_ID);
	vec3 seed = vec3(rnd(n), rnd(n + 31.7), rnd(n + 67.1));
	float quick = 0.82 + 0.36 * rnd(n + 5.3);
	vec3 low = middle - BOX * vec3(0.5, 0.5, 0.72);
	vec3 at = low + mod(seed * BOX + travel * quick - low, BOX);
	vec3 way = normalize(speed);
	vec3 side = normalize(cross(way, vec3(0.0, 0.0, 1.0)));
	// A szem ennyi idő alatt mossa csíkká a cseppet.
	float long = length(speed) * quick * 0.03;
	float wide = mix(0.012, 0.02, seed.x);
	VERTEX = at + side * VERTEX.x * wide + way * VERTEX.y * long;
	vec3 edge = abs(at - low - BOX * 0.5) / (BOX * 0.5);
	shine = step(rnd(n + 91.7), amount) * smoothstep(0.0, 0.3, amount) * (1.0 - smoothstep(0.86, 1.0, max(edge.x, edge.z)));
	shine *= 1.0 - step(pond.x, at.x) * step(at.x, pond.y) * step(at.y, pond.z);
}

void fragment() {
	// Elöl fényesebb, fölfelé elhalványul a csík.
	float tail = smoothstep(0.0, 0.75, UV.y) * (1.0 - smoothstep(0.94, 1.0, UV.y));
	float across = 1.0 - smoothstep(0.1, 0.5, abs(UV.x - 0.5));
	vec3 tone = mix(vec3(0.86, 0.91, 0.97), vec3(0.6, 0.7, 0.9), night_now());
	ALBEDO = to_screen(tone, OUTPUT_IS_SRGB);
	ALPHA = tail * across * shine * mix(0.68, 0.42, night_now());
}
