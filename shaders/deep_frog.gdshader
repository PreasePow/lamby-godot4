// A mélységi békák nyálkás bőre: a barlang fénye azon a helyen, ahol épp vannak, Lamby derengése, és nedves perem.
// COLOR.a: 1 = bőr, 0 = magától világít (a szemük és a fénypontjaik).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "land_mist.gdshaderinc"

// A bőr rajza (tools/szornyek/pikkely.py): r = nyitottság, b = árnyalat, ga = lejtés a két irányban.
uniform sampler2D scales : filter_linear_mipmap, repeat_enable;
uniform vec3 light = vec3(0.3, 0.38, 0.5);
uniform vec3 lamp = vec3(0.32, 0.41, 0.44);
// Találat után felvillan; legyőzve elenyészik a sötétben.
uniform float flash = 0.0;
uniform float gone = 0.0;
// Az óriás: kifakult, másszínű bőr, és alva csukott (nem világító) szem.
uniform float old = 0.0;
uniform vec3 hue = vec3(1.0);
uniform float awake = 1.0;
// Egyedi árnyalat: két azonos fajtájú béka bőre se legyen egyforma.
uniform vec3 tint = vec3(1.0);
global uniform vec4 figure_spot;

// Egy csempe ennyi képpont a testen, és a lejtés legnagyobb értéke a rajzban.
const float WIDE = 416.0;
const float SLOPE = 1.2;
const vec3 KEY = vec3(-0.2995, 0.7988, 0.5192);
const vec3 GLEAM = vec3(-0.1999, 0.6198, 0.7597);

varying vec4 paint;
// Hely a csont tengelyei mentén (képpont), és ugyanez a bőr rajzán. A szemgolyón a body.x a szembogártól mért szög koszinusza.
varying vec3 body;
varying vec3 seat;
// A két vetület aránya, a pikkelyek borítása, és hogy mi ez: 1 = bőr, 0 = karom, fog, hártya, -1 = szemgolyó.
varying vec3 plate;
varying vec3 spot;
varying vec3 facing;

void vertex() {
	paint = COLOR;
	body = CUSTOM0.xyz;
	seat = body / (WIDE * max(UV2.x, 0.3));
	plate = vec3(UV, step(0.001, dot(abs(body), vec3(1.0))));
	if (plate.z < 0.5 && COLOR.a < 0.5 && COLOR.r > 0.05) {
		// A szem 15 fokonként festett gyűrűkből áll: a színe megmondja, melyik gyűrű (szobor.py).
		float red = COLOR.r * 255.0;
		vec3 inner = COLOR.g > COLOR.r * 0.88 ? vec3(249.5, 233.5, 208.5) : vec3(252.5, 245.5, 234.5);
		vec3 outer = COLOR.g > COLOR.r * 0.88 ? vec3(164.5, 96.5, 44.5) : vec3(205.0, 137.0, 71.0);
		body = vec3(cos((6.0 - dot(step(inner, vec3(red)) + step(outer, vec3(red)), vec3(1.0))) * PI / 12.0), 0.0, 0.0);
		plate.z = -1.0;
	}
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 out_ = normalize(facing);
	if (!FRONT_FACING) {
		out_ = -out_;
	}
	vec3 color = paint.rgb;
	vec3 across = dFdx(spot);
	vec3 down = dFdy(spot);
	vec3 body_x = dFdx(body);
	vec3 body_y = dFdy(body);
	vec3 turn_x = dFdx(facing);
	vec3 turn_y = dFdy(facing);

	// Nagy pikkelyek a borításuk szerint, közöttük és a hasán ugyanaz a rajz aprón: szemcsés bőr.
	float side = smoothstep(0.3, 0.7, plate.x);
	vec4 big_a = texture(scales, seat.xz);
	vec4 big_b = texture(scales, seat.xy);
	vec4 fine_a = texture(scales, body.xz / (WIDE * 0.25) + 0.37);
	vec4 fine_b = texture(scales, body.xy / (WIDE * 0.25) + 0.37);
	vec2 big = mix(big_a.br, big_b.br, side);
	vec2 fine = mix(fine_a.br, fine_b.br, side);
	// Ahol két csont találkozik, a rajz összenyomódna: ott elhalványul.
	float even = max(plate.z, 0.0) * (1.0 - smoothstep(3.0, 12.0, (dot(body_x, body_x) + dot(body_y, body_y)) / (dot(across, across) + dot(down, down))));
	// A borítás szélén a pikkelyek egyenként bukkannak elő: előbb a hátuk látszik.
	float over = smoothstep(0.3, 0.62, smoothstep(0.02, 0.45, plate.y) + 0.5 * (big.y - 0.6));
	float thin = (1.0 - 0.9 * over) * even;

	// A lejtés a csont tengelyei mentén, majd a felszínre fektetve: így a hajlító testen is jó felé dől.
	vec3 bend = vec3(mix(big_a.g, big_b.g, side) - 0.502, (big_b.a - 0.502) * side, (big_a.a - 0.502) * (1.0 - side)) * over;
	bend += vec3(mix(fine_a.g, fine_b.g, side) - 0.502, (fine_b.a - 0.502) * side, (fine_a.a - 0.502) * (1.0 - side)) * thin * 0.5;
	bend *= SLOPE * 2.0;
	vec3 along_x = cross(down, out_);
	vec3 along_y = cross(out_, across);
	float area = dot(across, along_x);
	vec3 rise = (dot(bend, body_x) * along_x + dot(bend, body_y) * along_y) * sign(area);
	vec3 skin_out = normalize(out_ * max(abs(area), 0.3 * across.x * across.x) - rise);

	// Barázdák és árnyalatok.
	float open = mix(1.0, big.y, over) * mix(1.0, fine.y, thin * 0.5);
	float shade = mix(1.0, 0.10 + 0.98 * big.y, over) * (1.0 + (big.x - 0.5) * 2.0 * max(over, 0.8 * even) + (fine.x - 0.5) * 0.9 * thin) * mix(1.0, 0.55 + 0.48 * fine.y, thin);
	// Ami magától világít, azon is átüt kicsit a rajz; a sötétebb részek telítettebbek, nem szürkülnek.
	vec3 glow = color * (0.55 + 0.6 * shade);
	float grey = dot(color, vec3(0.3, 0.5, 0.2));
	color = mix(color, grey * 1.25 * hue, old) * tint;
	color = max(mix(vec3(grey), color, 1.12 + 0.75 * clamp(1.0 - shade, 0.0, 1.0)), 0.0) * shade * 1.07;

	vec3 to = figure_spot.xyz * vec3(100.0, 100.0, 0.0) + vec3(0.0, 20.0, 60.0) - spot;
	float far = length(to);
	to /= max(far, 1.0);
	float near = exp(-far * far / 76000.0);
	float lit = near * (0.3 + 0.7 * max(dot(skin_out, to), 0.0));
	// Fölülről derengő fény, alulról hideg visszfény, a szélén nedves perem.
	float key = smoothstep(-0.25, 0.95, dot(skin_out, KEY));
	vec3 bounce = vec3(0.05, 0.1, 0.17) * (0.5 - 0.5 * skin_out.y);
	float rim = pow(1.0 - clamp(mix(out_.z, skin_out.z, 0.5), 0.0, 1.0), 3.2) * smoothstep(-0.2, 0.7, out_.y);
	// Nedves csillanás: sima nyálkaréteg, alatta pikkelyenként külön fény. Ahol a felszín egy képponton belül fordul, ott tompább.
	vec3 rough_x = dFdx(skin_out);
	vec3 rough_y = dFdy(skin_out);
	float blur = min(0.5 * (dot(rough_x, rough_x) + dot(rough_y, rough_y)), 0.18);
	float sharp = 1.0 / (0.0075 + blur);
	float wet = pow(max(dot(mix(out_, skin_out, 0.45), GLEAM), 0.0), 22.0) * mix(1.0, open, 0.7);
	float glint = pow(max(dot(skin_out, GLEAM), 0.0), sharp) * (0.2 + 0.006 * sharp) * open * max(over, 0.5 * thin);
	float spark = pow(max(dot(skin_out, normalize(to + vec3(0.0, 0.0, 1.0))), 0.0), sharp * 0.5) * near * open * max(over, 0.5 * thin);
	// Félhomályban a nedvesség a saját fényéhez képest erősebben csillan.
	vec3 shine = (rim * 0.42 + wet * 0.2) * (light * 0.8 + near * 0.12) + (wet * 0.14 + glint * 1.05) * light / (light + 0.35) + spark * lamp * 0.9;
	vec3 skin = color * (light * (0.42 + 1.0 * key) + bounce + lamp * lit) + shine;

	if (plate.z < -0.5) {
		color = paint.rgb;
		// Szem: a szembogár iránya a felszín fordulásából, körülötte sugaras szálak, sötét perem, nedves fénypont.
		vec3 turn = cross(turn_x, turn_y);
		vec3 look = normalize((body.x * turn + body_x.x * cross(turn_y, facing) + body_y.x * cross(facing, turn_x)) * sign(dot(facing, turn)));
		float straight = dot(out_, look);
		vec3 off = out_ - look * straight;
		float wide = length(off);
		vec3 up = normalize(vec3(0.0, 1.0, 0.0) - look * look.y);
		float way = atan(dot(off, cross(look, up)), dot(off, up));
		// Hány szál jut egy képpontra: messziről elsimulnak.
		float crowd = sqrt(max(dot(turn_x, turn_x), dot(turn_y, turn_y))) / max(wide, 0.05);
		float hairs = sin(way * 19.0 + 2.1 * sin(way * 5.0) + wide * 4.0) * (1.0 - smoothstep(0.05, 0.16, crowd)) * 0.55;
		hairs += sin(way * 43.0 + 1.7 * sin(way * 7.0 + 1.0) - wide * 6.0) * (1.0 - smoothstep(0.02, 0.07, crowd)) * 0.45;
		float disc = smoothstep(0.10, 0.35, wide) * (1.0 - smoothstep(0.80, 0.97, wide));
		float ring = (wide - 0.40 - 0.03 * hairs) / 0.09;
		color *= 1.0 + disc * (0.24 * hairs - 0.10 + 0.35 * dot(off, vec3(0.5, -0.8, 0.0))) + 0.22 * exp(-ring * ring);
		color *= 1.0 - 0.45 * smoothstep(0.35, 0.95, out_.y);
		float bead = smoothstep(0.962, 0.975, dot(out_, vec3(-0.36, 0.50, 0.788))) + 0.35 * smoothstep(0.988, 0.994, dot(out_, vec3(0.30, -0.42, 0.856)));
		glow = mix(color, vec3(0.94, 1.0, 1.0), bead * 0.85);
	}
	color = mix(glow * (1.0 + 0.9 * (hdr - 1.0)) * mix(0.10, 1.0, awake), skin, paint.a);
	color = mix(color, vec3(1.0, 0.93, 0.85), flash);
	color = mix(color, vec3(0.03, 0.045, 0.07), gone);
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
}
