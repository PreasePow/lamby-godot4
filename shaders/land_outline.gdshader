// Rajzfilmes körvonal a pálya tárgyain, ugyanolyan, mint Lambyén.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "land_wind.gdshaderinc"
#include "land_mist.gdshaderinc"

uniform vec3 line_color = vec3(0.09, 0.08, 0.12);
uniform float width = 1.3;

void vertex() {
	VERTEX += normalize(CUSTOM0.xyz) * width;
	VERTEX.x += gust(UV.x, NODE_POSITION_WORLD.x);
}

void fragment() {
	ALBEDO = to_screen(mix(line_color, mist_tone.rgb, mist_at(-VERTEX.z)), OUTPUT_IS_SRGB);
}
