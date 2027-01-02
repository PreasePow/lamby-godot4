// A csattanó ollóból kilőtt víz: tölcséresen szétnyíló, habos lökés, benne futó nyomáshullámok és pezsgő buborékok.
// UV.x: az ollótól a hegyéig, UV.y: keresztben.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "land_mist.gdshaderinc"
#include "noise.gdshaderinc"

// Hol jár az eleje és a vége (0..1), és mennyire halvány már.
uniform float head = 0.5;
uniform float tail = 0.0;
uniform float fade = 1.0;
uniform float seed = 0.0;
uniform float ratio = 6.0;

void fragment() {
	float x = UV.x;
	float y = UV.y * 2.0 - 1.0;
	float wide = mix(0.16, 0.74, sqrt(clamp(x, 0.0, 1.0)));
	// Az eleje domború, mint egy gomba kalapja.
	float nose = head - 0.055 * (y * y) / (wide * wide);
	float body = smoothstep(nose + 0.004, nose - 0.02, x) * smoothstep(tail - 0.16, tail + 0.10, x);
	vec2 p = vec2(x * ratio, y);
	float run = TIME * 5.0;
	float churn = 0.6 * grain(vec2(p.x * 1.5 - run, p.y * 3.2 + seed)) + 0.4 * grain(vec2(p.x * 4.0 - run * 1.9, p.y * 8.0 - seed));
	// Hosszan elnyúló szálak: ettől látszik, hogy száguld.
	float streak = grain(vec2(p.x * 0.55 - run * 0.9, p.y * 13.0 + seed * 3.0));
	float rim = abs(y) / wide;
	float inside = smoothstep(1.0, 0.55, rim + 0.95 * (churn - 0.5));
	float core = exp(-rim * rim * 11.0) * (0.25 + 0.75 * smoothstep(0.35, 0.7, streak));
	// A nyomáshullámok ívei előrefutnak.
	float arc = fract(p.x * 1.3 - TIME * 3.2 + 0.55 * rim * rim);
	float waves = smoothstep(0.66, 0.94, arc) * smoothstep(1.0, 0.96, arc) * smoothstep(1.1, 0.5, rim);
	float front = exp(-pow((x - nose - 0.02 * (churn - 0.5)) * ratio * 6.0, 2.0)) * smoothstep(1.05, 0.6, rim) * (0.35 + 0.9 * churn);
	// Buborékok: apró fényes gyűrűk.
	vec2 cell = vec2(p.x * 4.5 - run * 1.2, p.y * 4.5);
	vec2 id = floor(cell);
	float dice = fract(sin(dot(id + seed, vec2(127.1, 311.7))) * 43758.5453);
	float d = length(fract(cell) - 0.5 - 0.22 * vec2(sin(dice * 40.0), cos(dice * 57.0)));
	float size = 0.10 + 0.20 * dice;
	float bubble = smoothstep(0.05, 0.0, abs(d - size)) * step(0.35, dice);
	float foam = smoothstep(0.62, 0.86, churn * 0.7 + 0.35 * streak + 0.18 * core);
	vec3 color = mix(vec3(0.10, 0.26, 0.38), vec3(0.42, 0.72, 0.84), core + 0.4 * waves);
	color = mix(color, vec3(0.90, 0.98, 1.0), clamp(foam * 0.8 + front * 0.9 + bubble * 0.7, 0.0, 1.0));
	float alpha = inside * body * (0.20 + 0.40 * core + 0.50 * foam + 0.40 * waves + 0.35 * bubble) + front * body * 0.8;
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
	ALPHA = clamp(alpha, 0.0, 0.94) * fade;
}
