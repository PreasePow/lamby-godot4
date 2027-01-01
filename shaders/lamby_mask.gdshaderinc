// Lamby búvármaszkjának rajza az arc szögeiben (x: oldalra, y: föl), ahogy az arcát is festi a lamby.gdshader.
// A hálóját a tools/kellekek.gd készíti ugyanezekből az alakokból; ha az egyik változik, a másik is változzon.
uniform bool mask_shell = false;
// Mennyire nyitotta ki a kopoltyúfedőket (0..1).
uniform float gill_breath = 0.0;

vec2 mask_angles(vec3 local) {
	return vec2(atan(local.x, local.z), atan(local.y, length(local.xz)));
}

void open_gills(inout vec3 point, float flap) {
	point += normalize(point) * flap * gill_breath * 0.8;
}

float mask_box(vec2 p, vec2 size, float radius) {
	vec2 q = abs(p) - size;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

// Egybefüggő, széles lencse, az orrnál kivágva.
float mask_lens(vec2 p) {
	float d = mask_box(p - vec2(0.0, 0.03), vec2(0.7, 0.23), 0.19);
	return max(d, 0.33 - length(p - vec2(0.0, -0.5)));
}

// A két kerek szelep.
float mask_valve(vec2 p) {
	return length((vec2(abs(p.x), p.y) - vec2(0.5, -0.68)) * vec2(0.8, 1.0)) - 0.2;
}

// Kopoltyúrések oldalt: három ívelt vágás. Visszaadja a távolságot a legközelebbitől.
float mask_gills(vec2 p) {
	p.x = abs(p.x);
	float best = 9.0;
	for (int i = 0; i < 3; i++) {
		float row = float(i);
		vec2 q = p - vec2(0.93 + 0.17 * row, -0.6 - 0.03 * row);
		q.x += 0.9 * q.y * q.y - 0.16 * q.y;
		q.y -= clamp(q.y, -0.2 + 0.015 * row, 0.2 - 0.015 * row);
		best = min(best, length(q * vec2(0.85, 1.0)));
	}
	return best;
}

// Tyúklábminta: sötét és világosabb szálak kettesével szőve; egy egység egy ismétlődés.
float mask_tooth(vec2 p) {
	float warp = step(0.5, fract(p.x));
	float weft = step(0.5, fract(p.y));
	return mix(weft, warp, step(0.5, fract((p.x - p.y) * 2.0)));
}

// A maszk széle: negatív a maszkon belül.
float mask_edge(vec2 p) {
	p.x = abs(p.x);
	float chin = p.x * (1.0 + 0.3 * (1.0 - smoothstep(-1.35, -0.8, p.y)));
	float low = mask_box(vec2(chin, p.y) - vec2(0.0, -0.76), vec2(0.92, 0.24), 0.38);
	// A két oldala a füle alatt fut hátra, és ott összeér: nincs rajta gumi, az egész egy darab.
	vec2 a = vec2(1.15, -0.55);
	vec2 b = vec2(1.9, -0.72);
	float t = clamp(dot(p - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
	float arm = length(p - mix(a, b, t)) - mix(0.27, 0.16, t);
	arm = min(arm, max(abs(p.y + 0.72) - 0.16, 1.9 - p.x));
	return min(min(mask_lens(p) - 0.13, low), arm);
}
