// A nyílt víz a tó mélyén, a meder mögött: fönt türkiz derengés, lejjebb egyre kékebb, aztán ibolyás sötét.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "lights_on.gdshaderinc"
#include "water_light.gdshaderinc"

varying vec2 place;

void vertex() {
	place = vec2(VERTEX.x, -22.0 - VERTEX.y);
}

void fragment() {
	float under = max(place.y, 0.0);
	vec3 water = mix(vec3(0.060, 0.200, 0.345), vec3(0.34, 0.68, 0.70), exp(-under * 0.0058));
	water = mix(water, vec3(0.055, 0.060, 0.150), smoothstep(180.0, 620.0, under));
	water = mix(water, vec3(0.018, 0.030, 0.066), smoothstep(560.0, 1150.0, under));
	// Puha, nagy foltok: ettől festett, nem sima színátmenet.
	water *= 1.0 + 0.09 * sin(place.x * 0.0061 + sin(under * 0.011 + TIME * 0.05) * 1.9) * sin(under * 0.0083 - place.x * 0.0027);
	if (under < 950.0) {
		water += vec3(0.30, 0.36, 0.27) * shafts(place.x, under) * 0.85;
	}
	ALBEDO = dimmed(water, OUTPUT_IS_SRGB) * (1.0 - 0.3 * night_now());
}
