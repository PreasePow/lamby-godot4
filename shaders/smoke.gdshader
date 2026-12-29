// Kéményfüst: a példányok helye (x = 0..1) mondja meg, hol tartanak a felszállásban.
shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never;
#include "land_mist.gdshaderinc"
#include "lights_on.gdshaderinc"

varying float age;
varying float top;

void vertex() {
	float index = float(INSTANCE_ID);
	age = fract(index / 9.0 + TIME * 0.09);
	float size = mix(7.0, 30.0, age);
	top = NORMAL.y;
	// A példány saját eltolása helyett a felszállás útja.
	VERTEX = VERTEX * size - vec3(index / 9.0, 0.0, 0.0)
		+ vec3(age * 62.0 + 7.0 * sin(TIME * 0.7 + index * 2.0) * age, age * 190.0, 5.0 * sin(index * 1.7));
}

void fragment() {
	ALBEDO = to_screen(mix(vec3(0.72, 0.73, 0.8), vec3(0.95, 0.94, 0.93), top * 0.5 + 0.5) * day_tint.rgb * (1.0 - 0.35 * night_now()), OUTPUT_IS_SRGB);
	ALPHA = 0.5 * smoothstep(0.0, 0.12, age) * pow(1.0 - age, 1.4);
}
