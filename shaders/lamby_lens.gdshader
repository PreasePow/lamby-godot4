shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
// A búvármaszk füstszürke, áttetsző lencséje: átlátszik rajta Lamby szeme, és a fény végigfut rajta, ahogy fordul.
#include "lamby_space.gdshaderinc"
#include "lamby_mask.gdshaderinc"

uniform float unit = 1.0;

// Fölvételkor egy fénycsík fut végig rajta (0..1); a shine, hogy mennyire világít a kerete belülről.
uniform float sweep = 0.0;
uniform float shine = 0.0;

varying vec3 at;

void vertex() {
	at = VERTEX;
	vec3 view = fit_space((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz / unit, 0.0, 1.2) * unit;
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
}

void fragment() {
	vec2 p = mask_angles(at);
	float glass = mask_lens(p);
	// A széle felé sötétedik, felül füstösebb.
	float dark = 0.3 + 0.34 * smoothstep(-0.16, 0.02, glass) + 0.1 * smoothstep(-0.1, 0.3, p.y);
	vec3 color = vec3(0.022, 0.024, 0.03);
	// Két ferde fénycsík; a fej fordulásával ellenkező irányban csúsznak.
	float slide = p.x + 0.34 * p.y + 0.9 * NORMAL.x;
	float streak = (1.0 - smoothstep(0.02, 0.045, abs(slide - 0.02))) * 0.5 + (1.0 - smoothstep(0.006, 0.018, abs(slide - 0.1))) * 0.35;
	streak *= (1.0 - smoothstep(-0.07, -0.02, glass));
	// Élből nézve vastagabb az üveg, ezért sötétebb.
	dark = mix(dark, 0.9, (1.0 - smoothstep(0.05, 0.5, dot(NORMAL, VIEW))));
	float light = clamp(streak, 0.0, 1.0);
	float cover = clamp(dark + light * (1.0 - dark), 0.0, 1.0);
	vec3 tone = mix(color, vec3(0.78, 0.84, 0.88), light * 0.8);
	// Bekapcsoláskor balról jobbra végigfut a fény, utána a lencse pereme halkan parázslik tovább.
	float run = (1.0 - smoothstep(0.0, 0.2, abs(p.x + 0.2 * p.y - mix(-1.3, 1.3, sweep)))) * step(0.001, sweep) * step(sweep, 0.999);
	float ring = (1.0 - smoothstep(0.0, 0.085, abs(glass + 0.01))) * shine;
	vec3 ember = vec3(1.0, 0.3, 0.12);
	float warm = clamp(0.85 * run + 0.6 * ring, 0.0, 1.0);
	ALBEDO = mix(tone, mix(ember, vec3(1.0, 0.85, 0.7), run * run), warm);
	ALPHA = clamp(cover + warm * (1.0 - cover), 0.0, 1.0);
}
