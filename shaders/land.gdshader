// A pálya felülete: a csúcsok színe, lágy rajzfilmes árnyékolással és a távolban párával.
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "land_wind.gdshaderinc"
#include "land_mist.gdshaderinc"

// Az árnyék színe, és amennyit a nap hozzátesz.
global uniform vec4 shade_tone;
global uniform vec4 sun_tone;

// Ösvények térképe (x, z): csak a talajnál van bekapcsolva.
uniform bool trails = false;
uniform sampler2D trail_map : filter_linear, repeat_disable;
// A térkép bal felső sarka és mérete a pályán, képpontban.
uniform vec4 trail_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 trail_tone = vec3(0.69, 0.58, 0.44);

varying float mist;
varying vec3 corner_paint;
varying vec2 place;
varying vec3 paint;

float speck(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(speck(i), speck(i + vec2(1, 0)), f.x), mix(speck(i + vec2(0, 1)), speck(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	VERTEX.x += gust(UV.x, NODE_POSITION_WORLD.x);
	corner_paint = COLOR.rgb;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 100.0;
}

void fragment() {
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	mist = mist_at(-VERTEX.z);
	paint = corner_paint;
	if (trails) {
		// Egyenetlen szélű, foltos földút.
		float path = texture(trail_map, (place - trail_area.xy) / trail_area.zw).r;
		float rough = grain(place * 0.045) * 0.6 + grain(place * 0.13) * 0.4;
		float mask = smoothstep(0.3, 0.52, path + (rough - 0.5) * 0.34);
		vec3 dirt = trail_tone * (0.88 + 0.2 * rough);
		paint = mix(paint, dirt, mask * 0.92);
	}
	// Az árnyékos szín az alap, erre jön rá a napfény.
	EMISSION = to_screen(mix(paint * shade_tone.rgb, mist_tone.rgb, mist), OUTPUT_IS_SRGB);
}

// Egyetlen fény van, a nap, és mindig vet árnyékot. A Vulkan egy menetben, lineárisan adja hozzá az alaphoz,
// az OpenGL viszont külön menetben, a képernyő színeiben, ezért a különbséget kétféleképpen kell átadni.
void light() {
	float lit = smoothstep(-0.15, 0.5, dot(NORMAL, LIGHT)) * ATTENUATION;
	vec3 dark = clamp(mix(paint * shade_tone.rgb, mist_tone.rgb, mist), 0.0, 1.0);
	vec3 bright = clamp(mix(paint * (shade_tone.rgb + sun_tone.rgb * lit), mist_tone.rgb, mist), 0.0, 1.0);
	DIFFUSE_LIGHT += OUTPUT_IS_SRGB ? to_screen(bright - dark, false) : to_screen(bright, false) - to_screen(dark, false);
}
