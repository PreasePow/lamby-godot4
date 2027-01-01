// Ablaküveg: nappal a szemközti eget, felhőket és fenyőket tükrözi, este meleg fény szűrődik ki belőle.
// A tükörkép a kamera helyéből számolódik, ezért Lamby mozgásával együtt vándorol az üvegen.
// COLOR: r = mikor gyullad ki, g = mikor alszik el (óra / 48), b = az ablak saját véletlenszáma.
// UV2 = hely az ablakon belül (0..1), CUSTOM0.xy = az ablak mérete képpontban.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "land_mist.gdshaderinc"
#include "lights_on.gdshaderinc"

// A mostani ég színei, a képernyő színeiben.
uniform vec4 high;
uniform vec4 middle;
uniform vec4 low;
uniform vec4 glow;
uniform vec4 cloud;
// Lamby képe, és hol van a pályán: x, y = közepe, z = mérete (méter).
uniform sampler2D picture : filter_linear, repeat_disable;
uniform vec4 figure;

varying vec3 world;
varying vec3 facing;
varying vec2 size;

float speck(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float puffs(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(speck(i), speck(i + vec2(1, 0)), f.x), mix(speck(i + vec2(0, 1)), speck(i + vec2(1, 1)), f.x), f.y);
}

// Ami az ablakokkal szemben, a néző mögött van.
vec3 opposite(vec2 at) {
	vec3 color = mix(low.rgb, middle.rgb, smoothstep(0.5, 6.0, at.y));
	color = mix(color, high.rgb, smoothstep(5.0, 15.0, at.y));
	float cover = puffs(vec2(at.x * 0.28 + TIME * 0.02, at.y * 0.55)) * 0.7 + puffs(vec2(at.x * 0.8, at.y * 1.3)) * 0.3;
	color = mix(color, cloud.rgb, smoothstep(0.5, 0.66, cover) * cloud.a);
	// Fenyők csipkés sora.
	float tree = abs(fract(at.x * 0.42 + 0.2 * puffs(vec2(at.x * 0.3, 4.0))) - 0.5) * 2.0;
	float top = 0.4 + 3.4 * puffs(vec2(floor(at.x * 0.42) * 1.7, 9.0)) + 2.6 * tree - 0.5 * abs(fract(at.y * 1.9) - 0.5);
	vec3 green = mix(vec3(0.24, 0.36, 0.33), low.rgb, 0.22) * day_tint.rgb;
	return mix(color, green, smoothstep(top + 0.12, top - 0.12, at.y));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	size = CUSTOM0.xy * 0.01;
}

void fragment() {
	float own = COLOR.b;
	vec2 at = UV2 - 0.5;
	vec3 view = normalize(world - CAMERA_POSITION_WORLD);
	// Régi, kézzel öntött üveg: minden tábla kicsit másfelé dől és hullámos.
	vec3 normal = normalize(facing + vec3((own - 0.5) * 0.12 + 0.01 * sin(world.y * 13.0 + own * 40.0), (fract(own * 7.3) - 0.5) * 0.08 + 0.012 * sin(world.x * 15.0 + own * 60.0), 0.0));
	vec3 back = reflect(view, normal);
	vec3 mirror = opposite(world.xy + back.xy / max(back.z, 0.2) * 24.0);
	// A nap megcsillan rajta, amikor Lamby elhalad mellette.
	float daylight = 1.0 - night_now();
	mirror += glow.rgb * exp(-pow((back.x + 0.17) * 13.0, 2.0)) * 0.55 * daylight;

	// Ami mögötte van: függöny és egy sötét szoba, ami este világos.
	float lit = lights(COLOR.r, COLOR.g);
	vec2 slant = view.xy / max(-view.z, 0.2);
	vec2 deep = at * size + slant * 0.75;
	float fold = at.x + slant.x * 0.05 / max(size.x, 0.1);
	float curtain = smoothstep(0.27, 0.3, abs(fold) + 0.05 * sin(at.y * 5.0 + own * 9.0));
	float pleat = 0.86 + 0.14 * sin(fold * 95.0);
	vec3 room = mix(vec3(0.17, 0.18, 0.24), vec3(0.62, 0.58, 0.54) * pleat, curtain * 0.8) * day_tint.rgb;
	float lamp = exp(-dot(deep * vec2(1.5, 2.1) - vec2(0.0, 0.12), deep * vec2(1.5, 2.1) - vec2(0.0, 0.12)) * 2.6);
	vec3 warm = mix(vec3(0.93, 0.6, 0.3), vec3(1.0, 0.9, 0.62), lamp);
	warm = mix(warm, vec3(0.97, 0.66, 0.36) * pleat, curtain * 0.75);
	warm *= 0.97 + 0.03 * sin(TIME * (1.3 + own) + own * 50.0);

	float shine = mix(0.6, 0.13, lit) + 0.3 * pow(1.0 - abs(dot(view, normal)), 3.0);
	vec3 color = mix(mix(room, warm, lit), mirror, shine);
	// Ferde fénycsíkok, amik végigsiklanak az üvegen.
	float band = fract((at.x * size.x + at.y * size.y * 0.7) * 1.15 + (world.x - CAMERA_POSITION_WORLD.x) * 0.34 + own * 3.0);
	float streak = smoothstep(0.3, 0.33, band) * smoothstep(0.52, 0.49, band) + 0.7 * smoothstep(0.58, 0.6, band) * smoothstep(0.65, 0.63, band);
	color += streak * mix(0.2, 0.05, lit) * day_tint.rgb * (0.35 + 0.65 * daylight);

	// Lamby halvány tükörképe: ugyanolyan messze az üveg mögött, amennyire ő van előtte.
	if (figure.w > 0.0 && world.z > -2.6) {
		vec3 there = CAMERA_POSITION_WORLD + view * ((2.0 * world.z - CAMERA_POSITION_WORLD.z) / view.z);
		vec2 spot = (there.xy - figure.xy) / figure.z;
		vec4 twin = textureLod(picture, vec2(spot.x + 0.5, 0.5 - spot.y), 0.0) * step(abs(spot.x), 0.5) * step(abs(spot.y), 0.5);
		color = mix(color, twin.rgb / max(twin.a, 0.01) * day_tint.rgb, twin.a * mix(0.5, 0.16, lit));
	}
	color = mix(clamp(color, 0.0, 1.0), mist_tone.rgb, mist_at(-VERTEX.z) * (1.0 - 0.6 * lit));
	ALBEDO = to_screen(color * (1.0 + 0.55 * (hdr - 1.0) * lit), OUTPUT_IS_SRGB);
}
