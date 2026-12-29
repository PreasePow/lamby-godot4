// Vizes Lamby: a bundája összetapad és meglapul, minden sötétebb és csillog, apró cseppek futnak le rajta.
// 0 = száraz, 1 = csuromvizes.
uniform float soaked = 0.0;

float wet_luck(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Tincsekbe tapadt bunda: 0 a két tincs közötti árokban, 1 a tincs gerincén.
float wet_locks(vec3 local) {
	float a = atan(local.x, local.z);
	return 0.5 + 0.5 * sin(a * 13.0 + 1.4 * sin(local.y * 0.55) + 0.8 * sin(a * 5.0));
}

// A nedves gyapjú a fejéhez simul, a teteje megrogy.
void flatten_wool(inout vec3 point, vec3 normal, vec3 local, float wool, float hair) {
	float thin = smoothstep(0.3, 0.8, wool) * soaked;
	point -= normal * thin * (0.35 + 0.75 * (1.0 - wet_locks(local)));
	point.y -= hair * soaked * 2.0;
}

// Lefelé gördülő cseppek: x = mennyire van ott csepp, y = a csillanása.
vec2 wet_beads(vec2 at) {
	vec2 found = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		float size = i == 0 ? 3.4 : 2.3;
		vec2 grid = at / size + float(i) * 7.3;
		float column = floor(grid.x);
		float luck = wet_luck(vec2(column, float(i)));
		// Megáll, aztán hirtelen továbbfut, mint az igazi csepp.
		float run = TIME * (0.16 + 0.3 * luck);
		grid.y += floor(run) + smoothstep(0.55, 1.0, fract(run)) + luck * 9.0;
		vec2 cell = vec2(column, floor(grid.y));
		if (wet_luck(cell + 3.7) > 0.62 * soaked) {
			continue;
		}
		vec2 spot = vec2(0.3 + 0.4 * wet_luck(cell), 0.35 + 0.3 * wet_luck(cell + 9.1));
		vec2 q = (fract(grid) - spot) * size;
		q.y *= q.y > 0.0 ? 0.62 : 1.0;
		float round_ = 1.0 - smoothstep(0.42, 0.62, length(q));
		found = max(found, vec2(round_, 1.0 - smoothstep(0.08, 0.24, length(q - vec2(-0.14, 0.14)))));
	}
	return found;
}
