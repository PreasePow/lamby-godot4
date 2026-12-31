// Száradó ruha: rajzolt szövet mindkét oldalán, a pálya fényével; a nap kicsit átsüt rajta.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "sunlight.gdshaderinc"

// x = eső, y = nedvesség.
global uniform vec4 weather;

uniform sampler2D drawing : filter_linear_mipmap, repeat_disable;
// Hol tart az előző (CUSTOM0) és a mostani számolt állapot között.
uniform float blend = 1.0;

varying vec3 facing;
varying vec3 spot;
varying vec3 shade_at;

void vertex() {
	VERTEX = mix(CUSTOM0.xyz, VERTEX, blend);
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	shade_at = shade_place(spot, sun_way.xyz * 1.6);
}

void fragment() {
	vec4 mark = texture(drawing, UV);
	ALPHA = mark.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float mist = mist_at(-VERTEX.z);
	// A visszája fakóbb, a vizes szövet sötétebb.
	vec3 paint = mark.rgb * (FRONT_FACING ? 1.0 : 0.88) * (1.0 - 0.24 * weather.y);
	float toward = dot(normalize(facing), sun_way.xyz) * (FRONT_FACING ? 1.0 : -1.0);
	float lit = (smoothstep(-0.05, 0.65, toward) + 0.42 * smoothstep(0.0, 0.8, -toward)) * sunny(shade_at, spot);
	ALBEDO = to_screen(in_sun(paint, lit, mist), OUTPUT_IS_SRGB);
}
