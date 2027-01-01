// A tó elülső metszete: áttetsző víz fénysávokkal és hullámzó peremmel. Minél mélyebb, annál sötétebb és
// átláthatatlanabb: felülről nem látszik az alja, lent pedig csak Lamby közvetlen környéke.
// UV.y a felszíntől lefelé mért távolság képpontban, UV.x a hely a pályán.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
#include "lights_on.gdshaderinc"
#include "water_light.gdshaderinc"

uniform vec4 shallow : source_color = vec4(0.38, 0.72, 0.72, 0.26);
uniform vec3 deep : source_color = vec3(0.085, 0.215, 0.365);
uniform vec3 abyss : source_color = vec3(0.018, 0.026, 0.066);
uniform vec4 foam : source_color = vec4(0.93, 0.98, 0.97, 0.9);
// Hol van Lamby (méter).
global uniform vec4 figure_spot;

float surface(float x) {
	return 2.6 * sin(x * 0.021 + TIME * 1.1) + 1.7 * sin(x * 0.047 - TIME * 1.7) + 0.9 * sin(x * 0.11 + TIME * 2.6);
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
	vec2 seat = 0.2 + 0.6 * vec2(grain(floor(grid)), grain(floor(grid) + 5.3));
	float speck = smoothstep(0.045, 0.02, length(fract(grid) - seat)) * step(0.45, grain(floor(grid) + 9.1));
	water.rgb += speck * near * smoothstep(60.0, 300.0, down) * vec3(0.35, 0.48, 0.5);
	// Fénykévék, a tetejük alatt szétterülő derengés.
	float beam = down < 620.0 ? shafts(UV.x + 90.0, down) : 0.0;
	float glow = exp(-down * 0.040);
	water.rgb += vec3(0.62, 0.72, 0.56) * beam * 0.30 + vec3(0.34, 0.42, 0.36) * glow * 0.8;
	water.a = clamp(water.a + beam * 0.10 + glow * 0.16, 0.0, 1.0);
	// A felszín éle: hol vastagabb, hol elvékonyodó fényes vonal, alatta egy halványabb, és itt-ott gyöngyöző hab.
	float swing = 0.5 + 0.5 * sin(UV.x * 0.031 - TIME * 0.6 + 1.3 * sin(UV.x * 0.0127 + TIME * 0.23));
	float thick = mix(0.35, 1.25, swing);
	float line = 1.0 - smoothstep(thick, thick + pixel * 1.5, abs(under - 1.0));
	float second = (1.0 - smoothstep(0.25, 0.25 + pixel * 1.6, abs(under - 4.2 - 1.8 * swing))) * smoothstep(0.35, 0.8, 1.0 - swing) * 0.55;
	float froth = 0.0;
	if (down < 12.0) {
		vec2 bead = vec2(UV.x + TIME * 1.6, under) / 5.2;
		vec2 id = floor(bead);
		float luck = grain(id);
		float far = length(fract(bead) - 0.5) - mix(0.12, 0.42, grain(id + 3.1)) * (0.8 + 0.2 * sin(TIME * 1.3 + luck * 30.0));
		float edge = pixel / 5.2;
		froth = (1.0 - smoothstep(0.0, edge * 1.4, abs(far) - 0.04)) * step(luck, 0.62 * smoothstep(0.35, 0.95, swing)) * (1.0 - smoothstep(3.0, 9.0, down));
	}
	water = mix(water, foam, clamp(max(line, max(second, froth * 0.85)), 0.0, 1.0));
	ALBEDO = dimmed(water.rgb, OUTPUT_IS_SRGB) * (1.0 - 0.45 * night_now());
	ALPHA = water.a * inside;
}
