// Távoli fenyő: egyetlen lapra rajzolva (assets/world/fenyok.png), a lomb fényével és szelével.
// A fenyok_irany.png mondja meg, merre néz az adott ág, így a nap ugyanúgy éri, mint a részletes fákat.
// Két részben rajzolódik: a tömör belseje átlátszóság nélkül (ez eltakarja a mögötte lévő fákat, így azokat
// a videókártya ki se színezi), a széle (FRINGE) átlátszósággal.
#include "land_wind.gdshaderinc"
#include "land_mist.gdshaderinc"

global uniform vec4 shade_tone;
global uniform vec4 sun_tone;
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform sampler2D ways : filter_linear_mipmap, repeat_disable;

// A fák tömör belseje: változatonként CORE_ROWS sor, balra és jobbra mekkora (a lap felének arányában).
const int CORE_ROWS = 8;
uniform vec2 cores[80];

varying flat float turned;
varying vec3 paint;
varying float mist;
varying vec3 puff;

void vertex() {
	// Melyik fa a lapon; a tükrözött példány balra-jobbra fordítva áll.
	float which = floor(INSTANCE_CUSTOM.x * 10.0 + 0.5);
	// A belső pontok (UV2.y = 1..8) a saját fájuk tömör részének a széléhez húzódnak.
	int row = int(UV2.y + 0.5) - 1;
	if (row >= 0) {
		vec2 core = cores[int(which) * CORE_ROWS + row];
		float side = UV.x < 0.5 ? -core.x : core.y;
		VERTEX.x = side * abs(VERTEX.x);
		UV.x = 0.5 + side * 0.5;
	}
	VERTEX.x += gust(UV2.x, NODE_POSITION_WORLD.x + MODEL_MATRIX[3].x);
	UV = (UV + vec2(mod(which, 5.0), floor(which / 5.0))) / vec2(5.0, 2.0);
	turned = sign(MODEL_MATRIX[0].x);
}

void fragment() {
	vec4 ink = texture(sheet, UV);
#ifdef FRINGE
	vec2 texels = UV * vec2(textureSize(sheet, 0));
	float level = max(0.0, 0.5 * log2(max(dot(dFdx(texels), dFdx(texels)), dot(dFdy(texels), dFdy(texels)))));
	float cover = ink.a * (1.0 + 0.3 * level);
	ALPHA = clamp((cover - 0.45) / max(fwidth(cover), 0.0001) + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
#endif
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	mist = mist_at(-VERTEX.z);
	paint = clamp(COLOR.rgb * ink.rgb, 0.0, 1.0);
	puff = normalize((texture(ways, UV).rgb * 2.0 - 1.0) * vec3(turned, 1.0, 1.0));
	EMISSION = to_screen(mix(paint * shade_tone.rgb, mist_tone.rgb, mist), OUTPUT_IS_SRGB);
}

void light() {
	float lit = smoothstep(-0.15, 0.5, dot(puff, LIGHT)) * ATTENUATION;
	vec3 dark = clamp(mix(paint * shade_tone.rgb, mist_tone.rgb, mist), 0.0, 1.0);
	vec3 bright = clamp(mix(paint * (shade_tone.rgb + sun_tone.rgb * lit), mist_tone.rgb, mist), 0.0, 1.0);
	DIFFUSE_LIGHT += OUTPUT_IS_SRGB ? to_screen(bright - dark, false) : to_screen(bright, false) - to_screen(dark, false);
}
