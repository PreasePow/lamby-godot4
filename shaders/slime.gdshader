// Lágy, áttetsző slime: zselés perem, belül lebegő buborékok, csillanás, és a néző felé forduló arc.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled, depth_draw_never;
#include "land_mist.gdshaderinc"
#include "nearer.gdshaderinc"

uniform vec3 tone = vec3(0.45, 0.95, 0.80);
uniform vec3 light = vec3(0.3, 0.38, 0.5);
uniform float near_px = 60.0;
// Merre néz az arca (-1..1), mennyire hunyja le a szemét, és mennyire gonosz (a nagy).
uniform vec2 gaze = vec2(0.0);
uniform float blink = 0.0;
uniform float mean = 0.0;
uniform float flash = 0.0;
uniform float fade = 1.0;
uniform float seed = 0.0;
uniform float wobble = 0.0;
global uniform vec4 figure_spot;

varying vec3 ball;
varying vec2 part;
varying vec3 spot;

void vertex() {
	vec3 v = VERTEX;
	float t = TIME * 3.0 + seed * 9.0;
	v *= 1.0 + (0.035 + 0.10 * wobble) * (sin(v.y * 4.0 + t) * 0.6 + sin(v.x * 5.0 - t * 1.3) * 0.4);
	ball = NORMAL;
	part = COLOR.rg;
	// A fülei külön is meg-megrebbennek.
	v.x += part.x * sign(v.x) * 0.05 * sin(TIME * 2.7 + seed * 5.0);
	v.y += part.x * 0.07 * max(sin(TIME * 1.9 + seed * 7.0 + sign(v.x)), 0.0) * (1.0 + wobble);
	vec3 world = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	spot = world * 100.0;
	POSITION = nearer(world, near_px, VIEW_MATRIX, PROJECTION_MATRIX, INV_VIEW_MATRIX[3].xyz);
}

float disc(vec2 p, vec2 at, vec2 size, float soft) {
	return 1.0 - smoothstep(1.0 - soft, 1.0 + soft, length((p - at) / size));
}

void fragment() {
	vec3 n = normalize(ball);
	float face = clamp(n.z, 0.0, 1.0);
	float rim = pow(1.0 - face, 2.2);
	vec3 to = figure_spot.xyz * vec3(100.0, 100.0, 0.0) + vec3(0.0, 20.0, 70.0) - vec3(spot.xy, 0.0);
	float near = exp(-dot(to, to) / 62000.0);
	vec3 lit = light * 1.3 + vec3(0.34, 0.42, 0.44) * near + 0.46;
	vec3 color = tone * lit * (0.62 + 0.38 * n.y) + tone * rim * 0.55;
	float alpha = mix(mix(0.72, 0.50, mean), 0.95, rim);
	// Alul átvilágít rajta a fény, ettől zselés.
	color += tone * 0.34 * smoothstep(0.2, -0.9, n.y) * (1.0 - rim);
	// Buborékok a belsejében.
	for (int i = 0; i < 5; i++) {
		float k = float(i) + seed * 3.0;
		vec2 at = vec2(sin(k * 2.4 + TIME * 0.5) * 0.45, fract(k * 0.37 + TIME * (0.10 + 0.03 * float(i))) * 1.3 - 0.65);
		float d = length(n.xy - at) / (0.05 + 0.035 * fract(k * 0.71));
		color += vec3(0.8, 1.0, 0.95) * (smoothstep(1.0, 0.8, d) * smoothstep(0.55, 0.9, d)) * 0.32;
	}
	float skin = 1.0 - max(part.x, part.y);
	// A fülek belseje rózsaszín.
	color = mix(color, vec3(1.0, 0.60, 0.68) * (lit + 0.2), part.x * disc(n.xy, vec2(0.0, -0.06), vec2(0.60), 0.25) * 0.75);
	alpha = mix(alpha, 0.94, max(part.x, part.y) * 0.6);
	// Az arc: nagy, egymáshoz közeli gombszemek, világos pofi, pici orr és ω alakú száj.
	vec2 p = n.xy - gaze * vec2(0.20, 0.14) - vec2(0.0, -0.06);
	float ahead = smoothstep(0.1, 0.3, n.z) * skin;
	float open = max(1.0 - blink, 0.08);
	float apart = mix(0.31, 0.33, mean);
	vec2 eye = vec2(mix(0.135, 0.125, mean), mix(0.175, 0.11, mean) * open);
	float eyes = max(disc(p, vec2(-apart, 0.10), eye, 0.12), disc(p, vec2(apart, 0.10), eye, 0.12));
	float brow = step(p.y, 0.08 + 0.10 - 0.38 * (0.36 - min(abs(p.x), 0.5)));
	eyes *= mix(1.0, brow, step(0.5, mean));
	float glint = max(disc(p, vec2(-apart - 0.035, 0.165), vec2(0.052), 0.2), disc(p, vec2(apart - 0.035, 0.165), vec2(0.052), 0.2));
	glint = max(glint, max(disc(p, vec2(-apart + 0.05, 0.05), vec2(0.026), 0.25), disc(p, vec2(apart + 0.05, 0.05), vec2(0.026), 0.25))) * step(0.5, open);
	float snout = disc(p, vec2(0.0, -0.12), vec2(0.23, 0.165), 0.18) * (1.0 - mean);
	float nose = disc(p, vec2(0.0, -0.045), vec2(0.062, 0.043), 0.2) * (1.0 - mean);
	// A száj két kis ív egymás mellett.
	vec2 m = vec2(abs(p.x) - 0.058, p.y + 0.125);
	float lips = (1.0 - smoothstep(0.012, 0.030, abs(length(m) - 0.058))) * step(m.y, 0.004) * (1.0 - mean);
	float growl = disc(p, vec2(0.0, -0.26), vec2(0.30 + 0.03 * sin(TIME * 7.0), 0.13 + 0.03 * sin(TIME * 5.0)), 0.10) * mean;
	float cheeks = (disc(p, vec2(-0.55, -0.10), vec2(0.15, 0.095), 0.6) + disc(p, vec2(0.55, -0.10), vec2(0.15, 0.095), 0.6)) * (1.0 - mean);
	color = mix(color, vec3(1.0, 0.50, 0.60) * (lit + 0.3), cheeks * 0.65 * ahead);
	color = mix(color, mix(tone, vec3(1.0), 0.72) * (lit + 0.22), snout * 0.75 * ahead);
	float dark = max(max(eyes, growl), max(nose, lips));
	color = mix(color, vec3(0.045, 0.05, 0.085), dark * ahead);
	color = mix(color, vec3(1.0), glint * ahead);
	alpha = mix(alpha, 0.96, max(dark, snout * 0.7) * ahead);
	// Csillanás fönt balról.
	float gleam = (disc(n.xy, vec2(-0.42, 0.60), vec2(0.16, 0.08), 0.35) + disc(n.xy, vec2(-0.20, 0.72), vec2(0.06, 0.04), 0.4)) * mix(0.5, 1.0, skin);
	color += vec3(0.95, 1.0, 1.0) * gleam * 0.8;
	alpha = max(alpha, gleam * 0.9);
	color = mix(color, vec3(1.0), flash * 0.6);
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
	ALPHA = alpha * fade;
}
