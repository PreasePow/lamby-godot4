// A mélységi békák körvonala: a csontokkal együtt mozgó test hátlapja, kicsit kifelé tolva.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform float width = 1.0;
uniform vec3 line_color = vec3(0.012, 0.016, 0.03);

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = line_color;
}
