// Árnyékvető forma a ShadeMap képén: a távolságát írja ki két színcsatornába.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

global uniform vec4 shade_deep;

varying float deep;

void vertex() {
	deep = dot(shade_deep, MODEL_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	float whole = floor(clamp(deep, 0.0, 0.9999) * 255.0);
	// OpenGL-en ez átalakítás nélkül kerül a képre.
	ALBEDO = vec3(whole / 255.0, fract(clamp(deep, 0.0, 0.9999) * 255.0), 0.0);
}
