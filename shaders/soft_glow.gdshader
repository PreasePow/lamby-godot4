// Lágy ragyogás egy világító dolog körül: középen erősebb, kifelé puhán elhal, és lassan lélegzik. Hozzáadódik ahhoz, ami mögötte van.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
#include "land_mist.gdshaderinc"
#include "nearer.gdshaderinc"

uniform vec3 tone = vec3(0.3, 0.9, 0.8);
uniform float power = 1.0;
uniform float near_px = 90.0;
uniform float seed = 0.0;

void vertex() {
	// Mindig a néző felé fordul.
	vec3 middle = MODEL_MATRIX[3].xyz;
	float wide = length(MODEL_MATRIX[0].xyz);
	vec3 world = middle + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * wide;
	POSITION = nearer(world, near_px, VIEW_MATRIX, PROJECTION_MATRIX, INV_VIEW_MATRIX[3].xyz);
}

void fragment() {
	float far = length(UV - 0.5) * 2.0;
	float edge = 1.0 - smoothstep(0.55, 1.0, far);
	// Két réteg: szoros dicsfény és széles, halvány derengés.
	float soft = (0.62 * exp(-far * far * 16.0) + 0.24 * exp(-far * far * 3.6)) * edge;
	float beat = 0.88 + 0.12 * sin(TIME * 1.4 + seed * 6.3);
	ALBEDO = to_screen(tone * soft * power * beat * (1.0 + 0.6 * (hdr - 1.0)), OUTPUT_IS_SRGB);
}
