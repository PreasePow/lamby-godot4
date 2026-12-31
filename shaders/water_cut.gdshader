// A tó elülső metszete: áttetsző víz fénysávokkal és hullámzó peremmel. Minél mélyebb, annál sötétebb és
// átláthatatlanabb: felülről nem látszik az alja, lent pedig csak Lamby közvetlen környéke.
// UV.y a felszíntől lefelé mért távolság képpontban, UV.x a hely a pályán.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
#include "lights_on.gdshaderinc"

uniform vec4 shallow : source_color = vec4(0.36, 0.62, 0.68, 0.36);
uniform vec3 deep : source_color = vec3(0.07, 0.2, 0.31);
uniform vec3 abyss : source_color = vec3(0.012, 0.03, 0.055);
uniform vec4 foam : source_color = vec4(0.93, 0.98, 0.97, 0.9);
// Hol van Lamby (méter).
global uniform vec4 figure_spot;

float surface(float x) {
	return 2.6 * sin(x * 0.021 + TIME * 1.1) + 1.7 * sin(x * 0.047 - TIME * 1.7) + 0.9 * sin(x * 0.11 + TIME * 2.6);
}

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float under = UV.y + surface(UV.x);
	float pixel = fwidth(UV.y);
	float inside = smoothstep(-pixel, pixel, under);
	float down = max(under, 0.0);
	vec4 water;
	water.rgb = mix(mix(shallow.rgb, deep, smoothstep(0.0, 380.0, down)), abyss, smoothstep(300.0, 1050.0, down));
	water.a = mix(shallow.a, 0.97, 1.0 - exp(-down * 0.0030));
	// Ahol Lamby van, ott a szemünk hozzászokik a sötéthez.
	vec2 away = (vec2(UV.x, -22.0 - UV.y) - figure_spot.xy * 100.0) / vec2(210.0, 170.0);
	float near = exp(-dot(away, away));
	water.a *= 1.0 - 0.56 * near * smoothstep(120.0, 620.0, down);
	// Lebegő szemcsék, amelyek csak a közelében látszanak.
	vec2 grid = vec2(UV.x + sin(TIME * 0.3 + UV.y * 0.01) * 6.0, UV.y - TIME * 5.0) / 38.0;
	vec2 seat = 0.2 + 0.6 * vec2(dice(floor(grid)), dice(floor(grid) + 5.3));
	float speck = smoothstep(0.045, 0.02, length(fract(grid) - seat)) * step(0.45, dice(floor(grid) + 9.1));
	water.rgb += speck * near * smoothstep(60.0, 300.0, down) * vec3(0.35, 0.48, 0.5);
	// Ferde fénysávok a felszín alatt.
	float slant = UV.x - under * 0.55;
	float ray = sin(slant * 0.021 + TIME * 0.22) * sin(slant * 0.0087 - TIME * 0.16);
	water.rgb += 0.16 * smoothstep(0.25, 0.95, ray) * exp(-down * 0.0065);
	float line = 1.0 - smoothstep(1.5, 1.5 + pixel * 1.5, abs(under - 1.0));
	water = mix(water, foam, line);
	ALBEDO = dimmed(water.rgb, OUTPUT_IS_SRGB) * (1.0 - 0.45 * night_now());
	ALPHA = water.a * inside;
}
