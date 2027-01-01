// A tele flaska fényudvara: lassan lüktető, vörös derengés, benne forgó, halvány sugarakkal.
shader_type canvas_item;
render_mode blend_add;
#include "canvas_tone.gdshaderinc"
uniform float power = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.56)) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float rays = 0.5 + 0.5 * sin(a * 7.0 + TIME * 0.35) * sin(a * 4.0 - TIME * 0.22 + 1.0);
	float halo = pow(max(1.0 - r, 0.0), 2.0) * (0.78 + 0.34 * rays);
	halo *= 0.86 + 0.14 * sin(TIME * 1.7);
	COLOR = vec4(canvas_tone(vec3(1.0, 0.16, 0.12) * halo * power * COLOR.a), 1.0);
}
