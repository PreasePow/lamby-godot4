// Lamby képe a térben: a tárgyak mögé kerülhet, és a víz elé is.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;

#include "lights_on.gdshaderinc"
#include "land_mist.gdshaderinc"

uniform sampler2D picture : filter_linear, repeat_disable;

// 1 = láthatatlan (tábla olvasásakor).
uniform float fade = 0.0;
// Ütés után pirosan felvillan.
uniform float sore = 0.0;
// Merről süt a nap vagy a hold a képernyőn (felfelé pozitív y), és milyen színű, erős a peremfénye.
uniform vec2 sun_side = vec2(-0.7, 0.7);
uniform vec4 rim : source_color = vec4(1.0, 0.93, 0.78, 0.6);
// Mekkora egy képpontnyi távolság a képen belül, és milyen vastag a külső körvonal (játékbeli képpont).
uniform float unit = 0.005;
uniform float outline = 1.15;

float solid(vec2 at) {
	return textureLod(picture, at, 0.0).a;
}

void fragment() {
	vec4 color = texture(picture, UV);
	// Külső körvonal: ahol a szomszédban már ott van Lamby, de itt még nincs.
	float around = 0.0;
	for (int k = 0; k < 12; k++) {
		float a = 0.5236 * float(k);
		around = max(around, solid(UV + vec2(cos(a), sin(a)) * unit * outline));
	}
	float ring = around * (1.0 - color.a);
	if (color.a + ring < 0.004) {
		discard;
	}
	float body = color.a;
	// A kép előszorzott alfájú: visszaosztja, majd a térbeli fényszámításhoz lineárissá alakítja.
	vec3 plain = clamp(color.rgb / max(color.a, 0.004), 0.0, 1.0);
	// Éjjel kevésbé sötétedik, mint a háttér, hogy mindig ő legyen a legfeltűnőbb.
	plain *= mix(day_tint.rgb, vec3(1.0), 0.42 * night_now());
	// Peremfény a fény felőli szélén: ami onnan nézve már a semmi szomszédja.
	vec2 way = vec2(sun_side.x, -sun_side.y) * unit;
	float lit = clamp(body * 3.0 - solid(UV + way * 2.2) - solid(UV + way * 3.6) - solid(UV + way * 5.0), 0.0, 3.0) / 3.0;
	plain = mix(plain, min(plain * 1.25 + rim.rgb * 0.35, vec3(1.0)), lit * rim.a);
	// A körvonal nappal sötét, éjjel halvány holdfény-szegély.
	vec3 line = mix(vec3(0.07, 0.055, 0.09), vec3(0.62, 0.72, 0.95), 0.75 * night_now());
	plain = mix(line, plain, body);
	plain = mix(plain, vec3(1.0, 0.3, 0.24), 0.45 * sore);
	// Az ösvényen a mélybe futva őt is belepi a pára; a játék síkja még előtte van.
	plain = mix(plain, mist_tone.rgb, mist_at(-VERTEX.z));
	// OpenGL-en a kép eleve a képernyő színeivel számol.
	ALBEDO = OUTPUT_IS_SRGB ? plain : mix(pow((plain + 0.055) / 1.055, vec3(2.4)), plain / 12.92, lessThan(plain, vec3(0.04045)));
	ALPHA = clamp(body + ring * mix(0.95, 0.6, night_now()), 0.0, 1.0) * (1.0 - fade);
}
