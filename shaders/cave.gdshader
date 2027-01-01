// A víz alatti barlang: nincs napfény. A gombák és kristályok fénye a csúcsok színébe van sütve,
// Lamby körül pedig halvány derengés kíséri a szemünket. COLOR.a = 0: magától világít.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "land_mist.gdshaderinc"

// A szikla festése: r = árnyalat, g b = dőlés, a = mélység (tools/barlang/szikla.py).
uniform sampler2D rock : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stone = vec3(0.4, 0.45, 0.52);
uniform vec3 lamp = vec3(0.26, 0.36, 0.4);
// Lebegő szemcsék a háttér előtt.
uniform float specks = 0.0;
// Kik úsznak a közelben (képpont, fölfelé pozitív): a hínár elhajol előlük.
uniform vec2 mover0 = vec2(0.0);
uniform vec2 mover1 = vec2(0.0);
uniform vec2 mover2 = vec2(0.0);
uniform vec2 mover3 = vec2(0.0);
global uniform vec4 figure_spot;

varying vec4 paint;
varying float stuff;
varying vec3 spot;
varying vec3 facing;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// A szikla egy oldalról nézve: árnyalat, a felület dőlése és a mélysége.
vec4 carved(vec2 at) {
	return texture(rock, vec2(at.x, -at.y) / 1240.0);
}

// Mennyivel tolja odébb a víz, amit valaki maga előtt hajt.
float parted(vec2 at, vec2 who) {
	vec2 gap = at - who;
	return sign(gap.x + 0.01) * exp(-dot(gap, gap) / 5200.0) * 30.0;
}

void vertex() {
	// Lassú sodrásban hajladozó hínár.
	float place = NODE_POSITION_WORLD.x + VERTEX.y * 0.006;
	VERTEX.x += UV.x * (sin(TIME * 0.8 + place) + 0.4 * sin(TIME * 1.9 + place * 1.7));
	if (UV.x > 0.4) {
		vec2 here = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy * 100.0;
		float push = parted(here, figure_spot.xy * 100.0) + parted(here, mover0) + parted(here, mover1) + parted(here, mover2) + parted(here, mover3);
		vec3 aside = inverse(mat3(MODEL_MATRIX)) * vec3(0.01 * push * clamp(UV.x / 9.0, 0.0, 1.0), 0.0, 0.0);
		VERTEX += aside;
	}
	paint = COLOR;
	stuff = UV.y;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 out_ = normalize(facing);
	vec3 color = paint.rgb;
	float mark = 1.0;
	// A tömör szikla elülső metszete: sötétebb, hogy jól látszódjon, hol van az út.
	float solid = 0.0;
	if (stuff > 3.5) {
		// A távoli hátfal dűlői egyetlen festett fallá simulnak.
		float back = smoothstep(-50.0, -110.0, spot.z);
		// Ami nagyjából szembenéz, az egyben kapja a festést, különben a lapok határán összevissza törne.
		vec3 share = pow(abs(facing), vec3(5.0)) * vec3(1.0, 1.0, mix(14.0, 2500.0, back));
		share /= share.x + share.y + share.z;
		vec4 top = carved(vec2(spot.x, spot.z));
		// Hátul kisebb a minta, mintha messzebb volna.
		float away = smoothstep(-60.0, -330.0, spot.z);
		vec4 wall = carved(spot.xy * mix(1.0, 1.75, step(0.001, back)));
		vec4 side = carved(vec2(spot.z, spot.y));
		vec4 seen = top * share.y + wall * share.z + side * share.x;
		vec2 a = (top.gb * 2.0 - 1.0) * share.y;
		vec2 b = (wall.gb * 2.0 - 1.0) * share.z;
		vec2 c = (side.gb * 2.0 - 1.0) * share.x;
		// A faragott lapok elfordítják a fényt: Lamby körül vele együtt vándorol az árnyékuk.
		out_ = normalize(mix(out_, vec3(0.0, 0.0, 1.0), mix(0.45, 0.72, back) * share.z) + mix(0.85, 0.40, back) * (vec3(a.x, 0.0, a.y) + vec3(b, 0.0) + vec3(0.0, c.y, c.x)));
		// A sütött fény nagyjából fölülről és oldalról súrol.
		float slant = 0.72 + 0.95 * clamp(0.30 + dot(b + c, vec2(-0.45, 0.85)) + a.y * 0.5, 0.0, 1.3);
		mark = (0.26 + 1.55 * seen.r) * slant * mix(0.66, 1.0, smoothstep(0.05, 0.5, seen.a));
		// A mélyedésekben hidegebb, az élein melegebb a kő.
		color *= mix(vec3(0.86, 0.98, 1.14), vec3(1.10, 1.02, 0.92), smoothstep(0.35, 0.8, seen.r));
		// Az elülső metszet sötétjében is sejthető a szikla.
		// A minta csak sejlik, nem tolakszik előre; a víz párájától a hátfal még halványabb, kékebb és lágyabb, ettől messze van.
		mark = mix(0.80, mark, mix(0.62, 0.26, away));
		float glow = dot(color, vec3(0.3, 0.5, 0.2));
		color = mix(color, glow * vec3(0.55, 1.05, 1.35) + vec3(0.014, 0.036, 0.054), 0.66 * away);
		solid = smoothstep(72.0, 90.0, spot.z);
		color += vec3(0.009, 0.013, 0.020) * mix(1.0, 0.75, solid);
	}
	if (stuff < 3.5 && paint.a > 0.5) {
		// Ami a hátfalon ül, azt is befogja a pára.
		color += vec3(0.014, 0.036, 0.054) * 0.8 * smoothstep(-60.0, -330.0, spot.z);
	}
	if (paint.a > 0.5) {
		vec3 to = figure_spot.xyz * vec3(100.0, 100.0, 0.0) + vec3(0.0, 20.0, 70.0) - spot;
		float far = length(to * vec3(1.0, 1.0, 0.8));
		float near = exp(-far * far / (stuff > 3.5 ? 105000.0 : 62000.0)) * (0.45 + 0.55 * max(dot(out_, to / max(far, 1.0)), 0.0));
		color = (color + stone * lamp * near * (1.0 - 0.72 * solid)) * mark;
		if (specks > 0.0) {
			vec2 grid = vec2(spot.x + sin(TIME * 0.3 + spot.y * 0.01) * 8.0, spot.y - TIME * 6.0) / 46.0;
			vec2 seat = 0.2 + 0.6 * vec2(dice(floor(grid)), dice(floor(grid) + 5.3));
			// A szemcsék csak a szembenéző falon pöttyök: a padlón és az oldalfalon hosszú fehér csíkká nyúlnának.
			color += smoothstep(0.35, 0.65, abs(out_.z)) * smoothstep(0.045, 0.018, length(fract(grid) - seat)) * step(0.5, dice(floor(grid) + 9.1)) * specks * (0.08 + near * 0.4);
		}
	}
	// A gombák és kristályok HDR-ben a fehérnél is fényesebbek.
	color *= 1.0 + 1.1 * (hdr - 1.0) * step(paint.a, 0.5);
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
}
