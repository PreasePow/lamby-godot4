// Folyamatos foltok egy kis zajrajzból (assets/world/zaj.png). Számolni képpontonként jóval drágább lenne.
uniform sampler2D noise_map : filter_linear, repeat_enable;

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	return textureLod(noise_map, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}
