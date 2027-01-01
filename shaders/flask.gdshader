// A kuprit flaska: kifúrt kristály, benne mozgó vér. Három kirajzolt képből (üres, tele, a vér tükre) rakja össze a mostanit;
// a térkép mondja meg, hogy az adott képpontnál milyen magasan van az üreg elülső (R) és hátsó (G) fala, és hol látszik az üreg (B).
shader_type canvas_item;
#include "canvas_tone.gdshaderinc"

uniform sampler2D empty_look : filter_linear_mipmap;
uniform sampler2D sheet_look : filter_linear_mipmap;
uniform sampler2D depths : filter_linear;
// A vér szintje (magasság az üregben), a felszín dőlése (meredekség), a közepén föl-le járó hulláma, az apró fodrok.
uniform float surface = 0.2;
uniform float lean = 0.0;
uniform float heave = 0.0;
uniform float ripple = 0.0;
// Az apránként lecsorgó vérhártya teteje és erőssége.
uniform float film_top = 0.2;
uniform float film = 0.0;
// Mennyi van benne (0..1), a fölvillanás új töltetnél, és az izzás (tele flaska: 1).
uniform float level = 1.0;
uniform float flash = 0.0;
uniform float glow = 0.0;
const float LOW = -0.74;
const float HIGH = 0.70;

varying vec4 tint;

void vertex() {
	// A fragmentben a COLOR-ban már benne van a kép is.
	tint = COLOR;
}

float hash(float n) { return fract(sin(n * 91.7) * 4375.5); }

void fragment() {
	vec4 full = texture(TEXTURE, UV);
	// Lineáris vásznon a saját képét már átszámolva kapja, a többit nem: közös nevezőre hozza.
	full.rgb = mix(full.rgb, pow(full.rgb, vec3(1.0 / 2.2)), canvas_linear);
	vec4 bare = texture(empty_look, UV);
	vec4 sheet = texture(sheet_look, UV);
	vec3 map = texture(depths, UV).rgb;
	float front = mix(LOW, HIGH, map.r);
	float back = mix(LOW, HIGH, map.g);
	float x = (UV.x - 0.5) * 1.571 + 0.03;
	// A lötyögés két alakja: az egész felszín billen, illetve a közepe és a széle ellentétesen jár.
	float bump = heave * (1.0 - 9.0 * x * x);
	float line = surface + lean * x + bump + ripple * 0.0045 * (sin(x * 27.0 + TIME * 15.0) + sin(x * 41.0 - TIME * 19.0));
	float far_line = surface + lean * x - bump * 0.5 + ripple * 0.004 * sin(x * 33.0 - TIME * 17.0);
	float pixel = max(fwidth(UV.y) * 1.86, 0.001);
	float wet = smoothstep(-pixel, pixel, line - front);
	float top = smoothstep(-pixel, pixel, far_line - back) * (1.0 - wet);
	// Az üregen kívül csak annyi látszik a vérből, hogy megvilágítja a falat.
	vec4 look = mix(bare, full, mix(level * level, wet, map.b));
	look = mix(look, mix(bare, sheet, 0.35 + 0.65 * level), top * map.b);
	// A falon fölkúszó perem, és fölötte a lassan lecsorgó hártya, csíkokban.
	look.rgb += vec3(0.26, 0.02, 0.022) * exp(-pow((front - line) / 0.0065, 2.0)) * map.b * full.a;
	float lane = floor(x * 58.0);
	float drop_ = film_top - (1.0 - film) * 0.22 * (0.35 + hash(lane));
	float stain = smoothstep(0.0, 0.02, drop_ - front) * (1.0 - wet) * (1.0 - top) * film * (0.45 + 0.4 * hash(lane + 7.0));
	look = mix(look, full, stain * map.b);
	// A csillanás a vér tükrén, a dőléssel vándorol.
	float shine = exp(-pow((x + 0.10 - lean * 0.5) / 0.07, 2.0)) * exp(-pow((mix(front, back, 0.5) - far_line) / 0.018, 2.0));
	look.rgb += vec3(0.80, 0.55, 0.52) * shine * top * map.b * 0.5;
	// Tele: belülről izzik, és egy fénysáv söpör végig rajta.
	vec2 heart = (UV - vec2(0.48, 0.68)) * vec2(1.7, 1.9);
	float red = smoothstep(0.10, 0.60, full.r - 0.55 * (full.g + full.b));
	look.rgb += vec3(0.30, 0.010, 0.012) * glow * exp(-dot(heart, heart) * 4.5) * (0.45 + 0.65 * red) * (0.84 + 0.16 * sin(TIME * 1.7)) * full.a;
	float sweep = fract(TIME * 0.17) * 3.4 - 1.0;
	look.rgb += vec3(1.0, 0.62, 0.56) * glow * exp(-pow((UV.x + UV.y * 0.7 - sweep) / 0.045, 2.0)) * 0.30 * full.a * step(0.12, full.r);
	// Csillanások a csúcsokon, felváltva.
	vec2 spots[5] = vec2[](vec2(0.480, 0.535), vec2(0.200, 0.449), vec2(0.830, 0.458), vec2(0.700, 0.782), vec2(0.430, 0.313));
	for (int i = 0; i < 5; i++) {
		vec2 d = (UV - spots[i]) * vec2(1.0, 1.184);
		float beat = pow(max(sin(TIME * 0.9 + float(i) * 2.4), 0.0), 14.0);
		float star = exp(-abs(d.x) * 30.0 - abs(d.y) * 190.0) + exp(-abs(d.y) * 30.0 - abs(d.x) * 190.0) + exp(-dot(d, d) * 2600.0);
		look.rgb += vec3(1.0, 0.90, 0.86) * star * beat * glow * 0.95 * full.a;
	}
	look.rgb += vec3(0.9, 0.34, 0.30) * flash * look.a * (0.25 + 0.75 * full.r);
	COLOR = vec4(canvas_tone(look.rgb), look.a) * tint;
}
