// Egy szoba felülete: ugyanaz a rajzos árnyékolás, mint kint, de a fényét a lámpák és a kohó is adják.
// A lámpák számítása a felület alapszínébe kerül, így mindkét megjelenítővel ugyanaz a kép.
#include "land_mist.gdshaderinc"

uniform sampler2D surfaces : filter_linear_mipmap_anisotropic, repeat_enable;
// Az árnyékos részek színe, és amennyit a kintről jövő fény hozzátesz.
uniform vec4 shade;
uniform vec4 sun;
const int LAMPS = 4;
// A lámpák helye (képpont) és hatósugara, illetve a színük.
uniform vec4 lamp_spot[LAMPS];
uniform vec4 lamp_tone[LAMPS];
// Az ablaküveg színe a napszak szerint.
uniform vec4 window_tone = vec4(0.8, 0.9, 1.0, 1.0);
// Mennyire látszik (1 = tömör); csak az átlátszó változat használja.
uniform float solid = 1.0;

varying vec3 corner_paint;
varying vec3 spot;
varying vec3 facing;
varying vec3 paint;
varying vec3 around;
varying float stuff;
// 1 = a saját fényével világít (parázs, lámpa), 0.5 körül = ablaküveg.
varying float own;

vec3 lamps(vec3 at, vec3 normal) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < LAMPS; i++) {
		vec3 way = lamp_spot[i].xyz - at;
		float away = length(way);
		float near = max(0.0, 1.0 - away / max(lamp_spot[i].w, 1.0));
		sum += lamp_tone[i].rgb * near * near * smoothstep(-0.35, 0.8, dot(normal, way / max(away, 0.01)));
	}
	return sum;
}

void vertex() {
	corner_paint = COLOR.rgb;
	own = 1.0 - COLOR.a;
	stuff = UV.y;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	paint = corner_paint;
	if (stuff > 0.5 && stuff < 3.5) {
		float mark;
		if (stuff < 1.5) {
			mark = texture(surfaces, UV2 / 230.0).r;
		} else if (stuff < 2.5) {
			mark = mix(0.5, texture(surfaces, UV2 / vec2(210.0, 105.0)).g, 0.8);
		} else {
			mark = mix(0.5, texture(surfaces, UV2 / 120.0).b, 0.9);
		}
		paint = clamp(paint * (0.45 + 1.1 * mark), 0.0, 1.0);
	}
	around = shade.rgb + lamps(spot, normalize(facing));
	vec3 seen = paint * around;
	if (own > 0.9) {
		seen = paint;
	} else if (own > 0.3) {
		seen = paint * window_tone.rgb;
	}
	EMISSION = to_screen(seen, OUTPUT_IS_SRGB);
#ifdef SEE_THROUGH
	ALPHA = solid;
#endif
}

// Ugyanúgy adja hozzá a fényt, mint a land.gdshader: lásd ott, miért kétféle a két megjelenítő.
void light() {
	if (own < 0.3) {
		float lit = smoothstep(-0.05, 0.6, dot(NORMAL, LIGHT)) * ATTENUATION;
		vec3 dark = clamp(paint * around, 0.0, 1.0);
		vec3 bright = clamp(paint * (around + sun.rgb * lit), 0.0, 1.0);
		DIFFUSE_LIGHT += OUTPUT_IS_SRGB ? to_screen(bright - dark, false) : to_screen(bright, false) - to_screen(dark, false);
	}
}
