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
	vec2 at = vec2(UV.x * aspect * 1.5 + drift.x + TIME * 0.004, (UV.y + drift.y * 0.25) * 6.5);
	float puff = noise(at) * 0.6 + noise(at * 2.3 + 7.1) * 0.28 + noise(at * 5.1 + 3.7) * 0.12;
	float cover = smoothstep(0.52, 0.72, puff) * smoothstep(0.75, 0.25, UV.y);
	sky = mix(sky, cloud.rgb, cover * cloud.a);
	sky += (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
	ALBEDO = sky;
}
