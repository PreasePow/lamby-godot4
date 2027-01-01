// Valószerű buborék: a pereme tükrözi a gyér fényt, fölül erősebben; a belseje átlátszó, benne parányi csúcsfény és alul
// halvány ív. COLOR: r = véletlen, g = mennyi fény éri, b = mennyire sodrós a széle, a = takarás.
shader_type canvas_item;
#include "canvas_tone.gdshaderinc"
#include "lights_on.gdshaderinc"

void fragment() {
	vec2 q = (UV * 2.0 - 1.0) * 1.2;
	float seed = COLOR.r * 6.283;
	float turn = atan(q.y, q.x);
	float far = length(q) * (1.0 + COLOR.b * 0.06 * sin(turn * 3.0 + seed + TIME * 5.0) + COLOR.b * 0.035 * sin(turn * 5.0 - TIME * 7.3 + seed));
	float pixel = fwidth(q.x);
	float cover = 1.0 - smoothstep(1.0 - pixel, 1.0 + pixel, far);
	float up = clamp(0.5 - 0.5 * q.y, 0.0, 1.0);
	// A perem egy nagy szögben néz ránk, ezért tükröz; lejjebb a víz mélyét mutatja, ott sötét.
	float rim = pow(smoothstep(0.66, 0.97, far), 1.6) * (0.20 + 0.80 * pow(up, 1.4));
	float arc = smoothstep(0.50, 0.74, far) * (1.0 - smoothstep(0.76, 0.90, far)) * smoothstep(0.15, 0.75, q.y * 0.9 + q.x * 0.25) * 0.42;
	vec2 to = q - vec2(-0.34, -0.44);
	float glint = exp(-dot(to, to) * 42.0);
	vec2 back = q - vec2(0.30, 0.46);
	glint += exp(-dot(back, back) * 30.0) * 0.20;
	// A parányi buborékoknak nem látszik a pereme: puha, halvány szemcsék.
	float tiny = smoothstep(0.22, 0.60, pixel);
	float body = mix(rim * 0.95 + arc * 1.15 + 0.07, 0.36 * (0.6 + 0.4 * up), tiny);
	float light = COLOR.g;
	vec3 tone = mix(vec3(0.34, 0.50, 0.60), vec3(0.74, 0.90, 0.96), light);
	vec3 color = mix(tone, vec3(0.94, 0.99, 1.0), clamp(glint * (1.0 - 0.6 * tiny), 0.0, 1.0));
	float show = clamp(body + glint * (1.0 - 0.5 * tiny), 0.0, 1.0) * mix(0.62, 1.0, light);
	COLOR = vec4(canvas_tone(color * mix(vec3(1.0), day_tint.rgb, 0.7)), show * cover * COLOR.a);
}
