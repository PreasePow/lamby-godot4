// Erdei patak: sekély, köveken csobogó víz. UV.x = keresztben (-1..1), UV.y = a víz útja képpontban,
// UV2.x = mennyire habos (0 = csendes, 1 = lezúduló).
shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never, cull_disabled;
#include "land_mist.gdshaderinc"
#include "lights_on.gdshaderinc"
#include "noise.gdshaderinc"

void fragment() {
	// Két, különböző sebességű hullámrajz egymáson.
	float slow = grain(vec2(UV.x * 3.0, UV.y * 0.022 - TIME * 1.6));
	float quick = grain(vec2(UV.x * 7.0 + 11.0, UV.y * 0.05 - TIME * 3.4));
	float wave = slow * 0.55 + quick * 0.45;
	float glint = smoothstep(0.56, 0.7, wave);
	float foam = smoothstep(0.6 - 0.16 * UV2.x, 0.92 - 0.14 * UV2.x, wave) * (0.3 + 0.6 * UV2.x);
	vec3 deep = mist_tone.rgb * vec3(0.3, 0.42, 0.44);
	vec3 tone = mix(deep, mist_tone.rgb * vec3(0.92, 1.0, 1.04), 0.22 + 0.4 * glint);
	tone = mix(tone, mix(vec3(0.94, 0.97, 0.98), mist_tone.rgb, 0.75 * night_now()), foam);
	// A széle felé elvékonyodik.
	float edge = 1.0 - smoothstep(0.72, 1.0, abs(UV.x) + 0.3 * (quick - 0.5));
	ALBEDO = to_screen(mix(tone, mist_tone.rgb, mist_at(-VERTEX.z)), OUTPUT_IS_SRGB);
	ALPHA = edge * mix(0.8, 0.95, foam);
}
