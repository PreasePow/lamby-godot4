// Ég: egy távoli lap a kamera mögött, három színből álló átmenettel, fénnyel és lassú felhőkkel.
// A felhők előre kiszámolt, térfogatos gomolyfelhők (assets/world/felhok.png, készíti: tools/felhok):
// R = napfény, G = szórt fény (mindkettő az átlátszósággal szorozva), B = az esős ég, A = takarás.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "noise.gdshaderinc"

global uniform float hdr;

uniform vec4 high : source_color;
uniform vec4 middle : source_color;
uniform vec4 low : source_color;
uniform vec4 glow : source_color;
uniform vec4 cloud : source_color;
// A fény helye a képernyőn (0..1).
uniform vec2 light = vec2(0.2, 0.3);
uniform float aspect = 1.78;
// 1 = éjszaka: csillagok és hold.
uniform float night = 0.0;
// 1 = esőfelhők borítják: nincs se csillag, se hold.
uniform float overcast = 0.0;
// A kamera helye: ettől vándorolnak kicsit a felhők. Az y a magassága, 0 = lent, 1 = a hegy tetején.
uniform vec2 drift;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;

// A felhők napos és árnyékos színe, a szemnek egyenletes skálán.
varying flat vec3 bright;
varying flat vec3 shaded;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void vertex() {
	bright = sqrt(cloud.rgb);
	shaded = mix(sqrt(mix(high.rgb, middle.rgb, 0.8)), bright, 0.5) * vec3(0.98, 1.0, 1.03);
}

// Egy réteg felhő az ég elé. A size a kép magassága a képernyőhöz mérve, a floor_ a szemhatára, a haze a pára.
vec3 layer(vec3 sky, float x, float down, float size, float floor_, float power, float haze) {
	vec2 at = vec2(x / (size * 3.2), 1.0 - (floor_ - down) / size);
	vec4 ink = texture(clouds, at);
	if (at.y < 0.0 || at.y > 0.995) {
		return sky;
	}
	vec3 tone = (shaded * (0.5 * ink.a + 0.41 * ink.g) + bright * ink.r * 0.32 * (1.0 - 0.45 * night)) / max(ink.a, 0.004);
	return mix(sky, mix(tone * tone, mix(middle.rgb, low.rgb, 0.6), haze + 0.32 * at.y * at.y), ink.a * power);
}

void fragment() {
	float down = UV.y + drift.y * 0.12;
	vec3 sky = mix(high.rgb, middle.rgb, smoothstep(0.0, 0.42, down));
	sky = mix(sky, low.rgb, smoothstep(0.3, 0.72, down));
	float away = length((UV - light) * vec2(aspect, 1.0));
	sky = mix(sky, glow.rgb, glow.a * exp(-away * 2.6));
	if (night > 0.0) {
		vec2 cell = vec2(UV.x * aspect, UV.y) * 46.0 + vec2(drift.x * 3.0, 0.0);
		vec2 seat = floor(cell);
		float luck = hash(seat);
		vec2 off = fract(cell) - 0.5 - 0.35 * vec2(hash(seat + 3.1) - 0.5, hash(seat + 8.7) - 0.5) * 2.0;
		float star = step(0.8, luck) * smoothstep(0.075, 0.02, length(off)) * (0.55 + 0.45 * sin(TIME * (0.8 + luck * 2.0) + luck * 90.0));
		sky += star * (1.0 - overcast) * night * smoothstep(0.75, 0.2, UV.y) * vec3(0.85, 0.9, 1.0) * smoothstep(0.8, 1.0, luck);
		// Hold, halvány udvarral.
		vec2 round = (UV - vec2(0.8, 0.15)) * vec2(aspect, 1.0);
		float moon = smoothstep(0.034, 0.031, length(round));
		sky += vec3(0.35, 0.42, 0.55) * exp(-length(round) * 11.0) * 0.6 * night * (1.0 - 0.8 * overcast);
		sky = mix(sky, vec3(0.95, 0.94, 0.86) - 0.09 * smoothstep(0.4, 0.7, grain(round * 90.0 + 5.0)), moon * night * (1.0 - overcast));
	}
	float x = UV.x * aspect;
	float power = min(1.0, cloud.a * 1.3) * (1.0 - overcast);
	if (power > 0.0) {
		sky = layer(sky, x + drift.x * 0.6 + TIME * 0.0008 + 0.9, down, 0.3, 0.5, power, 0.3);
		sky = layer(sky, x + drift.x + TIME * 0.0022, down, 0.78, 0.6, power, 0.06);
	}
	if (overcast > 0.0) {
		float gray = texture(clouds, vec2(x / 2.6 + drift.x * 0.5 + TIME * 0.003, clamp((down + 0.1) / 0.75, 0.0, 0.99))).b;
		sky = mix(sky, cloud.rgb * mix(0.62, 1.22, gray), overcast * smoothstep(0.72, 0.4, down));
	}
	sky += (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
	// HDR-ben a nap környéke és a hold a fehérnél is fényesebb.
	sky += glow.rgb * glow.a * (hdr - 1.0) * (1.0 - overcast) * (1.0 - night) * exp(-away * away * 90.0);
	sky += vec3(0.95, 0.94, 0.86) * (hdr - 1.0) * 0.5 * night * (1.0 - overcast) * (1.0 - smoothstep(0.031, 0.034, length((UV - vec2(0.8, 0.15)) * vec2(aspect, 1.0))));
	ALBEDO = sky;
}
