// A nyílt víz a tó mélyén, a meder mögött: fölül még átsüt a fény, lent koromsötét.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "lights_on.gdshaderinc"

varying vec2 place;

void vertex() {
	place = vec2(VERTEX.x, -22.0 - VERTEX.y);
}

void fragment() {
	float under = max(place.y, 0.0);
	vec3 water = mix(vec3(0.02, 0.055, 0.09), vec3(0.3, 0.53, 0.58), exp(-under * 0.0042));
	float slant = place.x - under * 0.5;
	float ray = sin(slant * 0.013 + TIME * 0.17) * sin(slant * 0.0049 - TIME * 0.11);
	water += vec3(0.1, 0.15, 0.14) * smoothstep(0.15, 0.95, ray) * exp(-under * 0.005);
	ALBEDO = dimmed(water, OUTPUT_IS_SRGB);
}
