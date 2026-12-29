// A tó felszíne fölülről nézve: apró hullámok, csillogás, a túlpart felé az ég színe.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
#include "lights_on.gdshaderinc"

uniform vec4 near_color : source_color = vec4(0.27, 0.5, 0.56, 0.78);
uniform vec4 far_color : source_color = vec4(0.78, 0.8, 0.79, 0.95);
uniform vec4 spark : source_color = vec4(1.0, 0.97, 0.9, 1.0);

varying vec2 place;

float wave(vec2 p) {
	return sin(p.x * 0.021 + TIME * 1.1) * 2.6 + sin(p.x * 0.047 - TIME * 1.7 + p.y * 0.02) * 1.7 + sin(p.x * 0.11 + TIME * 2.6 + p.y * 0.05) * 0.9;
}

void vertex() {
	place = VERTEX.xz;
	VERTEX.y += wave(place) * smoothstep(-900.0, -100.0, place.y);
}

void fragment() {
	float away = smoothstep(60.0, -1450.0, place.y);
	vec4 color = mix(near_color, far_color, pow(away, 0.8));
	// Vízszintes csíkok, a távolban egyre sűrűbben.
	float stretch = place.y * mix(0.09, 0.035, away);
	float ripple = sin(stretch * 2.0 + sin(place.x * 0.011 + TIME * 0.5) * 1.6 + TIME * 0.7) * sin(place.x * 0.017 + stretch * 0.6 - TIME * 0.35);
	color.rgb += (ripple * 0.05) * (1.0 - away * 0.5);
	float glint = smoothstep(0.86, 0.97, sin(place.x * 0.05 + stretch * 3.0 + TIME * 0.9) * sin(place.x * 0.021 - stretch * 1.7 + TIME * 0.6));
	color.rgb = mix(color.rgb, spark.rgb, glint * 0.55);
	ALBEDO = dimmed(color.rgb, OUTPUT_IS_SRGB) * (1.0 - 0.45 * night_now());
	ALPHA = color.a;
}
