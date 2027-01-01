// A csobbanás: a lefestett képsor minden kockája a vízfelszín irányát (xy), vastagságát (z) és takarását (w) tudja,
// a fényt ez teszi rá. Alatta a felszínen gyűrűk futnak szét és habcsipke marad. Ami nem a képsor (UV.x > 1): csillanás.
shader_type canvas_item;
#include "lights_on.gdshaderinc"

uniform sampler2D frames : filter_linear, repeat_disable;
// Hányadik kockánál tart, és mióta él 0..1 között.
uniform float at = 0.0;
uniform float age = 0.0;
// Tükrözve más a két oldala.
uniform float flip = 1.0;
uniform float seed = 0.0;
// Gyűrű is jár-e vele, és milyen széles.
uniform float reach = 1.0;

const vec2 GRID = vec2(8.0, 6.0);
// Hol a felszín a képen, és mennyire látszik felülről (tools/csobbanas/csobbanas.py: BELOW, TALL, WIDE, TILT).
const float GROUND = 0.875;
const vec2 FLAT = vec2(360.0, 240.0 / 0.17);

vec2 dice(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Habcsipke: a buborékok közti vékony falak.
float lace(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float near = 8.0;
	float next = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 go = vec2(float(i), float(j));
			float d = length(go + dice(cell + go) - f);
			next = min(next, max(near, d));
			near = min(near, d);
		}
	}
	return 1.0 - smoothstep(0.04, 0.2, next - near);
}

void fragment() {
	vec3 day = day_tint.rgb * (1.0 - 0.3 * night_now());
	if (UV.x > 1.5) {
		COLOR.rgb *= mix(day, vec3(1.0), 0.5);
	} else {
		// A felszín: gyűrűk és hab, felülről nézve.
		vec2 p = vec2(UV.x - 0.5, UV.y - GROUND) * FLAT;
		float far = length(p);
		float front = reach * (34.0 + 150.0 * (1.0 - pow(1.0 - age, 1.7)));
		float calm = 1.0 - smoothstep(0.45, 1.0, age);
		float ring = sin((far - front) * 0.19) * smoothstep(-95.0, -12.0, far - front) * (1.0 - smoothstep(-4.0, 9.0, far - front));
		ring *= calm * (1.0 - smoothstep(150.0, 178.0, far)) * smoothstep(4.0, 24.0, far);
		vec3 skin = mix(vec3(0.05, 0.26, 0.34), vec3(0.80, 0.97, 1.0), step(0.0, ring));
		float cover = pow(abs(ring), 1.3) * 0.62;
		float froth = lace(vec2(p.x, p.y * 0.55) * 0.085 + seed + age * 0.5) * smoothstep(0.03, 0.14, age);
		froth *= (1.0 - smoothstep(0.55, 1.0, far / (front * 0.80) + 0.5 * age)) * (1.0 - smoothstep(0.35, 0.85, age));
		skin = mix(skin, vec3(0.93, 1.0, 1.0), froth);
		cover = max(cover, froth * 0.8);

		// A kicsapott víz.
		vec2 spot = vec2(mix(1.0 - UV.x, UV.x, step(0.0, flip)), UV.y);
		float n = min(floor(at), 47.0);
		vec4 wet = texture(frames, (clamp(spot, 0.002, 0.998) + vec2(mod(n, GRID.x), floor(n / GRID.x))) / GRID);
		vec2 tilt = (wet.xy * 2.0 - 1.0) * vec2(flip, 1.0);
		float face = sqrt(max(0.0, 1.0 - dot(tilt, tilt)));
		vec3 dir = vec3(tilt, face);
		float rim = pow(1.0 - face, 2.0);
		// Mesebeli víz: a belseje türkiz, ahol vékony, ott világos, a pereme gyöngyházasan vált az ég kékjéből a rózsaszínbe.
		vec3 body = mix(vec3(0.46, 0.86, 0.87), vec3(0.10, 0.52, 0.62), smoothstep(0.1, 0.9, wet.z));
		body *= 0.84 + 0.34 * tilt.y;
		vec3 pearl = mix(vec3(0.66, 0.93, 1.0), vec3(1.0, 0.86, 0.96), smoothstep(-0.5, 0.8, tilt.x * 0.7 + tilt.y * 0.5));
		vec3 water = mix(body, pearl, rim * 0.85);
		// Alulról átsüt rajta a fény, a szélén vékony sötét vonal tartja össze, mint a rajzolt dolgokat.
		water += vec3(0.10, 0.26, 0.20) * smoothstep(0.2, 0.9, -tilt.y) * (1.0 - rim);
		water = mix(water, vec3(0.03, 0.24, 0.33), smoothstep(0.80, 0.98, length(tilt)) * 0.55);
		float shine = pow(max(0.0, dot(dir, normalize(vec3(-0.42 * 0.7, 0.62, 0.95)))), 46.0);
		float soft = pow(max(0.0, dot(dir, normalize(vec3(0.5, 0.2, 1.0)))), 14.0);
		water += vec3(1.0) * smoothstep(0.25, 0.75, shine) + vec3(0.9, 0.95, 1.0) * soft * 0.14;
		float solid = wet.w * mix(0.72, 1.0, clamp(rim + shine + wet.z * 0.7, 0.0, 1.0));

		float all = solid + cover * (1.0 - solid);
		COLOR = vec4(mix(skin, water, solid / max(all, 0.001)) * day, all);
	}
}
