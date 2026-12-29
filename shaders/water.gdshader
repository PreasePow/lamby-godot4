// Tó: áttetsző víz, hullámzó felszínnel. A játékos előtt rajzolódik ki.
// UV.y a felszíntől lefelé mért távolság képpontban, UV.x a hely a pályán.
shader_type canvas_item;
render_mode unshaded;

uniform vec4 shallow : source_color;
uniform vec4 deep : source_color;
uniform vec4 foam : source_color;
// Ennyi képpont mélyen éri el a mély színét.
uniform float depth = 420.0;

varying vec2 place;

float surface(float x) {
	return 2.6 * sin(x * 0.021 + TIME * 1.1) + 1.7 * sin(x * 0.047 - TIME * 1.7) + 0.9 * sin(x * 0.11 + TIME * 2.6);
}

void vertex() {
	place = UV;
}

void fragment() {
	float under = place.y - surface(place.x);
	float pixel = fwidth(place.y);
	float inside = smoothstep(-pixel, pixel, under);
	vec4 water = mix(shallow, deep, smoothstep(0.0, depth, under));
	// Fénycsíkok a felszín alatt, lefelé elhalnak.
	float band = sin(place.x * 0.035 + under * 0.09 + TIME * 0.6) * sin(place.x * 0.013 - under * 0.05 - TIME * 0.4);
	water.rgb += 0.09 * smoothstep(0.35, 1.0, band) * exp(-under * 0.012);
	float line = 1.0 - smoothstep(1.6, 1.6 + pixel * 1.5, abs(under - 1.0));
	float second = 1.0 - smoothstep(0.7, 0.7 + pixel * 1.5, abs(under - 9.0 - 2.0 * sin(place.x * 0.03 - TIME)));
	second *= smoothstep(0.1, 0.6, sin(place.x * 0.018 + TIME * 0.35));
	water = mix(water, foam, max(line, second * 0.5));
	COLOR = vec4(water.rgb, water.a * inside);
}
