// A tools/fenyolap/fotoz.gd ezzel fényképezi le a fenyőket: vagy a színüket, vagy hogy merre néznek.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/land_mist.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool directions = false;
varying vec3 puff;

void vertex() {
	puff = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 ink = texture(sheet, UV2);
	ALBEDO = to_screen(directions ? normalize(puff) * 0.5 + 0.5 : clamp(COLOR.rgb * ink.rgb * 2.3, 0.0, 1.0), OUTPUT_IS_SRGB);
	ALPHA = ink.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
