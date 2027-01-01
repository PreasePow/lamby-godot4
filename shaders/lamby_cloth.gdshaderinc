// A sál lapos szövet: egy középvonal mentén futó, széles, vékony csík, amit a szimuláció tizenhárom pontja mozgat.
// A redői, a hulláma, a felkunkorodó széle és a rojtja itt készül. UV.x: hol tart a hosszában (1 fölött a rojt), UV.y: oldalt (-1..1).
// UV2.x: melyik lapja (-1..1), UV2.y: a széle felé néz-e.
const int CLOTH_LAST = 12;
uniform bool cloth_strip = false;
// A nyaka köré tekert rész: UV2.x a szabad széle, UV2.y hol jár körben.
uniform bool cloth_wrap = false;
uniform vec3 cloth_line[13];
uniform vec3 cloth_across[13];
// Mennyire terül szét, és mekkora hullám fut rajta; a phase a hullám ideje, a kind a két vég különbsége.
uniform float cloth_wide = 1.0;
uniform float cloth_wave = 0.0;
uniform float cloth_phase = 0.0;
uniform float cloth_kind = 0.0;

// Mennyivel emelkedik ki a szövet a síkjából (képpont).
float cloth_lift(float s, float u) {
	// A nyakánál ráncokba szedve indul, lefelé kisimul.
	float pleats = (1.0 - smoothstep(0.0, 0.75, s)) * (0.75 * cos(u * 7.5 + cloth_kind * 2.0 + s * 3.0) + 0.35 * cos(u * 13.0 + 1.0));
	// Ferdén végigfutó hullám, a szélén apróbb fodrozódás, és puhán felhajló szél.
	float run = cloth_wave * s * (1.5 * sin(s * 8.5 - cloth_phase + u * 1.25 + cloth_kind) + 0.95 * u * u * sin(s * 15.0 - cloth_phase * 1.7 + u * 2.4));
	float curl = 0.7 * u * abs(u) * (0.4 + s) * sin(s * 5.0 + cloth_kind * 2.7 + cloth_phase * 0.23);
	return pleats + run + curl;
}

float cloth_half(float s) {
	return mix(2.1, 4.7, smoothstep(0.0, 0.6, s)) * mix(1.0, cloth_wide, smoothstep(0.0, 0.35, s));
}

// Visszaadja, mennyire van a szövet egy ránc mélyén (0..1).
float bend_cloth(inout vec3 point, inout vec3 normal, vec2 uv, vec2 face) {
	float s = min(uv.x, 1.0);
	float f = s * float(CLOTH_LAST);
	int i = int(min(floor(f), float(CLOTH_LAST) - 1.0));
	float t = f - float(i);
	vec3 a = cloth_line[max(i - 1, 0)];
	vec3 b = cloth_line[i];
	vec3 c = cloth_line[i + 1];
	vec3 d = cloth_line[min(i + 2, CLOTH_LAST)];
	vec3 middle = 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t);
	vec3 along = normalize((c - a) + 2.0 * (2.0 * a - 5.0 * b + 4.0 * c - d) * t + 3.0 * (3.0 * b - a - 3.0 * c + d) * t * t);
	vec3 across = mix(cloth_across[i], cloth_across[i + 1], t);
	across = normalize(across - along * dot(across, along));
	vec3 out_ = cross(across, along);
	float half_ = cloth_half(s);
	float u = uv.y;
	float lift = cloth_lift(s, u);
	float tall = length(c - b) * float(CLOTH_LAST);
	float slope_u = (cloth_lift(s, u + 0.06) - cloth_lift(s, u - 0.06)) / (0.12 * half_);
	float slope_s = (cloth_lift(min(s + 0.03, 1.0), u) - cloth_lift(s - 0.03, u)) / (0.06 * tall);
	vec3 up = normalize(out_ - across * slope_u - along * slope_s);
	point = middle + across * u * half_ + out_ * lift;
	if (uv.x > 1.0) {
		// Rojt: a szélén túl, szálanként külön lengve.
		float far = uv.x - 1.0;
		point += along * far * tall + (out_ * sin(cloth_phase * 1.5 + u * 5.0) + across * 0.6 * sin(cloth_phase * 1.1 + u * 3.0)) * far * tall * (0.12 + 0.35 * cloth_wave);
	}
	point += up * face.x * 0.34 + across * face.y * 0.3;
	normal = normalize(up * face.x + across * face.y * 1.6);
	return 1.0 - smoothstep(-1.1, 0.5, lift * sign(face.x + 0.001));
}

// A nyakán lévő menetek a vízben meglazulnak: a szélük lassan, körbefutva hullámzik.
void loosen_wrap(inout vec3 point, vec2 edge) {
	float run = sin(edge.y * 3.0 - cloth_phase * 0.8) + 0.6 * sin(edge.y * 5.0 + cloth_phase * 1.1);
	vec3 away = normalize(vec3(point.x, 0.0, point.z));
	point += (away * (0.5 + 0.55 * run) + vec3(0.0, 0.4 * sin(edge.y * 2.0 - cloth_phase), 0.0)) * edge.x * cloth_wave;
}
