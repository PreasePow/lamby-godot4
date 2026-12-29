// Ég: egy távoli lap a kamera mögött, három színből álló átmenettel, fénnyel és lassú felhőkkel.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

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

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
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
		sky = mix(sky, vec3(0.95, 0.94, 0.86) - 0.09 * smoothstep(0.4, 0.7, noise(round * 90.0 + 5.0)), moon * night * (1.0 - overcast));
	}
	vec2 at = vec2(UV.x * aspect * 1.5 + drift.x + TIME * 0.004, (UV.y + drift.y * 0.25) * 6.5);
	float puff = noise(at) * 0.6 + noise(at * 2.3 + 7.1) * 0.28 + noise(at * 5.1 + 3.7) * 0.12;
	float cover = smoothstep(mix(0.52, 0.2, overcast), mix(0.72, 0.62, overcast), puff) * smoothstep(0.75, 0.25, UV.y);
	sky = mix(sky, cloud.rgb, cover * cloud.a);
	sky += (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
	ALBEDO = sky;
}
