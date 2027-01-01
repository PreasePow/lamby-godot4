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
	v *= 1.0 + (mix(0.035, 0.006, mean) + 0.10 * wobble) * (sin(v.y * 4.0 + t) * 0.6 + sin(v.x * 5.0 - t * 1.3) * 0.4);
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
	float alpha = mix(mix(0.72, 0.76, mean), mix(0.95, 0.99, mean), mix(rim, smoothstep(0.15, 0.75, 1.0 - face), mean));
	// Alul átvilágít rajta a fény, ettől zselés.
	color += tone * 0.34 * smoothstep(0.2, -0.9, n.y) * (1.0 - rim);
	// Buborékok a belsejében.
	for (int i = 0; i < 5; i++) {
		float k = float(i) + seed * 3.0;
		vec2 at = vec2(sin(k * 2.4 + TIME * 0.5 * (1.0 - mean)) * 0.45, fract(k * 0.37 + TIME * (0.10 + 0.03 * float(i)) * (1.0 - mean)) * 1.3 - 0.65);
		float d = length(n.xy - at) / (0.05 + 0.035 * fract(k * 0.71));
		color += vec3(0.8, 1.0, 0.95) * (smoothstep(1.0, 0.8, d) * smoothstep(0.55, 0.9, d)) * 0.32;
	}
	float skin = 1.0 - part.x;
	// A fülek közepén kisebb, rózsaszín karika.
	float inner = disc(n.xy, vec2(0.0, -0.05), vec2(0.56), 0.16);
	color = mix(color, vec3(1.0, 0.60, 0.68) * (lit + 0.2), part.x * inner * 0.8);
	color *= 1.0 - 0.28 * part.x * (inner * (1.0 - disc(n.xy, vec2(0.0, -0.05), vec2(0.46), 0.16)));
	alpha = mix(alpha, 0.94, part.x * 0.6);
	// Az arc: régi rajzfilmek pite-szemei (fekete ovális, jobbról kivágott cikkel), és széles, kétívű mosoly.
	vec2 p = n.xy - gaze * vec2(0.20, 0.14) - vec2(0.0, -0.02);
	float ahead = smoothstep(0.1, 0.3, n.z) * skin;
	float open = max(1.0 - blink, 0.08);
	float apart = mix(0.34, 0.33, mean);
	float eyes = 0.0;
	float bite = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 c = vec2(k == 0 ? -apart : apart, 0.11);
		vec2 e = vec2(mix(0.150, 0.135, mean), mix(0.235, 0.13, mean) * open);
		float eye = disc(p, c, e, 0.09);
		// A cikk a szem közepéből nyílik jobbra, kicsit fölfelé.
		vec2 q = (p - c) / e - vec2(0.02, 0.10);
		float wedge = smoothstep(0.06, -0.06, abs(q.y - q.x * 0.16) - q.x * 0.52) * step(0.0, q.x);
		eyes = max(eyes, eye);
		bite = max(bite, eye * wedge);
	}
	float brow = step(p.y, 0.11 + 0.10 - 0.38 * (0.36 - min(abs(p.x), 0.5)));
	eyes *= mix(1.0, brow, step(0.5, mean));
	// Két lapos ív egymás mellett, a végük fölkunkorodik.
	vec2 m = vec2((abs(p.x) - 0.155) / 0.155, (p.y + 0.245) / 0.085);
	float lips = (1.0 - smoothstep(0.10, 0.26, abs(length(m) - 0.92))) * step(m.y, 0.10) * (1.0 - mean);
	float growl = disc(p, vec2(0.0, -0.26), vec2(0.30 + 0.03 * sin(TIME * 7.0), 0.13 + 0.03 * sin(TIME * 5.0)), 0.10) * mean;
	float cheeks = (disc(p, vec2(-0.60, -0.16), vec2(0.13, 0.085), 0.6) + disc(p, vec2(0.60, -0.16), vec2(0.13, 0.085), 0.6)) * (1.0 - mean);
	color = mix(color, vec3(1.0, 0.50, 0.60) * (lit + 0.3), cheeks * 0.5 * ahead);
	float dark = max(max(eyes, growl), lips);
	color = mix(color, vec3(0.045, 0.05, 0.085), dark * ahead);
	color = mix(color, mix(tone, vec3(1.0), 0.80) * (lit + 0.25), bite * ahead * step(0.5, open));
	alpha = mix(alpha, 0.97, dark * ahead);
	// Csillanás fönt balról.
	float gleam = (disc(n.xy, vec2(-0.42, 0.60), vec2(0.16, 0.08), 0.35) + disc(n.xy, vec2(-0.20, 0.72), vec2(0.06, 0.04), 0.4)) * mix(0.5, 1.0, skin);
	color += vec3(0.95, 1.0, 1.0) * gleam * 0.8;
	alpha = max(alpha, gleam * 0.9);
	// A nagy feszes gumicukor: széles, éles szélű csillanás, sötétebb sűrű mag és fényes alsó ív.
	float shell = disc(n.xy, vec2(-0.02, -0.02), vec2(0.90), 0.05) * (1.0 - disc(n.xy, vec2(0.10, -0.16), vec2(0.90), 0.06)) * smoothstep(0.1, 0.4, n.y - n.x) * skin * mean;
	float under = smoothstep(0.20, 0.85, -n.y) * skin * mean;
	color = mix(color, mix(tone, vec3(1.0), 0.55) * (lit + 0.25), shell * 0.55);
	color += tone * lit * under * 0.30;
	alpha = max(alpha, shell * 0.85);
	// Határozott körvonal, hogy ne folyjon szét a vízben.
	color = mix(color, tone * 0.16, mean * smoothstep(0.30, 0.16, face) * 0.85);
	// Saját, lágy fénye van: belülről dereng, az arca sötét marad.
	color += tone * (0.16 + 0.20 * rim) * (1.0 - dark * ahead) * (1.0 + 2.2 * (hdr - 1.0));
	color = mix(color, vec3(1.0), flash * 0.6);
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
	ALPHA = alpha * fade;
}
