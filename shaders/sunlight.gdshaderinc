// A nap fénye és árnyéka egyetlen rajzolással. A megjelenítő saját fényeit nem használja, mert azokhoz az OpenGL
// minden felületet kétszer rajzolna ki, és az árnyékot is minden képnél újraszámolná.
// Az álló dolgok árnyéka a ShadeMap térképéről jön, Lambyé a képéből.
#include "land_mist.gdshaderinc"

// Az árnyék színe, és amennyit a nap hozzátesz.
global uniform vec4 shade_tone;
global uniform vec4 sun_tone;
// Merre van a nap (egységvektor); w = 0, ha az árnyékok ki vannak kapcsolva.
global uniform vec4 sun_way;
// Az árnyéktérkép: a nap felől nézve milyen messze van az első dolog (r = nagyja, g = maradéka).
global uniform sampler2D shade_map : filter_nearest, repeat_disable;
// A pálya egy pontjából (méter) hely a térképen: xy = 0..1, z = távolság 0..1.
global uniform vec4 shade_right;
global uniform vec4 shade_up;
global uniform vec4 shade_deep;
// Lamby képe és helye: xy = a közepe, z = a mérete (méter), w = 1000 + a mélysége, ha vet árnyékot.
global uniform sampler2D figure_map : filter_linear, repeat_disable;
global uniform vec4 figure_spot;

// Hol van a pont az árnyéktérképen. A felületétől kicsit eltolva, hogy magára ne vessen árnyékot.
vec3 shade_place(vec3 world, vec3 normal) {
	vec4 at = vec4(world + normal * 0.026 + sun_way.xyz * 0.012, 1.0);
	return vec3(dot(shade_right, at), dot(shade_up, at), dot(shade_deep, at));
}

float shade_step(ivec2 at, float deep) {
	vec2 found = texelFetch(shade_map, at, 0).rg;
	return step(deep, found.r + found.g / 255.0);
}

// 1 = napos, 0 = árnyékos; 3 × 3 pont simított átlaga.
float sunny(vec3 place, vec3 world) {
	if (sun_way.w < 0.5) {
		return 1.0;
	}
	float lit = 1.0;
	if (place.x > 0.002 && place.x < 0.998 && place.y > 0.002 && place.y < 0.998 && place.z < 1.0) {
		vec2 spot = place.xy * vec2(textureSize(shade_map, 0)) - 1.0;
		ivec2 at = ivec2(floor(spot));
		vec2 f = fract(spot);
		vec3 low = vec3(shade_step(at, place.z), shade_step(at + ivec2(1, 0), place.z), shade_step(at + ivec2(2, 0), place.z));
		vec3 mid = vec3(shade_step(at + ivec2(0, 1), place.z), shade_step(at + ivec2(1, 1), place.z), shade_step(at + ivec2(2, 1), place.z));
		vec3 top = vec3(shade_step(at + ivec2(0, 2), place.z), shade_step(at + ivec2(1, 2), place.z), shade_step(at + ivec2(2, 2), place.z));
		vec3 across = vec3(1.0 - f.x, 1.0, f.x);
		lit = (dot(low, across) * (1.0 - f.y) + dot(mid, across) + dot(top, across) * f.y) * 0.25;
	}
	// Lamby egy szembenéző síkban áll (az ösvényen hátrébb): ahol a napsugár átmenne rajta, ott a képe takar.
	if (figure_spot.w > 0.5 && world.z < figure_spot.w - 999.98 && sun_way.z > 0.01) {
		vec2 hit = (world.xy - sun_way.xy * ((world.z - figure_spot.w + 1000.0) / sun_way.z) - figure_spot.xy) / figure_spot.z;
		if (max(abs(hit.x), abs(hit.y)) < 0.5) {
			lit *= 1.0 - smoothstep(0.25, 0.75, textureLod(figure_map, vec2(hit.x + 0.5, 0.5 - hit.y), 0.0).a);
		}
	}
	return lit;
}

// A felület színe a képernyőn: az árnyékos szín az alap, erre jön a napfény (lit), végül a pára.
vec3 in_sun(vec3 paint, float lit, float mist) {
	return clamp(mix(paint * (shade_tone.rgb + sun_tone.rgb * lit), mist_tone.rgb, mist), 0.0, 1.0);
}
