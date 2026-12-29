// Fényudvar az égő ablakok és lámpák körül, és fényfolt a földön. Csak este látszik.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
#include "land_mist.gdshaderinc"
#include "lights_on.gdshaderinc"

void fragment() {
	vec2 at = (UV2 - 0.5) * 2.0;
	float round = max(0.0, 1.0 - length(at));
	float power = lights(COLOR.r, COLOR.g) * night_now() * COLOR.b * round * round;
	ALBEDO = vec3(1.0, 0.68, 0.32) * (OUTPUT_IS_SRGB ? 1.0 : 0.5);
	ALPHA = power * (1.0 - 0.7 * mist_at(-VERTEX.z));
}
