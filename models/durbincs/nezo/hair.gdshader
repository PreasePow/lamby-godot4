shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
// Puha szőr: a tincs a bőr irányából kapja a fényt, ezért nincs rajta éles váltás.
uniform sampler2D tuft : source_color, filter_linear_mipmap_anisotropic;
void fragment() {
	vec4 c = texture(tuft, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
