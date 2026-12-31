// Fenyőlomb: rajzolt ágak lapokon. Ugyanaz a fény és pára, mint a pálya többi részén (land.gdshader),
// de a lap mindkét oldala egyformán, a fa egészéhez igazodva kap fényt.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "land_wind.gdshaderinc"
#include "sunlight.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_disable;

varying vec3 tone;
varying vec3 puff;
varying vec3 spot;
varying vec3 shade_at;

void vertex() {
	VERTEX.x += gust(UV.x, NODE_POSITION_WORLD.x);
	// A hajtások vége a saját ütemében is libeg egy kicsit.
	VERTEX.y += UV.y * sin(TIME * 1.7 + VERTEX.x * 0.031 + VERTEX.z * 0.023 + NODE_POSITION_WORLD.x * 1.9);
	tone = COLOR.rgb;
	puff = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	shade_at = shade_place(spot, puff);
}

void fragment() {
	vec4 ink = texture(sheet, UV2);
	// Távolabbról se ritkuljon ki, és éles maradjon a széle.
	vec2 texels = UV2 * vec2(textureSize(sheet, 0));
	float level = max(0.0, 0.5 * log2(max(dot(dFdx(texels), dFdx(texels)), dot(dFdy(texels), dFdy(texels)))));
	float cover = ink.a * (1.0 + 0.3 * level);
	float mist = mist_at(-VERTEX.z);
	vec3 paint = clamp(tone * ink.rgb * 2.3, 0.0, 1.0);
	float lit = smoothstep(-0.15, 0.5, dot(normalize(puff), sun_way.xyz));
	if (lit > 0.0) {
		lit *= sunny(shade_at, spot);
	}
	ALBEDO = to_screen(in_sun(paint, lit, mist), OUTPUT_IS_SRGB);
	ALPHA = clamp((cover - 0.45) / max(fwidth(cover), 0.0001) + 0.5, 0.0, 1.0);
	// Szándékosan nincs alpha_to_coverage: azzal a Vulkan az átlátszó tárgyak közé sorolná a lombot,
	// és a tó sugárkövetése nem találná el.
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
