// Fölvert homok: összetapadt szemcsék csomói, amik repülés közben szétszóródnak, és lassú, puha iszapfelhők.
// INSTANCE_CUSTOM: r = mag, g = hol tart az életében (0..1), b = 1: felhő, a = világosság.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "land_mist.gdshaderinc"
#include "noise.gdshaderinc"

uniform vec3 light = vec3(0.3, 0.38, 0.5);
uniform vec3 sand = vec3(0.86, 0.75, 0.60);
varying vec4 own;

void vertex() {
	own = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float t = own.g;
	vec2 shift = vec2(own.r * 211.0, own.r * 97.0);
	float alpha;
	float tone = 1.0;
	if (own.b > 0.5) {
		float curl = 0.62 * grain(p * 2.6 + shift + t * 1.3) + 0.38 * grain(p * 6.5 + shift - t * 2.0);
		alpha = smoothstep(1.0, 0.15, r + 0.75 * (curl - 0.4)) * 0.42 * smoothstep(0.0, 0.10, t) * (1.0 - t) * (1.0 - t * 0.4);
		tone = 0.62 + 0.55 * curl - 0.22 * p.y * -1.0;
	} else {
		// A csomó magja egyben marad, a széle szemcsékre hullik.
		// Szétszóródó kerek szemcsék, köztük halvány por.
		float dense = (1.0 - smoothstep(0.30, 1.0, r)) * (1.0 - 0.55 * t);
		vec2 grid = p * 4.6 + shift;
		vec2 id = floor(grid);
		vec3 dice = fract(sin(vec3(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)), dot(id, vec2(419.2, 371.9)))) * 43758.5453);
		float gap = length(fract(grid) - 0.28 - 0.44 * dice.xy);
		float dot_ = smoothstep(0.30, 0.18, gap / (0.55 + 0.75 * dice.z)) * step(dice.z, 0.25 + 1.1 * dense);
		alpha = clamp(dot_ * smoothstep(0.0, 0.25, dense) + 0.34 * dense * dense, 0.0, 1.0) * (1.0 - smoothstep(0.7, 1.0, t));
		tone = 0.78 + 0.50 * dice.x;
	}
	vec3 pale = mix(light, vec3(dot(light, vec3(0.3, 0.5, 0.2))), 0.72) * 1.25;
	vec3 color = sand * pale * tone * own.a;
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
	ALPHA = alpha;
}
