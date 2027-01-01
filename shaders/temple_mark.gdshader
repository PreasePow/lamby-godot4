// A víztemplom faragott jelei: kőszínűek, aztán sorban kigyulladnak. COLOR.r = mikor (0..1).
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "land_mist.gdshaderinc"

uniform float lit = 0.0;
uniform vec3 tone = vec3(0.4, 0.95, 1.0);

void fragment() {
	float on = smoothstep(COLOR.r, COLOR.r + 0.12, lit);
	vec3 color = mix(vec3(0.05, 0.10, 0.12), tone * (0.92 + 0.08 * sin(TIME * 2.0)), on);
	ALBEDO = to_screen(color * (1.0 + on * 1.2 * (hdr - 1.0)), OUTPUT_IS_SRGB);
}
