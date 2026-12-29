// Fénysugár a fák között: a széle és az alja felé elhalványul, és lassan lélegzik.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
#include "lights_on.gdshaderinc"

uniform vec3 tone = vec3(1.0, 0.95, 0.7);

varying float own;

void vertex() {
	own = NODE_POSITION_WORLD.x;
}

void fragment() {
	float side = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	float down = smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.35, UV.y);
	float breathe = 0.75 + 0.25 * sin(TIME * 0.35 + own * 2.0);
	ALBEDO = tone * (OUTPUT_IS_SRGB ? 1.0 : 0.55);
	ALPHA = 0.2 * side * down * breathe * (1.0 - night_now());
}
