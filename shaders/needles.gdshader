// Fenyőlomb: rajzolt ágak lapokon. Ugyanaz a fény és pára, mint a pálya többi részén (land.gdshader),
// de a lap mindkét oldala egyformán, a fa egészéhez igazodva kap fényt.
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "land_wind.gdshaderinc"
#include "land_mist.gdshaderinc"

global uniform vec4 shade_tone;
global uniform vec4 sun_tone;
uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_disable;

varying float mist;
varying vec3 tone;
varying vec3 puff;
varying vec3 paint;

void vertex() {
	VERTEX.x += gust(UV.x, NODE_POSITION_WORLD.x);
	// A hajtások vége a saját ütemében is libeg egy kicsit.
	VERTEX.y += UV.y * sin(TIME * 1.7 + VERTEX.x * 0.031 + VERTEX.z * 0.023 + NODE_POSITION_WORLD.x * 1.9);
	tone = COLOR.rgb;
	puff = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 ink = texture(sheet, UV2);
	// Távolabbról se ritkuljon ki, és éles maradjon a széle.
	vec2 texels = UV2 * vec2(textureSize(sheet, 0));
	float level = max(0.0, 0.5 * log2(max(dot(dFdx(texels), dFdx(texels)), dot(dFdy(texels), dFdy(texels)))));
	float cover = ink.a * (1.0 + 0.3 * level);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	mist = mist_at(-VERTEX.z);
	paint = clamp(tone * ink.rgb * 2.3, 0.0, 1.0);
	EMISSION = to_screen(mix(paint * shade_tone.rgb, mist_tone.rgb, mist), OUTPUT_IS_SRGB);
	ALPHA = clamp((cover - 0.45) / max(fwidth(cover), 0.0001) + 0.5, 0.0, 1.0);
	// Szándékosan nincs alpha_to_coverage: azzal a Vulkan az átlátszó tárgyak közé sorolná a lombot,
	// és a tó sugárkövetése nem találná el.
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}

void light() {
	float lit = smoothstep(-0.15, 0.5, dot(normalize(puff), LIGHT)) * ATTENUATION;
	vec3 dark = clamp(mix(paint * shade_tone.rgb, mist_tone.rgb, mist), 0.0, 1.0);
	vec3 bright = clamp(mix(paint * (shade_tone.rgb + sun_tone.rgb * lit), mist_tone.rgb, mist), 0.0, 1.0);
	DIFFUSE_LIGHT += OUTPUT_IS_SRGB ? to_screen(bright - dark, false) : to_screen(bright, false) - to_screen(dark, false);
}
