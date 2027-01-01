// A víz alatti barlang: nincs napfény. A gombák és kristályok fénye a csúcsok színébe van sütve,
// Lamby körül pedig halvány derengés kíséri a szemünket. COLOR.a = 0: magától világít.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "land_mist.gdshaderinc"

uniform sampler2D earth : filter_linear_mipmap_anisotropic, repeat_enable;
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
	if (stuff > 3.5) {
		vec3 share = pow(abs(facing), vec3(5.0));
		share /= share.x + share.y + share.z;
		mark = 0.5 + 1.05 * (texture(earth, spot.xz / 430.0).b * share.y + texture(earth, vec2(spot.x, -spot.y) / 430.0).b * share.z + texture(earth, vec2(spot.z, -spot.y) / 430.0).b * share.x);
	}
	if (paint.a > 0.5) {
		vec3 to = figure_spot.xyz * vec3(100.0, 100.0, 0.0) + vec3(0.0, 20.0, 70.0) - spot;
		float far = length(to * vec3(1.0, 1.0, 0.8));
		float near = exp(-far * far / 62000.0) * (0.45 + 0.55 * max(dot(out_, to / max(far, 1.0)), 0.0));
		color = (color + stone * lamp * near) * mark;
		if (specks > 0.0) {
			vec2 grid = vec2(spot.x + sin(TIME * 0.3 + spot.y * 0.01) * 8.0, spot.y - TIME * 6.0) / 46.0;
			vec2 seat = 0.2 + 0.6 * vec2(dice(floor(grid)), dice(floor(grid) + 5.3));
			// A szemcsék csak a szembenéző falon pöttyök: a padlón és az oldalfalon hosszú fehér csíkká nyúlnának.
			color += smoothstep(0.35, 0.65, abs(out_.z)) * smoothstep(0.045, 0.018, length(fract(grid) - seat)) * step(0.5, dice(floor(grid) + 9.1)) * specks * (0.08 + near * 0.4);
		}
	}
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
}
