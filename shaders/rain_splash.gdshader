// Egy esőcsepp becsapódása: szétfutó karika a földön és pár apró, felpattanó csepp.
// INSTANCE_CUSTOM.x = mikor csapódott be, y = a mérete, z = véletlen.
shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never, cull_disabled;
#include "land_mist.gdshaderinc"
#include "lights_on.gdshaderinc"

uniform float now;

varying float age;
varying float crown;
varying float luck;

void vertex() {
	age = (now - INSTANCE_CUSTOM.x) / 0.32;
	luck = INSTANCE_CUSTOM.z;
	// UV2.x: 0 = fekvő karika, 1 = álló cseppek.
	crown = UV2.x;
	float size = INSTANCE_CUSTOM.y * step(0.0, age) * step(age, 1.0);
	VERTEX *= size;
}

void fragment() {
	vec2 at = UV - 0.5;
	float shape;
	if (crown < 0.5) {
		float r = length(at) * 2.0;
		float edge = sqrt(age) * 0.92;
		shape = smoothstep(0.22, 0.0, abs(r - edge)) * (1.0 - age) * 0.55;
	} else {
		shape = 0.0;
		for (int i = 0; i < 4; i++) {
			float k = fract(luck * 7.31 + float(i) * 0.381);
			// Hajítás: kifelé és fölfelé indul, aztán visszaesik.
			vec2 spot = vec2((k - 0.5) * 0.9 * age, 0.5 - (1.5 + k) * age + 2.3 * age * age);
			shape = max(shape, smoothstep(0.055, 0.02, length((at - spot) * vec2(1.0, 0.8))));
		}
		shape *= (1.0 - age * age) * 0.8;
	}
	vec3 tone = mix(vec3(0.9, 0.94, 0.98), vec3(0.62, 0.72, 0.92), night_now());
	ALBEDO = to_screen(tone, OUTPUT_IS_SRGB);
	ALPHA = shape * mix(1.0, 0.7, night_now());
}
