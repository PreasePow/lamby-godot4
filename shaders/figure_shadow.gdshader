// Csak az árnyékát veti: Lamby körvonala alapján.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D picture : filter_linear, repeat_disable;

void fragment() {
	ALPHA = texture(picture, UV).a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
