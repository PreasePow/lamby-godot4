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

// A házak anyagának rajza: r = vakolat, g = fa, b = kő és cserép. UV.y mondja meg, melyik kell (0 = egyik sem).
uniform sampler2D surfaces : filter_linear_mipmap_anisotropic, repeat_enable;
// A talaj rajza: r = gyep, g = kavicsos föld, b = szikla.
uniform sampler2D earth : filter_linear_mipmap_anisotropic, repeat_enable;

varying float mist;
varying float stuff;
varying vec3 corner_paint;
varying vec2 place;
varying vec3 spot;
varying vec3 facing;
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
	stuff = UV.y;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
	place = spot.xz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	mist = mist_at(-VERTEX.z);
	paint = corner_paint;
	if (stuff > 3.5) {
		// A legjobban szembenéző síkra vetítve; a lapok határán összemosva.
		vec3 share = pow(abs(facing), vec3(5.0));
		share /= share.x + share.y + share.z;
		float size = stuff > 4.5 ? 430.0 : 250.0;
		vec3 mark = texture(earth, spot.xz / size).rgb * share.y + texture(earth, vec2(spot.x, -spot.y) / size).rgb * share.z + texture(earth, vec2(spot.z, -spot.y) / size).rgb * share.x;
		// Ahol zöld, ott gyep, ahol barna, ott föld.
		float green = smoothstep(0.01, 0.07, paint.g - max(paint.r, paint.b));
		float drawn = stuff > 4.5 ? mix(mark.b, mark.r, green * 0.85) : mix(mark.g, mark.r, green);
		// Nagyobb foltok, hogy ne legyen egyszínű a rét.
		float patches = grain(spot.xz * 0.0045 + spot.y * 0.002) * 0.6 + grain(spot.xz * 0.013) * 0.4;
		paint *= mix(vec3(0.93, 0.97, 1.02), vec3(1.08, 1.04, 0.9), patches);
		paint = clamp(paint * (0.36 + 1.3 * drawn), 0.0, 1.0);
	} else if (stuff > 0.5) {
		float mark;
		if (stuff < 1.5) {
			mark = mix(0.5, texture(surfaces, UV2 / 230.0).r, 1.0);
		} else if (stuff < 2.5) {
			mark = mix(0.5, texture(surfaces, UV2 / vec2(210.0, 105.0)).g, 0.8);
		} else {
			mark = mix(0.5, texture(surfaces, UV2 / 120.0).b, 0.9);
		}
		paint = clamp(paint * (0.45 + 1.1 * mark), 0.0, 1.0);
	}
	if (trails) {
		// Egyenetlen szélű, foltos földút.
		float path = texture(trail_map, (place - trail_area.xy) / trail_area.zw).r;
		float rough = grain(place * 0.045) * 0.6 + grain(place * 0.13) * 0.4;
		float mask = smoothstep(0.3, 0.52, path + (rough - 0.5) * 0.34);
		vec3 dirt = trail_tone * (0.88 + 0.2 * rough);
		paint = mix(paint, dirt, mask * 0.92);
	}
	if (weather.y > 0.0) {
		// Vizes felület: sötétebb, a fölfelé néző részein az ég fénye csillan, a mélyedésekben tócsa áll.
		float up = smoothstep(0.35, 0.9, facing.y);
		float pool = up * smoothstep(0.56, 0.7, grain(spot.xz * 0.021) * 0.7 + grain(spot.xz * 0.06) * 0.3) * (stuff > 3.5 && stuff < 4.5 ? 0.6 : 0.25) * (1.0 - smoothstep(0.0, 0.05, paint.g - max(paint.r, paint.b)));
		paint = mix(paint * (1.0 - weather.y * (0.13 + 0.12 * up)), mist_tone.rgb, weather.y * (0.06 * up + pool * 0.5));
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
