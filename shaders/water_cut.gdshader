// A tó elülső metszete: áttetsző, lefelé sötétedő víz, fénysávokkal és hullámzó peremmel.
// UV.y a felszíntől lefelé mért távolság képpontban, UV.x a hely a pályán.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
#include "lights_on.gdshaderinc"

uniform vec4 shallow : source_color = vec4(0.36, 0.62, 0.68, 0.36);
uniform vec4 deep : source_color = vec4(0.07, 0.18, 0.3, 0.58);
uniform vec4 foam : source_color = vec4(0.93, 0.98, 0.97, 0.9);
uniform float depth = 520.0;

float surface(float x) {
	return 2.6 * sin(x * 0.021 + TIME * 1.1) + 1.7 * sin(x * 0.047 - TIME * 1.7) + 0.9 * sin(x * 0.11 + TIME * 2.6);
}

void fragment() {
	float under = UV.y + surface(UV.x);
	float pixel = fwidth(UV.y);
	float inside = smoothstep(-pixel, pixel, under);
	vec4 water = mix(shallow, deep, smoothstep(0.0, depth, under));
	// Ferde fénysávok a felszín alatt.
	float slant = UV.x - under * 0.55;
	float ray = sin(slant * 0.021 + TIME * 0.22) * sin(slant * 0.0087 - TIME * 0.16);
	water.rgb += 0.16 * smoothstep(0.25, 0.95, ray) * exp(-under * 0.0065);
	float line = 1.0 - smoothstep(1.5, 1.5 + pixel * 1.5, abs(under - 1.0));
	water = mix(water, foam, line);
	ALBEDO = dimmed(water.rgb, OUTPUT_IS_SRGB) * (1.0 - 0.45 * night_now());
	ALPHA = water.a * inside;
}
