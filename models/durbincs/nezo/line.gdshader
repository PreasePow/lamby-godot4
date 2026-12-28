shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec3 line_color : source_color = vec3(0.16, 0.13, 0.12);
uniform float width = 0.022;
void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.xyz += normalize(MODELVIEW_NORMAL_MATRIX * NORMAL) * width;
	view.z -= 0.06;
	POSITION = PROJECTION_MATRIX * view;
}
void fragment() { ALBEDO = line_color; }
