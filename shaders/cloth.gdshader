// Száradó ruha: rajzolt szövet mindkét oldalán, a pálya fényével; a nap kicsit átsüt rajta.
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "land_mist.gdshaderinc"

global uniform vec4 shade_tone;
global uniform vec4 sun_tone;
// x = eső, y = nedvesség.
global uniform vec4 weather;

uniform sampler2D drawing : filter_linear_mipmap, repeat_disable;
// Hol tart az előző (CUSTOM0) és a mostani számolt állapot között.
uniform float blend = 1.0;

varying float mist;
varying vec3 paint;

void vertex() {
	VERTEX = mix(CUSTOM0.xyz, VERTEX, blend);
}

void fragment() {
	vec4 mark = texture(drawing, UV);
	ALPHA = mark.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	mist = mist_at(-VERTEX.z);
	// A visszája fakóbb, a vizes szövet sötétebb.
	paint = mark.rgb * (FRONT_FACING ? 1.0 : 0.88) * (1.0 - 0.24 * weather.y);
	EMISSION = to_screen(mix(paint * shade_tone.rgb, mist_tone.rgb, mist), OUTPUT_IS_SRGB);
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = (smoothstep(-0.05, 0.65, facing) + 0.42 * smoothstep(0.0, 0.8, -facing)) * ATTENUATION;
	vec3 dark = clamp(mix(paint * shade_tone.rgb, mist_tone.rgb, mist), 0.0, 1.0);
	vec3 bright = clamp(mix(paint * (shade_tone.rgb + sun_tone.rgb * lit), mist_tone.rgb, mist), 0.0, 1.0);
	DIFFUSE_LIGHT += OUTPUT_IS_SRGB ? to_screen(bright - dark, false) : to_screen(bright, false) - to_screen(dark, false);
}
