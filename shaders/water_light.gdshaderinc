// A víz fényei, a tó minden rétegének közösen: lefelé szélesedő fénykévék és táncoló fényháló.

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Fénykévék: ferdén süt be a nap, a kévék lassan úsznak, és lefelé szélesednek, elpuhulnak. x, down képpontban.
float shafts(float x, float down) {
	float fan = x - down * 0.46;
	float broad = sin(fan * 0.0113 + TIME * 0.13) + 0.6 * sin(fan * 0.0047 - TIME * 0.09 + 1.7);
	float fine = sin(fan * 0.047 - TIME * 0.31) * sin(fan * 0.0311 + TIME * 0.21);
	float beam = smoothstep(0.35 - down * 0.0006, 1.5, broad) * (0.72 + 0.28 * fine * exp(-down * 0.004));
	return beam * exp(-down * 0.0034) * smoothstep(-4.0, 30.0, down);
}

// A hullámok összegyűjtötte fény hálója: vékony, összefutó vonalak.
float net(vec2 p) {
	vec2 q = p;
	float sum = 0.0;
	for (int i = 0; i < 2; i++) {
		float t = TIME * (0.55 - 0.17 * float(i));
		q += vec2(sin(q.y * 1.3 + t + float(i) * 2.1), cos(q.x * 1.1 - t)) * 0.75;
		sum += 1.0 - abs(sin(q.x) * cos(q.y));
	}
	return smoothstep(1.45, 1.98, sum);
}
