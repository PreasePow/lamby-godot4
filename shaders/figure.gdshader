// Lamby képe a térben: a tárgyak mögé kerülhet, és a víz elé is.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

#include "lights_on.gdshaderinc"

uniform sampler2D picture : filter_linear, repeat_disable;

void fragment() {
	vec4 color = texture(picture, UV);
	if (color.a < 0.004) {
		discard;
	}
	// A kép előszorzott alfájú: visszaosztja, majd a térbeli fényszámításhoz lineárissá alakítja.
	vec3 plain = clamp(color.rgb / color.a, 0.0, 1.0);
	// OpenGL-en a kép eleve a képernyő színeivel számol.
	ALBEDO = OUTPUT_IS_SRGB ? plain : mix(pow((plain + 0.055) / 1.055, vec3(2.4)), plain / 12.92, lessThan(plain, vec3(0.04045)));
	ALBEDO = dimmed(ALBEDO, OUTPUT_IS_SRGB);
	ALPHA = color.a;
}
